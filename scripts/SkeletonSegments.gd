extends RefCounted
## A skeleton reduced to at most MAX tapered capsules (parent joint -> child joint) in world
## space, with the speed of each end. Used by PolyBody and every BodyVisual; the shader side
## is shaders/body_common.gdshaderinc.
class_name SkeletonSegments

const MAX := 32

## Limb thickness in metres at [parent joint, this joint], for Motive's bone names.
const THICKNESS := {
	"Ab": [0.135, 0.120], "Chest": [0.120, 0.145], "Neck": [0.130, 0.055], "Head": [0.050, 0.050],
	"LShoulder": [0.100, 0.085], "RShoulder": [0.100, 0.085],
	"LUArm": [0.080, 0.062], "RUArm": [0.080, 0.062],
	"LFArm": [0.055, 0.042], "RFArm": [0.055, 0.042],
	"LHand": [0.042, 0.028], "RHand": [0.042, 0.028],
	"LThigh": [0.092, 0.086], "RThigh": [0.092, 0.086],
	"LShin": [0.082, 0.055], "RShin": [0.082, 0.055],
	"LFoot": [0.056, 0.036], "RFoot": [0.056, 0.036],
	"LToe": [0.042, 0.032], "RToe": [0.042, 0.032],
}
## Radii of the extra piece past the last joint; SkeletonFeed.TIP_LENGTH has the lengths.
const TIPS := {
	"Head": [0.100, 0.100],
	"LHand": [0.036, 0.016], "RHand": [0.036, 0.016],
	"LToe": [0.032, 0.018], "RToe": [0.032, 0.018],
}

## id, a, b (ends), side (axis across the limb), ra, rb (radii in metres), round (head),
## weight (share of the surface), va, vb (velocity of each end).
var list: Array[Dictionary] = []
## Average joint speed in performer metres per second, smoothed.
var motion := 0.0

var _last := {}               # segment id -> [a, b], to measure speed

func update(feed: SkeletonFeed, delta: float) -> void:
	list = []
	for bone in feed.poses:
		var parent := feed.parent_of(bone)
		if parent == "" or SkeletonFeed.is_finger(bone):
			continue
		var from: Transform3D = feed.poses[parent]
		var here: Transform3D = feed.poses[bone]
		var length := from.origin.distance_to(here.origin)
		if length > 0.005:
			var guess := clampf(length * 0.25, 0.02, 0.1)
			var r: Array = THICKNESS.get(bone, [guess, guess * 0.8])
			# The parent's rotation carries this limb, so an axis fixed in the parent's
			# frame keeps whatever sits on the limb from sliding around it.
			_add(bone, feed.placement, from.origin, here.origin, from.basis, r[0], r[1], false)
		if TIPS.has(bone):
			_add(bone + "Tip", feed.placement, here.origin, feed.tip_of(bone), here.basis,
					TIPS[bone][0], TIPS[bone][1], bone == "Head")
	_measure(feed.world_scale(), delta)

## Call instead of update() while there is no skeleton: the last shape stays, at rest.
func release() -> void:
	_last.clear()
	motion = 0.0
	for s in list:
		s.va = Vector3.ZERO
		s.vb = Vector3.ZERO

func _add(id: String, place: Transform3D, a: Vector3, b: Vector3, carrier: Basis,
		ra: float, rb: float, is_round: bool) -> void:
	if list.size() >= MAX:
		return
	var local := (carrier.inverse() * (b - a)).normalized()
	var axis := Vector3.RIGHT if absf(local.x) < 0.7 else Vector3.UP
	var side := (place.basis * (carrier * local.cross(axis).normalized())).normalized()
	list.append({"id": id, "a": place * a, "b": place * b, "side": side, "ra": ra, "rb": rb,
			"round": is_round, "weight": a.distance_to(b) * (ra + rb + 0.03),
			"va": Vector3.ZERO, "vb": Vector3.ZERO})

func _measure(scale: float, delta: float) -> void:
	var total := 0.0
	var now := {}
	for s in list:
		if _last.has(s.id):
			var before: Array = _last[s.id]
			s.va = _speed(before[0], s.a, scale, delta)
			s.vb = _speed(before[1], s.b, scale, delta)
		now[s.id] = [s.a, s.b]
		total += s.vb.length()
	_last = now
	var average := total / maxf(list.size() * scale, 0.001)
	motion = lerpf(motion, average, 1.0 - exp(-delta * 6.0))   # smooths mocap jitter

## Faster than any dancer is a tracking glitch or a jump, which must not fling things apart.
func _speed(from: Vector3, to: Vector3, scale: float, delta: float) -> Vector3:
	var v := (to - from) / delta
	return v if v.length() < 15.0 * scale else Vector3.ZERO

## Shader arrays, always MAX long. `fat` turns radii into world units.
func pack(fat: float) -> Dictionary:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var side := PackedVector4Array()
	var va := PackedVector3Array()
	var vb := PackedVector3Array()
	var share := PackedFloat32Array()   # running total of the surface shares, 0..1
	var total := 0.0
	for s in list:
		total += s.weight
	var sum := 0.0
	for s in list:
		sum += s.weight / total
		a.append(Vector4(s.a.x, s.a.y, s.a.z, s.ra * fat))
		b.append(Vector4(s.b.x, s.b.y, s.b.z, s.rb * fat))
		side.append(Vector4(s.side.x, s.side.y, s.side.z, 1.0 if s.round else 0.0))
		va.append(s.va)
		vb.append(s.vb)
		share.append(sum)
	for packed in [a, b, side, va, vb, share]:
		packed.resize(MAX)
	return {"u_seg_a": a, "u_seg_b": b, "u_seg_side": side, "u_seg_va": va, "u_seg_vb": vb,
			"u_seg_share": share}

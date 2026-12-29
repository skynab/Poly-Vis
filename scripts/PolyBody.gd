extends GPUParticles3D
## Body of light (PolyBody): a performer's OptiTrack skeleton drawn as a figure of glowing
## particles that throws sparks off fast limbs and evaporates while standing still.
##
## Each frame the skeleton is reduced to up to MAX_SEGMENTS tapered capsules (parent joint
## -> child joint) and pushed to poly_body.gdshader, where every particle keeps a fixed
## spot on one capsule. The CPU cost is only that skeleton maths.
##
## `source` Auto shows DemoDancer until a real skeleton has streamed, then never again:
## a performer who drops out of tracking dissolves instead of turning into the demo.
##
## Positions are the performer's, in metres, placed by this node's transform and
## `body_scale`. With both left at their defaults the figure lines up with influences
## that track the same skeleton. Not a @tool script.
class_name PolyBody

const BODY_SHADER := preload("res://shaders/poly_body.gdshader")
const MAX_SEGMENTS := 32
const MAX_INFLUENCES := 8

enum Source { AUTO, TRACKED, DEMO }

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
## Bones with nothing after them get an extra piece: [length, start radius, end radius].
const TIPS := {
	"Head": [0.24, 0.100, 0.100],
	"LHand": [0.17, 0.036, 0.016], "RHand": [0.17, 0.036, 0.016],
	"LToe": [0.07, 0.032, 0.018], "RToe": [0.07, 0.032, 0.018],
}
## How often to ask Motive for its skeleton list again while ours is missing, seconds.
const SEARCH_INTERVAL := 2.0
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

@export_group("Skeleton")
@export var source: Source = Source.AUTO: set = set_source
@export var skeleton_asset_id: int = 1: set = set_skeleton_asset_id
@export_range(0.2, 5.0, 0.05) var body_scale: float = 1.0
@export var keep_centered: bool = false
@export var invert_x: bool = true
@export var invert_z: bool = false

@export_group("OptiTrack")
## Connection settings, applied by reconnect_optitrack(). The connection is shared by the
## whole app; a new figure starts from the addresses currently in use.
@export var server_ip: String = "127.0.0.1"
@export var client_ip: String = "127.0.0.1"
@export var multicast: bool = true

@export_group("Figure")
@export_range(500, 60000, 500) var count: int = 20000: set = set_count
@export_range(0.002, 0.05, 0.001) var particle_size: float = 0.0065
@export_range(0.3, 3.0, 0.05) var thickness: float = 0.9
@export_range(0.0, 1.0, 0.01) var fill: float = 0.35
@export_range(0.0, 1.0, 0.01) var flutter: float = 0.25

@export_group("Sparks")
@export_range(0.0, 6.0, 0.05) var spark_amount: float = 3.0
@export_range(0.2, 8.0, 0.1) var spark_speed: float = 1.2
@export_range(0.1, 5.0, 0.05) var spark_life: float = 1.1
@export_range(-5.0, 5.0, 0.05) var spark_gravity: float = 1.2
@export_range(0.0, 1.0, 0.01) var spark_stretch: float = 0.35

@export_group("Stillness")
@export_range(0.0, 1.0, 0.01) var dissolve_amount: float = 0.8
@export_range(0.0, 10.0, 0.1) var still_delay: float = 1.0
@export_range(0.02, 1.0, 0.01) var still_speed: float = 0.15
@export_range(-2.0, 2.0, 0.05) var drift: float = 0.35
@export_range(1.0, 20.0, 0.5) var reform_speed: float = 5.0

@export_group("Interaction")
@export_range(0.0, 2.0, 0.05) var influence_response: float = 1.0
@export_range(0.0, 2.0, 0.05) var beat_swell_amount: float = 0.5

@export_group("Color")
@export var colormap: GradientColormap
@export_range(0.0, 1.0, 0.01) var rest_color: float = 0.35
@export_range(0.0, 6.0, 0.05) var brightness: float = 1.3
@export_range(0.0, 1.0, 0.01) var rim_light: float = 0.75
@export_range(0.0, 6.0, 0.05) var spark_brightness: float = 2.5

## Shared AudioReactor, assigned by VisualizationManager; null = no audio.
var audio_reactor: Object

var _mat: ShaderMaterial
var _demo_time := 0.0
var _seen_tracked := false
var _search_in := 0.0
var _present := 0.0
var _dissolve := 0.0
var _still_for := 0.0
var _motion := 0.0
var _segments: Array[Dictionary] = []
var _last := {}               # segment name -> [start, end], to measure speed

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = BODY_SHADER
	process_material = _mat
	draw_pass_1 = _make_dot()
	amount = count
	# Particles are permanent: all start at once and the shader recycles them itself.
	lifetime = 36000.0
	explosiveness = 1.0
	fixed_fps = 0            # step with the frame, or the figure would lag the performer
	local_coords = false
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.SUNSET)
	emitting = true
	_read_connection()

## An eight-sided dot; sparks stretch it along Y. Solid, so a PolyBlackHole can bend it.
func _make_dot() -> Mesh:
	var tips := [Vector3.UP, Vector3.DOWN]
	var ring := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tip in tips:
		for i in 4:
			st.add_vertex(tip)
			st.add_vertex(ring[i])
			st.add_vertex(ring[(i + 1) % 4])
	var dot := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dot.surface_set_material(0, mat)
	return dot

func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return
	_demo_time = fposmod(_demo_time + delta, DemoDancer.LOOP)
	_search(delta)
	var bones := _bones()
	if bones.is_empty():
		_present = move_toward(_present, 0.0, delta / 1.5)   # fade out where it stood
		_last.clear()
		for s in _segments:
			s.va = Vector3.ZERO
			s.vb = Vector3.ZERO
	else:
		_present = move_toward(_present, 1.0, delta / 0.5)
		_segments = _build_segments(bones)
		_measure_motion(delta)
	_update_stillness(delta)
	_push()

# --- skeleton ---------------------------------------------------------------
## The skeleton to draw this frame, or {} when there is none.
func _bones() -> Dictionary:
	if source != Source.DEMO:
		var live := _tracked_bones()
		if not live.is_empty():
			_seen_tracked = true
			return live
	if source == Source.DEMO or (source == Source.AUTO and not _seen_tracked):
		return DemoDancer.pose(_demo_time)
	return {}

func _optitrack() -> Node:
	return get_node_or_null("/root/OptiTrack")

func _read_connection() -> void:
	var ot := _optitrack()
	if ot == null or not ot.has_method("get_server_address"):
		return
	var server: String = ot.call("get_server_address")
	if server != "":
		server_ip = server
		client_ip = ot.call("get_client_address")
		multicast = ot.call("get_multicast")

## Panel button: apply the settings above, (re)connect and refresh the skeleton list.
func reconnect_optitrack() -> void:
	OptiTrackSkeletonUtil.reconnect(_optitrack(),
			server_ip, client_ip, multicast)

## Refresh the skeleton list while ours is missing, so a performer who is added in Motive
## (or a connection made) after launch is picked up.
func _search(delta: float) -> void:
	if source == Source.DEMO or not _tracked_bones().is_empty():
		_search_in = 0.0
		return
	_search_in -= delta
	if _search_in <= 0.0:
		_search_in = SEARCH_INTERVAL
		OptiTrackSkeletonUtil.skeleton_assets(_optitrack())

## Guarded like InfluenceController._skeleton_pos: {} without the plugin, a connection or
## the asset.
func _tracked_bones() -> Dictionary:
	var ot := get_node_or_null("/root/OptiTrack")
	if ot == null or not ot.has_method("get_skeleton_bone_data"):
		return {}
	if ot.has_method("is_connected_to_motive") and not ot.call("is_connected_to_motive"):
		return {}
	return ot.call("get_skeleton_bone_data", skeleton_asset_id)

## Resolve the parent-relative bones to world space and turn them into limb segments.
func _build_segments(bones: Dictionary) -> Array[Dictionary]:
	var by_id := {}
	for bone in bones:
		by_id[int(bones[bone][0])] = bone
	var poses := {}
	for bone in bones:
		_resolve(bone, bones, by_id, poses, 0)

	var place := _placement(bones, by_id, poses)
	var out: Array[Dictionary] = []
	for bone in bones:
		if _is_finger(bone):
			continue
		var parent: String = by_id.get(int(bones[bone][1]), "")
		var here: Transform3D = poses[bone]
		if parent != "":
			var from: Transform3D = poses[parent]
			var length := from.origin.distance_to(here.origin)
			if length > 0.005:
				var guess := clampf(length * 0.25, 0.02, 0.1)
				var r: Array = THICKNESS.get(bone, [guess, guess * 0.8])
				# The parent's rotation carries this limb, so an axis fixed in the parent's
				# frame keeps the particles from sliding around it.
				_add_segment(out, bone, place, from.origin, here.origin, from.basis, r[0], r[1], false)
		if TIPS.has(bone) and parent != "":
			var tip: Array = TIPS[bone]
			var along: Vector3 = (here.origin - (poses[parent] as Transform3D).origin).normalized()
			_add_segment(out, bone + "Tip", place, here.origin, here.origin + along * tip[0],
					here.basis, tip[1], tip[2], bone == "Head")
	return out

func _resolve(bone: String, bones: Dictionary, by_id: Dictionary, poses: Dictionary, depth: int) -> Transform3D:
	if poses.has(bone):
		return poses[bone]
	var data: Array = bones[bone]
	var pose := Transform3D(Basis((data[3] as Quaternion).normalized()), data[2])
	var parent: String = by_id.get(int(data[1]), "")
	if parent != "" and parent != bone and depth < 64:
		pose = _resolve(parent, bones, by_id, poses, depth + 1) * pose
	poses[bone] = pose
	return pose

## Motive space -> world: mirror, scale, optionally hold the hips in place, node transform.
func _placement(bones: Dictionary, by_id: Dictionary, poses: Dictionary) -> Transform3D:
	var mirror := Vector3(-1.0 if invert_x else 1.0, 1.0, -1.0 if invert_z else 1.0)
	var place := Transform3D(Basis.from_scale(mirror * body_scale), Vector3.ZERO)
	if keep_centered:
		for bone in bones:
			if not by_id.has(int(bones[bone][1])):   # the root
				var root: Vector3 = (poses[bone] as Transform3D).origin
				place = place * Transform3D(Basis.IDENTITY, Vector3(-root.x, 0.0, -root.z))
				break
	return global_transform * place

func _add_segment(out: Array[Dictionary], id: String, place: Transform3D, a: Vector3, b: Vector3,
		carrier: Basis, ra: float, rb: float, is_round: bool) -> void:
	if out.size() >= MAX_SEGMENTS:
		return
	var local := (carrier.inverse() * (b - a)).normalized()
	var axis := Vector3.RIGHT if absf(local.x) < 0.7 else Vector3.UP
	var side := (place.basis * (carrier * local.cross(axis).normalized())).normalized()
	out.append({"id": id, "a": place * a, "b": place * b, "side": side, "ra": ra, "rb": rb,
			"round": is_round, "weight": a.distance_to(b) * (ra + rb + 0.03),
			"va": Vector3.ZERO, "vb": Vector3.ZERO})

func _is_finger(bone: String) -> bool:
	for f in FINGERS:
		if bone.contains(f):
			return true
	return false

func _measure_motion(delta: float) -> void:
	var total := 0.0
	var now := {}
	for s in _segments:
		if _last.has(s.id):
			var before: Array = _last[s.id]
			# The cap keeps a tracking glitch from flinging the figure apart.
			s.va = ((s.a - before[0]) / delta).limit_length(20.0 * body_scale)
			s.vb = ((s.b - before[1]) / delta).limit_length(20.0 * body_scale)
		now[s.id] = [s.a, s.b]
		total += s.vb.length()
	_last = now
	var average := total / maxf(_segments.size() * _world_scale(), 0.001)
	_motion = lerpf(_motion, average, 1.0 - exp(-delta * 6.0))   # smooths mocap jitter

func _update_stillness(delta: float) -> void:
	_still_for = _still_for + delta if _motion < still_speed else 0.0
	if _still_for > still_delay:
		_dissolve = move_toward(_dissolve, dissolve_amount, delta / 3.0)
	else:
		_dissolve = move_toward(_dissolve, 0.0, delta / 0.6)

func _world_scale() -> float:
	return maxf(body_scale * global_basis.get_scale().x, 0.001)

# --- shader -----------------------------------------------------------------
func _push() -> void:
	var beat: float = audio_reactor.beat if audio_reactor else 0.0
	var fat := thickness * _world_scale() * (1.0 + beat * beat_swell_amount * 0.4)
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var side := PackedVector4Array()
	var va := PackedVector3Array()
	var vb := PackedVector3Array()
	var share := PackedFloat32Array()   # running total of the particle shares, 0..1
	var total := 0.0
	for s in _segments:
		total += s.weight
	var sum := 0.0
	for s in _segments:
		sum += s.weight / total
		a.append(Vector4(s.a.x, s.a.y, s.a.z, s.ra * fat))
		b.append(Vector4(s.b.x, s.b.y, s.b.z, s.rb * fat))
		side.append(Vector4(s.side.x, s.side.y, s.side.z, 1.0 if s.round else 0.0))
		va.append(s.va)
		vb.append(s.vb)
		share.append(sum)
	_uniform("u_segments", _segments.size())
	a.resize(MAX_SEGMENTS)
	b.resize(MAX_SEGMENTS)
	side.resize(MAX_SEGMENTS)
	va.resize(MAX_SEGMENTS)
	vb.resize(MAX_SEGMENTS)
	share.resize(MAX_SEGMENTS)
	_uniform("u_seg_a", a)
	_uniform("u_seg_b", b)
	_uniform("u_seg_side", side)
	_uniform("u_seg_va", va)
	_uniform("u_seg_vb", vb)
	_uniform("u_seg_share", share)
	_uniform("u_scale", _world_scale())
	_uniform("u_present", _present)
	_uniform("u_dissolve", maxf(_dissolve, 1.0 - _present))
	_uniform("u_size", particle_size * _world_scale())
	_uniform("u_fill", fill)
	_uniform("u_flutter", flutter)
	_uniform("u_spark_amount", spark_amount)
	_uniform("u_spark_speed", spark_speed)
	_uniform("u_spark_life", spark_life)
	_uniform("u_spark_gravity", spark_gravity)
	_uniform("u_spark_stretch", spark_stretch)
	_uniform("u_drift", drift)
	_uniform("u_reform", reform_speed)
	_uniform("u_colormap", colormap.get_texture() if colormap else null)
	_uniform("u_rest_color", rest_color)
	_uniform("u_brightness", brightness)
	_uniform("u_spark_brightness", spark_brightness)
	_uniform("u_rim", rim_light)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_uniform("u_eye", cam.global_position)
	_uniform("u_response", influence_response)

func _uniform(id: String, value: Variant) -> void:
	_mat.set_shader_parameter(id, value)

func set_influences(n: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _mat == null:
		return
	_uniform("u_influence_count", mini(n, MAX_INFLUENCES))
	_uniform("u_influence_pos", positions)
	_uniform("u_influence_radius", radii)
	_uniform("u_influence_strength", strengths)
	_uniform("u_influence_color", colors)

# --- setters ----------------------------------------------------------------
func set_count(v: int) -> void:
	count = clampi(v, 1, 60000)
	if is_inside_tree():
		amount = count

## Changing what is tracked also forgets that a performer was seen, so Auto can go back
## to the demo.
func set_source(v: Source) -> void:
	source = v
	_seen_tracked = false

func set_skeleton_asset_id(v: int) -> void:
	skeleton_asset_id = v
	_seen_tracked = false

func source_status() -> String:
	if source != Source.DEMO and not _tracked_bones().is_empty():
		return "Tracking skeleton %d" % skeleton_asset_id
	if source == Source.DEMO or (source == Source.AUTO and not _seen_tracked):
		return "Demo dancer"
	return "Skeleton %d lost" % skeleton_asset_id if _seen_tracked \
			else "Waiting for skeleton %d" % skeleton_asset_id

func connection_status() -> String:
	var ot := _optitrack()
	if ot == null or not ot.has_method("is_connected_to_motive"):
		return "Plugin unavailable"
	return "Connected to Motive" if OptiTrackSkeletonUtil.is_live(ot) else "Not connected"

func streaming_status() -> String:
	if not OptiTrackSkeletonUtil.is_live(_optitrack()):
		return "—"
	var assets := OptiTrackSkeletonUtil.skeleton_assets(_optitrack())
	if assets.is_empty():
		return "None"
	var ids := assets.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id in ids:
		lines.append("%s: %s%s" % [id, assets[id], "  (selected)" if int(id) == skeleton_asset_id else ""])
	return "\n".join(lines)

func motion_status() -> String:
	return "%.2f m/s%s" % [_motion, "  (still)" if _still_for > still_delay else ""]

func get_param_schema() -> Array:
	return [
		{"title": "Skeleton", "props": [
			{"name": "source_status", "type": "status", "label": "Showing"},
			{"name": "source", "type": "enum", "options": ["Auto", "Tracked Only", "Demo Dancer"],
				"hint": "Auto shows the demo dancer until a real skeleton streams in"},
			{"name": "skeleton_asset_id", "type": "int_field", "min": 0, "max": 9999, "step": 1,
				"hint": "Motive asset ID of the performer (see Streaming under OptiTrack)"},
			{"name": "body_scale", "type": "float", "min": 0.2, "max": 5.0, "step": 0.05,
				"hint": "1 = life size"},
			{"name": "keep_centered", "type": "bool",
				"hint": "Hold the figure in place while the performer walks around"},
			{"name": "invert_x", "type": "bool", "hint": "Mirror left/right"},
			{"name": "invert_z", "type": "bool", "hint": "Mirror front/back"},
		]},
		{"title": "OptiTrack", "props": [
			{"name": "connection_status", "type": "status", "label": "Status"},
			{"name": "streaming_status", "type": "status", "label": "Streaming", "interval": 2.0,
				"hint": "Skeletons Motive is streaming, as ID: name"},
			{"name": "server_ip", "type": "string", "hint": "Motive host IP"},
			{"name": "client_ip", "type": "string", "hint": "Local interface IP"},
			{"name": "multicast", "type": "bool", "hint": "On = multicast, off = unicast"},
			{"name": "reconnect_optitrack", "type": "action", "label": "Connect / Reconnect",
				"hint": "Apply these settings, connect to Motive and refresh the skeleton list. Shared by the whole app"},
		]},
		{"title": "Figure", "props": [
			{"name": "count", "type": "int", "min": 500, "max": 60000, "step": 500,
				"hint": "Lower this first if FPS drops"},
			{"name": "particle_size", "type": "float", "min": 0.002, "max": 0.05, "step": 0.001, "unit": "m"},
			{"name": "thickness", "type": "float", "min": 0.3, "max": 3.0, "step": 0.05},
			{"name": "fill", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "0 = hollow shell, 1 = filled through"},
			{"name": "flutter", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How loosely the light clings to the body"},
		]},
		{"title": "Sparks", "props": [
			{"name": "motion_status", "type": "status", "label": "Motion", "interval": 0.1},
			{"name": "spark_amount", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05,
				"hint": "How much light flies off fast limbs (0 = none)"},
			{"name": "spark_speed", "type": "float", "min": 0.2, "max": 8.0, "step": 0.1, "unit": "m/s",
				"hint": "How fast a limb must move before it sheds sparks"},
			{"name": "spark_life", "type": "float", "min": 0.1, "max": 5.0, "step": 0.05, "unit": "s"},
			{"name": "spark_gravity", "type": "float", "min": -5.0, "max": 5.0, "step": 0.05,
				"hint": "Negative makes sparks rise"},
			{"name": "spark_stretch", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Draws sparks out into streaks"},
		]},
		{"title": "Stillness", "props": [
			{"name": "dissolve_amount", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How much of the figure evaporates while standing still"},
			{"name": "still_delay", "type": "float", "min": 0.0, "max": 10.0, "step": 0.1, "unit": "s"},
			{"name": "still_speed", "type": "float", "min": 0.02, "max": 1.0, "step": 0.01, "unit": "m/s",
				"hint": "Below this average speed counts as still (compare Motion above)"},
			{"name": "drift", "type": "float", "min": -2.0, "max": 2.0, "step": 0.05,
				"hint": "Loose light rises (+) or sinks (-)"},
			{"name": "reform_speed", "type": "float", "min": 1.0, "max": 20.0, "step": 0.5,
				"hint": "How fast the figure pulls itself back together"},
		]},
		{"title": "Interaction", "props": [
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Attract draws the light toward it, repel pushes it off the body"},
			{"name": "beat_swell_amount", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Swell on each beat (needs Audio Reactivity on)"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "rest_color", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Colormap position of a resting body; fast limbs move toward the end"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05},
			{"name": "rim_light", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Lights the outline and dims the front, so the body looks solid"},
			{"name": "spark_brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05},
		]},
	]

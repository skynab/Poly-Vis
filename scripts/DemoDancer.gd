class_name DemoDancer
## Static-only stand-in for a mocap performer: a looping dance, returned in exactly the
## format of OptiTrack.get_skeleton_bone_data() (bone name -> [id, parent id, position,
## rotation], parent-relative except for the root, metres, floor at y = 0, facing +Z).
## Lets skeleton-driven visuals run, and be tested, without Motive.

## One loop: dance, a spin, then a held pose so stillness effects show too.
const LOOP := 26.0
const HOLD_START := 18.5
const HOLD_END := 25.0

# name: [parent, offset from the parent in a T-pose]
const BONES := {
	"Hip": ["", Vector3.ZERO],
	"Ab": ["Hip", Vector3(0.0, 0.10, 0.0)],
	"Chest": ["Ab", Vector3(0.0, 0.20, 0.0)],
	"Neck": ["Chest", Vector3(0.0, 0.25, 0.0)],
	"Head": ["Neck", Vector3(0.0, 0.11, 0.01)],
	"LShoulder": ["Chest", Vector3(0.05, 0.19, 0.0)],
	"LUArm": ["LShoulder", Vector3(0.14, 0.0, 0.0)],
	"LFArm": ["LUArm", Vector3(0.29, 0.0, 0.0)],
	"LHand": ["LFArm", Vector3(0.25, 0.0, 0.0)],
	"RShoulder": ["Chest", Vector3(-0.05, 0.19, 0.0)],
	"RUArm": ["RShoulder", Vector3(-0.14, 0.0, 0.0)],
	"RFArm": ["RUArm", Vector3(-0.29, 0.0, 0.0)],
	"RHand": ["RFArm", Vector3(-0.25, 0.0, 0.0)],
	"LThigh": ["Hip", Vector3(0.10, -0.03, 0.0)],
	"LShin": ["LThigh", Vector3(0.0, -0.43, 0.0)],
	"LFoot": ["LShin", Vector3(0.0, -0.42, 0.0)],
	"LToe": ["LFoot", Vector3(0.0, -0.06, 0.14)],
	"RThigh": ["Hip", Vector3(-0.10, -0.03, 0.0)],
	"RShin": ["RThigh", Vector3(0.0, -0.43, 0.0)],
	"RFoot": ["RShin", Vector3(0.0, -0.42, 0.0)],
	"RToe": ["RFoot", Vector3(0.0, -0.06, 0.14)],
}

static var _time := 0.0
static var _frame := -1

## Dance time shared by every visual: moves on once per frame, whoever asks first.
static func clock(delta: float) -> float:
	if Engine.get_process_frames() != _frame:
		_frame = Engine.get_process_frames()
		_time = fposmod(_time + delta, LOOP)
	return _time

static func pose(time: float) -> Dictionary:
	var t := fposmod(time, LOOP)
	# 1 while dancing, 0 while holding the pose
	var e := (1.0 - smoothstep(HOLD_START, HOLD_START + 1.0, t)) + smoothstep(HOLD_END, LOOP, t)
	# Every rate is a whole number of cycles per loop, so it repeats without a jump.
	var w := TAU / LOOP * t
	var beat := sin(w * 26.0)
	var sway := sin(w * 13.0)
	var slow := sin(w * 5.0)
	var turn := smoothstep(11.0, 12.6, t) * TAU

	var rot := {}
	rot["Hip"] = Vector3(0.06 * e * beat, turn + 0.35 * e * slow, 0.10 * e * sway)
	rot["Ab"] = Vector3(0.05, 0.15 * e * sway, -0.10 * e * sway)
	rot["Chest"] = Vector3(0.05 * e * beat, 0.22 * e * sway, -0.12 * e * sway)
	rot["Neck"] = Vector3(0.0, -0.15 * e * sway, 0.08 * e * sway)
	rot["Head"] = Vector3(-0.12 * e * beat, -0.2 * e * slow, 0.0)
	# Arms: 0 is straight out sideways, negative hangs down. Held pose: open and low.
	var reach := sin(w * 13.0 + 0.8)
	var left := lerpf(-0.75, -0.05 + 0.95 * reach + 0.35 * sin(w * 7.0), e)
	var right := lerpf(-0.75, -0.05 + 0.95 * sin(w * 13.0 + 2.9) + 0.35 * sin(w * 9.0), e)
	rot["LUArm"] = Vector3(0.0, -0.35 - 0.4 * e * sin(w * 9.0), left)
	rot["RUArm"] = Vector3(0.0, 0.35 + 0.4 * e * sin(w * 7.0), -right)
	rot["LFArm"] = Vector3(0.0, -0.45 - 0.4 * e * beat, 0.3 + 0.35 * e * sin(w * 13.0 - 0.3))
	rot["RFArm"] = Vector3(0.0, 0.45 + 0.4 * e * beat, -0.3 - 0.35 * e * sin(w * 13.0 + 1.8))
	# Legs: step from side to side with bent knees, plus two kicks.
	var kick := smoothstep(6.0, 6.35, t) * (1.0 - smoothstep(6.45, 7.0, t)) \
			+ smoothstep(15.0, 15.35, t) * (1.0 - smoothstep(15.45, 16.0, t))
	var lift_l := e * maxf(sway, 0.0) * 0.75
	var lift_r := e * maxf(-sway, 0.0) * 0.75
	var dip := 0.12 + 0.14 * e * (0.5 + 0.5 * beat)
	rot["LThigh"] = Vector3(-dip - lift_l, 0.0, 0.10)
	rot["RThigh"] = Vector3(-dip - lift_r - 1.3 * kick, 0.0, -0.10)
	rot["LShin"] = Vector3(2.0 * dip + 1.5 * lift_l, 0.0, 0.0)
	rot["RShin"] = Vector3(2.0 * dip + 1.5 * lift_r * (1.0 - kick) - 0.2 * kick, 0.0, 0.0)
	rot["LFoot"] = Vector3(-dip, 0.0, 0.0)
	rot["RFoot"] = Vector3(-dip, 0.0, 0.0)

	var out := {}
	var world := {}
	var ids := {}
	var lowest := INF
	for bone in BONES:   # parents are listed before their children
		var parent: String = BONES[bone][0]
		var q := Quaternion.from_euler(rot.get(bone, Vector3.ZERO))
		ids[bone] = ids.size() + 1
		out[bone] = [ids[bone], ids.get(parent, -1), BONES[bone][1], q]
		var local := Transform3D(Basis(q), BONES[bone][1])
		world[bone] = world[parent] * local if parent != "" else local
		lowest = minf(lowest, world[bone].origin.y)
	# Keep the lower foot on the floor and shift the weight from side to side.
	out["Hip"][2] = Vector3(0.12 * e * sway, 0.03 - lowest, 0.0)
	return out

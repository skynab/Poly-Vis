extends RefCounted
## Supplies one performer's skeleton to a visual (PolyBody, PolyLightPaint): the streamed
## OptiTrack skeleton, or DemoDancer while there is none.
##
## The settings live on the visual (`host`) so that the panel and CompositionIO see them.
## A host needs the properties in SKELETON_PROPS and OPTITRACK_PROPS, one-line methods that
## forward its status rows and Connect button here, and a call to update() every frame.
##
## Source Auto shows the demo until a real skeleton has streamed, then never again: a
## performer who drops out of tracking disappears instead of turning into the demo.
class_name SkeletonFeed

enum Source { AUTO, TRACKED, DEMO }

## How often to ask Motive for its skeleton list again while ours is missing, seconds.
const SEARCH_INTERVAL := 2.0
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
## How far limbs reach past their last joint, metres.
const TIP_LENGTH := {"Head": 0.24, "LHand": 0.17, "RHand": 0.17, "LToe": 0.07, "RToe": 0.07}

const SKELETON_PROPS := {"title": "Skeleton", "props": [
	{"name": "source_status", "type": "status", "label": "Showing"},
	{"name": "source", "type": "enum", "options": ["Auto", "Tracked Only", "Demo Dancer"],
		"hint": "Auto shows the demo dancer until a real skeleton streams in"},
	{"name": "skeleton_asset_id", "type": "int_field", "min": 0, "max": 9999, "step": 1,
		"hint": "Motive asset ID of the performer (see Streaming under OptiTrack)"},
	{"name": "body_scale", "type": "float", "min": 0.2, "max": 5.0, "step": 0.05,
		"hint": "1 = life size"},
	{"name": "keep_centered", "type": "bool",
		"hint": "Hold the performer in place while they walk around"},
	{"name": "invert_x", "type": "bool", "hint": "Mirror left/right"},
	{"name": "invert_z", "type": "bool", "hint": "Mirror front/back"},
]}
const OPTITRACK_PROPS := {"title": "OptiTrack", "props": [
	{"name": "connection_status", "type": "status", "label": "Status"},
	{"name": "streaming_status", "type": "status", "label": "Streaming", "interval": 2.0,
		"hint": "Skeletons Motive is streaming, as ID: name"},
	{"name": "server_ip", "type": "string", "hint": "Motive host IP"},
	{"name": "client_ip", "type": "string", "hint": "Local interface IP"},
	{"name": "multicast", "type": "bool", "hint": "On = multicast, off = unicast"},
	{"name": "reconnect_optitrack", "type": "action", "label": "Connect / Reconnect",
		"hint": "Apply these settings, connect to Motive and refresh the skeleton list. Shared by the whole app"},
]}

## This frame's bones, resolved: bone name -> Transform3D in the performer's space (metres).
## Empty while there is no skeleton. Parents come before their children in Motive's data.
var poses := {}
## The performer's space -> world.
var placement := Transform3D.IDENTITY

## Moves the demo dancer aside, so that two of them don't stand in the same spot.
var demo_offset := Transform3D.IDENTITY
## Where the demo is in its loop, relative to the shared clock, seconds.
var demo_delay := 0.0

var _host: Node3D
var _id_property: String
var _leader: SkeletonFeed
var _is_demo := false
var _parents := {}            # bone name -> parent's name, "" for the root
var _seen_tracked := false
var _search_in := 0.0

## `id_property` is the host's property holding the asset ID. A visual for two performers
## makes a second feed with its own, and passes the first as `leader`: the demo partner only
## appears next to the demo dancer, never next to a real performer.
func _init(host: Node3D, id_property := "skeleton_asset_id", leader: SkeletonFeed = null) -> void:
	_host = host
	_id_property = id_property
	_leader = leader

func _asset_id() -> int:
	return _host.get(_id_property)

## Read and resolve this frame's skeleton. Returns whether there is one.
func update(delta: float) -> bool:
	_search(delta)
	var bones := _bones(delta)
	poses = {}
	_parents = {}
	if bones.is_empty():
		return false
	var by_id := {}
	for bone in bones:
		by_id[int(bones[bone][0])] = bone
	for bone in bones:
		_parents[bone] = by_id.get(int(bones[bone][1]), "")
	for bone in bones:
		_resolve(bone, bones, 0)
	if _is_demo and demo_offset != Transform3D.IDENTITY:
		for bone in poses:
			poses[bone] = demo_offset * poses[bone]
	placement = _place(root_position())
	return true

func parent_of(bone: String) -> String:
	return _parents.get(bone, "")

static func is_finger(bone: String) -> bool:
	for f in FINGERS:
		if bone.contains(f):
			return true
	return false

## World position of the far end of a bone: the next joint, or the fingertips, toes or
## crown where the skeleton ends. Bones that branch (hips, chest) give their own joint.
## Check poses.has(bone) first.
func far_end(bone: String) -> Vector3:
	var here: Vector3 = (poses[bone] as Transform3D).origin
	var next := ""
	for other in _parents:
		if _parents[other] == bone and not is_finger(other):
			if next != "":
				return placement * here
			next = other
	if next != "":
		return placement * (poses[next] as Transform3D).origin
	return placement * tip_of(bone)

## Where a limb that ends at `bone` ends, in the performer's space.
func tip_of(bone: String) -> Vector3:
	var here: Vector3 = (poses[bone] as Transform3D).origin
	var parent := parent_of(bone)
	if parent == "" or not TIP_LENGTH.has(bone):
		return here
	return here + (here - (poses[parent] as Transform3D).origin).normalized() * TIP_LENGTH[bone]

## World metres per performer metre.
func world_scale() -> float:
	return maxf(_host.body_scale * _host.global_basis.get_scale().x, 0.001)

# --- reading ----------------------------------------------------------------
func _bones(delta: float) -> Dictionary:
	var demo_time := DemoDancer.clock(delta)   # shared, so several visuals stay in step
	if _host.source != Source.DEMO:
		var live := _tracked_bones()
		if not live.is_empty():
			_seen_tracked = true
			_is_demo = false
			return live
	_is_demo = _shows_demo()
	return DemoDancer.pose(demo_time + demo_delay) if _is_demo else {}

func _shows_demo() -> bool:
	if _leader and not _leader._shows_demo():
		return false
	if _leader and _host.source == Source.AUTO and not _leader._tracked_bones().is_empty():
		return false
	return _host.source == Source.DEMO or (_host.source == Source.AUTO and not _seen_tracked)

func _optitrack() -> Node:
	return _host.get_node_or_null("/root/OptiTrack")

## Guarded like InfluenceController._skeleton_pos: {} without the plugin, a connection or
## the asset.
func _tracked_bones() -> Dictionary:
	var ot := _optitrack()
	if ot == null or not ot.has_method("get_skeleton_bone_data"):
		return {}
	if ot.has_method("is_connected_to_motive") and not ot.call("is_connected_to_motive"):
		return {}
	return ot.call("get_skeleton_bone_data", _asset_id())

## Refresh the skeleton list while ours is missing, so a performer who is added in Motive
## (or a connection made) after launch is picked up.
func _search(delta: float) -> void:
	if _host.source == Source.DEMO or not _tracked_bones().is_empty():
		_search_in = 0.0
		return
	_search_in -= delta
	if _search_in <= 0.0:
		_search_in = SEARCH_INTERVAL
		OptiTrackSkeletonUtil.skeleton_assets(_optitrack())

func _resolve(bone: String, bones: Dictionary, depth: int) -> Transform3D:
	if poses.has(bone):
		return poses[bone]
	var data: Array = bones[bone]
	var pose := Transform3D(Basis((data[3] as Quaternion).normalized()), data[2])
	var parent := parent_of(bone)
	if parent != "" and parent != bone and depth < 64:
		pose = _resolve(parent, bones, depth + 1) * pose
	poses[bone] = pose
	return pose

## The hips, in the performer's space.
func root_position() -> Vector3:
	for bone in _parents:
		if _parents[bone] == "":
			return (poses[bone] as Transform3D).origin
	return Vector3.ZERO

## Keep `centre` in place instead of the hips (if the host has keep_centered on).
func centre_on(centre: Vector3) -> void:
	placement = _place(centre)

## Mirror, scale, optionally hold `centre` in place, then the host's transform.
func _place(centre: Vector3) -> Transform3D:
	var mirror := Vector3(-1.0 if _host.invert_x else 1.0, 1.0, -1.0 if _host.invert_z else 1.0)
	var place := Transform3D(Basis.from_scale(mirror * _host.body_scale), Vector3.ZERO)
	if _host.keep_centered:
		place = place * Transform3D(Basis.IDENTITY, Vector3(-centre.x, 0.0, -centre.z))
	return _host.global_transform * place

# --- for the host's setters, button and status rows -------------------------
## Call when what is tracked changes, so Auto can go back to the demo.
func forget() -> void:
	_seen_tracked = false

## Start the host off with the connection settings the app is using.
func read_connection() -> void:
	var ot := _optitrack()
	if ot == null or not ot.has_method("get_server_address"):
		return
	var server: String = ot.call("get_server_address")
	if server != "":
		_host.server_ip = server
		_host.client_ip = ot.call("get_client_address")
		_host.multicast = ot.call("get_multicast")

func reconnect() -> void:
	OptiTrackSkeletonUtil.reconnect(_optitrack(), _host.server_ip, _host.client_ip, _host.multicast)

func source_status() -> String:
	if _host.source != Source.DEMO and not _tracked_bones().is_empty():
		return "Tracking skeleton %d" % _asset_id()
	if _shows_demo():
		return "Demo dancer"
	return ("Skeleton %d lost" if _seen_tracked else "Waiting for skeleton %d") % _asset_id()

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
		lines.append("%s: %s%s" % [id, assets[id],
				"  (selected)" if int(id) == _asset_id() else ""])
	return "\n".join(lines)

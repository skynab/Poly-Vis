extends BodyVisual
## Crystal armour (PolyArmor): low-poly shards cover the performer, burst outward where a
## limb moves sharply, then snap back into place.
##
## Every shard keeps one spot on a limb and is placed by poly_armor.gdshader. The only
## state is one burst level per limb, kept here.
class_name PolyArmor

const ARMOR_SHADER := preload("res://shaders/poly_armor.gdshader")

@export_range(50, 4000, 10) var shards: int = 1100: set = set_shards
@export_range(0.01, 0.2, 0.002) var shard_size: float = 0.055
@export_range(0.0, 1.0, 0.01) var ruffle: float = 0.25
@export_range(0.3, 8.0, 0.1) var burst_speed: float = 1.8
@export_range(0.0, 2.0, 0.02) var burst_distance: float = 0.45
@export_range(0.1, 4.0, 0.05) var snap_back: float = 0.7
@export_range(0.0, 1.0, 0.01) var beat_burst_amount: float = 0.5
@export_range(0.0, 1.0, 0.01) var metallic: float = 0.6
@export_range(0.02, 1.0, 0.01) var roughness: float = 0.22
@export_range(0.0, 3.0, 0.05) var glow: float = 1.0
@export var show_body: bool = true
@export var body_color: Color = Color(0.02, 0.02, 0.035)
@export_range(0.0, 3.0, 0.05) var body_rim: float = 0.5

var _shards: MultiMesh
var _figure: MultiMeshInstance3D
var _burst := {}              # limb id -> 0..1

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.ICE

func _build() -> void:
	_shards = _add_copies(_shard_mesh(), shards, _material(ARMOR_SHADER)).multimesh
	_figure = _add_figure()

## A flattened crystal: a hexagon with a raised point on each side, longer along Y.
func _shard_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	var rim: Array[Vector3] = [Vector3(0.0, 1.0, 0.0), Vector3(0.52, 0.35, 0.0), Vector3(0.42, -0.55, 0.0),
			Vector3(0.0, -0.9, 0.0), Vector3(-0.46, -0.45, 0.0), Vector3(-0.5, 0.3, 0.0)]
	for top in [Vector3(0.05, 0.1, 0.36), Vector3(0.0, 0.0, -0.2)]:
		for i in 6:
			for corner in [top, rim[i], rim[(i + 1) % 6]]:
				tris.append(verts.size())
				verts.append(corner)
				uvs.append(Vector2(float(i) / 6.0, 0.0))
	return _mesh_from(verts, uvs, tris)

func _step(delta: float, _tracked: bool) -> void:
	_figure.visible = show_body
	var floor_level := _beat() * beat_burst_amount * 0.6
	var levels := PackedFloat32Array()
	for s in _limbs.list:
		var speed: float = maxf(s.va.length(), s.vb.length()) / _feed.world_scale()
		var want := maxf(smoothstep(burst_speed, burst_speed * 2.2, speed), floor_level)
		var now: float = _burst.get(s.id, 0.0)
		# Out in a flash; back slowly at first, then with a snap.
		now = lerpf(now, want, 1.0 - exp(-delta * 25.0)) if want > now \
				else maxf(now - delta / snap_back * (0.35 + 1.2 * (1.0 - now)), want)
		_burst[s.id] = now
		levels.append(now)
	levels.resize(SkeletonSegments.MAX)
	_uniform("u_burst", levels)

func set_shards(v: int) -> void:
	shards = clampi(v, 1, 4000)
	if _shards:
		_shards.instance_count = shards
		for i in shards:
			_shards.set_instance_transform(i, Transform3D.IDENTITY)

func _looks() -> Array:
	return [
		{"title": "Armor", "props": [
			{"name": "shards", "type": "int", "min": 50, "max": 4000, "step": 10},
			{"name": "shard_size", "type": "float", "min": 0.01, "max": 0.2, "step": 0.002, "unit": "m"},
			{"name": "ruffle", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "0 = lies flat like scales, 1 = bristles"},
			THICKNESS_PROP,
		]},
		{"title": "Burst", "props": [
			MOTION_PROP,
			{"name": "burst_speed", "type": "float", "min": 0.3, "max": 8.0, "step": 0.1, "unit": "m/s",
				"hint": "A limb faster than this throws its shards outward"},
			{"name": "burst_distance", "type": "float", "min": 0.0, "max": 2.0, "step": 0.02, "unit": "m"},
			{"name": "snap_back", "type": "float", "min": 0.1, "max": 4.0, "step": 0.05, "unit": "s"},
			{"name": "beat_burst_amount", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "The whole suit jumps on each beat (needs Audio Reactivity on)"},
			response_prop("Attract pulls shards off the body, repel pushes them aside"),
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, BRIGHTNESS_PROP,
			{"name": "metallic", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "roughness", "type": "float", "min": 0.02, "max": 1.0, "step": 0.01},
			{"name": "glow", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "Light inside the crystals; flares when they burst"},
			{"name": "show_body", "type": "bool"},
			{"name": "body_color", "type": "color"},
			{"name": "body_rim", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
		]},
	]

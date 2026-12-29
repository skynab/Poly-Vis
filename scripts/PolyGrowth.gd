extends BodyVisual
## Growing body (PolyGrowth): vines, leaves and flowers creep along the performer's calm
## limbs and break off the ones that move sharply.
##
## Each limb has its own growth level, starting once the limb before it is covered. When a
## limb breaks, its last shape is kept in _fallen, which a second set of layers draws as
## falling pieces while the limb itself starts over.
class_name PolyGrowth

const GROWTH_SHADER := preload("res://shaders/poly_growth.gdshader")
const PIECES_PER_VINE := 6
const FALL_TIME := 2.6

enum Part { VINE, LEAF, FLOWER }

@export_range(10, 300, 5) var vines: int = 110: set = set_vines
@export_range(0, 3000, 10) var leaves: int = 1100: set = set_leaves
@export_range(0, 600, 5) var flowers: int = 130: set = set_flowers
@export_range(0.002, 0.04, 0.001) var vine_width: float = 0.011
@export_range(0.01, 0.2, 0.002) var leaf_size: float = 0.05
@export_range(0.01, 0.2, 0.002) var flower_size: float = 0.045
@export_range(0.2, 20.0, 0.1) var grow_time: float = 1.0
@export_range(0.2, 8.0, 0.1) var break_speed: float = 2.4
@export_range(-3.0, 12.0, 0.1) var fall_gravity: float = 3.0
@export_range(0.0, 2.0, 0.05) var beat_bloom_amount: float = 0.5
@export var flower_color: Color = Color(1.0, 0.35, 0.6)
@export_range(0.0, 3.0, 0.05) var glow: float = 0.5
@export var show_body: bool = true
@export var body_color: Color = Color(0.03, 0.03, 0.03)
@export_range(0.0, 3.0, 0.05) var body_rim: float = 0.35

var _layers: Array[Dictionary] = []      # {part, live, fallen} (MultiMeshInstance3D)
var _fallen_mats: Array[ShaderMaterial] = []
var _figure: MultiMeshInstance3D
var _grown := {}                         # limb id -> 0..1
var _fallen := {}                        # limb id -> {at (segment), grown, since}

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.GREEN_TEAL

func _build() -> void:
	for part in Part.values():
		var live := _material(GROWTH_SHADER)
		var fallen := _material(GROWTH_SHADER)
		for mat in [live, fallen]:
			mat.set_shader_parameter("u_part", part)
		fallen.set_shader_parameter("u_falling", true)
		_fallen_mats.append(fallen)
		var shape: Mesh = [_vine_mesh(), _leaf_mesh(), _flower_mesh()][part]
		_layers.append({"part": part, "live": _add_copies(shape, 1, live), "fallen": _add_copies(shape, 1, fallen)})
	_figure = _add_figure()
	_resize()

func _resize() -> void:
	for layer in _layers:
		var count: int = [vines * PIECES_PER_VINE, leaves, flowers][layer.part]
		for node in [layer.live, layer.fallen]:
			node.visible = count > 0
			node.multimesh.instance_count = count
			for i in count:
				node.multimesh.set_instance_transform(i, Transform3D.IDENTITY)

## A piece of a vine: VERTEX.y runs 0..1 along it, x and z go around.
func _vine_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in 6:
		for j in 5:
			verts.append(Vector3(cos(TAU * j / 5.0), i / 5.0, sin(TAU * j / 5.0)))
			uvs.append(Vector2(j / 5.0, i / 5.0))
	for i in 5:
		for j in 5:
			var v := i * 5 + j
			var w := i * 5 + (j + 1) % 5
			tris.append_array([v, v + 5, w, w, v + 5, w + 5])
	return _mesh_from(verts, uvs, tris)

## Grows along +Y from the origin, folded along the middle.
func _leaf_mesh() -> ArrayMesh:
	var verts := PackedVector3Array([Vector3.ZERO, Vector3(-0.3, 0.42, 0.12), Vector3(0.0, 0.5, 0.0),
			Vector3(0.3, 0.42, 0.12), Vector3(0.0, 1.0, 0.1)])
	var uvs := PackedVector2Array()
	for v in verts:
		uvs.append(Vector2(v.x, v.y))
	return _mesh_from(verts, uvs, PackedInt32Array([0, 1, 2, 0, 2, 3, 1, 4, 2, 2, 4, 3]))

## Five petals opening along +Y.
func _flower_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in 5:
		var out := Vector3(cos(TAU * i / 5.0), 0.0, sin(TAU * i / 5.0))
		var side := out.cross(Vector3.UP) * 0.42
		var v := verts.size()
		for corner in [Vector3.ZERO, out * 0.6 + side + Vector3.UP * 0.4, out + Vector3.UP * 0.42, out * 0.6 - side + Vector3.UP * 0.4]:
			verts.append(corner)
			uvs.append(Vector2(0.0, Vector2(corner.x, corner.z).length()))
		tris.append_array([v, v + 1, v + 2, v, v + 2, v + 3])
	return _mesh_from(verts, uvs, tris)

func _step(delta: float, tracked: bool) -> void:
	_figure.visible = show_body
	if not tracked:
		return
	for s in _limbs.list:
		var speed: float = s.vb.length() / _feed.world_scale()
		var now: float = _grown.get(s.id, 0.0)
		if speed > break_speed and now > 0.12:
			_fallen[s.id] = {"at": s.duplicate(), "grown": now, "since": _time}
			now = 0.0
		elif _grown.get(_limb_before(s.id), 1.0) > 0.4:
			now = minf(now + delta / grow_time * (1.0 - smoothstep(0.15, 1.0, speed / break_speed)), 1.0)
		_grown[s.id] = now

## The limb this one continues; "" where growth starts (belly, thighs).
func _limb_before(id: String) -> String:
	return id.trim_suffix("Tip") if id.ends_with("Tip") else _feed.parent_of(id)

func _push() -> void:
	super()
	var live := PackedFloat32Array()
	var grown := PackedFloat32Array()
	var since := PackedFloat32Array()
	var now := _limbs.list
	var fallen: Array[Dictionary] = []
	for s in now:
		live.append(_grown.get(s.id, 0.0))
		var f: Dictionary = _fallen.get(s.id, {})
		var falling: bool = not f.is_empty() and _time - f.since < FALL_TIME
		fallen.append(f.at if falling else s)
		grown.append(f.grown if falling else 0.0)
		since.append(_time - f.since if falling else 0.0)
	for list in [live, grown, since]:
		list.resize(SkeletonSegments.MAX)
	_uniform("u_grown", live)
	# The falling layers see the limbs as they were when they broke. Shares come from the
	# live limbs, so that a piece keeps its place when it changes from one to the other.
	_limbs.list = fallen
	var frozen := _limbs.pack(thickness * _feed.world_scale())
	_limbs.list = now
	frozen.erase("u_seg_share")
	frozen["u_grown"] = grown
	frozen["u_since"] = since
	for mat in _fallen_mats:
		for id in frozen:
			mat.set_shader_parameter(id, frozen[id])

## Panel button.
func shed_all() -> void:
	for s in _limbs.list:
		if _grown.get(s.id, 0.0) > 0.0:
			_fallen[s.id] = {"at": s.duplicate(), "grown": _grown[s.id], "since": _time}
			_grown[s.id] = 0.0

func set_vines(v: int) -> void:
	vines = clampi(v, 1, 300)
	_resize()

func set_leaves(v: int) -> void:
	leaves = clampi(v, 0, 3000)
	_resize()

func set_flowers(v: int) -> void:
	flowers = clampi(v, 0, 600)
	_resize()

func _looks() -> Array:
	return [
		{"title": "Plants", "props": [
			{"name": "vines", "type": "int", "min": 10, "max": 300, "step": 5},
			{"name": "leaves", "type": "int", "min": 0, "max": 3000, "step": 10},
			{"name": "flowers", "type": "int", "min": 0, "max": 600, "step": 5},
			{"name": "vine_width", "type": "float", "min": 0.002, "max": 0.04, "step": 0.001, "unit": "m"},
			{"name": "leaf_size", "type": "float", "min": 0.01, "max": 0.2, "step": 0.002, "unit": "m"},
			{"name": "flower_size", "type": "float", "min": 0.01, "max": 0.2, "step": 0.002, "unit": "m"},
			THICKNESS_PROP,
		]},
		{"title": "Growth", "props": [
			{"name": "shed_all", "type": "action", "label": "Shed Everything"},
			MOTION_PROP,
			{"name": "grow_time", "type": "float", "min": 0.2, "max": 20.0, "step": 0.1, "unit": "s",
				"hint": "Time to cover one limb; slower while the limb moves"},
			{"name": "break_speed", "type": "float", "min": 0.2, "max": 8.0, "step": 0.1, "unit": "m/s",
				"hint": "A limb faster than this shakes its plants off"},
			{"name": "fall_gravity", "type": "float", "min": -3.0, "max": 12.0, "step": 0.1, "unit": "m/s²"},
			{"name": "beat_bloom_amount", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Flowers open wider on each beat (needs Audio Reactivity on)"},
			response_prop("Attract bends plants toward it, repel pushes them away"),
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, BRIGHTNESS_PROP,
			{"name": "flower_color", "type": "color"},
			{"name": "glow", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
			{"name": "show_body", "type": "bool"},
			{"name": "body_color", "type": "color"},
			{"name": "body_rim", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
		]},
	]

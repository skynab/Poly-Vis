extends BodyVisual
## Wings (PolyWings): feathers hang from the performer's arms and trail behind every move.
## Arms out opens the wings, arms down folds them behind the back.
##
## Each arm has four joints (shoulder, elbow, wrist, fingertips). A feather tip far out from
## each is pulled toward its resting place by a spring; poly_wings.gdshader spreads the
## feathers between them.
class_name PolyWings

const WING_SHADER := preload("res://shaders/poly_wings.gdshader")
const LAYERS := 3
const ROWS := 9

@export_range(6, 80, 1) var feathers: int = 26: set = set_feathers
@export_range(0.1, 3.0, 0.05) var wing_length: float = 1.0
@export_range(0.02, 0.5, 0.01) var feather_width: float = 0.12
@export_range(0.0, 2.0, 0.05) var fan: float = 0.9
@export_range(0.0, 1.0, 0.01) var sweep_back: float = 0.35
@export_range(1.0, 30.0, 0.5) var stiffness: float = 9.0
@export_range(0.0, 1.0, 0.01) var bounce: float = 0.45
@export_range(0.0, 1.0, 0.01) var flutter: float = 0.3
@export_range(0.0, 1.0, 0.01) var beat_spread_amount: float = 0.3
@export_range(0.0, 1.0, 0.01) var soft_edges: float = 0.5
@export_range(0.0, 3.0, 0.05) var glow: float = 0.8
@export var show_body: bool = true
@export var body_color: Color = Color(0.03, 0.03, 0.04)
@export_range(0.0, 3.0, 0.05) var body_rim: float = 0.8

var _wings: MultiMesh
var _figure: MultiMeshInstance3D
var _tips := PackedVector3Array()       # 4 per side, world space
var _speeds := PackedVector3Array()
var _roots := PackedVector3Array()
var _rests := PackedVector3Array()

func _build() -> void:
	_tips.resize(8)
	_speeds.resize(8)
	_roots.resize(8)
	_rests.resize(8)
	_wings = _add_copies(_feather_mesh(), feathers * LAYERS * 2, _material(WING_SHADER)).multimesh
	_figure = _add_figure()

## UV.x runs across the feather (-1..1), UV.y from quill to tip.
func _feather_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in ROWS:
		for j in 3:
			verts.append(Vector3(j - 1.0, float(i) / (ROWS - 1), 0.0))
			uvs.append(Vector2(j - 1.0, float(i) / (ROWS - 1)))
	for i in ROWS - 1:
		for j in 2:
			var v := i * 3 + j
			tris.append_array([v, v + 3, v + 1, v + 1, v + 3, v + 4])
	return _mesh_from(verts, uvs, tris)

func _step(delta: float, tracked: bool) -> void:
	_figure.visible = show_body
	if tracked:
		_place_wings(delta)
	_uniform("u_roots", _roots)
	_uniform("u_rests", _rests)
	_uniform("u_tips", _tips)

func _place_wings(delta: float) -> void:
	var size := _feed.world_scale()
	var place := _feed.placement
	var chest: Transform3D = _feed.poses.get("Chest", _feed.poses.values()[0])
	var ahead := chest.basis.z
	for side in 2:
		var letter: String = ["L", "R"][side]
		var joints: Array[Vector3] = []
		for bone in ["UArm", "FArm", "Hand"]:
			if not _feed.poses.has(letter + bone):
				return
			joints.append((_feed.poses[letter + bone] as Transform3D).origin)
		joints.append(_feed.tip_of(letter + "Hand"))
		for j in 4:
			var arm := (joints[mini(j + 1, 3)] - joints[maxi(j - 1, 0)]).normalized()
			# Down when the arm points out, outward when it points up, inward when it hangs.
			var hang := arm.cross(ahead) * (1.0 if side == 0 else -1.0)
			var spread: float = fan * [0.0, 0.15, 0.7, 1.5][j] * (1.0 + _beat() * beat_spread_amount)
			var dir := (hang - ahead * sweep_back + arm * spread + Vector3.DOWN * 0.15).normalized()
			var length: float = wing_length * [0.55, 0.75, 1.0, 1.1][j]
			var k := side * 4 + j
			_roots[k] = place * joints[j]
			_rests[k] = _roots[k] + (place.basis * dir).normalized() * length * size
			if _present <= delta / 0.5 + 0.001 or _tips[k].distance_to(_rests[k]) > 4.0 * size:
				_tips[k] = _rests[k]          # just appeared, or jumped
				_speeds[k] = Vector3.ZERO
			# Solved step by step, so that a slow frame can't make the springs explode.
			var steps := clampi(ceili(delta / 0.008), 1, 12)
			for n in steps:
				var h := delta / steps
				var pull := (_rests[k] - _tips[k]) * stiffness * stiffness
				_speeds[k] += (pull - _speeds[k] * stiffness * 2.0 * (1.0 - bounce * 0.8)) * h
				_tips[k] += _speeds[k] * h

func set_feathers(v: int) -> void:
	feathers = clampi(v, 1, 80)
	if _wings:
		_wings.instance_count = feathers * LAYERS * 2
		for i in _wings.instance_count:
			_wings.set_instance_transform(i, Transform3D.IDENTITY)

func _looks() -> Array:
	return [
		{"title": "Wings", "props": [
			{"name": "feathers", "type": "int", "min": 6, "max": 80, "step": 1, "hint": "Per wing, in each of three layers"},
			{"name": "wing_length", "type": "float", "min": 0.1, "max": 3.0, "step": 0.05, "unit": "m"},
			{"name": "feather_width", "type": "float", "min": 0.02, "max": 0.5, "step": 0.01, "unit": "m"},
			{"name": "fan", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "How far the outer feathers reach past the hand"},
			{"name": "sweep_back", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			THICKNESS_PROP,
		]},
		{"title": "Movement", "props": [
			{"name": "stiffness", "type": "float", "min": 1.0, "max": 30.0, "step": 0.5,
				"hint": "Low = the wings trail far behind the arms"},
			{"name": "bounce", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Swing past and back when the arm stops"},
			{"name": "flutter", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "beat_spread_amount", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Wings open on each beat (needs Audio Reactivity on)"},
			response_prop("Attract pulls feathers toward it, repel pushes them away"),
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, BRIGHTNESS_PROP,
			{"name": "glow", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "Light along the feather edges"},
			{"name": "soft_edges", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Frayed, wispy feathers"},
			{"name": "show_body", "type": "bool"},
			{"name": "body_color", "type": "color"},
			{"name": "body_rim", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
		]},
	]

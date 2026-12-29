extends BodyVisual
## Echoes (PolyEchoes): frozen copies of the performer peel off and drift back, changing
## colour as they fade, like a long-exposure photo.
##
## An echo is one capsule per limb, written once into a ring of MultiMesh instances; the
## shader ages it from its time stamp. INSTANCE_CUSTOM: radius at each end, time made, and
## the copy's strength (0 = unused).
class_name PolyEchoes

const ECHO_SHADER := preload("res://shaders/poly_echoes.gdshader")
const MAX_ECHOES := 48

@export_range(0.05, 2.0, 0.05) var interval: float = 0.35
@export_range(0.5, 12.0, 0.1) var hang_time: float = 3.6
@export_range(0.0, 2.0, 0.05) var min_motion: float = 0.2
@export var on_beat: bool = false
@export_range(-3.0, 3.0, 0.05) var drift_back: float = 0.9
@export_range(-2.0, 2.0, 0.05) var drift_up: float = 0.15
@export_range(-0.5, 0.5, 0.01) var grow: float = 0.03
@export_range(0.0, 1.0, 0.01) var melt: float = 0.25
@export_range(0.0, 1.0, 0.01) var outline: float = 0.75
@export var show_body: bool = true
@export var body_color: Color = Color(0.03, 0.03, 0.045)
@export_range(0.0, 3.0, 0.05) var body_rim: float = 0.9

var _echoes: MultiMesh
var _figure: MultiMeshInstance3D
var _next := 0
var _wait := 0.0
var _beat_before := 0.0

func _build() -> void:
	_echoes = _add_copies(capsule_mesh(), MAX_ECHOES * SkeletonSegments.MAX, _material(ECHO_SHADER)).multimesh
	_figure = _add_figure()

func _step(delta: float, tracked: bool) -> void:
	_figure.visible = show_body
	# Echoes drift away from the performer along this node's back.
	_uniform("u_drift", (global_basis * Vector3(0.0, drift_up, -drift_back)).normalized()
			* Vector2(drift_up, drift_back).length() * _feed.world_scale())
	var beat := _beat()
	var hit := beat > _beat_before + 0.2
	_beat_before = beat
	_wait -= delta
	if not tracked or _limbs.motion < min_motion:
		return
	if (hit and _wait <= interval - 0.1) if on_beat else _wait <= 0.0:
		_wait = interval
		_peel()

func _peel() -> void:
	var scale_now := thickness * _feed.world_scale()
	for i in SkeletonSegments.MAX:
		var slot := _next * SkeletonSegments.MAX + i
		if i >= _limbs.list.size():
			_echoes.set_instance_custom_data(slot, Color(0, 0, 0, 0))
			continue
		var s := _limbs.list[i]
		var inset := 0.38 if s.round else 0.0     # as capsule_ends() in body_common
		var along: Vector3 = (s.b - s.a) * (1.0 - inset * 2.0)
		var y := along.normalized()
		var x: Vector3 = (s.side - y * y.dot(s.side)).normalized()
		_echoes.set_instance_transform(slot, Transform3D(Basis(x, along, x.cross(y)), s.a.lerp(s.b, inset)))
		_echoes.set_instance_custom_data(slot, Color(s.ra * scale_now, s.rb * scale_now, _time, 1.0))
	_next = (_next + 1) % MAX_ECHOES

func clear_echoes() -> void:
	for i in _echoes.instance_count:
		_echoes.set_instance_custom_data(i, Color(0, 0, 0, 0))

func _looks() -> Array:
	return [
		{"title": "Echoes", "props": [
			{"name": "clear_echoes", "type": "action", "label": "Clear Echoes"},
			MOTION_PROP,
			{"name": "interval", "type": "float", "min": 0.05, "max": 2.0, "step": 0.05, "unit": "s",
				"hint": "Time between copies"},
			{"name": "hang_time", "type": "float", "min": 0.5, "max": 12.0, "step": 0.1, "unit": "s",
				"hint": "How long a copy lasts (at most 48 copies exist at once)"},
			{"name": "min_motion", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "m/s",
				"hint": "No copies while the performer moves less than this (compare Motion)"},
			{"name": "on_beat", "type": "bool", "hint": "Copy on each beat instead (needs Audio Reactivity on)"},
			{"name": "drift_back", "type": "float", "min": -3.0, "max": 3.0, "step": 0.05, "unit": "m/s"},
			{"name": "drift_up", "type": "float", "min": -2.0, "max": 2.0, "step": 0.05, "unit": "m/s"},
			{"name": "grow", "type": "float", "min": -0.5, "max": 0.5, "step": 0.01,
				"hint": "Copies swell (+) or thin out (-) with age"},
			{"name": "melt", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Old copies lose their shape like smoke"},
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, BRIGHTNESS_PROP, THICKNESS_PROP,
			{"name": "outline", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "1 = only the edges glow, 0 = evenly filled"},
			{"name": "show_body", "type": "bool"},
			{"name": "body_color", "type": "color"},
			{"name": "body_rim", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
			response_prop("Attract pulls copies in, repel pushes them aside"),
		]},
	]

extends TwoBodyVisual
## Merging bodies (PolyMerge): two figures made of light. When the performers come close,
## particles cross over from one body to the other and the colours mix.
##
## Every particle belongs to one performer and has a second spot on the partner;
## poly_merge.gdshader sends it back and forth.
class_name PolyMerge

const MERGE_SHADER := preload("res://shaders/poly_merge.gdshader")

@export_range(500, 60000, 500) var count: int = 24000: set = set_count
@export_range(0.002, 0.05, 0.001) var particle_size: float = 0.011
@export_range(0.0, 1.0, 0.01) var exchange: float = 0.6
@export_range(0.0, 1.0, 0.01) var color_mix: float = 0.7
@export_range(0.2, 8.0, 0.1) var crossing_speed: float = 2.2
@export_range(0.0, 2.0, 0.05) var swirl: float = 0.8
@export_range(0.0, 2.0, 0.05) var beat_exchange_amount: float = 0.5
@export_range(0.0, 1.0, 0.01) var rim_light: float = 0.7

var _dots: GPUParticles3D

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.SUNSET

func _build() -> void:
	_dots = GPUParticles3D.new()
	_dots.process_material = _material(MERGE_SHADER)
	_dots.draw_pass_1 = PolyBody._make_dot()
	_dots.amount = count
	_dots.lifetime = 36000.0         # permanent; the shader recycles them
	_dots.explosiveness = 1.0
	_dots.fixed_fps = 0
	_dots.local_coords = false
	_add_layer(_dots, null)

func _step(_delta: float, _tracked: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		_uniform("u_eye", cam.global_position)

func set_count(v: int) -> void:
	count = clampi(v, 1, 60000)
	if _dots:
		_dots.amount = count

func _looks() -> Array:
	return [
		{"title": "Figures", "props": [
			{"name": "count", "type": "int", "min": 500, "max": 60000, "step": 500,
				"hint": "Shared by both bodies. Lower this first if FPS drops"},
			{"name": "particle_size", "type": "float", "min": 0.002, "max": 0.05, "step": 0.001, "unit": "m"},
			THICKNESS_PROP,
		]},
		{"title": "Merging", "props": [
			GAP_PROP,
			reach_prop("Closer than this, the bodies start to mix"),
			{"name": "exchange", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How many particles cross over when the bodies touch"},
			{"name": "color_mix", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How far the two colours blend"},
			{"name": "crossing_speed", "type": "float", "min": 0.2, "max": 8.0, "step": 0.1, "unit": "m/s"},
			{"name": "swirl", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Particles curl on their way across"},
			{"name": "beat_exchange_amount", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "More particles cross on each beat (needs Audio Reactivity on)"},
			response_prop("Attract draws the light toward it, repel pushes it off"),
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, PARTNER_COLORMAP_PROP, BRIGHTNESS_PROP,
			{"name": "rim_light", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
		]},
	]

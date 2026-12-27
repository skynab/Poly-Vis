extends MeshInstance3D
## Infinite tunnel flythrough (PolyTunnel): a raymarched space that surrounds the
## viewer instead of sitting in front of them.
##
## A full-screen quad drawn behind everything else, so other objects float inside the
## tunnel. The view is always straight down it - orbiting the camera moves the other
## objects, not the tunnel - and this node's transform has no effect.
##
## The raymarching is expensive, so it runs in a SubViewport at `sharpness` x the window
## size and is stretched to fill the screen. The only CPU work is integrating the travel
## distance, which lets the speed change smoothly (and pulse with the beat).
## Influences act on the wall behind them on screen: attract swells it toward the
## viewer, repel dents it, and both light it in their own colour.
##
## Not a @tool script: it would cover the whole editor viewport.
class_name PolyTunnel

const TUNNEL_SHADER := preload("res://shaders/poly_tunnel.gdshader")
const DISPLAY_SHADER := preload("res://shaders/poly_tunnel_display.gdshader")
const MAX_INFLUENCES := 8
## The tunnel repeats after this distance; must match PERIOD in the shader.
const PERIOD := 96.0

enum Style { NEON_RINGS, ORGANIC, FRACTAL }

@export_group("Tunnel")
@export var style: Style = Style.NEON_RINGS: set = set_style
@export_range(0.0, 2.0, 0.01) var curve: float = 1.0: set = set_curve
@export_range(-0.5, 0.5, 0.01) var twist: float = 0.08: set = set_twist
@export_range(5.0, 60.0, 0.5) var view_distance: float = 24.0: set = set_view_distance
@export_range(24, 128) var quality: int = 64: set = set_quality
@export_range(0.2, 1.0, 0.05) var sharpness: float = 0.5

@export_group("Motion")
@export_range(-10.0, 10.0, 0.1) var speed: float = 2.5
## Rolls the view, in degrees per second.
@export_range(-90.0, 90.0, 1.0) var spin: float = 4.0
@export_range(0.0, 5.0, 0.05) var beat_speed_amount: float = 1.0
@export_range(0.0, 5.0, 0.05) var bass_glow_amount: float = 1.0

@export_group("Interaction")
@export_range(0.0, 2.0, 0.05) var influence_response: float = 1.0

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
@export_range(0.0, 1.0, 0.01) var color_speed: float = 0.05
@export_range(0.0, 4.0, 0.05) var glow: float = 1.0
@export_range(0.0, 4.0) var brightness: float = 1.2: set = set_brightness
@export_range(0.0, 2.0) var contrast: float = 1.0: set = set_contrast
@export var base_color: Color = Color(0.01, 0.01, 0.03): set = set_base_color

## Shared AudioReactor, assigned by VisualizationManager; null = no audio.
var audio_reactor: Object

var _sub: SubViewport
var _rect: ColorRect
var _mat: ShaderMaterial
var _travel := 0.0
var _roll := 0.0
var _time := 0.0
var _color_shift := 0.0

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)   # the shader reads these as clip-space corners
	mesh = quad
	extra_cull_margin = 16384.0     # always on screen, wherever the node is
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sub = SubViewport.new()
	_sub.disable_3d = true
	_sub.use_hdr_2d = true   # keep values above 1 so the glow blooms
	_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub)
	_mat = ShaderMaterial.new()
	_mat.shader = TUNNEL_SHADER
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_sub.add_child(_rect)
	var display := ShaderMaterial.new()
	display.shader = DISPLAY_SHADER
	display.set_shader_parameter("u_picture", _sub.get_texture())
	material_override = display
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.SUNSET)
	_apply()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_fit_to_view()
	var beat: float = audio_reactor.beat if audio_reactor else 0.0
	var bass: float = audio_reactor.bass if audio_reactor else 0.0
	_travel = fposmod(_travel + speed * (1.0 + beat * beat_speed_amount) * delta, PERIOD)
	_roll = wrapf(_roll + deg_to_rad(spin) * delta, 0.0, TAU)
	_color_shift = fposmod(_color_shift + color_speed * delta, 2.0)
	_time = fposmod(_time + delta, 3600.0)
	_mat.set_shader_parameter("u_travel", _travel)
	_mat.set_shader_parameter("u_roll", _roll)
	_mat.set_shader_parameter("u_color_shift", _color_shift)
	_mat.set_shader_parameter("u_time", _time)
	_mat.set_shader_parameter("u_glow", glow * (1.0 + bass * bass_glow_amount))

## Follow the window size and the camera's lens, and render one frame.
func _fit_to_view() -> void:
	var view := Vector2((get_viewport() as Viewport).get_texture().get_size())
	var px := Vector2i((view * sharpness).max(Vector2(16, 16)))
	if _sub.size != px:
		_sub.size = px
		_rect.size = Vector2(px)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var up := tan(deg_to_rad(cam.fov) * 0.5)
		_mat.set_shader_parameter("u_lens", Vector2(up * view.x / view.y, up))
	_sub.render_target_update_mode = SubViewport.UPDATE_ONCE

## Pass each influence as a direction from the viewer; the shader finds the wall there.
func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _mat == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to_view := cam.global_transform.affine_inverse()
	var spots := PackedVector4Array()
	var pulls := PackedFloat32Array()
	var tints := PackedVector3Array()
	for i in mini(count, MAX_INFLUENCES):
		var v := to_view * positions[i]
		if v.z > -0.01:
			continue   # behind the viewer
		spots.append(Vector4(v.x / -v.z, v.y / -v.z, 0.0, radii[i] / -v.z))
		pulls.append(clampf(strengths[i] * 0.25 * influence_response, -1.5, 1.5))
		var c := Color(colors[i].x, colors[i].y, colors[i].z).srgb_to_linear()
		tints.append(Vector3(c.r, c.g, c.b) * minf(influence_response, 1.0))
	_mat.set_shader_parameter("u_influence_count", spots.size())
	spots.resize(MAX_INFLUENCES)
	pulls.resize(MAX_INFLUENCES)
	tints.resize(MAX_INFLUENCES)
	_mat.set_shader_parameter("u_influence", spots)
	_mat.set_shader_parameter("u_influence_strength", pulls)
	_mat.set_shader_parameter("u_influence_color", tints)

# --- setters ----------------------------------------------------------------
func _apply() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("u_style", style)
	_mat.set_shader_parameter("u_curve", curve)
	_mat.set_shader_parameter("u_twist", twist)
	_mat.set_shader_parameter("u_view_distance", view_distance)
	_mat.set_shader_parameter("u_steps", quality)
	_mat.set_shader_parameter("u_colormap", colormap.get_texture() if colormap else null)
	_mat.set_shader_parameter("u_brightness", brightness)
	_mat.set_shader_parameter("u_contrast", contrast)
	_mat.set_shader_parameter("u_base_color", base_color)

func set_style(v: Style) -> void:
	style = v
	_apply()

func set_curve(v: float) -> void:
	curve = v
	_apply()

func set_twist(v: float) -> void:
	twist = v
	_apply()

func set_view_distance(v: float) -> void:
	view_distance = maxf(v, 1.0)
	_apply()

func set_quality(v: int) -> void:
	quality = clampi(v, 24, 128)
	_apply()

func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply):
		colormap.changed.disconnect(_apply)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply):
		colormap.changed.connect(_apply)
	_apply()

func set_brightness(v: float) -> void:
	brightness = v
	_apply()

func set_contrast(v: float) -> void:
	contrast = v
	_apply()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply()

func get_param_schema() -> Array:
	return [
		{"title": "Tunnel", "props": [
			{"name": "style", "type": "enum", "options": ["Neon Rings", "Organic", "Fractal"]},
			{"name": "curve", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01,
				"hint": "How much the tunnel winds (0 = dead straight)"},
			{"name": "twist", "type": "float", "min": -0.5, "max": 0.5, "step": 0.01,
				"hint": "Corkscrews the walls into the distance"},
			{"name": "view_distance", "type": "float", "min": 5.0, "max": 60.0, "step": 0.5, "unit": "m"},
			{"name": "quality", "type": "int", "min": 24, "max": 128, "step": 1,
				"hint": "Max raymarch steps. Too low leaves holes in the distance"},
			{"name": "sharpness", "type": "float", "min": 0.2, "max": 1.0, "step": 0.05,
				"hint": "Tunnel resolution relative to the window. Lower this first if FPS drops"},
		]},
		{"title": "Motion", "props": [
			{"name": "speed", "type": "float", "min": -10.0, "max": 10.0, "step": 0.1, "unit": "m/s",
				"hint": "Negative flies backward"},
			{"name": "spin", "type": "float", "min": -90.0, "max": 90.0, "step": 1.0, "unit": "°/s"},
			{"name": "beat_speed_amount", "type": "float", "min": 0.0, "max": 5.0, "step": 0.05,
				"hint": "Surge forward on each beat (needs Audio Reactivity on)"},
			{"name": "bass_glow_amount", "type": "float", "min": 0.0, "max": 5.0, "step": 0.05,
				"hint": "Glow swells with the bass (needs Audio Reactivity on)"},
		]},
		{"title": "Interaction", "props": [
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Attract swells the wall toward you, repel dents it"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "color_speed", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "glow", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "contrast", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05},
			{"name": "base_color", "type": "color"},
		]},
	]

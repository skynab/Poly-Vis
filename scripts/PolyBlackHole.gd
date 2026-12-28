extends MeshInstance3D
## Black hole (PolyBlackHole): a dark sphere that bends the scene behind it, ringed by
## a glowing disc of gas.
##
## poly_black_hole.gdshader traces each pixel's light ray past the hole and looks up the
## already rendered scene where the ray ends up, so it works over any opaque visual
## (meshes, particles, ink, slime, tunnels, skies). Transparent ones (trails, plexus,
## arcs) are drawn afterwards: they pass behind or in front of it but are not bent.
## PostFX redraws the opaque scene over everything, which hides the hole.
##
## With `follow_influence` the hole glides to the first attract influence (the node's own
## position is kept as its resting place). Other influences act on the disc: attract
## heats it in their colour, repel blows a gap in it.
class_name PolyBlackHole

const LENS_SHADER := preload("res://shaders/poly_black_hole.gdshader")
const CORE_SHADER := preload("res://shaders/poly_black_hole_core.gdshader")
const MAX_INFLUENCES := 8
## The swirl pattern repeats after this many seconds; CYCLE * 16 in the shader.
const SWIRL_PERIOD := 128.0

@export_group("Black Hole")
@export_range(0.05, 3.0, 0.01) var hole_size: float = 0.5
@export_range(0.0, 2.0, 0.01) var bend: float = 1.0
@export_range(3.0, 14.0, 0.1) var lens_reach: float = 7.0
@export_range(0.0, 60.0, 0.5) var backdrop_distance: float = 12.0
@export_range(24, 128) var quality: int = 56

@export_group("Disc")
@export_range(1.5, 6.0, 0.05) var disc_inner: float = 2.4
@export_range(2.0, 12.0, 0.1) var disc_outer: float = 5.5
@export_range(-90.0, 90.0, 1.0) var disc_tilt: float = -20.0
@export_range(-180.0, 180.0, 1.0) var disc_roll: float = -8.0
@export_range(0.0, 1.0, 0.01) var disc_density: float = 0.9
@export_range(0.2, 4.0, 0.05) var disc_detail: float = 1.0
@export_range(-5.0, 5.0, 0.05) var disc_speed: float = 1.0
@export_range(0.0, 1.0, 0.01) var doppler: float = 0.6

@export_group("Interaction")
@export var follow_influence: bool = true
@export_range(0.0, 2.0, 0.05) var follow_lag: float = 0.25
@export_range(0.0, 2.0, 0.05) var influence_response: float = 1.0
@export_range(0.0, 4.0, 0.05) var beat_flare_amount: float = 1.0

@export_group("Color")
@export var colormap: GradientColormap
@export_range(0.0, 6.0, 0.05) var brightness: float = 1.5
@export_range(0.0, 3.0, 0.05) var ring_glow: float = 0.6

## Shared AudioReactor, assigned by VisualizationManager; null = no audio.
var audio_reactor: Object

var _mat: ShaderMaterial
var _core: MeshInstance3D
var _center := Vector3.ZERO
var _placed := false
var _swirl := 0.0
var _count := 0
var _pos := PackedVector3Array()
var _radii := PackedFloat32Array()
var _strengths := PackedFloat32Array()
var _colors := PackedVector3Array()

func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	mesh = ball
	extra_cull_margin = 16384.0   # the shader places the sphere, so never cull it
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = LENS_SHADER
	_mat.render_priority = -20    # before every other transparent object
	material_override = _mat
	_core = MeshInstance3D.new()
	_core.mesh = ball
	_core.top_level = true
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core_mat := ShaderMaterial.new()
	core_mat.shader = CORE_SHADER
	core_mat.render_priority = -19
	_core.material_override = core_mat
	add_child(_core)
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.SUNSET)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var leader := _leader()
	var goal := _pos[leader] if leader >= 0 else global_position
	if _placed and follow_lag > 0.0 and follow_influence:
		_center = _center.lerp(goal, 1.0 - exp(-delta / (follow_lag * 0.5)))
	else:
		_center = goal
	_placed = true
	_swirl = fposmod(_swirl + disc_speed * delta, SWIRL_PERIOD)
	_push(leader)

## Index of the influence the hole rides on, or -1.
func _leader() -> int:
	if follow_influence:
		for i in _count:
			if _strengths[i] > 0.0:
				return i
	return -1

func _push(leader: int) -> void:
	var size := maxf(hole_size * global_basis.get_scale().x, 0.001)
	var reach := maxf(lens_reach, 1.5)
	var outer := minf(disc_outer, reach * 0.95)
	var turn := global_basis.orthonormalized() * Basis.from_euler(
			Vector3(deg_to_rad(disc_tilt), 0.0, deg_to_rad(disc_roll)))
	var to_disc := turn.inverse()
	var beat: float = audio_reactor.beat if audio_reactor else 0.0
	_mat.set_shader_parameter("u_center", _center)
	_mat.set_shader_parameter("u_size", size)
	_mat.set_shader_parameter("u_reach", reach)
	_mat.set_shader_parameter("u_bend", bend)
	_mat.set_shader_parameter("u_backdrop", backdrop_distance)
	_mat.set_shader_parameter("u_steps", quality)
	_mat.set_shader_parameter("u_to_disc", to_disc)
	_mat.set_shader_parameter("u_disc_inner", minf(disc_inner, outer * 0.9))
	_mat.set_shader_parameter("u_disc_outer", outer)
	_mat.set_shader_parameter("u_disc_density", disc_density)
	_mat.set_shader_parameter("u_disc_detail", disc_detail)
	_mat.set_shader_parameter("u_disc_time", _swirl)
	_mat.set_shader_parameter("u_doppler", doppler * signf(disc_speed))
	_mat.set_shader_parameter("u_brightness", brightness * (1.0 + beat * beat_flare_amount))
	_mat.set_shader_parameter("u_ring_glow", ring_glow)
	_mat.set_shader_parameter("u_colormap", colormap.get_texture() if colormap else null)
	# The dark centre looks bigger than the horizon because light bends around it.
	_core.global_transform = Transform3D(
			Basis.from_scale(Vector3.ONE * size * lerpf(0.98, 2.4, minf(bend, 1.0))), _center)

	var spots := PackedVector3Array()
	var radii := PackedFloat32Array()
	var pulls := PackedFloat32Array()
	var tints := PackedVector3Array()
	for i in _count:
		if i == leader or influence_response <= 0.0:
			continue
		spots.append(to_disc * (_pos[i] - _center) / size)
		radii.append(maxf(_radii[i] / size, 0.01))
		pulls.append(clampf(_strengths[i] * 0.25 * influence_response, -2.0, 2.0))
		var c := Color(_colors[i].x, _colors[i].y, _colors[i].z).srgb_to_linear()
		tints.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("u_influence_count", spots.size())
	spots.resize(MAX_INFLUENCES)
	radii.resize(MAX_INFLUENCES)
	pulls.resize(MAX_INFLUENCES)
	tints.resize(MAX_INFLUENCES)
	_mat.set_shader_parameter("u_influence_pos", spots)
	_mat.set_shader_parameter("u_influence_radius", radii)
	_mat.set_shader_parameter("u_influence_strength", pulls)
	_mat.set_shader_parameter("u_influence_color", tints)

func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	_count = mini(count, MAX_INFLUENCES)
	_pos = positions
	_radii = radii
	_strengths = strengths
	_colors = colors

func get_param_schema() -> Array:
	return [
		{"title": "Black Hole", "props": [
			{"name": "hole_size", "type": "float", "min": 0.05, "max": 3.0, "step": 0.01, "unit": "m",
				"hint": "Radius of the horizon; the dark centre looks about 2.6x bigger"},
			{"name": "bend", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01,
				"hint": "How strongly light bends (1 = realistic, 0 = no bending)"},
			{"name": "lens_reach", "type": "float", "min": 3.0, "max": 14.0, "step": 0.1,
				"hint": "How far the bending spreads, in hole sizes. Lower this first if FPS drops"},
			{"name": "backdrop_distance", "type": "float", "min": 0.0, "max": 60.0, "step": 0.5, "unit": "m",
				"hint": "Assumed distance to what is behind the hole; higher distorts it more"},
			{"name": "quality", "type": "int", "min": 24, "max": 128, "step": 1,
				"hint": "Max light steps per pixel. Too low roughens the bright ring"},
		]},
		{"title": "Disc", "props": [
			{"name": "disc_inner", "type": "float", "min": 1.5, "max": 6.0, "step": 0.05,
				"hint": "Inner edge, in hole sizes"},
			{"name": "disc_outer", "type": "float", "min": 2.0, "max": 12.0, "step": 0.1,
				"hint": "Outer edge, in hole sizes; kept inside the lens reach"},
			{"name": "disc_tilt", "type": "float", "min": -90.0, "max": 90.0, "step": 1.0, "unit": "°"},
			{"name": "disc_roll", "type": "float", "min": -180.0, "max": 180.0, "step": 1.0, "unit": "°"},
			{"name": "disc_density", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "0 removes the disc and leaves only the lens"},
			{"name": "disc_detail", "type": "float", "min": 0.2, "max": 4.0, "step": 0.05},
			{"name": "disc_speed", "type": "float", "min": -5.0, "max": 5.0, "step": 0.05,
				"hint": "Negative spins the other way"},
			{"name": "doppler", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Brightens the side turning toward you"},
		]},
		{"title": "Interaction", "props": [
			{"name": "follow_influence", "type": "bool",
				"hint": "Glide to the first attract influence (cursor or tracked hand)"},
			{"name": "follow_lag", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05, "unit": "s"},
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Other influences: attract heats the disc, repel blows a gap in it"},
			{"name": "beat_flare_amount", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05,
				"hint": "Flare on each beat (needs Audio Reactivity on)"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05},
			{"name": "ring_glow", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "The thin bright ring around the dark centre"},
		]},
	]

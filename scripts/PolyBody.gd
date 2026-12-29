extends GPUParticles3D
## Body of light (PolyBody): a performer's OptiTrack skeleton drawn as a figure of glowing
## particles that throws sparks off fast limbs and evaporates while standing still.
##
## Each frame the skeleton is reduced to tapered capsules (SkeletonSegments) and pushed to poly_body.gdshader, where every particle keeps a fixed
## spot on one capsule. The CPU cost is only that skeleton maths.
##
## The skeleton comes from a SkeletonFeed: a tracked performer, or the demo dancer.
##
## Positions are the performer's, in metres, placed by this node's transform and
## `body_scale`. With both left at their defaults the figure lines up with influences
## that track the same skeleton. Not a @tool script.
class_name PolyBody

const BODY_SHADER := preload("res://shaders/poly_body.gdshader")
const MAX_INFLUENCES := 8

@export_group("Skeleton")
@export var source: SkeletonFeed.Source = SkeletonFeed.Source.AUTO: set = set_source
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
var _feed := SkeletonFeed.new(self)
var _present := 0.0
var _dissolve := 0.0
var _still_for := 0.0
var _limbs := SkeletonSegments.new()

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
	_feed.read_connection()

## An eight-sided dot; sparks stretch it along Y. Solid, so a PolyBlackHole can bend it.
static func _make_dot() -> Mesh:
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
	if not _feed.update(delta):
		_present = move_toward(_present, 0.0, delta / 1.5)   # fade out where it stood
		_limbs.release()
	else:
		_present = move_toward(_present, 1.0, delta / 0.5)
		_limbs.update(_feed, delta)
	_update_stillness(delta)
	_push()

func _update_stillness(delta: float) -> void:
	_still_for = _still_for + delta if _limbs.motion < still_speed else 0.0
	if _still_for > still_delay:
		_dissolve = move_toward(_dissolve, dissolve_amount, delta / 3.0)
	else:
		_dissolve = move_toward(_dissolve, 0.0, delta / 0.6)

# --- shader -----------------------------------------------------------------
func _push() -> void:
	var beat: float = audio_reactor.beat if audio_reactor else 0.0
	var fat := thickness * _feed.world_scale() * (1.0 + beat * beat_swell_amount * 0.4)
	_uniform("u_segments", _limbs.list.size())
	var arrays := _limbs.pack(fat)
	for id in arrays:
		_uniform(id, arrays[id])
	_uniform("u_scale", _feed.world_scale())
	_uniform("u_present", _present)
	_uniform("u_dissolve", maxf(_dissolve, 1.0 - _present))
	_uniform("u_size", particle_size * _feed.world_scale())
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

func set_source(v: SkeletonFeed.Source) -> void:
	source = v
	_feed.forget()

func set_skeleton_asset_id(v: int) -> void:
	skeleton_asset_id = v
	_feed.forget()

# --- panel ------------------------------------------------------------------
func reconnect_optitrack() -> void:
	_feed.reconnect()

func source_status() -> String:
	return _feed.source_status()

func connection_status() -> String:
	return _feed.connection_status()

func streaming_status() -> String:
	return _feed.streaming_status()

func motion_status() -> String:
	return "%.2f m/s%s" % [_limbs.motion, "  (still)" if _still_for > still_delay else ""]

func get_param_schema() -> Array:
	return [
		SkeletonFeed.SKELETON_PROPS,
		SkeletonFeed.OPTITRACK_PROPS,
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

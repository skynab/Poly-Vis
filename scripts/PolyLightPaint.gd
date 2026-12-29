extends MeshInstance3D
## Light painting (PolyLightPaint): a performer's hands and feet leave glowing strokes that
## hang in the air and slowly fade.
##
## Each brush is the far end of one bone (see SkeletonFeed.far_end). Its path is a ring
## buffer of POINTS samples in two rows of a float texture; poly_light_paint.gdshader turns
## that into smooth camera-facing ribbons. The mesh never changes, so the CPU only writes a
## few pixels a frame however long the painting is.
##   row 0: world position, time painted (0 = empty)
##   row 1: width, colour 0..1, 1 = a stroke starts here (not joined to the sample before)
##
## Strokes are fixed in the world once painted. They are transparent, so PolyBlackHole does
## not bend them and PostFX hides them. Not a @tool script.
class_name PolyLightPaint

const PAINT_SHADER := preload("res://shaders/poly_light_paint.gdshader")
const MAX_BRUSHES := 8
const POINTS := 768
## Curve steps between two samples.
const SMOOTH := 3
const MAX_INFLUENCES := 8

enum ColorMode { PER_BRUSH, OVER_TIME, SPEED }

@export_group("Skeleton")
@export var source: SkeletonFeed.Source = SkeletonFeed.Source.AUTO: set = set_source
@export var skeleton_asset_id: int = 1: set = set_skeleton_asset_id
@export_range(0.2, 5.0, 0.05) var body_scale: float = 1.0
@export var keep_centered: bool = false
@export var invert_x: bool = true
@export var invert_z: bool = false

@export_group("OptiTrack")
@export var server_ip: String = "127.0.0.1"
@export var client_ip: String = "127.0.0.1"
@export var multicast: bool = true

@export_group("Brushes")
@export var brush_bones: String = "LHand, RHand, LFoot, RFoot": set = set_brush_bones
@export_range(0.005, 0.5, 0.005) var brush_width: float = 0.05
@export_range(0.0, 1.0, 0.01) var speed_width: float = 0.6
@export_range(0.0, 1.0, 0.01) var flat_nib: float = 0.0
@export_range(0.0, 5.0, 0.05) var min_speed: float = 0.25
@export_range(0.0, 1.0, 0.01) var steadiness: float = 0.2
@export_range(0.0, 4.0, 0.05) var beat_width_amount: float = 1.0

@export_group("Fading")
@export_range(0.5, 60.0, 0.5) var hang_time: float = 9.0
@export_range(0.0, 1.0, 0.01) var drift: float = 0.15
@export_range(-0.5, 0.5, 0.01) var rise: float = 0.0

@export_group("Interaction")
@export_range(0.0, 2.0, 0.05) var influence_response: float = 1.0

@export_group("Color")
@export var colormap: GradientColormap
@export var color_mode: ColorMode = ColorMode.PER_BRUSH
@export_range(0.0, 1.0, 0.01) var color_speed: float = 0.1
@export_range(0.0, 6.0, 0.05) var brightness: float = 1.4
@export_range(0.0, 1.0, 0.01) var softness: float = 0.5
@export_range(0.0, 1.0, 0.01) var hot_core: float = 0.3
@export_range(0.0, 1.0, 0.01) var additive: float = 0.7
@export_range(0.05, 1.0, 0.01) var opacity: float = 1.0

## Shared AudioReactor, assigned by VisualizationManager; null = no audio.
var audio_reactor: Object

var _mat: ShaderMaterial
var _feed := SkeletonFeed.new(self)
var _bones := PackedStringArray()
var _image: Image
var _texture: ImageTexture
var _clock := 1.0             # paint time; 0 marks an empty sample
var _brushes: Array[Dictionary] = []

func _ready() -> void:
	extra_cull_margin = 16384.0   # the shader places every vertex
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = PAINT_SHADER
	material_override = _mat
	_image = Image.create(POINTS, MAX_BRUSHES * 2, false, Image.FORMAT_RGBAF)
	_image.fill(Color(0, 0, 0, 0))
	_texture = ImageTexture.create_from_image(_image)
	_mat.set_shader_parameter("u_strokes", _texture)
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.RAINBOW)
	_feed.read_connection()
	set_brush_bones(brush_bones)

## One strip per brush. A vertex only carries where it is in the stroke: x = samples back
## from the brush, y = side (-1 / 1), z = brush.
func _build_mesh() -> void:
	var steps := (POINTS - 1) * SMOOTH + 1
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	for b in _bones.size():
		var first := verts.size()
		for i in steps:
			verts.append(Vector3(float(i) / SMOOTH, -1.0, b))
			verts.append(Vector3(float(i) / SMOOTH, 1.0, b))
		for i in steps - 1:
			var v := first + i * 2
			tris.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
	mesh = null
	if verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = tris
	var strips := ArrayMesh.new()
	strips.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = strips

func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return
	_clock += delta
	var here := _feed.update(delta)
	for i in _brushes.size():
		if here and _feed.poses.has(_bones[i]):
			_paint(i, _feed.far_end(_bones[i]), delta)
		else:
			_brushes[i].seen = false
	_texture.update(_image)
	_push()

# --- painting ---------------------------------------------------------------
func _paint(i: int, target: Vector3, delta: float) -> void:
	var b := _brushes[i]
	var scale_now := _feed.world_scale()
	# A brush that just (re)appeared, or a tracking glitch: lift it instead of joining up.
	var jumped: bool = b.seen and b.raw.distance_to(target) > 20.0 * scale_now * maxf(delta, 0.03)
	if not b.seen or jumped:
		b.seen = true
		b.down = false
		b.raw = target
		b.at = target
		b.speed = 0.0
		return
	var speed: float = b.raw.distance_to(target) / delta / scale_now
	b.raw = target
	b.speed = lerpf(b.speed, speed, 1.0 - exp(-delta * 12.0))
	b.at = b.at.lerp(target, 1.0 - exp(-delta / maxf(steadiness * 0.25, 0.0001)))

	# Lift the brush when it slows down. The gap between the two limits stops it from
	# stuttering on and off around min_speed.
	if b.down and b.speed < min_speed * 0.7:
		b.down = false
	elif not b.down and b.speed >= min_speed:
		b.down = true
		_next_point(b)
		_write(i, b, true)
		_next_point(b)
	if not b.down:
		return
	_write(i, b, false)
	# The newest sample follows the brush; it becomes fixed once it is far enough along,
	# and no sooner than lets the whole ring buffer cover hang_time.
	if b.at.distance_to(b.fixed_at) > 0.012 * scale_now and _clock - b.fixed_time > hang_time / (POINTS - 8):
		_next_point(b)
		_write(i, b, false)

func _next_point(b: Dictionary) -> void:
	b.head = (b.head + 1) % POINTS
	b.fixed_at = b.at
	b.fixed_time = _clock

func _write(i: int, b: Dictionary, starts: bool) -> void:
	var beat: float = audio_reactor.beat if audio_reactor else 0.0
	var wide := brush_width * _feed.world_scale() * (1.0 + beat * beat_width_amount)
	wide *= lerpf(1.0, clampf(b.speed / 2.5, 0.08, 1.6), speed_width)
	var tone := 0.0
	match color_mode:
		ColorMode.PER_BRUSH:
			tone = (i + 0.5) / _brushes.size()
		ColorMode.OVER_TIME:
			tone = pingpong(_clock * color_speed * 2.0 + float(i) / _brushes.size(), 1.0)
		ColorMode.SPEED:
			tone = clampf(b.speed / 4.0, 0.0, 1.0)
	var p: Vector3 = b.at
	_image.set_pixel(b.head, i * 2, Color(p.x, p.y, p.z, _clock))
	_image.set_pixel(b.head, i * 2 + 1, Color(wide, tone, 1.0 if starts else 0.0, 1.0))

## Panel button.
func clear_painting() -> void:
	if _image == null:
		return
	_image.fill(Color(0, 0, 0, 0))
	for b in _brushes:
		b.seen = false
		b.down = false

func _push() -> void:
	var heads := PackedInt32Array()
	for b in _brushes:
		heads.append(b.head)
	heads.resize(MAX_BRUSHES)
	_mat.set_shader_parameter("u_heads", heads)
	_mat.set_shader_parameter("u_now", _clock)
	_mat.set_shader_parameter("u_hang_time", hang_time)
	_mat.set_shader_parameter("u_scale", _feed.world_scale())
	_mat.set_shader_parameter("u_drift", drift)
	_mat.set_shader_parameter("u_rise", rise)
	_mat.set_shader_parameter("u_nib", flat_nib)
	_mat.set_shader_parameter("u_colormap", colormap.get_texture() if colormap else null)
	_mat.set_shader_parameter("u_brightness", brightness)
	_mat.set_shader_parameter("u_softness", softness)
	_mat.set_shader_parameter("u_hot_core", hot_core)
	_mat.set_shader_parameter("u_additive", additive)
	_mat.set_shader_parameter("u_opacity", opacity)
	_mat.set_shader_parameter("u_response", influence_response)

func set_influences(n: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, _colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("u_influence_count", mini(n, MAX_INFLUENCES))
	_mat.set_shader_parameter("u_influence_pos", positions)
	_mat.set_shader_parameter("u_influence_radius", radii)
	_mat.set_shader_parameter("u_influence_strength", strengths)

# --- setters ----------------------------------------------------------------
## Changing the brushes starts a new painting.
func set_brush_bones(v: String) -> void:
	brush_bones = v
	if _mat == null:
		return
	_bones = PackedStringArray()
	for part in v.split(","):
		var bone := part.strip_edges()
		if bone != "" and not _bones.has(bone) and _bones.size() < MAX_BRUSHES:
			_bones.append(bone)
	_brushes.clear()
	for bone in _bones:
		_brushes.append({"head": 0, "seen": false, "down": false, "speed": 0.0, "raw": Vector3.ZERO,
				"at": Vector3.ZERO, "fixed_at": Vector3.ZERO, "fixed_time": 0.0})
	clear_painting()
	_build_mesh()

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

## Names any brush the current skeleton doesn't have, since bone names vary.
func brush_status() -> String:
	if _feed.poses.is_empty():
		return "No skeleton"
	var missing := PackedStringArray()
	for bone in _bones:
		if not _feed.poses.has(bone):
			missing.append(bone)
	return "%d painting" % _bones.size() if missing.is_empty() else "Not found: " + ", ".join(missing)

func get_param_schema() -> Array:
	return [
		SkeletonFeed.SKELETON_PROPS,
		SkeletonFeed.OPTITRACK_PROPS,
		{"title": "Brushes", "props": [
			{"name": "clear_painting", "type": "action", "label": "Clear Painting"},
			{"name": "brush_status", "type": "status", "label": "Brushes"},
			{"name": "brush_bones", "type": "string",
				"hint": "Up to 8 bones that paint, separated by commas, e.g. LHand, RHand, Head"},
			{"name": "brush_width", "type": "float", "min": 0.005, "max": 0.5, "step": 0.005, "unit": "m"},
			{"name": "speed_width", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Fast moves paint wide, slow ones thin (0 = always the same width)"},
			{"name": "flat_nib", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Thick and thin strokes depending on direction, like a calligraphy pen"},
			{"name": "min_speed", "type": "float", "min": 0.0, "max": 5.0, "step": 0.05, "unit": "m/s",
				"hint": "The brush lifts below this speed (0 = always painting)"},
			{"name": "steadiness", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Smooths shaky lines, but the brush lags a little"},
			{"name": "beat_width_amount", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05,
				"hint": "Each beat leaves a swelling in the stroke (needs Audio Reactivity on)"},
		]},
		{"title": "Fading", "props": [
			{"name": "hang_time", "type": "float", "min": 0.5, "max": 60.0, "step": 0.5, "unit": "s",
				"hint": "How long strokes stay in the air"},
			{"name": "drift", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Old strokes waver like smoke"},
			{"name": "rise", "type": "float", "min": -0.5, "max": 0.5, "step": 0.01, "unit": "m/s",
				"hint": "Old strokes float up (+) or sink (-)"},
		]},
		{"title": "Interaction", "props": [
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Attract pulls strokes toward it, repel pushes them aside"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "color_mode", "type": "enum", "options": ["Per Brush", "Over Time", "Speed"]},
			{"name": "color_speed", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How fast the colour changes in Over Time"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05},
			{"name": "softness", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "0 = crisp ink edge, 1 = soft glow"},
			{"name": "hot_core", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "White-hot middle, like a neon tube"},
			{"name": "additive", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Crossing strokes add up like light. Use 0 on a light background"},
			{"name": "opacity", "type": "float", "min": 0.05, "max": 1.0, "step": 0.01},
		]},
	]

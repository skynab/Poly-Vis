@tool
extends MeshInstance3D
## Slime mold (PolyPhysarum): hundreds of thousands of agents that lay down trails and
## follow each other's, growing vein-like networks that keep rewiring.
##
## Everything runs on the GPU in SubViewports. Godot draws siblings in tree order, so
## one step is:
##   agents (sense, turn, move; one pixel per agent) -> trail (blur + evaporate the old
##   map, then draw every agent as an additive point)
## Both come in A/B pairs that take turns, because a viewport can't read itself.
##
## Attract influences are food the agents crawl toward; repel influences are poison:
## they flee and the veins dissolve. The field wraps around at its edges.
class_name PolyPhysarum

const AGENTS_SHADER := preload("res://shaders/poly_physarum_agents.gdshader")
const TRAIL_SHADER := preload("res://shaders/poly_physarum_trail.gdshader")
const DEPOSIT_SHADER := preload("res://shaders/poly_physarum_deposit.gdshader")
const DISPLAY_SHADER := preload("res://shaders/poly_physarum.gdshader")

const MAX_INFLUENCES := 8
## Agents per row of the agent texture.
const AGENT_COLUMNS := 512
## Pixel coordinates must stay exact in a 16-bit float.
const MAX_PIXELS := 2048
## Field height that the pixel-based settings refer to, so changing the resolution
## sharpens the picture without changing the pattern's scale.
const REFERENCE_HEIGHT := 720.0
## Displays faster than 60 Hz skip frames; slow ones take longer steps, up to a limit.
const MIN_STEP := 1.0 / 60.0
const MAX_STEP := 1.0 / 20.0

enum StartShape { RING, DISC, EVERYWHERE }

@export_group("Field")
@export_range(1.0, 30.0) var width: float = 10.0: set = set_width
@export_range(1.0, 30.0) var height: float = 6.0: set = set_height
## Trail map pixels along the height.
@export_range(180, 1440, 16) var resolution: int = 720: set = set_resolution
## Number of agents, in thousands.
@export_range(10, 1000, 10) var agents: int = 250: set = set_agents
@export var start_shape: StartShape = StartShape.RING: set = set_start_shape

@export_group("Behavior")
@export_range(1, 3) var species: int = 1: set = set_species
@export_range(0.0, 3.0, 0.05) var rivalry: float = 1.0
@export_range(0.1, 5.0, 0.05) var speed: float = 1.2
@export_range(2.0, 60.0, 0.5) var sensor_distance: float = 14.0
@export_range(5.0, 120.0, 1.0) var sensor_angle: float = 45.0
@export_range(1.0, 90.0, 1.0) var turn_angle: float = 25.0
@export_range(0.0, 1.0, 0.01) var restlessness: float = 0.8
@export_range(0.0, 1.0, 0.01) var renewal: float = 0.4

@export_group("Trail")
@export_range(0.2, 10.0, 0.1) var evaporation: float = 3.0
@export_range(0.0, 1.0, 0.01) var blur: float = 0.3

@export_group("Interaction")
@export_range(0.0, 3.0, 0.05) var influence_response: float = 1.0

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
@export_range(0.1, 5.0, 0.05) var gain: float = 0.3: set = set_gain
@export_range(0.0, 4.0) var brightness: float = 1.2: set = set_brightness
@export_range(0.0, 2.0) var contrast: float = 1.0: set = set_contrast
@export var base_color: Color = Color(0.01, 0.01, 0.02): set = set_base_color

# --- internal state --------------------------------------------------------
var _quad: QuadMesh
var _disp_mat: ShaderMaterial
var _agent_subs: Array[SubViewport] = []
var _trail_subs: Array[SubViewport] = []
var _agent_mats: Array[ShaderMaterial] = []
var _trail_mats: Array[ShaderMaterial] = []
var _deposit_mats: Array[ShaderMaterial] = []
var _points: Array[MeshInstance2D] = []
var _index := 0          # which half of each pair was written last
var _reset_steps := 0
var _elapsed := 0.0
var _time := 0.0
var _influences := PackedVector4Array()   # xy = 0..1 field position, z = radius (m), w = pull

func _ready() -> void:
	_quad = QuadMesh.new()
	mesh = _quad
	_disp_mat = ShaderMaterial.new()
	_disp_mat.shader = DISPLAY_SHADER
	material_override = _disp_mat
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.MAGMA)
	_build()
	_apply_size()
	_apply_color()

# --- simulation -------------------------------------------------------------
func _build() -> void:
	for i in 2:
		_agent_subs.append(_add_viewport("Agents%d" % i))
		_agent_mats.append(_add_pass(_agent_subs[i], AGENTS_SHADER))
	for i in 2:
		_trail_subs.append(_add_viewport("Trail%d" % i))
		_trail_mats.append(_add_pass(_trail_subs[i], TRAIL_SHADER))
		var mat := ShaderMaterial.new()
		mat.shader = DEPOSIT_SHADER
		_deposit_mats.append(mat)
		var points := MeshInstance2D.new()
		points.material = mat
		_trail_subs[i].add_child(points)   # after the ColorRect, so it draws on top
		_points.append(points)
	for i in 2:
		_agent_mats[i].set_shader_parameter("u_agents", _agent_subs[1 - i].get_texture())
		_agent_mats[i].set_shader_parameter("u_trail", _trail_subs[1 - i].get_texture())
		_trail_mats[i].set_shader_parameter("u_trail", _trail_subs[1 - i].get_texture())
		_deposit_mats[i].set_shader_parameter("u_agents", _agent_subs[i].get_texture())
	_disp_mat.set_shader_parameter("u_trail_a", _trail_subs[0].get_texture())
	_disp_mat.set_shader_parameter("u_trail_b", _trail_subs[1].get_texture())
	_apply_agents()
	_apply_resolution()

func _add_viewport(nm: String) -> SubViewport:
	var sub := SubViewport.new()
	sub.name = nm
	sub.disable_3d = true
	sub.use_hdr_2d = true       # float targets
	sub.transparent_bg = true   # keep the alpha channel - agents store data in it
	sub.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	sub.render_target_update_mode = SubViewport.UPDATE_DISABLED   # stepped by hand
	add_child(sub)
	return sub

func _add_pass(sub: SubViewport, shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	sub.add_child(rect)
	return mat

func _resize(sub: SubViewport, px: Vector2i) -> void:
	sub.size = px
	(sub.get_child(0) as ColorRect).size = Vector2(px)

## Size the agent texture and build a matching point cloud. The points carry no data:
## the deposit shader looks each one up by index.
func _apply_agents() -> void:
	if _agent_subs.is_empty():
		return
	var rows := ceili(agents * 1000.0 / AGENT_COLUMNS)
	var verts := PackedVector2Array()
	verts.resize(rows * AGENT_COLUMNS)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var cloud := ArrayMesh.new()
	cloud.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	for i in 2:
		_resize(_agent_subs[i], Vector2i(AGENT_COLUMNS, rows))
		_points[i].mesh = cloud
		# Every point sits at the origin until the shader moves it, so tell the
		# culling the real extent.
		RenderingServer.canvas_item_set_custom_rect(_points[i].get_canvas_item(), true,
				Rect2(0, 0, MAX_PIXELS, MAX_PIXELS))
	restart()

func _apply_resolution() -> void:
	if _trail_subs.is_empty():
		return
	var aspect := width / height
	var h := mini(resolution, floori(MAX_PIXELS / maxf(aspect, 1.0)))
	var px := Vector2i(maxi(roundi(h * aspect), 16), maxi(h, 16))
	if _trail_subs[0].size == px and _reset_steps == 0:
		return
	for sub in _trail_subs:
		_resize(sub, px)
	restart()

func _process(delta: float) -> void:
	if _agent_subs.is_empty() or not is_visible_in_tree():
		return
	_elapsed += delta
	# Small tolerance so a 60 Hz display steps on every frame despite timer jitter.
	if _elapsed < MIN_STEP - 0.002:
		return
	_step(minf(_elapsed, MAX_STEP))
	_elapsed = 0.0

## Advance the colony by `dt` seconds.
func _step(dt: float) -> void:
	_time += dt
	_index = 1 - _index
	var frames := dt * 60.0
	var field := Vector2(_trail_subs[0].size)
	var px := field.y / REFERENCE_HEIGHT
	var reset := _reset_steps > 0
	_reset_steps = maxi(_reset_steps - 1, 0)

	var spots := PackedVector4Array()
	for f in _influences:
		spots.append(Vector4(f.x * field.x, f.y * field.y, f.z / height * field.y,
				clampf(f.w * influence_response, -1.0, 1.0)))
	spots.resize(MAX_INFLUENCES)

	var am := _agent_mats[_index]
	am.set_shader_parameter("u_field", field)
	am.set_shader_parameter("u_species", species)
	am.set_shader_parameter("u_frames", frames)
	am.set_shader_parameter("u_time", _time)
	am.set_shader_parameter("u_seed", randf() * 1000.0)
	am.set_shader_parameter("u_reset", reset)
	am.set_shader_parameter("u_start_shape", start_shape)
	am.set_shader_parameter("u_speed", speed * px)
	am.set_shader_parameter("u_sensor_distance", sensor_distance * px)
	am.set_shader_parameter("u_sensor_angle", deg_to_rad(sensor_angle))
	am.set_shader_parameter("u_turn", deg_to_rad(turn_angle))
	am.set_shader_parameter("u_rivalry", rivalry)
	am.set_shader_parameter("u_restless", restlessness)
	am.set_shader_parameter("u_renewal", renewal * 0.01)
	am.set_shader_parameter("u_influence_count", _influences.size())
	am.set_shader_parameter("u_influence", spots)

	var keep := exp(-evaporation * dt)
	var tm := _trail_mats[_index]
	tm.set_shader_parameter("u_field", field)
	tm.set_shader_parameter("u_keep", keep)
	tm.set_shader_parameter("u_blur", 1.0 - pow(1.0 - blur, frames))
	tm.set_shader_parameter("u_reset", reset)
	tm.set_shader_parameter("u_influence_count", _influences.size())
	tm.set_shader_parameter("u_influence", spots)

	# Deposit exactly what evaporates from an average trail level of 1, so agent count,
	# resolution and evaporation don't change the overall brightness.
	var count := float(_agent_subs[0].size.x * _agent_subs[0].size.y)
	var dm := _deposit_mats[_index]
	dm.set_shader_parameter("u_species", species)
	dm.set_shader_parameter("u_deposit", (1.0 - keep) * field.x * field.y / count)

	_agent_subs[_index].render_target_update_mode = SubViewport.UPDATE_ONCE
	_trail_subs[_index].render_target_update_mode = SubViewport.UPDATE_ONCE
	_disp_mat.set_shader_parameter("u_show_b", _index == 1)

func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, _colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if not is_inside_tree():
		return
	_influences.clear()
	for i in mini(count, MAX_INFLUENCES):
		var uv := _to_field(positions[i])
		_influences.append(Vector4(uv.x, uv.y, radii[i], strengths[i] * 0.25))

## World position -> 0..1 across the field.
func _to_field(world: Vector3) -> Vector2:
	var p := to_local(world)
	return Vector2(p.x / width + 0.5, p.y / height + 0.5)

## Action button: scatter the agents again. Held for two steps to cover both halves.
func restart() -> void:
	_reset_steps = 2

# --- setters ----------------------------------------------------------------
func set_width(v: float) -> void:
	width = maxf(v, 0.1)
	_apply_size()
	_apply_resolution()

func set_height(v: float) -> void:
	height = maxf(v, 0.1)
	_apply_size()
	_apply_resolution()

func set_resolution(v: int) -> void:
	resolution = clampi(v, 180, 1440)
	_apply_resolution()

func set_agents(v: int) -> void:
	v = clampi(v, 10, 1000)
	if v == agents:
		return
	agents = v
	_apply_agents()

func set_start_shape(v: StartShape) -> void:
	start_shape = v
	restart()

func set_species(v: int) -> void:
	species = clampi(v, 1, 3)
	_apply_color()

func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply_color):
		colormap.changed.disconnect(_apply_color)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply_color):
		colormap.changed.connect(_apply_color)
	_apply_color()

func set_gain(v: float) -> void:
	gain = v
	_apply_color()

func set_brightness(v: float) -> void:
	brightness = v
	_apply_color()

func set_contrast(v: float) -> void:
	contrast = v
	_apply_color()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply_color()

func _apply_size() -> void:
	if _quad == null:
		return
	_quad.size = Vector2(width, height)
	_disp_mat.set_shader_parameter("u_size", _quad.size)

func _apply_color() -> void:
	if _disp_mat == null:
		return
	_disp_mat.set_shader_parameter("u_colormap", colormap.get_texture() if colormap else null)
	_disp_mat.set_shader_parameter("u_species", species)
	_disp_mat.set_shader_parameter("u_gain", gain)
	_disp_mat.set_shader_parameter("u_brightness", brightness)
	_disp_mat.set_shader_parameter("u_contrast", contrast)
	_disp_mat.set_shader_parameter("u_base_color", base_color)

func get_param_schema() -> Array:
	return [
		{"title": "Field", "props": [
			{"name": "width", "type": "float", "min": 1.0, "max": 30.0, "step": 0.1, "unit": "m",
				"hint": "Match the wall's aspect ratio to fill it. Resizing restarts the colony"},
			{"name": "height", "type": "float", "min": 1.0, "max": 30.0, "step": 0.1, "unit": "m"},
			{"name": "resolution", "type": "int", "min": 180, "max": 1440, "step": 16, "unit": "px",
				"hint": "Trail sharpness (pixels along the height; width tops out at 2048)"},
			{"name": "agents", "type": "int", "min": 10, "max": 1000, "step": 10, "unit": "k",
				"hint": "Agents, in thousands. Lower this first if FPS drops"},
			{"name": "start_shape", "type": "enum", "options": ["Ring", "Disc", "Everywhere"]},
			{"name": "restart", "type": "action", "label": "Restart Colony",
				"hint": "Clear the trails and scatter the agents again"},
		]},
		{"title": "Behavior", "props": [
			{"name": "species", "type": "int", "min": 1, "max": 3, "step": 1,
				"hint": "Separate colonies, each with its own trail and color"},
			{"name": "rivalry", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "How strongly species avoid each other's trails"},
			{"name": "speed", "type": "float", "min": 0.1, "max": 5.0, "step": 0.05},
			{"name": "sensor_distance", "type": "float", "min": 2.0, "max": 60.0, "step": 0.5,
				"hint": "How far ahead agents smell. Sets the size of the mesh"},
			{"name": "sensor_angle", "type": "float", "min": 5.0, "max": 120.0, "step": 1.0, "unit": "°"},
			{"name": "turn_angle", "type": "float", "min": 1.0, "max": 90.0, "step": 1.0, "unit": "°"},
			{"name": "restlessness", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Drifts the settings above over space and time so the network keeps changing"},
			{"name": "renewal", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Agents that restart at random spots, seeding new veins"},
		]},
		{"title": "Trail", "props": [
			{"name": "evaporation", "type": "float", "min": 0.2, "max": 10.0, "step": 0.1,
				"hint": "Low = thick lasting veins, high = thin and nervous"},
			{"name": "blur", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
		]},
		{"title": "Interaction", "props": [
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "Attract influences are food, repel influences are poison"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "gain", "type": "float", "min": 0.1, "max": 5.0, "step": 0.05},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "contrast", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05},
			{"name": "base_color", "type": "color"},
		]},
	]

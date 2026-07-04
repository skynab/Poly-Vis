@tool
extends MeshInstance3D
## Interactive wave height-field water plane (PolyRipple).
##
## A 2D wave equation simulated on the GPU: two ping-pong SubViewports each run
## poly_ripple_sim.gdshader on a full-rect ColorRect, stepping the field every frame
## by reading the OTHER viewport's texture (Godot's Vulkan backend forbids a viewport
## reading its own render target, so a single self-feedback viewport isn't allowed).
## The state packs two heights (R = h(t), G = h(t-1)) for the second-order time
## integration. This node is a subdivided horizontal PlaneMesh whose vertices are
## displaced along Y by the height field (poly_ripple.gdshader, lit) so the scene
## lights catch the ripples like water. Influences hovering over the plane push the
## surface up (attract, +strength) or down (repel, -strength), so you drop stones /
## drag a wake with the cursor or a tracked hand and watch the interference spread.
## The field is a torus (ripples wrap at the edges).
class_name PolyRipple

const SIM_SHADER := preload("res://shaders/poly_ripple_sim.gdshader")
const DISPLAY_SHADER := preload("res://shaders/poly_ripple.gdshader")
const MAX_INFLUENCES := 8

@export_group("Field")
## Simulation grid resolution (cells per side). GPU cost is negligible; higher =
## finer ripples. Changing it re-flattens the water.
@export_range(64, 512, 16) var resolution: int = 256: set = set_resolution
## World size of the water plane (metres). The field is mapped across it.
@export_range(1.0, 40.0) var size: float = 8.0: set = set_size
## Plane subdivisions — the vertex displacement detail (independent of the sim
## resolution). Higher = smoother waves, more vertices.
@export_range(16, 320) var mesh_detail: int = 200: set = set_mesh_detail

@export_group("Wave")
## Propagation speed squared (c²). Must stay below 0.5 for a stable simulation.
@export_range(0.05, 0.49, 0.01) var propagation: float = 0.4: set = set_propagation
## Per-step amplitude decay — how quickly ripples fade (1.0 = never).
@export_range(0.9, 1.0, 0.001) var damping: float = 0.997: set = set_damping

@export_group("Interaction")
## How hard each influence drives the surface (up for attract, down for repel).
## Note this is applied every frame the influence hovers, so a little goes a long way.
@export_range(0.0, 2.0, 0.01) var inject_amount: float = 0.22: set = set_inject_amount

@export_group("Surface")
## World displacement per unit of simulated height — the visible wave amplitude.
@export_range(0.0, 3.0, 0.01) var height_scale: float = 0.45: set = set_height_scale

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
## Maps height onto the 0..1 colormap (higher = more contrast between crest/trough).
@export_range(0.0, 4.0, 0.05) var color_range: float = 0.7: set = set_color_range
@export_range(0.0, 4.0) var brightness: float = 1.1: set = set_brightness
@export_range(0.0, 1.0) var surface_roughness: float = 0.12: set = set_surface_roughness
@export_range(0.0, 1.0) var surface_metallic: float = 0.5: set = set_surface_metallic
## Fallback color when no colormap is assigned.
@export var base_color: Color = Color(0.1, 0.4, 0.7): set = set_base_color

@export_group("Material Polish")
@export_range(0.0, 2.0) var rim_strength: float = 0.35: set = set_rim_strength
@export_range(0.5, 8.0) var rim_power: float = 3.0: set = set_rim_power
@export var rim_color: Color = Color(0.8, 0.95, 1.0): set = set_rim_color

# --- internal state --------------------------------------------------------
# Two SubViewports ping-pong the simulation: each frame each one steps by reading
# the OTHER's texture. The display plane samples _sub_b (one substep ahead).
var _sub_a: SubViewport
var _sub_b: SubViewport
var _plane: PlaneMesh
var _sims: Array[ShaderMaterial] = []   # [_sim_a, _sim_b], for uniform pushes to both
var _disp_mat: ShaderMaterial
## Frames left to hold the sim shader's reset pulse (1 = flatten next render).
var _reset_countdown: int = 0

func _ready() -> void:
	_ensure_setup()
	_request_reset()
	set_process(true)

func _ensure_setup() -> void:
	if _sub_a != null:
		return
	var a := _make_sim_viewport("RippleSimA")
	var b := _make_sim_viewport("RippleSimB")
	_sub_a = a[0]
	_sub_b = b[0]
	_sims = [a[1], b[1]]

	# Ping-pong feedback: each viewport's step shader reads the OTHER's texture.
	a[1].set_shader_parameter("u_state", _sub_b.get_texture())
	b[1].set_shader_parameter("u_state", _sub_a.get_texture())

	# Subdivided horizontal plane displaced by the (one-substep-ahead) B state.
	_plane = PlaneMesh.new()
	_plane.size = Vector2(size, size)
	_plane.subdivide_width = mesh_detail
	_plane.subdivide_depth = mesh_detail
	mesh = _plane
	_disp_mat = ShaderMaterial.new()
	_disp_mat.shader = DISPLAY_SHADER
	_disp_mat.set_shader_parameter("u_state", _sub_b.get_texture())
	material_override = _disp_mat

	if colormap == null:
		set_colormap(GradientColormap.create(GradientColormap.Preset.ICE))
	_apply_wave()
	_apply_surface()

## Build one simulation SubViewport (+ its full-rect ColorRect running the step
## shader) and return [SubViewport, ShaderMaterial].
func _make_sim_viewport(nm: String) -> Array:
	var sub := SubViewport.new()
	sub.name = nm
	sub.size = Vector2i(resolution, resolution)
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	sub.disable_3d = true
	sub.transparent_bg = false
	# 16-bit float target - heights go negative, which an 8-bit target would clamp.
	sub.use_hdr_2d = true
	add_child(sub)

	var mat := ShaderMaterial.new()
	mat.shader = SIM_SHADER
	var rect := ColorRect.new()
	rect.name = "Step"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(resolution, resolution)
	rect.material = mat
	sub.add_child(rect)
	return [sub, mat]

func _process(_delta: float) -> void:
	if _sims.is_empty():
		return
	# Hold the reset pulse for one rendered frame, then release it (both viewports).
	var reset := _reset_countdown > 0
	for m in _sims:
		m.set_shader_parameter("u_reset", reset)
	if _reset_countdown > 0:
		_reset_countdown -= 1

func _request_reset() -> void:
	_reset_countdown = 1

# --- shader parameter pushes ------------------------------------------------
func _apply_wave() -> void:
	if _sims.is_empty():
		return
	var texel := Vector2(1.0 / float(resolution), 1.0 / float(resolution))
	for m in _sims:
		m.set_shader_parameter("u_texel", texel)
		m.set_shader_parameter("u_propagation", propagation)
		m.set_shader_parameter("u_damping", damping)
		m.set_shader_parameter("u_inject_amount", inject_amount)

func _apply_surface() -> void:
	if _disp_mat == null:
		return
	var tex: Texture2D = colormap.get_texture() if colormap else null
	_disp_mat.set_shader_parameter("u_use_colormap", tex != null)
	if tex:
		_disp_mat.set_shader_parameter("u_colormap", tex)
	_disp_mat.set_shader_parameter("u_texel", Vector2(1.0 / float(resolution), 1.0 / float(resolution)))
	_disp_mat.set_shader_parameter("u_size", size)
	_disp_mat.set_shader_parameter("u_height_scale", height_scale)
	_disp_mat.set_shader_parameter("u_base_color", base_color)
	_disp_mat.set_shader_parameter("u_color_range", color_range)
	_disp_mat.set_shader_parameter("u_brightness", brightness)
	_disp_mat.set_shader_parameter("u_roughness", surface_roughness)
	_disp_mat.set_shader_parameter("u_metallic", surface_metallic)
	_disp_mat.set_shader_parameter("u_rim_strength", rim_strength)
	_disp_mat.set_shader_parameter("u_rim_power", rim_power)
	_disp_mat.set_shader_parameter("u_rim_color", rim_color)

## Map each active influence onto the field's 0..1 UV space (via the quad-local X/Z,
## matching the display shader's VERTEX.xz/size + 0.5) and push it to both sim
## shaders. Signed strength drives push-up (attract) vs push-down (repel).
func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, _colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _sims.is_empty() or not is_inside_tree():
		return
	var n := mini(count, MAX_INFLUENCES)
	var uvs := PackedVector2Array()
	var rads := PackedFloat32Array()
	var strs := PackedFloat32Array()
	var inv_size := 1.0 / maxf(size, 0.0001)
	for i in MAX_INFLUENCES:
		if i < n:
			var lp := to_local(positions[i])
			uvs.append(Vector2(lp.x * inv_size + 0.5, lp.z * inv_size + 0.5))
			rads.append(radii[i] * inv_size)
			strs.append(strengths[i])
		else:
			uvs.append(Vector2(-1.0, -1.0))
			rads.append(0.0)
			strs.append(0.0)
	for m in _sims:
		m.set_shader_parameter("u_inject_count", n)
		m.set_shader_parameter("u_inject_pos", uvs)
		m.set_shader_parameter("u_inject_radius", rads)
		m.set_shader_parameter("u_inject_strength", strs)

# --- setters ----------------------------------------------------------------
func set_resolution(v: int) -> void:
	resolution = clampi(v, 64, 512)
	if _sub_a != null:
		var res := Vector2i(resolution, resolution)
		var rect_size := Vector2(resolution, resolution)
		for sub in [_sub_a, _sub_b]:
			sub.size = res
			(sub.get_child(0) as ColorRect).size = rect_size
		_apply_wave()
		_apply_surface()
		_request_reset()

func set_size(v: float) -> void:
	size = maxf(v, 0.1)
	if _plane != null:
		_plane.size = Vector2(size, size)
	_apply_surface()

func set_mesh_detail(v: int) -> void:
	mesh_detail = clampi(v, 16, 320)
	if _plane != null:
		_plane.subdivide_width = mesh_detail
		_plane.subdivide_depth = mesh_detail

func set_propagation(v: float) -> void:
	propagation = clampf(v, 0.05, 0.49)
	_apply_wave()

func set_damping(v: float) -> void:
	damping = v
	_apply_wave()

func set_inject_amount(v: float) -> void:
	inject_amount = v
	_apply_wave()

## Action button (schema `reset_action`): flatten the water. CompositionIO skips
## action props, so nothing is serialized - it just fires the reset pulse.
func reset_action() -> void:
	_request_reset()

func set_height_scale(v: float) -> void:
	height_scale = v
	_apply_surface()

func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply_surface):
		colormap.changed.disconnect(_apply_surface)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply_surface):
		colormap.changed.connect(_apply_surface)
	_apply_surface()

func set_color_range(v: float) -> void:
	color_range = v
	_apply_surface()

func set_brightness(v: float) -> void:
	brightness = v
	_apply_surface()

func set_surface_roughness(v: float) -> void:
	surface_roughness = v
	_apply_surface()

func set_surface_metallic(v: float) -> void:
	surface_metallic = v
	_apply_surface()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply_surface()

func set_rim_strength(v: float) -> void:
	rim_strength = v
	_apply_surface()

func set_rim_power(v: float) -> void:
	rim_power = v
	_apply_surface()

func set_rim_color(v: Color) -> void:
	rim_color = v
	_apply_surface()

## Schema consumed by the ParameterPanel. `reset_action` renders as a button.
func get_param_schema() -> Array:
	return [
		{"title": "Field", "props": [
			{"name": "resolution", "type": "int", "min": 64, "max": 512, "step": 16,
				"hint": "Simulation grid size (GPU - cheap; higher = finer ripples)"},
			{"name": "size", "type": "float", "min": 1.0, "max": 40.0, "step": 0.5, "unit": "m"},
			{"name": "mesh_detail", "type": "int", "min": 16, "max": 320, "step": 8,
				"hint": "Plane subdivisions (vertex displacement detail)"},
		]},
		{"title": "Wave", "props": [
			{"name": "propagation", "type": "float", "min": 0.05, "max": 0.49, "step": 0.01,
				"hint": "Wave speed² - stays below 0.5 for stability"},
			{"name": "damping", "type": "float", "min": 0.9, "max": 1.0, "step": 0.001,
				"hint": "How quickly ripples fade (1.0 = never)"},
		]},
		{"title": "Interaction", "props": [
			{"name": "inject_amount", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01,
				"hint": "How hard influences push the surface (up attract / down repel)"},
			{"name": "reset_action", "type": "action", "label": "Calm Water",
				"hint": "Flatten the water back to still"},
		]},
		{"title": "Surface", "props": [
			{"name": "height_scale", "type": "float", "min": 0.0, "max": 3.0, "step": 0.01,
				"hint": "Visible wave amplitude (world displacement per unit height)"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "color_range", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "surface_roughness", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "surface_metallic", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "base_color", "type": "color"},
		]},
		{"title": "Material Polish", "props": [
			{"name": "rim_strength", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01},
			{"name": "rim_power", "type": "float", "min": 0.5, "max": 8.0, "step": 0.1},
			{"name": "rim_color", "type": "color"},
		]},
	]

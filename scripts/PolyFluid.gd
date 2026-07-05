@tool
extends MeshInstance3D
## Interactive 2D reaction-diffusion "dye pool" (PolyFluid).
##
## A Gray-Scott reaction-diffusion field simulated on the GPU: two ping-pong
## SubViewports each run poly_fluid_sim.gdshader on a full-rect ColorRect, stepping
## the field every frame by reading the OTHER viewport's texture (Godot's Vulkan
## backend forbids a viewport reading its own render target, so a single self-feedback
## viewport isn't allowed). The whole simulation lives on the GPU with no per-frame
## CPU work beyond pushing uniforms. This node is a flat quad (poly_fluid.gdshader)
## that displays the field's dye channel through the shared GradientColormap.
## Influences hovering over the quad splat dye (attract, +strength) or erase it
## (repel, −strength), so you can smear / carve the living pattern with the cursor or
## a tracked hand — the classic "touch the wall and paint fluid" piece. The field is a
## torus (patterns wrap at the edges).
class_name PolyFluid

const SIM_SHADER := preload("res://shaders/poly_fluid_sim.gdshader")
const DISPLAY_SHADER := preload("res://shaders/poly_fluid.gdshader")
const MAX_INFLUENCES := 8

## Gray-Scott feed/kill presets — the famous pattern regimes.
const _PATTERNS := {
	0: Vector2(0.0545, 0.0620),  # Coral
	1: Vector2(0.0367, 0.0649),  # Mitosis
	2: Vector2(0.0290, 0.0570),  # Maze
	3: Vector2(0.0300, 0.0620),  # Spots
	4: Vector2(0.0780, 0.0610),  # Worms
}

enum Pattern { CORAL, MITOSIS, MAZE, SPOTS, WORMS }

@export_group("Field")
## Simulation grid resolution (cells per side). GPU cost is negligible; higher =
## finer patterns. Changing it re-seeds the field.
@export_range(64, 512, 16) var resolution: int = 256: set = set_resolution
## World size of the display quad (metres). The field is mapped across it.
@export_range(1.0, 30.0) var size: float = 6.0: set = set_size

@export_group("Reaction")
## Pattern preset — sets feed/kill to a known regime (Coral, Mitosis, Maze, ...).
## feed/kill can still be tuned afterward for in-between looks.
@export var pattern: Pattern = Pattern.CORAL: set = set_pattern
## Feed rate (F): how fast U is replenished.
@export_range(0.0, 0.1, 0.0005) var feed: float = 0.0545: set = set_feed
## Kill rate (k): how fast V is removed.
@export_range(0.0, 0.1, 0.0005) var kill: float = 0.062: set = set_kill
## U (substrate) diffusion rate.
@export_range(0.0, 1.5, 0.01) var diffusion_u: float = 1.0: set = set_diffusion_u
## V (dye) diffusion rate.
@export_range(0.0, 1.0, 0.01) var diffusion_v: float = 0.5: set = set_diffusion_v
## Evolution speed (Gray-Scott timestep). 1.0 is the stable default; lower slows the
## reaction, higher risks instability.
@export_range(0.1, 1.5, 0.01) var time_scale: float = 1.0: set = set_time_scale

@export_group("Interaction")
## How much dye each influence splats (or erases) per frame.
@export_range(0.0, 2.0, 0.01) var inject_amount: float = 0.9: set = set_inject_amount
## Radius (fraction of the field) of the central seed blob dropped on reset, so a
## pattern always grows even with no influence present.
@export_range(0.0, 0.3, 0.005) var seed_radius: float = 0.06: set = set_seed_radius

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
## Lifts the dye value into a visible range before the colormap.
@export_range(0.1, 8.0, 0.05) var dye_gain: float = 2.5: set = set_dye_gain
@export_range(0.0, 4.0) var brightness: float = 1.2: set = set_brightness
@export_range(0.0, 2.0) var contrast: float = 1.0: set = set_contrast
@export var posterize: bool = false: set = set_posterize
@export_range(1.0, 32.0) var posterize_steps: float = 5.0: set = set_posterize_steps
## Fallback color ramp base when no colormap is assigned (empty field color).
@export var base_color: Color = Color(0.02, 0.02, 0.05): set = set_base_color

# --- internal state --------------------------------------------------------
# Two SubViewports ping-pong the simulation: each frame each one steps by reading
# the OTHER's texture (Godot's Vulkan backend forbids a viewport reading its own
# render target, so a single self-feedback viewport isn't allowed). The display
# quad samples _sub_b, which is one substep ahead.
var _sub_a: SubViewport
var _sub_b: SubViewport
var _quad: QuadMesh
var _sims: Array[ShaderMaterial] = []   # [_sim_a, _sim_b], for uniform pushes to both
var _disp_mat: ShaderMaterial
## Frames left to hold the sim shader's reset pulse (1 = re-seed next render).
var _reset_countdown: int = 0

func _ready() -> void:
	_ensure_setup()
	_request_reset()
	set_process(true)

func _ensure_setup() -> void:
	if _sub_a != null:
		return
	# Two ping-pong SubViewports, each stepping the reaction-diffusion every frame.
	var a := _make_sim_viewport("FluidSimA")
	var b := _make_sim_viewport("FluidSimB")
	_sub_a = a[0]
	_sub_b = b[0]
	_sims = [a[1], b[1]]

	# Ping-pong feedback: each viewport's step shader reads the OTHER's texture
	# (never its own render target, which the RenderingDevice disallows).
	a[1].set_shader_parameter("u_state", _sub_b.get_texture())
	b[1].set_shader_parameter("u_state", _sub_a.get_texture())

	# Display quad shows the (one-substep-ahead) B state through the colormap.
	_quad = QuadMesh.new()
	_quad.size = Vector2(size, size)
	mesh = _quad
	_disp_mat = ShaderMaterial.new()
	_disp_mat.shader = DISPLAY_SHADER
	_disp_mat.set_shader_parameter("u_state", _sub_b.get_texture())
	material_override = _disp_mat

	if colormap == null:
		set_colormap(GradientColormap.create(GradientColormap.Preset.MAGMA))
	_apply_reaction()
	_apply_color()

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
	# 16-bit float render target — 8-bit precision makes Gray-Scott band and stall.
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
func _apply_reaction() -> void:
	if _sims.is_empty():
		return
	var texel := Vector2(1.0 / float(resolution), 1.0 / float(resolution))
	for m in _sims:
		m.set_shader_parameter("u_texel", texel)
		m.set_shader_parameter("u_feed", feed)
		m.set_shader_parameter("u_kill", kill)
		m.set_shader_parameter("u_du", diffusion_u)
		m.set_shader_parameter("u_dv", diffusion_v)
		m.set_shader_parameter("u_dt", time_scale)
		m.set_shader_parameter("u_inject_amount", inject_amount)
		m.set_shader_parameter("u_seed_radius", seed_radius)

func _apply_color() -> void:
	if _disp_mat == null:
		return
	var tex: Texture2D = colormap.get_texture() if colormap else null
	_disp_mat.set_shader_parameter("u_use_colormap", tex != null)
	if tex:
		_disp_mat.set_shader_parameter("u_colormap", tex)
	_disp_mat.set_shader_parameter("u_base_color", base_color)
	_disp_mat.set_shader_parameter("u_brightness", brightness)
	_disp_mat.set_shader_parameter("u_contrast", contrast)
	_disp_mat.set_shader_parameter("u_posterize", posterize)
	_disp_mat.set_shader_parameter("u_posterize_steps", posterize_steps)
	_disp_mat.set_shader_parameter("u_gain", dye_gain)
	_disp_mat.set_shader_parameter("u_size", size)

## Map each active influence onto the field's 0..1 UV space (via the quad-local
## position, matching the display shader's VERTEX.xy/size + 0.5) and push it to the
## sim shader for splatting. Signed strength drives add (attract) vs erase (repel).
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
			uvs.append(Vector2(lp.x * inv_size + 0.5, lp.y * inv_size + 0.5))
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
		_apply_reaction()
		_request_reset()

func set_size(v: float) -> void:
	size = maxf(v, 0.1)
	if _quad != null:
		_quad.size = Vector2(size, size)
	if _disp_mat != null:
		_disp_mat.set_shader_parameter("u_size", size)

func set_pattern(v: Pattern) -> void:
	pattern = v
	if _PATTERNS.has(int(v)):
		var fk: Vector2 = _PATTERNS[int(v)]
		feed = fk.x
		kill = fk.y
	_apply_reaction()

func set_feed(v: float) -> void:
	feed = v
	_apply_reaction()

func set_kill(v: float) -> void:
	kill = v
	_apply_reaction()

func set_diffusion_u(v: float) -> void:
	diffusion_u = v
	_apply_reaction()

func set_diffusion_v(v: float) -> void:
	diffusion_v = v
	_apply_reaction()

func set_time_scale(v: float) -> void:
	time_scale = v
	_apply_reaction()

func set_inject_amount(v: float) -> void:
	inject_amount = v
	_apply_reaction()

func set_seed_radius(v: float) -> void:
	seed_radius = v
	_apply_reaction()

## Action button (schema `reset_field`): re-seed the field. CompositionIO skips
## action props, so nothing is serialized — it just fires the reset pulse.
func reset_field() -> void:
	_request_reset()

func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply_color):
		colormap.changed.disconnect(_apply_color)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply_color):
		colormap.changed.connect(_apply_color)
	_apply_color()

func set_dye_gain(v: float) -> void:
	dye_gain = v
	_apply_color()

func set_brightness(v: float) -> void:
	brightness = v
	_apply_color()

func set_contrast(v: float) -> void:
	contrast = v
	_apply_color()

func set_posterize(v: bool) -> void:
	posterize = v
	_apply_color()

func set_posterize_steps(v: float) -> void:
	posterize_steps = v
	_apply_color()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply_color()

## Schema consumed by the ParameterPanel. `reset_field` renders as an action button.
func get_param_schema() -> Array:
	return [
		{"title": "Field", "props": [
			{"name": "resolution", "type": "int", "min": 64, "max": 512, "step": 16,
				"hint": "Simulation grid size (GPU — cheap; higher = finer patterns)"},
			{"name": "size", "type": "float", "min": 1.0, "max": 30.0, "step": 0.5, "unit": "m"},
		]},
		{"title": "Reaction", "props": [
			{"name": "pattern", "type": "enum", "options": ["Coral", "Mitosis", "Maze", "Spots", "Worms"]},
			{"name": "feed", "type": "float", "min": 0.0, "max": 0.1, "step": 0.0005},
			{"name": "kill", "type": "float", "min": 0.0, "max": 0.1, "step": 0.0005},
			{"name": "diffusion_u", "type": "float", "min": 0.0, "max": 1.5, "step": 0.01},
			{"name": "diffusion_v", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "time_scale", "type": "float", "min": 0.1, "max": 1.5, "step": 0.01},
		]},
		{"title": "Interaction", "props": [
			{"name": "inject_amount", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01,
				"hint": "Dye added (attract influence) or erased (repel) per frame"},
			{"name": "seed_radius", "type": "float", "min": 0.0, "max": 0.3, "step": 0.005},
			{"name": "reset_field", "type": "action", "label": "Reset Field",
				"hint": "Clear and re-seed the reaction-diffusion field"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "dye_gain", "type": "float", "min": 0.1, "max": 8.0, "step": 0.05},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "contrast", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05},
			{"name": "posterize", "type": "bool"},
			{"name": "posterize_steps", "type": "float", "min": 1.0, "max": 32.0, "step": 1.0},
			{"name": "base_color", "type": "color"},
		]},
	]

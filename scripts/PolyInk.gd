@tool
extends MeshInstance3D
## Interactive flowing ink (PolyInk).
##
## A real 2D incompressible fluid: moving influences drag the fluid with them and
## trail coloured ink, which curls, folds and mixes as the flow carries it. (PolyFluid
## is reaction-diffusion - its patterns grow but never flow.)
##
## Everything runs on the GPU as a chain of SubViewports, each a full-rect ColorRect
## with one shader. Godot draws sibling viewports in tree order, so one step is:
##   velocity (advect + forces) -> pressure x N -> project -> dye
## The two dye viewports take turns, one per step, which avoids an extra resample
## (= blur). The only CPU work is turning influences into "brushes".
##
## Attract influences lay down ink; repel influences blow it away and wash it off.
## With nobody interacting, `idle_stir` keeps slow automatic brushes going.
class_name PolyInk

const VELOCITY_SHADER := preload("res://shaders/poly_ink_velocity.gdshader")
const PRESSURE_SHADER := preload("res://shaders/poly_ink_pressure.gdshader")
const PROJECT_SHADER := preload("res://shaders/poly_ink_project.gdshader")
const DYE_SHADER := preload("res://shaders/poly_ink_dye.gdshader")
const DISPLAY_SHADER := preload("res://shaders/poly_ink.gdshader")

const MAX_INFLUENCES := 8
const IDLE_BRUSHES := 3
## Array size in the velocity and dye shaders.
const MAX_BRUSHES := MAX_INFLUENCES + IDLE_BRUSHES
## Shortest step: displays faster than 60 Hz skip frames instead of doing extra work.
const MIN_STEP := 1.0 / 60.0
## Longest step, so a hitch doesn't fling the ink. Below 20 fps the flow slows down.
const MAX_STEP := 1.0 / 20.0
## Seconds without a moving influence before the idle brushes fade in.
const IDLE_DELAY := 3.0
## Fastest brush, in field heights per second.
const MAX_BRUSH_SPEED := 5.0
## A jump longer than this (field heights) in one step is a teleport, not a stroke.
const MAX_STROKE := 0.6

enum InkColor { COLORMAP_CYCLE, INFLUENCE_COLOR }

@export_group("Field")
@export_range(1.0, 30.0) var width: float = 10.0: set = set_width
@export_range(1.0, 30.0) var height: float = 6.0: set = set_height
## Flow grid cells along the height.
@export_range(64, 384, 16) var flow_resolution: int = 192: set = set_flow_resolution
## Ink texture pixels along the height.
@export_range(128, 1440, 16) var ink_resolution: int = 768: set = set_ink_resolution
## Pressure passes per step (two solver iterations each).
@export_range(2, 40) var pressure_passes: int = 20: set = set_pressure_passes

@export_group("Flow")
@export_range(0.1, 2.0, 0.01) var time_scale: float = 1.0
@export_range(0.0, 1.0, 0.01) var swirl: float = 0.18
@export_range(0.0, 4.0, 0.01) var drag: float = 0.25
## How strongly a moving influence drags the fluid.
@export_range(0.0, 3.0, 0.01) var push: float = 1.0

@export_group("Ink")
@export_range(0.0, 1.0, 0.01) var ink_amount: float = 0.6
## Ink a motionless influence still releases, as a fraction of ink_amount.
@export_range(0.0, 1.0, 0.01) var still_ink: float = 0.1
@export_range(0.0, 2.0, 0.01) var fade: float = 0.3
@export_range(0.1, 2.0, 0.01) var brush_size: float = 0.45
@export_range(0.0, 1.0, 0.01) var idle_stir: float = 0.6

@export_group("Color")
@export var ink_color: InkColor = InkColor.COLORMAP_CYCLE
@export var colormap: GradientColormap
@export_range(0.0, 1.0, 0.01) var cycle_speed: float = 0.15
@export var base_color: Color = Color(0.02, 0.02, 0.05): set = set_base_color
@export_range(0.0, 4.0) var brightness: float = 1.2: set = set_brightness
@export_range(0.0, 2.0) var contrast: float = 1.0: set = set_contrast
@export_range(0.0, 1.0) var relief: float = 0.3: set = set_relief

# --- internal state --------------------------------------------------------
var _quad: QuadMesh
var _disp_mat: ShaderMaterial
var _flow_subs: Array[SubViewport] = []   # velocity, pressure..., project
var _dye_subs: Array[SubViewport] = []    # A, B - take turns
var _velocity_mat: ShaderMaterial
var _dye_mats: Array[ShaderMaterial] = []
var _all_mats: Array[ShaderMaterial] = []
var _dye_index := 0
var _reset_steps := 0
var _elapsed := 0.0
var _time := 0.0
var _still_time := IDLE_DELAY
var _idle_level := 0.0

# Latest influences (from set_influences) and where each was at the last step.
var _count := 0
var _points := PackedVector2Array()
var _radii := PackedFloat32Array()
var _strengths := PackedFloat32Array()
var _colors := PackedVector3Array()
var _prev_points := PackedVector2Array()
var _prev_idle := PackedVector2Array()

func _ready() -> void:
	_quad = QuadMesh.new()
	mesh = _quad
	_disp_mat = ShaderMaterial.new()
	_disp_mat.shader = DISPLAY_SHADER
	material_override = _disp_mat
	if colormap == null:
		colormap = GradientColormap.create(GradientColormap.Preset.RAINBOW)
	_build_chain()
	_apply_size()
	_apply_color()

# --- simulation chain -------------------------------------------------------
## (Re)build every viewport. Tree order is draw order, so the order here matters.
func _build_chain() -> void:
	for sub in _flow_subs + _dye_subs:
		remove_child(sub)
		sub.queue_free()
	_flow_subs.clear()
	_dye_subs.clear()
	_dye_mats.clear()
	_all_mats.clear()

	_velocity_mat = _add_pass("Velocity", VELOCITY_SHADER, _flow_subs)
	var pressure_mats: Array[ShaderMaterial] = []
	for i in pressure_passes + 1:   # the extra first link only measures divergence
		pressure_mats.append(_add_pass("Pressure%d" % i, PRESSURE_SHADER, _flow_subs))
	var project_mat := _add_pass("Project", PROJECT_SHADER, _flow_subs)
	for i in 2:
		_dye_mats.append(_add_pass("Dye%d" % i, DYE_SHADER, _dye_subs))

	var raw_velocity := _flow_subs[0].get_texture()
	var last_pressure := _flow_subs[_flow_subs.size() - 2].get_texture()
	var velocity := _flow_subs[_flow_subs.size() - 1].get_texture()

	_velocity_mat.set_shader_parameter("u_velocity", velocity)
	for i in pressure_mats.size():
		# Link i sits at _flow_subs[i + 1], so _flow_subs[i] is the link before it.
		var source := last_pressure if i == 0 else _flow_subs[i].get_texture()
		pressure_mats[i].set_shader_parameter("u_pressure", source)
		pressure_mats[i].set_shader_parameter("u_first", i == 0)
		if i == 0:
			pressure_mats[i].set_shader_parameter("u_velocity", raw_velocity)
	project_mat.set_shader_parameter("u_velocity", raw_velocity)
	project_mat.set_shader_parameter("u_pressure", last_pressure)
	for i in 2:
		_dye_mats[i].set_shader_parameter("u_dye", _dye_subs[1 - i].get_texture())
		_dye_mats[i].set_shader_parameter("u_velocity", velocity)
	_disp_mat.set_shader_parameter("u_dye_a", _dye_subs[0].get_texture())
	_disp_mat.set_shader_parameter("u_dye_b", _dye_subs[1].get_texture())
	_apply_resolution()

func _add_pass(nm: String, shader: Shader, list: Array[SubViewport]) -> ShaderMaterial:
	var sub := SubViewport.new()
	sub.name = nm
	sub.disable_3d = true
	sub.use_hdr_2d = true       # signed float targets: velocity and pressure go negative
	sub.transparent_bg = true   # keep the alpha channel - it holds ink coverage
	sub.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	sub.render_target_update_mode = SubViewport.UPDATE_DISABLED   # stepped by hand
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	sub.add_child(rect)
	add_child(sub)
	list.append(sub)
	_all_mats.append(mat)
	return mat

## Size the grids to the field's aspect ratio (square cells) and start clean.
func _apply_resolution() -> void:
	if _flow_subs.is_empty():
		return
	var flow := Vector2i(maxi(roundi(flow_resolution * _aspect()), 16), flow_resolution)
	var dye := Vector2i(clampi(roundi(ink_resolution * _aspect()), 16, 4096), ink_resolution)
	if _flow_subs[0].size == flow and _dye_subs[0].size == dye and _reset_steps == 0:
		return
	for sub in _flow_subs:
		_resize(sub, flow)
	for sub in _dye_subs:
		_resize(sub, dye)
	for m in _all_mats:
		m.set_shader_parameter("u_texel", Vector2.ONE / Vector2(flow))
	_disp_mat.set_shader_parameter("u_dye_texel", Vector2.ONE / Vector2(dye))
	clear_ink()

func _resize(sub: SubViewport, px: Vector2i) -> void:
	sub.size = px
	(sub.get_child(0) as ColorRect).size = Vector2(px)

func _process(delta: float) -> void:
	if _flow_subs.is_empty() or not is_visible_in_tree():
		return
	_elapsed += delta
	# Small tolerance so a 60 Hz display steps on every frame despite timer jitter.
	if _elapsed < MIN_STEP - 0.002:
		return
	_step(minf(_elapsed, MAX_STEP))
	_elapsed = 0.0

## Advance the fluid by `real_dt` seconds of wall-clock time.
func _step(real_dt: float) -> void:
	var dt := real_dt * time_scale
	_time += dt
	_push_brushes(real_dt)
	var reset := _reset_steps > 0
	_reset_steps = maxi(_reset_steps - 1, 0)
	for m in _all_mats:
		m.set_shader_parameter("u_reset", reset)
		m.set_shader_parameter("u_aspect", _aspect())
		m.set_shader_parameter("u_dt", dt)
	_velocity_mat.set_shader_parameter("u_drag", drag)
	_velocity_mat.set_shader_parameter("u_swirl", swirl)

	_dye_index = 1 - _dye_index
	_dye_mats[_dye_index].set_shader_parameter("u_fade", fade)
	for sub in _flow_subs:
		sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	_dye_subs[_dye_index].render_target_update_mode = SubViewport.UPDATE_ONCE
	_disp_mat.set_shader_parameter("u_show_b", _dye_index == 1)

# --- brushes ----------------------------------------------------------------
## Turn influences (and the idle stirrers) into brush strokes for this step.
func _push_brushes(real_dt: float) -> void:
	var paths := PackedVector4Array()
	var motions := PackedVector4Array()
	var inks := PackedVector4Array()

	# Slots are matched by index, so when the count changes nobody has a valid past.
	var has_past := _prev_points.size() == _count
	var moved := false
	for i in _count:
		var now := _points[i]
		var before := _prev_points[i] if has_past else now
		if before.distance_to(now) > MAX_STROKE:
			before = now
		var speed := before.distance_to(now) / real_dt
		moved = moved or speed > 0.02
		var flow_rate := maxf(still_ink, smoothstep(0.0, 0.5, speed))
		var weight := clampf(_strengths[i] * 0.5, -1.0, 1.0)
		var col := _ink_for(i, Color(_colors[i].x, _colors[i].y, _colors[i].z))
		_add_brush(paths, motions, inks, before, now, _radii[i] * brush_size,
				weight, col, ink_amount * flow_rate * absf(weight), real_dt)
	_prev_points = _points.slice(0, _count)

	_still_time = 0.0 if moved else _still_time + real_dt
	var idle_target := idle_stir if _still_time >= IDLE_DELAY else 0.0
	_idle_level = move_toward(_idle_level, idle_target, real_dt * 0.5)
	var idle_now := PackedVector2Array()
	for i in IDLE_BRUSHES:
		var a := _time * (0.55 + 0.13 * i) + i * TAU / IDLE_BRUSHES
		idle_now.append(Vector2(_aspect() * (0.5 + 0.36 * sin(a)),
				0.5 + 0.34 * sin(a * 1.37 + i * 1.9)))
		if _idle_level > 0.0 and _prev_idle.size() == IDLE_BRUSHES:
			_add_brush(paths, motions, inks, _prev_idle[i], idle_now[i], 0.09,
					_idle_level, _ink_for(i, Color.from_hsv(i / 3.0, 0.7, 1.0)),
					ink_amount * _idle_level * 0.5, real_dt)
	_prev_idle = idle_now

	var n := paths.size()
	paths.resize(MAX_BRUSHES)
	motions.resize(MAX_BRUSHES)
	inks.resize(MAX_BRUSHES)
	for m: ShaderMaterial in [_velocity_mat] + _dye_mats:
		m.set_shader_parameter("u_brush_count", n)
		m.set_shader_parameter("u_brush_path", paths)
		m.set_shader_parameter("u_brush_motion", motions)
	for m in _dye_mats:
		m.set_shader_parameter("u_brush_ink", inks)

func _add_brush(paths: PackedVector4Array, motions: PackedVector4Array,
		inks: PackedVector4Array, before: Vector2, now: Vector2, radius: float,
		weight: float, col: Color, ink: float, real_dt: float) -> void:
	var vel := ((now - before) / real_dt * push).limit_length(MAX_BRUSH_SPEED)
	var linear := col.srgb_to_linear()   # the dye is stored and displayed linear
	# ink is per 1/60 s; convert so coverage builds up equally at any frame rate.
	ink = 1.0 - pow(1.0 - clampf(ink, 0.0, 1.0), real_dt * 60.0)
	paths.append(Vector4(before.x, before.y, now.x, now.y))
	motions.append(Vector4(vel.x, vel.y, radius, weight))
	inks.append(Vector4(linear.r, linear.g, linear.b, ink))

func _ink_for(slot: int, own: Color) -> Color:
	if ink_color == InkColor.INFLUENCE_COLOR or colormap == null or colormap.gradient == null:
		return own
	# Sweep the colormap back and forth (most don't loop), each brush offset.
	return colormap.gradient.sample(pingpong(_time * cycle_speed + slot * 0.382, 1.0))

func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	if not is_inside_tree():
		return
	_count = mini(count, MAX_INFLUENCES)
	_points.resize(_count)
	for i in _count:
		_points[i] = _to_field(positions[i])
	_radii = radii.duplicate()
	for i in _radii.size():
		_radii[i] /= height
	_strengths = strengths
	_colors = colors

## World position -> field "height space" (x 0..aspect, y 0..1).
func _to_field(world: Vector3) -> Vector2:
	var p := to_local(world)
	return Vector2(p.x / height + 0.5 * _aspect(), p.y / height + 0.5)

func _aspect() -> float:
	return width / height

# --- setters ----------------------------------------------------------------
func set_width(v: float) -> void:
	width = maxf(v, 0.1)
	_apply_size()
	_apply_resolution()

func set_height(v: float) -> void:
	height = maxf(v, 0.1)
	_apply_size()
	_apply_resolution()

func set_flow_resolution(v: int) -> void:
	flow_resolution = clampi(v, 64, 384)
	_apply_resolution()

func set_ink_resolution(v: int) -> void:
	ink_resolution = clampi(v, 128, 1440)
	_apply_resolution()

func set_pressure_passes(v: int) -> void:
	v = clampi(v, 2, 40)
	if v == pressure_passes:
		return
	pressure_passes = v
	if not _flow_subs.is_empty():
		_build_chain()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply_color()

func set_brightness(v: float) -> void:
	brightness = v
	_apply_color()

func set_contrast(v: float) -> void:
	contrast = v
	_apply_color()

func set_relief(v: float) -> void:
	relief = v
	_apply_color()

## Action button: wipe the ink and still the fluid. Held for two steps so both dye
## viewports are cleared.
func clear_ink() -> void:
	_reset_steps = 2

func _apply_size() -> void:
	if _quad == null:
		return
	_quad.size = Vector2(width, height)
	_disp_mat.set_shader_parameter("u_size", _quad.size)

func _apply_color() -> void:
	if _disp_mat == null:
		return
	_disp_mat.set_shader_parameter("u_base_color", base_color)
	_disp_mat.set_shader_parameter("u_brightness", brightness)
	_disp_mat.set_shader_parameter("u_contrast", contrast)
	_disp_mat.set_shader_parameter("u_relief", relief)

func get_param_schema() -> Array:
	return [
		{"title": "Field", "props": [
			{"name": "width", "type": "float", "min": 1.0, "max": 30.0, "step": 0.1, "unit": "m",
				"hint": "Match the wall's aspect ratio to fill it. Resizing clears the ink"},
			{"name": "height", "type": "float", "min": 1.0, "max": 30.0, "step": 0.1, "unit": "m"},
			{"name": "flow_resolution", "type": "int", "min": 64, "max": 384, "step": 16,
				"hint": "Flow grid cells along the height. Higher = finer swirls, more GPU"},
			{"name": "ink_resolution", "type": "int", "min": 128, "max": 1440, "step": 16, "unit": "px",
				"hint": "Ink sharpness (pixels along the height). Lower this first if FPS drops"},
			{"name": "pressure_passes", "type": "int", "min": 2, "max": 40, "step": 1,
				"hint": "Solver accuracy. Higher = livelier, more fluid motion, more GPU"},
		]},
		{"title": "Flow", "props": [
			{"name": "time_scale", "type": "float", "min": 0.1, "max": 2.0, "step": 0.01},
			{"name": "swirl", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Strengthens small eddies so strokes curl up. Above ~0.3 stroke edges turn ragged"},
			{"name": "drag", "type": "float", "min": 0.0, "max": 4.0, "step": 0.01,
				"hint": "How quickly the flow settles"},
			{"name": "push", "type": "float", "min": 0.0, "max": 3.0, "step": 0.01,
				"hint": "How strongly a moving influence drags the fluid along"},
		]},
		{"title": "Ink", "props": [
			{"name": "ink_amount", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "still_ink", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Ink released by an influence that isn't moving"},
			{"name": "fade", "type": "float", "min": 0.0, "max": 2.0, "step": 0.01,
				"hint": "How quickly ink disappears (0 = never)"},
			{"name": "brush_size", "type": "float", "min": 0.1, "max": 2.0, "step": 0.01,
				"hint": "Stroke width relative to the influence radius"},
			{"name": "idle_stir", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Automatic stirring when nothing has moved for a few seconds (0 = off)"},
			{"name": "clear_ink", "type": "action", "label": "Clear Ink",
				"hint": "Wipe the ink and still the fluid"},
		]},
		{"title": "Color", "props": [
			{"name": "ink_color", "type": "enum", "options": ["Colormap Cycle", "Influence Color"]},
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "cycle_speed", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How fast new ink moves through the colormap"},
			{"name": "base_color", "type": "color"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "contrast", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05},
			{"name": "relief", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Wet, raised look along ink edges"},
		]},
	]

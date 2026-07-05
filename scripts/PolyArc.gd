@tool
extends MeshInstance3D
## Lightning arcs between influences (PolyArc).
##
## Draws a crackling, jagged bolt between every pair of active influences (optionally
## only those within max_distance) - so two tracked hands, or a static anchor and a
## follow-mouse cursor, get a lightning arc that leaps between them. Each bolt is a
## fractal-displaced polyline (midpoints pushed perpendicular to the line by jitter,
## strongest in the middle) with optional forking branches, rebuilt every frame as one
## camera-facing ImmediateMesh (like PolyTrails / PolyPlexus). The random displacement
## is reseeded at flicker_hz, so the bolt holds its shape briefly then snaps to a new
## one - the electric crackle - while its endpoints still track the live influence
## positions each frame. Colored through the shared GradientColormap; poly_arc.gdshader
## adds the influence tint (the bolt glows toward its endpoint colors) and blooms when
## brightness > 1. Needs >= 2 active influences to draw anything.
class_name PolyArc

const ARC_SHADER := preload("res://shaders/poly_arc.gdshader")
const MAX_INFLUENCES := 8

@export_group("Bolts")
## Only arc pairs of influences closer than this (0 = arc every pair).
@export_range(0.0, 40.0) var max_distance: float = 0.0
## Points along each bolt - more = finer zigzag.
@export_range(4, 64) var segments: int = 20
## Perpendicular displacement of the bolt midline, as a fraction of the bolt length
## (0 = a straight beam).
@export_range(0.0, 1.0) var jitter: float = 0.33
## Ribbon width of the bolt (world units).
@export_range(0.005, 0.5) var width: float = 0.04
## How many times per second the bolt re-randomizes its shape (the crackle rate).
@export_range(1.0, 60.0) var flicker_hz: float = 26.0
## How much the brightness flickers frame to frame (0 = steady).
@export_range(0.0, 1.0) var flicker: float = 0.4
## Forking side-branches per bolt (0 = none).
@export_range(0, 8) var branches: int = 2
## Branch length as a fraction of the parent bolt length.
@export_range(0.0, 1.0) var branch_length: float = 0.45
## Base seed for the displacement RNG (combined with the flicker window each frame).
@warning_ignore("shadowed_global_identifier")  # "seed" is also a built-in; kept for the serialized param name
@export var seed: int = 0

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
## Overall brightness; push above 1 to bloom (the lightning glow).
@export_range(0.0, 6.0) var brightness: float = 2.2: set = set_brightness
## Master opacity.
@export_range(0.0, 1.0) var opacity: float = 0.95: set = set_opacity
## Fallback color when no colormap is assigned.
@export var base_color: Color = Color(0.6, 0.8, 1.0): set = set_base_color
## How strongly bolts adopt the color of their endpoint influences.
@export_range(0.0, 1.0) var influence_tint: float = 0.6: set = set_influence_tint

# --- internal state --------------------------------------------------------
var _mesh: ImmediateMesh
var _mat: ShaderMaterial

# Influence data cached from the last set_influences() push (positions padded to
# MAX_INFLUENCES; _infl_count is the live count of arc endpoints).
var _infl_count: int = 0
var _infl_pos: PackedVector3Array = PackedVector3Array()

func _ready() -> void:
	_ensure_setup()
	set_process(true)

func _ensure_setup() -> void:
	if _mesh == null:
		_mesh = ImmediateMesh.new()
		mesh = _mesh
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = ARC_SHADER
		material_override = _mat
	if colormap == null:
		set_colormap(GradientColormap.create(GradientColormap.Preset.ICE))
	_apply_color()

func _process(_delta: float) -> void:
	_rebuild_mesh()

# --- per-frame rebuild ------------------------------------------------------
## Rebuild all bolts into one ImmediateMesh. The displacement RNG is reseeded from the
## current flicker window (so the shape is stable within a window, then snaps), and a
## per-window brightness flicker is pushed to the shader. Endpoints read the live
## influence positions each frame, so bolts track moving influences smoothly.
func _rebuild_mesh() -> void:
	if _mesh == null:
		return
	_mesh.clear_surfaces()
	if _infl_count < 2:
		return  # nothing to arc between

	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cam_pos := cam.global_position if cam else global_position + Vector3(0, 0, 10)

	var rng := RandomNumberGenerator.new()
	var window := int(float(Time.get_ticks_msec()) / 1000.0 * maxf(flicker_hz, 0.001))
	rng.seed = hash([seed, window])

	# Per-window brightness flicker (drawn first so the bolt RNG stream stays stable).
	if _mat:
		var flick := 1.0 - flicker + flicker * rng.randf()
		_mat.set_shader_parameter("u_brightness", brightness * flick)

	var began := false
	for i in _infl_count:
		for j in range(i + 1, _infl_count):
			var a := _infl_pos[i]
			var b := _infl_pos[j]
			if max_distance > 0.0 and a.distance_to(b) > max_distance:
				continue
			if not began:
				_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				began = true
			_emit_bolt(a, b, cam_pos, rng)
	if began:
		_mesh.surface_end()

## One lightning bolt from a to b: a jagged midline (midpoints pushed perpendicular by
## jitter, strongest mid-span) plus `branches` forks off random points.
func _emit_bolt(a: Vector3, b: Vector3, cam_pos: Vector3, rng: RandomNumberGenerator) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.0001:
		return
	dir /= length
	# A stable perpendicular basis for the displacement plane.
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var pu := dir.cross(up).normalized()
	var pv := dir.cross(pu).normalized()

	var pts := PackedVector3Array()
	pts.append(a)
	for k in range(1, segments):
		var t := float(k) / float(segments)
		var bell := sin(t * PI)                          # 0 at ends, 1 mid-span
		var ang := rng.randf() * TAU
		var r := rng.randf() * jitter * length * 0.5 * bell
		pts.append(a + dir * (length * t) + (pu * cos(ang) + pv * sin(ang)) * r)
	pts.append(b)
	_emit_path(pts, cam_pos, width, 0.0, 1.0)

	# Forking branches from random points along the bolt.
	for _br in branches:
		var si := rng.randi_range(1, segments - 1)
		var base := pts[si]
		var bt := float(si) / float(segments)
		var bang := rng.randf() * TAU
		var bdir := (dir + (pu * cos(bang) + pv * sin(bang)) * 1.2).normalized()
		var blen := branch_length * length * rng.randf_range(0.4, 1.0)
		var bsegs := maxi(segments / 2, 3)
		var bpts := PackedVector3Array()
		bpts.append(base)
		for k in range(1, bsegs + 1):
			var tt := float(k) / float(bsegs)
			var btaper := sin(tt * PI) * 0.6 + (1.0 - tt) * 0.4   # taper toward the tip
			var a2 := rng.randf() * TAU
			var r2 := rng.randf() * jitter * blen * 0.5 * btaper
			bpts.append(base + bdir * (blen * tt) + (pu * cos(a2) + pv * sin(a2)) * r2)
		_emit_path(bpts, cam_pos, width * 0.6, bt, minf(bt + 0.3, 1.0))

## Emit a camera-facing ribbon along a polyline, interpolating the color param t0->t1.
func _emit_path(pts: PackedVector3Array, cam_pos: Vector3, w: float, t0: float, t1: float) -> void:
	var n := pts.size()
	if n < 2:
		return
	for s in n - 1:
		var ta := lerpf(t0, t1, float(s) / float(n - 1))
		var tb := lerpf(t0, t1, float(s + 1) / float(n - 1))
		_emit_seg(pts[s], pts[s + 1], cam_pos, w, ta, tb)

## A flat, camera-facing quad from pa->pb of width `w`, carrying color params ta/tb
## (UV.x) at full alpha (UV.y = 1).
func _emit_seg(pa: Vector3, pb: Vector3, cam_pos: Vector3, w: float, ta: float, tb: float) -> void:
	var seg := pb - pa
	if seg.length() < 0.0001:
		return
	var to_cam := cam_pos - pa
	var side := seg.cross(to_cam)
	if side.length() < 0.0001:
		side = seg.cross(Vector3.UP)
		if side.length() < 0.0001:
			side = Vector3.RIGHT
	side = side.normalized() * (w * 0.5)
	var la := to_local(pa)
	var lb := to_local(pb)
	var lsa := to_local(pa + side) - la
	var lsb := to_local(pb + side) - lb
	var al := la + lsa
	var ar := la - lsa
	var bl := lb + lsb
	var br := lb - lsb
	_emit_tri(al, ar, br, ta, ta, tb)
	_emit_tri(al, br, bl, ta, tb, tb)

func _emit_tri(a: Vector3, b: Vector3, c: Vector3, ta: float, tb: float, tc: float) -> void:
	_mesh.surface_set_uv(Vector2(ta, 1.0))
	_mesh.surface_add_vertex(a)
	_mesh.surface_set_uv(Vector2(tb, 1.0))
	_mesh.surface_add_vertex(b)
	_mesh.surface_set_uv(Vector2(tc, 1.0))
	_mesh.surface_add_vertex(c)

# --- shader params ----------------------------------------------------------
func _apply_color() -> void:
	if _mat == null:
		return
	var tex: Texture2D = colormap.get_texture() if colormap else null
	_mat.set_shader_parameter("u_use_colormap", tex != null)
	if tex:
		_mat.set_shader_parameter("u_colormap", tex)
	_mat.set_shader_parameter("u_base_color", base_color)
	_mat.set_shader_parameter("u_brightness", brightness)
	_mat.set_shader_parameter("u_opacity", opacity)
	_mat.set_shader_parameter("u_influence_tint", influence_tint)

## Cache influence positions (bolt endpoints) and push them to the shader for the tint
## - same fixed-size (MAX_INFLUENCES) convention as the mesh / plexus / trails shaders.
func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	_infl_count = count
	_infl_pos = positions
	if _mat == null:
		return
	_mat.set_shader_parameter("u_influence_count", count)
	_mat.set_shader_parameter("u_influence_pos", positions)
	_mat.set_shader_parameter("u_influence_radius", radii)
	_mat.set_shader_parameter("u_influence_strength", strengths)
	_mat.set_shader_parameter("u_influence_color", colors)

# --- setters (color params push to the shader; geometry is rebuilt each frame) -----
func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply_color):
		colormap.changed.disconnect(_apply_color)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply_color):
		colormap.changed.connect(_apply_color)
	_apply_color()

func set_brightness(v: float) -> void:
	brightness = v
	_apply_color()

func set_opacity(v: float) -> void:
	opacity = v
	_apply_color()

func set_base_color(v: Color) -> void:
	base_color = v
	_apply_color()

func set_influence_tint(v: float) -> void:
	influence_tint = v
	_apply_color()

## Schema consumed by the ParameterPanel.
func get_param_schema() -> Array:
	return [
		{"title": "Bolts", "props": [
			{"name": "max_distance", "type": "float", "min": 0.0, "max": 40.0, "step": 0.5, "unit": "m",
				"hint": "Only arc influence pairs closer than this (0 = every pair)"},
			{"name": "segments", "type": "int", "min": 4, "max": 64, "step": 1},
			{"name": "jitter", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Zigzag amount (fraction of bolt length; 0 = straight beam)"},
			{"name": "width", "type": "float", "min": 0.005, "max": 0.5, "step": 0.005, "unit": "m"},
			{"name": "flicker_hz", "type": "float", "min": 1.0, "max": 60.0, "step": 1.0, "unit": "Hz",
				"hint": "How fast the bolt re-randomizes (crackle rate)"},
			{"name": "flicker", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Brightness flicker amount"},
			{"name": "branches", "type": "int", "min": 0, "max": 8, "step": 1},
			{"name": "branch_length", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "seed", "type": "int", "min": 0, "max": 9999, "step": 1},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05},
			{"name": "opacity", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "base_color", "type": "color"},
			{"name": "influence_tint", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
		]},
	]

@tool
extends MeshInstance3D
## Constellation / "plexus" network visualization (PolyPlexus).
##
## A cloud of `node_count` points drifts through a curl-noise flow field inside a
## sphere of radius `extent`; every frame `_rebuild_mesh()` draws a glowing line
## between each pair of nodes closer than `link_distance` (fading with distance)
## plus a small dot at each node, all as one camera-facing ImmediateMesh — the
## classic "plexus" look. Influences pull nodes in (attract, +strength) or shove
## them away (repel, −strength) and tint the nearby links/dots through the shared
## u_influence_* convention. Colored via GradientColormap like the mesh/cloth/
## trails family; poly_plexus.gdshader only shades the CPU-built geometry.
##
## Cost note: link-building is O(node_count²) on the CPU each frame, so keep the
## count modest (the default 100 → ~5 000 pair tests) — flagged in the schema.
class_name PolyPlexus

const PLEXUS_SHADER := preload("res://shaders/poly_plexus.gdshader")
const MAX_INFLUENCES := 8

@export_group("Field")
## Number of drifting nodes. Link-building is O(node_count²), so this is the main
## cost knob — keep it modest for the LED wall.
@export_range(10, 300) var node_count: int = 100: set = set_node_count
## Radius of the sphere the nodes roam inside (a soft radial spring pulls stragglers
## back), so the network stays framed rather than dispersing to infinity.
@export_range(1.0, 30.0) var extent: float = 6.0: set = set_extent
## Random seed for the initial node scatter + per-node color value.
@warning_ignore("shadowed_global_identifier")  # "seed" is also a built-in; kept for the serialized param name
@export var seed: int = 0: set = set_seed

@export_group("Motion")
## Drift speed through the curl-noise flow field (world units/sec).
@export_range(0.0, 4.0) var speed: float = 0.6
## How strongly influences pull nodes toward (attract) or push them away (repel).
@export_range(0.0, 12.0) var influence_response: float = 3.0

@export_group("Links")
## Max distance between two nodes for a link to be drawn (fades to nothing at this
## distance). Larger = a denser, busier web.
@export_range(0.2, 12.0) var link_distance: float = 2.4: set = set_link_distance
## World-space width of a link line at full strength (tapers with distance).
@export_range(0.005, 0.5) var link_width: float = 0.02
## World-space size of the dot drawn at each node (0 = links only).
@export_range(0.0, 0.5) var node_size: float = 0.06

@export_group("Color")
@export var colormap: GradientColormap: set = set_colormap
## Overall brightness; push above 1 to bloom (like particle_brightness).
@export_range(0.0, 4.0) var brightness: float = 1.5: set = set_brightness
## Master opacity (link closeness fades each line's alpha on top of this).
@export_range(0.0, 1.0) var opacity: float = 0.95: set = set_opacity
## Fallback color when no colormap is assigned.
@export var base_color: Color = Color(0.4, 0.7, 1.0): set = set_base_color
## How strongly links/dots adopt the color of a nearby influence.
@export_range(0.0, 1.0) var influence_tint: float = 0.7: set = set_influence_tint

# --- internal state --------------------------------------------------------
var _mesh: ImmediateMesh
var _mat: ShaderMaterial
var _pos: PackedVector3Array = PackedVector3Array()   # node world positions
var _val: PackedFloat32Array = PackedFloat32Array()   # per-node color value (0..1)

# Influence data cached from the last set_influences() push (positions padded to
# MAX_INFLUENCES; _infl_count is the live count used by the force loop).
var _infl_count: int = 0
var _infl_pos: PackedVector3Array = PackedVector3Array()
var _infl_radius: PackedFloat32Array = PackedFloat32Array()
var _infl_strength: PackedFloat32Array = PackedFloat32Array()

func _ready() -> void:
	_ensure_setup()
	_reset_nodes()
	set_process(true)

func _ensure_setup() -> void:
	if _mesh == null:
		_mesh = ImmediateMesh.new()
		mesh = _mesh
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = PLEXUS_SHADER
		material_override = _mat
	if colormap == null:
		set_colormap(GradientColormap.create(GradientColormap.Preset.ICE))
	_apply_color()

## Scatter the nodes randomly inside the extent sphere and bake each one's color
## value, deterministically from `seed`. Clears any prior state.
func _reset_nodes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed)
	_pos = PackedVector3Array()
	_val = PackedFloat32Array()
	for _i in node_count:
		# Random point in the sphere (rejection-free: unit dir * cube-rooted radius).
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0),
				rng.randf_range(-1.0, 1.0))
		if dir.length() < 0.0001:
			dir = Vector3.RIGHT
		var r := extent * pow(rng.randf(), 1.0 / 3.0)
		_pos.append(dir.normalized() * r)
		_val.append(rng.randf())

# --- per-frame update -------------------------------------------------------
func _process(delta: float) -> void:
	if _pos.size() != node_count:
		_reset_nodes()
	_update_nodes(delta)
	_rebuild_mesh()

## Advance each node one frame: a curl-noise flow-field velocity, plus attraction/
## repulsion from the active influences, plus a soft radial spring that keeps the
## cloud inside `extent`. Position-based (no accumulated velocity), so it can't blow
## up and always settles when the flow/influences are calm.
func _update_nodes(delta: float) -> void:
	var nt := float(Time.get_ticks_msec()) / 1000.0 * 0.25
	for i in node_count:
		var p := _pos[i]
		# Flow-field velocity from three offset noise samples (curl-free is fine — the
		# links/dots don't need incompressible flow, just organic drift).
		var vel := Vector3(
			AshimaNoise.snoise3(p * 0.2 + Vector3(0.0, nt, 0.0)),
			AshimaNoise.snoise3(p * 0.2 + Vector3(nt, 0.0, 5.2)),
			AshimaNoise.snoise3(p * 0.2 + Vector3(3.1, 0.0, nt))
		) * speed
		# Influence force: toward (+strength) or away (−strength), within radius.
		for k in mini(_infl_count, MAX_INFLUENCES):
			var to := _infl_pos[k] - p
			var d := to.length()
			var rad: float = _infl_radius[k]
			if d < rad and d > 0.0001:
				var fall := 1.0 - d / rad
				vel += (to / d) * _infl_strength[k] * fall * influence_response
		# Soft radial spring back into the extent sphere.
		var dist := p.length()
		if dist > extent:
			vel -= p.normalized() * (dist - extent) * 3.0
		_pos[i] = p + vel * delta

## Rebuild the whole network into one ImmediateMesh: a camera-facing link quad for
## every node pair within link_distance (alpha ∝ closeness, width tapered the same),
## then a small camera-facing dot per node. Everything is emitted in local space via
## to_local() so the node transform (and selection gizmo) still apply.
func _rebuild_mesh() -> void:
	if _mesh == null:
		return
	_mesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cam_pos := cam.global_position if cam else global_position + Vector3(0, 0, 10)

	var began := false
	# Links (O(n²) pair scan; only near pairs actually emit geometry).
	var ld := maxf(link_distance, 0.0001)
	for i in node_count:
		var pi := _pos[i]
		for j in range(i + 1, node_count):
			var d := pi.distance_to(_pos[j])
			if d >= ld:
				continue
			if not began:
				_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				began = true
			var closeness := 1.0 - d / ld
			var tmid := (_val[i] + _val[j]) * 0.5
			_emit_segment(pi, _pos[j], cam_pos, link_width * closeness, tmid, closeness)
	# Node dots.
	if node_size > 0.0:
		for i in node_count:
			if not began:
				_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				began = true
			_emit_dot(_pos[i], cam_pos, node_size, _val[i])
	if began:
		_mesh.surface_end()

## A flat, camera-facing quad from pa→pb of width `w`, carrying color param `t`
## (UV.x) and alpha `a` (UV.y) on all four corners.
func _emit_segment(pa: Vector3, pb: Vector3, cam_pos: Vector3, w: float, t: float, a: float) -> void:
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
	_emit_tri(al, ar, br, t, a)
	_emit_tri(al, br, bl, t, a)

## A small camera-facing square centered at `p`, half-extent `s`, full alpha.
func _emit_dot(p: Vector3, cam_pos: Vector3, s: float, t: float) -> void:
	var to_cam := (cam_pos - p)
	if to_cam.length() < 0.0001:
		to_cam = Vector3(0, 0, 1)
	to_cam = to_cam.normalized()
	var right := to_cam.cross(Vector3.UP)
	if right.length() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized() * s
	var up := right.normalized().cross(to_cam) * s
	var lp := to_local(p)
	var lr := to_local(p + right) - lp
	var lu := to_local(p + up) - lp
	var c0 := lp - lr - lu
	var c1 := lp + lr - lu
	var c2 := lp + lr + lu
	var c3 := lp - lr + lu
	_emit_tri(c0, c1, c2, t, 1.0)
	_emit_tri(c0, c2, c3, t, 1.0)

func _emit_tri(a: Vector3, b: Vector3, c: Vector3, t: float, alpha: float) -> void:
	var uv := Vector2(t, alpha)
	_mesh.surface_set_uv(uv)
	_mesh.surface_add_vertex(a)
	_mesh.surface_set_uv(uv)
	_mesh.surface_add_vertex(b)
	_mesh.surface_set_uv(uv)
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

## Cache the influence data (for the CPU force loop) and push it to the shader for
## the tint — same fixed-size (MAX_INFLUENCES) convention as the mesh/cloth/trails.
func set_influences(count: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	_infl_count = count
	_infl_pos = positions
	_infl_radius = radii
	_infl_strength = strengths
	if _mat == null:
		return
	_mat.set_shader_parameter("u_influence_count", count)
	_mat.set_shader_parameter("u_influence_pos", positions)
	_mat.set_shader_parameter("u_influence_radius", radii)
	_mat.set_shader_parameter("u_influence_strength", strengths)
	_mat.set_shader_parameter("u_influence_color", colors)

# --- setters ----------------------------------------------------------------
func set_node_count(v: int) -> void:
	node_count = clampi(v, 10, 300)
	if is_inside_tree():
		_reset_nodes()

func set_extent(v: float) -> void:
	extent = v
	if is_inside_tree():
		_reset_nodes()

func set_seed(v: int) -> void:
	seed = v
	if is_inside_tree():
		_reset_nodes()

func set_link_distance(v: float) -> void:
	link_distance = v

func set_colormap(v: GradientColormap) -> void:
	if colormap and colormap.changed.is_connected(_apply_color):
		colormap.changed.disconnect(_apply_color)
	colormap = v
	if colormap and not colormap.changed.is_connected(_apply_color):
		colormap.changed.connect(_apply_color)
	if is_inside_tree():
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
		{"title": "Field", "props": [
			{"name": "node_count", "type": "int", "min": 10, "max": 300, "step": 5,
				"hint": "Number of nodes (link-building is O(count²) — keep modest)"},
			{"name": "extent", "type": "float", "min": 1.0, "max": 30.0, "step": 0.5, "unit": "m"},
			{"name": "seed", "type": "int", "min": 0, "max": 9999, "step": 1},
		]},
		{"title": "Motion", "props": [
			{"name": "speed", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05, "unit": "m/s"},
			{"name": "influence_response", "type": "float", "min": 0.0, "max": 12.0, "step": 0.1,
				"hint": "How hard influences pull nodes toward (attract) or away (repel)"},
		]},
		{"title": "Links", "props": [
			{"name": "link_distance", "type": "float", "min": 0.2, "max": 12.0, "step": 0.1, "unit": "m",
				"hint": "Max node spacing that still draws a line (larger = busier web)"},
			{"name": "link_width", "type": "float", "min": 0.005, "max": 0.5, "step": 0.005, "unit": "m"},
			{"name": "node_size", "type": "float", "min": 0.0, "max": 0.5, "step": 0.005, "unit": "m"},
		]},
		{"title": "Color", "props": [
			{"name": "colormap", "type": "colormap_preset"},
			{"name": "brightness", "type": "float", "min": 0.0, "max": 4.0, "step": 0.05},
			{"name": "opacity", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "base_color", "type": "color"},
			{"name": "influence_tint", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
		]},
	]

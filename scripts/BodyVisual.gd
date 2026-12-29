extends Node3D
## Base for visuals driven by a performer's skeleton: the skeleton and OptiTrack settings,
## the limbs, influences, colour and the panel. (PolyBody and PolyLightPaint came first and
## stand alone.)
##
## A subclass draws with child nodes that work in world space (add them with _add_layer) and
## overrides _build(), _step() and _looks(). Every material made by _material() receives the
## uniforms of shaders/body_common.gdshaderinc plus one per number, switch or colour in
## _looks(), named "u_" + the property.
class_name BodyVisual

const MAX_INFLUENCES := 8
const CAPSULE_SIDES := 16
const FIGURE_SHADER := preload("res://shaders/body_figure.gdshader")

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

@export_group("Look")
@export var colormap: GradientColormap
@export_range(0.0, 6.0, 0.05) var brightness: float = 1.0
@export_range(0.3, 3.0, 0.05) var thickness: float = 1.0
@export_range(0.0, 2.0, 0.05) var influence_response: float = 1.0

## Shared AudioReactor, assigned by VisualizationManager; null = no audio.
var audio_reactor: Object

var _feed := SkeletonFeed.new(self)
var _limbs := SkeletonSegments.new()
var _present := 0.0           # 0..1, fades with the skeleton
var _time := 0.0
var _materials: Array[ShaderMaterial] = []
var _pushed: Array[String] = []
var _influences: Array[Dictionary] = []   # {at, radius, strength}, for work on the CPU

# --- for subclasses ---------------------------------------------------------
## Create the layers. Runs once.
func _build() -> void:
	pass

## Per-frame work. _limbs holds the last known body while _present fades out.
func _step(_delta: float, _tracked: bool) -> void:
	pass

## Schema sections shown after the skeleton settings.
func _looks() -> Array:
	return []

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.SUNSET

func _material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_materials.append(mat)
	return mat

func _add_layer(layer: GeometryInstance3D, mat: Material) -> void:
	layer.top_level = true               # drawn in world space, whatever this node does
	layer.material_override = mat
	layer.extra_cull_margin = 16384.0    # shaders place the vertices
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)

## `count` copies of a mesh. `data` (instance -> Color, read as INSTANCE_CUSTOM) is optional.
func _add_copies(shape: Mesh, count: int, mat: Material, data := Callable()) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, data.call(i) if data.is_valid() else Color(0, 0, 0, 0))
	# Bounds would otherwise be recomputed from the transforms, which the shaders ignore.
	many.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_add_layer(node, mat)
	return node

## The performer as a plain solid figure, for effects that need a body under them. Uses the
## properties body_color and body_rim if the subclass has them.
func _add_figure() -> MultiMeshInstance3D:
	return _add_copies(capsule_mesh(), SkeletonSegments.MAX, _material(FIGURE_SHADER))

## A capsule for the shaders to place: VERTEX is a direction from the limb's axis (Y runs
## along the limb), UV.x is which end (0 or 1) and UV.y goes around.
static func capsule_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	var rings: Array[Vector2] = []   # angle from the equator, which end
	for i in 5:
		rings.append(Vector2(-PI / 2.0 + PI / 8.0 * i, 0.0))
	for i in 5:
		rings.append(Vector2(PI / 8.0 * i, 1.0))
	for ring in rings:
		for j in CAPSULE_SIDES + 1:
			var turn := TAU * j / CAPSULE_SIDES
			verts.append(Vector3(cos(turn) * cos(ring.x), sin(ring.x), sin(turn) * cos(ring.x)))
			uvs.append(Vector2(ring.y, float(j) / CAPSULE_SIDES))
	for i in rings.size() - 1:
		for j in CAPSULE_SIDES:
			var v := i * (CAPSULE_SIDES + 1) + j
			var up := v + CAPSULE_SIDES + 1
			tris.append_array([v, up, v + 1, v + 1, up, up + 1])
	return _mesh_from(verts, uvs, tris)

static func _mesh_from(verts: PackedVector3Array, uvs: PackedVector2Array, tris: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = tris
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

func _uniform(id: String, value: Variant) -> void:
	for mat in _materials:
		mat.set_shader_parameter(id, value)

func _beat() -> float:
	return audio_reactor.beat if audio_reactor else 0.0

# --- running ----------------------------------------------------------------
func _ready() -> void:
	if colormap == null:
		colormap = GradientColormap.create(_default_colormap())
	_feed.read_connection()
	for section in _looks():
		for prop in section.props:
			if prop.type in ["float", "int", "bool", "enum", "color"]:
				_pushed.append(prop.name)
	_build()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return
	_time += delta
	var tracked := _feed.update(delta)
	if tracked:
		_present = move_toward(_present, 1.0, delta / 0.5)
		_limbs.update(_feed, delta)
	else:
		_present = move_toward(_present, 0.0, delta / 1.5)
		_limbs.release()
	_step(delta, tracked)
	_push()

func _push() -> void:
	var values := _limbs.pack(thickness * _feed.world_scale())
	values["u_segments"] = _limbs.list.size()
	values["u_scale"] = _feed.world_scale()
	values["u_present"] = _present
	values["u_time"] = _time
	values["u_beat"] = _beat()
	values["u_colormap"] = colormap.get_texture() if colormap else null
	for prop in _pushed:
		values["u_" + prop] = get(prop)
	for id in values:
		_uniform(id, values[id])

func set_influences(n: int, positions: PackedVector3Array, radii: PackedFloat32Array,
		strengths: PackedFloat32Array, colors: PackedVector3Array,
		_speeds: PackedFloat32Array = PackedFloat32Array()) -> void:
	_influences.clear()
	for i in mini(n, MAX_INFLUENCES):
		_influences.append({"at": positions[i], "radius": radii[i], "strength": strengths[i]})
	_uniform("u_influence_count", mini(n, MAX_INFLUENCES))
	_uniform("u_influence_pos", positions)
	_uniform("u_influence_radius", radii)
	_uniform("u_influence_strength", strengths)
	_uniform("u_influence_color", colors)

func set_source(v: SkeletonFeed.Source) -> void:
	source = v
	_feed.forget()

func set_skeleton_asset_id(v: int) -> void:
	skeleton_asset_id = v
	_feed.forget()

# --- panel ------------------------------------------------------------------
func type_name() -> String:
	return get_script().get_global_name()

func reconnect_optitrack() -> void:
	_feed.reconnect()

func source_status() -> String:
	return _feed.source_status()

func connection_status() -> String:
	return _feed.connection_status()

func streaming_status() -> String:
	return _feed.streaming_status()

func motion_status() -> String:
	return "%.2f m/s" % _limbs.motion

func get_param_schema() -> Array:
	return [SkeletonFeed.SKELETON_PROPS, SkeletonFeed.OPTITRACK_PROPS] + _looks()

# Schema entries most subclasses share.
const COLORMAP_PROP := {"name": "colormap", "type": "colormap_preset"}
const BRIGHTNESS_PROP := {"name": "brightness", "type": "float", "min": 0.0, "max": 6.0, "step": 0.05}
const THICKNESS_PROP := {"name": "thickness", "type": "float", "min": 0.3, "max": 3.0, "step": 0.05,
	"hint": "Heavier or slimmer limbs"}
const MOTION_PROP := {"name": "motion_status", "type": "status", "label": "Motion", "interval": 0.1}

static func response_prop(hint: String) -> Dictionary:
	return {"name": "influence_response", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05, "hint": hint}

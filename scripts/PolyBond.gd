extends TwoBodyVisual
## Energy bond (PolyBond): lightning or threads join two performers, stronger the closer
## they come.
##
## Each entry of `pairs` names a bone on both performers ("Hand" means each hand to the
## partner's nearest one). The strands are built in poly_bond.gdshader; here only their end
## points and strengths are found.
class_name PolyBond

const BOND_SHADER := preload("res://shaders/poly_bond.gdshader")
const FIGURES_SHADER := preload("res://shaders/two_figures.gdshader")
const MAX_BONDS := 8
const STEPS := 40

@export var bones: String = "LHand, RHand, LFoot, RFoot"
@export_range(1, 12, 1) var strands: int = 4: set = set_strands
@export_range(0.001, 0.05, 0.001) var line_width: float = 0.011
@export_range(0.0, 1.0, 0.01) var jagged: float = 0.7
@export_range(0.0, 1.0, 0.01) var spread: float = 0.35
@export_range(-1.0, 1.0, 0.01) var sag: float = 0.0
@export_range(0.0, 1.0, 0.01) var flicker: float = 0.5
@export_range(0.0, 3.0, 0.05) var speed: float = 1.0
@export_range(0.0, 3.0, 0.05) var beat_power_amount: float = 1.0
@export var show_body: bool = true
@export var body_color: Color = Color(0.02, 0.02, 0.035)
@export_range(0.0, 3.0, 0.05) var body_rim: float = 0.9

var _strands: MultiMesh
var _figures: MultiMeshInstance3D

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.SUNSET

func _build() -> void:
	_strands = _add_copies(_strand_mesh(), MAX_BONDS * strands, _material(BOND_SHADER)).multimesh
	_figures = _add_copies(capsule_mesh(), SkeletonSegments.MAX * 2, _material(FIGURES_SHADER))

## A strip: VERTEX.x along it (0..1), VERTEX.y side.
func _strand_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in STEPS + 1:
		for side in [-1.0, 1.0]:
			verts.append(Vector3(float(i) / STEPS, side, 0.0))
			uvs.append(Vector2(float(i) / STEPS, side))
	for i in STEPS:
		var v := i * 2
		tris.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
	return _mesh_from(verts, uvs, tris)

func _step(_delta: float, tracked: bool) -> void:
	_figures.visible = show_body
	var from := PackedVector4Array()     # w = strength
	var to := PackedVector3Array()
	if tracked:
		var theirs: Array[Vector3] = []
		var names := bones.split(",", false)
		for part in names:
			var bone := part.strip_edges()
			if _partner.poses.has(bone):
				theirs.append(_partner.far_end(bone))
		for part in names:
			var bone := part.strip_edges()
			if theirs.is_empty() or from.size() >= MAX_BONDS or not _feed.poses.has(bone):
				continue
			var a := _feed.far_end(bone)
			var nearest: Vector3 = theirs[0]
			for b in theirs:
				if a.distance_squared_to(b) < a.distance_squared_to(nearest):
					nearest = b
			var power := clampf(1.0 - a.distance_to(nearest) / (reach * _feed.world_scale()), 0.0, 1.0)
			from.append(Vector4(a.x, a.y, a.z, power * minf(_present, _partner_present)))
			to.append(nearest)
	from.resize(MAX_BONDS)
	to.resize(MAX_BONDS)
	_uniform("u_from", from)
	_uniform("u_to", to)

func set_strands(v: int) -> void:
	strands = clampi(v, 1, 12)
	if _strands:
		_strands.instance_count = MAX_BONDS * strands
		for i in _strands.instance_count:
			_strands.set_instance_transform(i, Transform3D.IDENTITY)

func _looks() -> Array:
	return [
		{"title": "Bond", "props": [
			GAP_PROP,
			{"name": "bones", "type": "string",
				"hint": "Up to 8 bones, separated by commas. Each is joined to the partner's nearest one"},
			reach_prop("The bond appears closer than this"),
			{"name": "strands", "type": "int", "min": 1, "max": 12, "step": 1},
			{"name": "line_width", "type": "float", "min": 0.001, "max": 0.05, "step": 0.001, "unit": "m"},
			{"name": "jagged", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "1 = crackling lightning, 0 = smooth threads"},
			{"name": "spread", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How far the strands stray from a straight line"},
			{"name": "sag", "type": "float", "min": -1.0, "max": 1.0, "step": 0.01,
				"hint": "Strands hang down (+) or arch up (-)"},
			{"name": "flicker", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			{"name": "speed", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
			{"name": "beat_power_amount", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "Surge on each beat (needs Audio Reactivity on)"},
			response_prop("Attract draws the strands in, repel pushes them aside"),
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, PARTNER_COLORMAP_PROP, BRIGHTNESS_PROP, THICKNESS_PROP,
			{"name": "show_body", "type": "bool"},
			{"name": "body_color", "type": "color"},
			{"name": "body_rim", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05},
		]},
	]

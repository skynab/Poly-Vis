extends BodyVisual
## Star body (PolyStarBody): the performer as a constellation. The joints are bright stars,
## smaller ones drift over the body, and lines join any two that come close, so touching
## two limbs links them.
##
## The mesh holds a line for every possible pair of stars; poly_star_links.gdshader folds
## away the ones that are too long. No per-frame CPU work beyond the skeleton.
class_name PolyStarBody

const STAR_SHADER := preload("res://shaders/poly_star_points.gdshader")
const LINK_SHADER := preload("res://shaders/poly_star_links.gdshader")

@export_range(20, 240, 1) var stars: int = 150: set = set_stars
@export_range(0.002, 0.1, 0.001) var star_size: float = 0.018
@export_range(0.0, 1.0, 0.01) var wander: float = 0.35
@export_range(0.0, 1.0, 0.01) var twinkle: float = 0.5
@export_range(0.02, 1.0, 0.01) var link_distance: float = 0.22
@export_range(0.0005, 0.02, 0.0005) var link_width: float = 0.0035
@export_range(0.0, 2.0, 0.05) var link_brightness: float = 0.8
@export_range(0.0, 2.0, 0.05) var pulse: float = 0.8
@export_range(0.0, 1.0, 0.01) var beat_reach_amount: float = 0.4

var _points: MultiMesh
var _links: MeshInstance3D

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.ICE

func _build() -> void:
	var dot := _mesh_from(PackedVector3Array([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)]),
			PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]),
			PackedInt32Array([0, 1, 2, 0, 2, 3]))
	_points = _add_copies(dot, stars, _material(STAR_SHADER)).multimesh
	_links = MeshInstance3D.new()
	_add_layer(_links, _material(LINK_SHADER))
	_build_links()

## Vertex: x, y = the two stars it joins, z = side; UV.x = which end.
func _build_links() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in stars:
		for j in range(i + 1, stars):
			var v := verts.size()
			for end in 2:
				verts.append(Vector3(i, j, -1.0))
				verts.append(Vector3(i, j, 1.0))
				uvs.append(Vector2(end, 0.0))
				uvs.append(Vector2(end, 1.0))
			tris.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
	_links.mesh = _mesh_from(verts, uvs, tris)

func set_stars(v: int) -> void:
	stars = clampi(v, 2, 240)
	if _points:
		_points.instance_count = stars
		for i in stars:
			_points.set_instance_transform(i, Transform3D.IDENTITY)
		_build_links()

func _looks() -> Array:
	return [
		{"title": "Stars", "props": [
			{"name": "stars", "type": "int", "min": 20, "max": 240, "step": 1},
			{"name": "star_size", "type": "float", "min": 0.002, "max": 0.1, "step": 0.001, "unit": "m"},
			{"name": "wander", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How far the small stars stray from the body"},
			{"name": "twinkle", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01},
			THICKNESS_PROP,
		]},
		{"title": "Links", "props": [
			{"name": "link_distance", "type": "float", "min": 0.02, "max": 1.0, "step": 0.01, "unit": "m",
				"hint": "Stars closer than this are joined"},
			{"name": "link_width", "type": "float", "min": 0.0005, "max": 0.02, "step": 0.0005, "unit": "m"},
			{"name": "link_brightness", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05},
			{"name": "pulse", "type": "float", "min": 0.0, "max": 2.0, "step": 0.05,
				"hint": "Sparks of light running along the lines"},
			{"name": "beat_reach_amount", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Lines reach further on each beat (needs Audio Reactivity on)"},
		]},
		{"title": "Look", "props": [
			COLORMAP_PROP, BRIGHTNESS_PROP,
			response_prop("Attract gathers the stars, repel scatters them"),
		]},
	]

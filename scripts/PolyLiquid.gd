extends BodyVisual
## Liquid body (PolyLiquid): the performer as molten metal or lava. Limbs melt together
## where they touch and fast moves fling off droplets.
##
## poly_liquid.gdshader raymarches the limbs, blended into one surface, on a grid of screen
## tiles; each tile first finds the few limbs behind it, and empty tiles are not drawn. The
## droplets are simulated here and are part of the same surface. It is opaque, so
## a PolyBlackHole bends it and PostFX keeps it, but its depth is only exact to a tile:
## objects that pass between two limbs may sort wrongly.
class_name PolyLiquid

const LIQUID_SHADER := preload("res://shaders/poly_liquid.gdshader")
const MAX_DROPS := 14
const TILES := Vector2i(80, 45)      # also in the shader

@export_range(0.0, 0.3, 0.005) var blend: float = 0.07
@export_range(0.0, 1.0, 0.01) var ripple: float = 0.35
@export_range(0.0, 3.0, 0.05) var beat_ripple_amount: float = 1.0
@export_range(0.0, 1.0, 0.01) var metal: float = 1.0
@export_range(0.0, 1.0, 0.01) var tint: float = 0.35
@export_range(0.0, 30.0, 0.5) var drops: float = 12.0
@export_range(0.5, 8.0, 0.1) var drop_speed: float = 1.2
@export_range(0.01, 0.15, 0.005) var drop_size: float = 0.05
@export_range(-5.0, 15.0, 0.1) var drop_gravity: float = 5.0
@export_range(16, 96, 1) var quality: int = 48

var _tiles: MultiMeshInstance3D
var _drops: Array[Dictionary] = []   # {at, v, r, life}
var _due := 0.0

func _default_colormap() -> GradientColormap.Preset:
	return GradientColormap.Preset.MAGMA

func _build() -> void:
	var quad := _mesh_from(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3(1, 1, 0), Vector3.UP]),
			PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]),
			PackedInt32Array([0, 1, 2, 0, 2, 3]))
	_tiles = _add_copies(quad, TILES.x * TILES.y, _material(LIQUID_SHADER))

func _step(delta: float, tracked: bool) -> void:
	var size := _feed.world_scale()
	for d in _drops:
		d.v += Vector3.DOWN * drop_gravity * size * delta
		d.at += d.v * delta
		d.life -= delta / 1.4
	_drops = _drops.filter(func(d): return d.life > 0.0)
	if tracked:
		_fling(delta, size)

	var packed := PackedVector4Array()
	for d in _drops:
		var r: float = d.r * smoothstep(0.0, 0.4, d.life) * smoothstep(1.0, 0.92, d.life)
		packed.append(Vector4(d.at.x, d.at.y, d.at.z, r))
	packed.resize(MAX_DROPS)
	_uniform("u_drop_count", _drops.size())
	_uniform("u_drops", packed)
	_tiles.visible = _present > 0.01 and not _limbs.list.is_empty()

## Limb ends moving faster than drop_speed shed droplets.
func _fling(delta: float, size: float) -> void:
	var fast := _limbs.list.filter(func(s): return s.vb.length() > drop_speed * size)
	if fast.is_empty():
		return
	_due = minf(_due + delta * drops, 2.0)
	while _due >= 1.0:
		_due -= 1.0
		if _drops.size() >= MAX_DROPS:
			return
		var s: Dictionary = fast.pick_random()
		var scatter := Vector3(randf() - 0.5, randf() - 0.2, randf() - 0.5) * 0.8 * size
		_drops.append({"at": s.b, "v": s.vb * randf_range(0.6, 0.95) + scatter,
				"r": drop_size * size * randf_range(0.6, 1.3), "life": 1.0})

func _looks() -> Array:
	return [
		{"title": "Liquid", "props": [
			THICKNESS_PROP,
			{"name": "blend", "type": "float", "min": 0.0, "max": 0.3, "step": 0.005, "unit": "m",
				"hint": "How readily limbs melt into each other"},
			{"name": "ripple", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "Waves running over the surface"},
			{"name": "beat_ripple_amount", "type": "float", "min": 0.0, "max": 3.0, "step": 0.05,
				"hint": "Extra waves on each beat (needs Audio Reactivity on)"},
			response_prop("Attract raises a blob that merges with the body, repel presses a dent"),
		]},
		{"title": "Droplets", "props": [
			MOTION_PROP,
			{"name": "drops", "type": "float", "min": 0.0, "max": 30.0, "step": 0.5, "unit": "/s",
				"hint": "Droplets flung off while a limb is fast (0 = none)"},
			{"name": "drop_speed", "type": "float", "min": 0.5, "max": 8.0, "step": 0.1, "unit": "m/s",
				"hint": "How fast a limb must move to fling droplets"},
			{"name": "drop_size", "type": "float", "min": 0.01, "max": 0.15, "step": 0.005, "unit": "m"},
			{"name": "drop_gravity", "type": "float", "min": -5.0, "max": 15.0, "step": 0.1, "unit": "m/s²"},
		]},
		{"title": "Look", "props": [
			{"name": "metal", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "1 = mirror-like metal, 0 = glowing lava"},
			COLORMAP_PROP,
			{"name": "tint", "type": "float", "min": 0.0, "max": 1.0, "step": 0.01,
				"hint": "How much the colormap colours the metal"},
			BRIGHTNESS_PROP,
			{"name": "quality", "type": "int", "min": 16, "max": 96, "step": 1,
				"hint": "Raymarching steps. Lower this first if FPS drops"},
		]},
	]

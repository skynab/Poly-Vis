extends BodyVisual
## Base for visuals that need two performers: adds a second skeleton, its limbs and how
## close the two are. Shaders that define TWO_BODIES before including body_common get the
## partner's limbs after the first performer's (32..63).
class_name TwoBodyVisual

## Hips this close count as touching, metres.
const TOUCHING := 0.5

@export var partner_asset_id: int = 2: set = set_partner_asset_id
@export var partner_colormap: GradientColormap
@export_range(0.3, 10.0, 0.05) var reach: float = 1.8

var _partner := SkeletonFeed.new(self, "partner_asset_id", _feed)
var _partner_limbs := SkeletonSegments.new()
var _partner_present := 0.0
## Distance between the hips, in performer metres.
var _gap := INF
## 0 = further apart than `reach`, 1 = touching.
var _closeness := 0.0

func _ready() -> void:
	if partner_colormap == null:
		partner_colormap = GradientColormap.create(GradientColormap.Preset.ICE)
	_partner.demo_delay = 6.5
	super()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return
	_time += delta
	_stage_demo(delta)
	var first := _feed.update(delta)
	var second := _partner.update(delta)
	if first and second:
		var middle := (_feed.root_position() + _partner.root_position()) * 0.5
		_feed.centre_on(middle)
		_partner.centre_on(middle)
	_present = _follow(_feed, _limbs, first, _present, delta)
	_partner_present = _follow(_partner, _partner_limbs, second, _partner_present, delta)
	_measure_gap(delta)
	_step(delta, first and second)
	_push()

func _follow(feed: SkeletonFeed, limbs: SkeletonSegments, tracked: bool, present: float, delta: float) -> float:
	if tracked:
		limbs.update(feed, delta)
		return move_toward(present, 1.0, delta / 0.5)
	limbs.release()
	return move_toward(present, 0.0, delta / 1.5)

## The demo dancers face each other and keep stepping together and apart.
func _stage_demo(delta: float) -> void:
	var w := TAU / DemoDancer.LOOP * DemoDancer.clock(delta)
	var apart := 0.85 + 0.45 * cos(w * 3.0)
	_feed.demo_offset = Transform3D(Basis(Vector3.UP, 0.7), Vector3(-apart, 0.0, 0.0))
	_partner.demo_offset = Transform3D(Basis(Vector3.UP, -0.7), Vector3(apart, 0.0, 0.0))

## Measured between the hips: outstretched hands meet long before the bodies do.
func _measure_gap(delta: float) -> void:
	_gap = INF
	if not _feed.poses.is_empty() and not _partner.poses.is_empty():
		_gap = _feed.root_position().distance_to(_partner.root_position())
	var want := clampf((reach - _gap) / maxf(reach - TOUCHING, 0.05), 0.0, 1.0) if _gap < INF else 0.0
	_closeness = lerpf(_closeness, want, 1.0 - exp(-delta * 8.0))

func _push() -> void:
	super()
	var fat := thickness * _feed.world_scale()
	var mine := _limbs.pack(fat)
	var theirs := _partner_limbs.pack(fat)
	for id in mine:
		mine[id].append_array(theirs[id])
		_uniform(id, mine[id])
	_uniform("u_partner_segments", _partner_limbs.list.size())
	_uniform("u_partner_present", _partner_present)
	_uniform("u_partner_colormap", partner_colormap.get_texture() if partner_colormap else null)
	_uniform("u_closeness", _closeness)

func set_source(v: SkeletonFeed.Source) -> void:
	super(v)
	if _partner:
		_partner.forget()

func set_partner_asset_id(v: int) -> void:
	partner_asset_id = v
	if _partner:
		_partner.forget()

# --- panel ------------------------------------------------------------------
func partner_status() -> String:
	return _partner.source_status()

func gap_status() -> String:
	return "—" if _gap == INF else "%.2f m apart" % _gap

func get_param_schema() -> Array:
	var skeletons := SkeletonFeed.SKELETON_PROPS.duplicate(true)
	skeletons.props.insert(3, {"name": "partner_status", "type": "status", "label": "Partner"})
	skeletons.props.insert(4, {"name": "partner_asset_id", "type": "int_field", "min": 0, "max": 9999, "step": 1,
			"hint": "Motive asset ID of the second performer"})
	return [skeletons, SkeletonFeed.OPTITRACK_PROPS] + _looks()

const GAP_PROP := {"name": "gap_status", "type": "status", "label": "Distance", "interval": 0.1}
const PARTNER_COLORMAP_PROP := {"name": "partner_colormap", "type": "colormap_preset"}

static func reach_prop(hint: String) -> Dictionary:
	return {"name": "reach", "type": "float", "min": 0.3, "max": 10.0, "step": 0.05, "unit": "m", "hint": hint}

extends CanvasLayer
## Show mode: plays through a chosen set of built-in presets by itself, changing on a timer
## and, optionally, on the beat or on a clap. Added by Main; the panel's Show tab controls it.
##
## This layer draws only the transition cover (the old picture, or a plain colour); the actual
## loading is Main.apply_show_preset(). Like RenderScale, the settings and the picked presets
## are kept in user://settings.cfg, not in compositions.
class_name ShowPlayer

## Playback started, stopped or moved on to another preset.
signal changed

enum Transition { INSTANT, CROSSFADE, FADE_THROUGH_COLOR }
enum Phase { SHOWING, COVERING, REVEALING }

const SETTINGS_SECTION := "show"
const SAVED := ["hold_time", "shuffle", "on_beat", "clap_advances", "transition", "fade_time", "fade_color"]
## The cover stays shut this long after loading, which hides the loading hitch.
const SETTLE_FRAMES := 4
## With on_beat, how long to wait for a beat before changing anyway, seconds.
const BEAT_PATIENCE := 4.0
## Claps are ignored this soon after a change, seconds.
const CLAP_PAUSE := 1.5

var settings_path := "user://settings.cfg"

## How long each preset is fully visible, seconds; fades come on top.
var hold_time: float = 30.0: set = set_hold_time
var shuffle: bool = false: set = set_shuffle
var on_beat: bool = false: set = set_on_beat
var clap_advances: bool = false: set = set_clap_advances
var transition: Transition = Transition.CROSSFADE: set = set_transition
var fade_time: float = 2.0: set = set_fade_time
var fade_color: Color = Color.BLACK: set = set_fade_color
## The presets that take part, in playing order.
var picked: Array[String] = []

var playing := false
var current := ""

var _main: Main
var _audio: AudioReactor
var _cover: TextureRect
var _plain: Texture2D            # white pixel, tinted with fade_color
var _phase := Phase.SHOWING
var _pending := ""
var _settle := 0
var _held := 0.0
var _order: Array[String] = []
var _at := -1
var _loading := false

func setup(main: Main, audio: AudioReactor, influence: InfluenceController) -> void:
	_main = main
	_audio = audio
	influence.clap.connect(_on_clap)
	load_settings()

func _ready() -> void:
	var white := Image.create(1, 1, false, Image.FORMAT_RGB8)
	white.fill(Color.WHITE)
	_plain = ImageTexture.create_from_image(white)
	_cover = TextureRect.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_SCALE
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.hide()
	add_child(_cover)

# --- controls ---------------------------------------------------------------
func toggle() -> void:
	if playing:
		stop()
	else:
		start()

func start() -> void:
	if playing or picked.is_empty():
		return
	playing = true
	_order.clear()
	next()

## The preset on screen stays, ready to be edited.
func stop() -> void:
	if not playing:
		return
	playing = false
	_pending = ""
	if _phase == Phase.COVERING:
		_phase = Phase.REVEALING
	changed.emit()

func next() -> void:
	if not playing:
		return
	_at += 1
	if _at >= _order.size():
		_deal()
		_at = 0
	_go(_order[_at])

func previous() -> void:
	if not playing:
		return
	_at = posmod(_at - 1, _order.size())
	_go(_order[_at])

func set_picked(names: Array) -> void:
	picked.assign(all_presets().filter(func(n): return names.has(n)))
	_save()
	if playing and picked.is_empty():
		stop()
	elif playing:
		_deal()
		_at = _order.find(_pending if _pending else current)
	changed.emit()

## Every built-in preset, in the order the preset browser lists them.
static func all_presets() -> Array:
	var out := []
	for group in PresetBrowser.grouped():
		out.append_array(group[1])
	return out

# --- playing ----------------------------------------------------------------
## A new round. When shuffling, everything plays once per round, and the preset on screen
## doesn't come straight back.
func _deal() -> void:
	_order = picked.duplicate()
	if shuffle:
		_order.shuffle()
		if _order.size() > 1 and _order[0] == current:
			_order.push_back(_order.pop_front())

func _go(preset: String) -> void:
	_pending = preset
	changed.emit()
	if _phase == Phase.COVERING:
		return                       # already on its way out; just a different destination
	match transition:
		Transition.INSTANT:
			_swap()
			_cover.hide()
			_phase = Phase.SHOWING
		Transition.CROSSFADE:
			# Above the logo, which is part of the picture.
			layer = 0
			_cover.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
			_cover.modulate = Color.WHITE
			_cover.show()
			_swap()
			_phase = Phase.REVEALING
		Transition.FADE_THROUGH_COLOR:
			# Below the logo, which stays lit.
			layer = -1
			var shut := _cover.modulate.a if _cover.visible and _cover.texture == _plain else 0.0
			_cover.texture = _plain
			_cover.modulate = Color(fade_color, shut)
			_cover.show()
			_phase = Phase.COVERING

func _swap() -> void:
	current = _pending
	_pending = ""
	_held = 0.0
	_settle = SETTLE_FRAMES
	_main.apply_show_preset(BuiltInPresets.PRESETS[current])

func _process(delta: float) -> void:
	# Loading makes one long frame, which must not skip the fade.
	var step := minf(delta, 0.05) / maxf(fade_time, 0.05)
	match _phase:
		Phase.SHOWING:
			if playing:
				_held += delta
				if _due():
					next()
		Phase.COVERING:
			_cover.modulate.a = move_toward(_cover.modulate.a, 1.0, step * 2.0)
			if _cover.modulate.a >= 1.0:
				_swap()
				_phase = Phase.REVEALING
		Phase.REVEALING:
			if _settle > 0:
				_settle -= 1
				return
			var speed := 2.0 if _cover.texture == _plain else 1.0
			_cover.modulate.a = move_toward(_cover.modulate.a, 0.0, step * speed)
			if _cover.modulate.a <= 0.0:
				_cover.hide()
				_cover.texture = null
				_phase = Phase.SHOWING

func _due() -> bool:
	if _held < hold_time or picked == [current]:
		return false
	return not on_beat or _audio.beat > 0.99 or _held > hold_time + BEAT_PATIENCE

func _on_clap(_a: InfluenceObject, _b: InfluenceObject) -> void:
	if clap_advances and _phase == Phase.SHOWING and _held > CLAP_PAUSE:
		next()

# --- settings ---------------------------------------------------------------
func _save() -> void:
	if _loading:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)          # keep the other sections
	for key in SAVED:
		cfg.set_value(SETTINGS_SECTION, key, get(key))
	# "All" is saved as nothing, so that presets added later join in.
	var all := picked.size() == all_presets().size()
	cfg.set_value(SETTINGS_SECTION, "presets", null if all else Array(picked))
	cfg.save(settings_path)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)          # a missing file leaves the defaults
	_loading = true
	for key in SAVED:
		set(key, cfg.get_value(SETTINGS_SECTION, key, get(key)))
	set_picked(cfg.get_value(SETTINGS_SECTION, "presets", all_presets()))
	_loading = false

func set_hold_time(v: float) -> void:
	hold_time = maxf(v, 1.0)
	_save()

func set_shuffle(v: bool) -> void:
	shuffle = v
	if playing:
		_deal()
		_at = _order.find(_pending if _pending else current)
		if shuffle and _at > 0:      # the preset on screen opens the new round
			_order.push_front(_order.pop_at(_at))
			_at = 0
	_save()

func set_on_beat(v: bool) -> void:
	on_beat = v
	_save()

func set_clap_advances(v: bool) -> void:
	clap_advances = v
	_save()

func set_transition(v: Transition) -> void:
	transition = v
	_save()

func set_fade_time(v: float) -> void:
	fade_time = v
	_save()

func set_fade_color(v: Color) -> void:
	fade_color = Color(v, 1.0)
	_save()

# --- panel ------------------------------------------------------------------
func picked_status() -> String:
	return "%d of %d presets" % [picked.size(), all_presets().size()]

func play_status() -> String:
	if picked.is_empty():
		return "Choose some presets first"
	if not playing:
		return "Stopped"
	var text := "%s  (%d of %d)" % [_pending if _pending else current, _at + 1, _order.size()]
	if _phase != Phase.SHOWING:
		return text + " · changing"
	if picked == [current]:
		return text
	if _held < hold_time:
		return text + " · next in %d s" % ceili(hold_time - _held)
	return text + " · waiting for a beat"

func get_param_schema() -> Array:
	return [
		{"title": "Playback", "props": [
			{"name": "hold_time", "type": "float", "min": 2.0, "max": 300.0, "step": 1.0, "unit": "s",
				"hint": "How long each preset is shown. Fades come on top"},
			{"name": "shuffle", "type": "bool",
				"hint": "Random order. Every chosen preset plays once before any repeats"},
			{"name": "on_beat", "type": "bool",
				"hint": "When the time is up, wait for the next beat (needs Audio Reactivity on; changes anyway after %d s)" % BEAT_PATIENCE},
			{"name": "clap_advances", "type": "bool",
				"hint": "A clap jumps to the next preset (needs two hands tracked by OptiTrack)"},
		]},
		{"title": "Transition", "props": [
			{"name": "transition", "type": "enum", "options": ["Instant", "Crossfade", "Fade Through Color"],
				"hint": "Crossfade blends from a still of the old preset into the new one"},
			{"name": "fade_time", "type": "float", "min": 0.2, "max": 10.0, "step": 0.1, "unit": "s",
				"hint": "Length of the whole fade"},
			{"name": "fade_color", "type": "color", "hint": "Used by Fade Through Color"},
		]},
	]

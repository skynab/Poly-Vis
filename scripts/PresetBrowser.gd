extends PopupPanel
## The window behind the panel's "Presets…" button: every built-in preset, grouped by theme
## (BuiltInPresets.GROUPS), with a search box that matches preset and group names.
##
## It stays open after a pick so that presets can be tried one after another; Esc or a click
## outside closes it. A preset missing from GROUPS is listed under "More", never hidden.
##
## With `multi` set before it enters the tree, it is a checklist instead (used to choose the
## presets of a show): clicks tick presets, headings tick whole groups.
class_name PresetBrowser

signal picked(preset_name: String)
signal selection_changed(names: Array)

var multi := false

const COLUMNS := 4
const SIZE := Vector2i(680, 960)

var _search: LineEdit
var _none: Label
var _scroll: ScrollContainer
var _sections: Array[Dictionary] = []   # {title, head, grid}
var _buttons := {}                      # preset name -> Button
var _choice := ButtonGroup.new()
var _count: Label

func _ready() -> void:
	var back := StyleBoxFlat.new()   # nearly solid, to stay readable over bright scenes
	back.bg_color = Color(0.11, 0.11, 0.13, 0.96)
	back.set_corner_radius_all(4)
	back.set_content_margin_all(10)
	add_theme_stylebox_override("panel", back)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_search = LineEdit.new()
	_search.placeholder_text = "Search presets…  (Enter %s the first match)" % ("ticks" if multi else "loads")
	_search.clear_button_enabled = true
	_search.text_changed.connect(_filter)
	_search.text_submitted.connect(func(_t: String): _pick_first())
	box.add_child(_search)
	if multi:
		_add_tools(box)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)
	for group in grouped():
		_add_section(list, group[0], group[1])
	_none = Label.new()
	_none.text = "No preset matches."
	_none.hide()
	list.add_child(_none)

## The search box would otherwise use up the Esc key.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		set_input_as_handled()
		hide()

## [title, [preset names]] for every section, in display order.
static func grouped() -> Array:
	var out := []
	var placed := {}
	for title in BuiltInPresets.GROUPS:
		var names := []
		for preset in BuiltInPresets.GROUPS[title]:
			if BuiltInPresets.PRESETS.has(preset) and not placed.has(preset):
				names.append(preset)
				placed[preset] = true
		out.append([title, names])
	var rest := BuiltInPresets.PRESETS.keys().filter(func(n): return not placed.has(n))
	if not rest.is_empty():
		out.append(["More", rest])
	return out

func _add_section(list: Control, title: String, names: Array) -> void:
	var head: Control
	if multi:
		head = Button.new()
		head.flat = true
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.tooltip_text = "Tick or untick this group"
	else:
		head = Label.new()
	head.text = "%s  (%d)" % [title, names.size()]
	head.modulate = Color(1, 1, 1, 0.6)
	list.add_child(head)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	list.add_child(grid)
	for preset in names:
		var b := Button.new()
		b.text = preset
		b.toggle_mode = true
		b.clip_text = true
		b.custom_minimum_size.x = 100
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if multi:
			b.toggled.connect(func(_on: bool): _ticks_changed())
		else:
			b.button_group = _choice
			b.pressed.connect(func(): picked.emit(preset))
		grid.add_child(b)
		_buttons[preset] = b
	if multi:
		head.pressed.connect(func():
			var shown := grid.get_children().filter(func(b): return b.visible)
			_tick(shown, not shown.all(func(b): return b.button_pressed)))
	_sections.append({"title": title, "head": head, "grid": grid})

# --- checklist --------------------------------------------------------------
func _add_tools(box: Control) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	for on in [true, false]:
		var b := Button.new()
		b.text = "Tick All" if on else "Untick All"
		b.tooltip_text = "Only affects the presets the search shows"
		b.pressed.connect(func(): _tick(_buttons.values().filter(func(p): return p.visible), on))
		row.add_child(b)
	_count = Label.new()
	row.add_child(_count)

func set_selection(names: Array) -> void:
	for preset in _buttons:
		_buttons[preset].set_pressed_no_signal(names.has(preset))
	_show_ticks()

func _tick(buttons: Array, on: bool) -> void:
	for b in buttons:
		b.set_pressed_no_signal(on)
	_ticks_changed()

func _ticks_changed() -> void:
	_show_ticks()
	selection_changed.emit(_buttons.keys().filter(func(n): return _buttons[n].button_pressed))

func _show_ticks() -> void:
	var total := 0
	for s in _sections:
		var ticked := 0
		for b in s.grid.get_children():
			b.modulate.a = 1.0 if b.button_pressed else 0.7
			ticked += int(b.button_pressed)
		s.head.text = "%s  (%d of %d)" % [s.title, ticked, s.grid.get_child_count()]
		total += ticked
	for preset in _buttons:
		_buttons[preset].text = ("✓ " if _buttons[preset].button_pressed else "") + preset
	_count.text = "  %d of %d ticked" % [total, _buttons.size()]

## Open beside `panel` (the docked ParameterPanel) with the search box ready for typing.
func open_beside(panel: Control) -> void:
	var view := panel.get_viewport_rect().size
	var fit := Vector2i(mini(SIZE.x, int(view.x) - 16), mini(SIZE.y, int(view.y) - 16))
	var x := maxi(8, int(panel.global_position.x) - fit.x - 8)
	_search.text = ""
	_filter("")
	popup(Rect2i(Vector2i(x, 8), fit))
	_search.grab_focus()
	var current := _choice.get_pressed_button()
	if current:
		_scroll.ensure_control_visible.call_deferred(current)

## Highlight nothing: what is on screen is no longer a built-in preset.
func clear_current() -> void:
	var current := _choice.get_pressed_button()
	if current:
		current.set_pressed_no_signal(false)

func _filter(text: String) -> void:
	var words := text.strip_edges().to_lower().split(" ", false)
	var total := 0
	for s in _sections:
		var shown := 0
		for b in s.grid.get_children():
			var hay: String = (b.text + " " + s.title).to_lower()
			b.visible = Array(words).all(func(w): return hay.contains(w))
			shown += int(b.visible)
		s.head.visible = shown > 0
		s.grid.visible = shown > 0
		total += shown
	_none.visible = total == 0

func _pick_first() -> void:
	for s in _sections:
		for b in s.grid.get_children():
			if b.visible:
				b.button_pressed = not multi or not b.button_pressed
				if not multi:
					picked.emit(b.text)
				return

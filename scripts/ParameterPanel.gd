extends PanelContainer
## Dockable side panel exposing all parameters of the selected visualization plus
## the camera, with live controls in collapsible sections (Prompt 4.1).
## Phase 6 adds IO toolbar (presets/save/load/duplicate) and export controls.
## Phase 7 adds undo/redo integration, button tooltips, and an FPS readout.
##
## Controls are generated from each object's get_param_schema(), so every
## parameter is covered without hand-wiring. Slider changes record an undo step
## only on drag_ended so dragging doesn't flood the history.
class_name ParameterPanel

const PRESET_NAMES := ["Viridis", "Pink-Red-White", "Purple-Yellow", "Green-Teal",
	"Magma", "Ice", "Sunset", "Grayscale", "Rainbow"]
# Object types the "+ Add" dropdown offers, in display order. Each maps a menu
# label to the VisualizationManager add_* method it calls (see VisualizationManager).
const _ADD_TYPES := [
	{ "label": "Mesh",        "method": "add_mesh" },
	{ "label": "Particles",   "method": "add_particles" },
	{ "label": "Cloth",       "method": "add_cloth" },
	{ "label": "Trails",      "method": "add_trails" },
	{ "label": "Metaballs",   "method": "add_metaballs" },
	{ "label": "Strands",     "method": "add_strands" },
	{ "label": "Boids",       "method": "add_boids" },
	{ "label": "Voronoi",     "method": "add_voronoi" },
	{ "label": "Light Field", "method": "add_lightfield" },
	{ "label": "Plexus",      "method": "add_plexus" },
	{ "label": "Fluid",       "method": "add_fluid" },
	{ "label": "Ripple",      "method": "add_ripple" },
	{ "label": "Arc",         "method": "add_arc" },
	{ "label": "Ink",         "method": "add_ink" },
	{ "label": "Slime Mold",  "method": "add_physarum" },
	{ "label": "Tunnel",      "method": "add_tunnel" },
	{ "label": "Black Hole",  "method": "add_black_hole" },
	{ "label": "Body of Light", "method": "add_body" },
	{ "label": "Light Painting", "method": "add_light_paint" },
	{ "label": "Echoes",      "method": "add_body_visual", "arg": "PolyEchoes" },
	{ "label": "Liquid Body", "method": "add_body_visual", "arg": "PolyLiquid" },
	{ "label": "Crystal Armor", "method": "add_body_visual", "arg": "PolyArmor" },
	{ "label": "Star Body",   "method": "add_body_visual", "arg": "PolyStarBody" },
	{ "label": "Growing Body", "method": "add_body_visual", "arg": "PolyGrowth" },
	{ "label": "Wings",       "method": "add_body_visual", "arg": "PolyWings" },
	{ "label": "Energy Bond (2 people)", "method": "add_body_visual", "arg": "PolyBond" },
	{ "label": "Merging Bodies (2 people)", "method": "add_body_visual", "arg": "PolyMerge" },
	{ "label": "Influence",   "method": "add_influence" },
]

var PRESET_VALUES := [
	GradientColormap.Preset.VIRIDIS,
	GradientColormap.Preset.PINK_RED_WHITE,
	GradientColormap.Preset.PURPLE_YELLOW,
	GradientColormap.Preset.GREEN_TEAL,
	GradientColormap.Preset.MAGMA,
	GradientColormap.Preset.ICE,
	GradientColormap.Preset.SUNSET,
	GradientColormap.Preset.GRAYSCALE,
	GradientColormap.Preset.RAINBOW,
]

var _manager: VisualizationManager
var _camera: Node
var _scene: Object  # SceneEnvironment — bg color + bloom, rendered after camera
var _audio: Object  # AudioReactor — spectrum bands/beat, rendered after scene
var _hud: Object    # HudLogo — overlay logo, rendered after audio
var _gizmo: Object  # SelectionGizmo — selection ring toggle, rendered after hud
var _wall: Object   # WallConfig — LED wall dimensions/resolution, rendered after gizmo
var _influence_ctrl: Object  # InfluenceController — auto-bind toggle, rendered after wall
var _skel_bind: Object  # SkeletonAutoBind — bone auto-bind toggle, rendered after auto-bind
var _two_hand: Object  # TwoHandControl — hand-distance parameter driver, rendered after skeleton auto-bind
var _postfx: Object  # PostFX — full-screen post-processing, rendered after two-hand control
var _perf: Object   # RenderScale — 3D render-scale / performance, rendered after postfx
var _main: Node     # Main — routes preset/composition loads through its animated transition
var _show: ShowPlayer  # show mode, rendered in the Show tab
var _capture: CaptureManager
var _undo: UndoHistory
var _obj_selector: OptionButton
var _object_host: VBoxContainer
var _status_label: Label
var _rec_button: Button
var _presets: PresetBrowser
var _show_picker: PresetBrowser
var _show_button: Button
var _save_dlg: FileDialog
var _load_dlg: FileDialog
var _built := false

const _PANEL_WIDTH := 384          # expanded width of the dock
var _panel_body: VBoxContainer     # everything below the top bar (all the options)
var _title_label: Label            # "Poly-Vis" — hidden in fullscreen to shrink the chip
var _fs_button: Button             # the fullscreen / hide-options toggle
var _fullscreen := false

func setup(manager: VisualizationManager, camera: Node,
		capture: CaptureManager = null, undo: UndoHistory = null,
		scene: Object = null, hud: Object = null, gizmo: Object = null,
		wall: Object = null, audio: Object = null, influence_ctrl: Object = null,
		main: Node = null, postfx: Object = null, perf: Object = null,
		skel_bind: Object = null, two_hand: Object = null, show: ShowPlayer = null) -> void:
	_manager = manager
	_camera = camera
	_scene = scene
	_hud = hud
	_gizmo = gizmo
	_wall = wall
	_audio = audio
	_influence_ctrl = influence_ctrl
	_skel_bind = skel_bind
	_two_hand = two_hand
	_show = show
	_postfx = postfx
	_perf = perf
	_main = main
	_capture = capture
	_undo = undo
	if not _built:
		_build_base()
	if not _manager.objects_changed.is_connected(_refresh_object_list):
		_manager.objects_changed.connect(_refresh_object_list)
	if not _manager.selection_changed.is_connected(show_object):
		_manager.selection_changed.connect(show_object)
	if _capture:
		if not _capture.screenshot_saved.is_connected(_on_screenshot_saved):
			_capture.screenshot_saved.connect(_on_screenshot_saved)
		if not _capture.recording_started.is_connected(_on_recording_started):
			_capture.recording_started.connect(_on_recording_started)
		if not _capture.recording_stopped.is_connected(_on_recording_stopped):
			_capture.recording_stopped.connect(_on_recording_stopped)
	_refresh_object_list()
	show_object(_manager.selected)

# ---------------------------------------------------------------------------
func _build_base() -> void:
	_built = true
	custom_minimum_size = Vector2(_PANEL_WIDTH, 0)
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -float(_PANEL_WIDTH)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	# Top bar: title + fullscreen / hide-options toggle. Stays visible even when the
	# rest of the panel is hidden, so it can always be toggled back off.
	var top_bar := HBoxContainer.new()
	root.add_child(top_bar)
	_title_label = Label.new()
	_title_label.text = "Poly-Vis"
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_title_label)
	_fs_button = Button.new()
	_fs_button.toggle_mode = true
	_fs_button.text = "⛶"
	_fs_button.tooltip_text = "Fullscreen — hide all options for a clean view  [F11]"
	_fs_button.toggled.connect(func(p: bool): _set_fullscreen(p))
	top_bar.add_child(_fs_button)

	# Everything below the top bar — hidden in fullscreen mode.
	_panel_body = VBoxContainer.new()
	_panel_body.add_theme_constant_override("separation", 6)
	_panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_panel_body)

	# Reset View — kept at the very top so a camera rotated or panned into an
	# unusable state is always one click from recovery (calls OrbitCamera.reset_view).
	_btn(_panel_body, "⟲ Reset View",
		"Recenter the camera to the default framing (recovers a lost or over-panned view)",
		func():
			if _camera and _camera.has_method("reset_view"):
				_camera.reset_view())

	# Object selector
	var bar := HBoxContainer.new()
	_panel_body.add_child(bar)
	_obj_selector = OptionButton.new()
	_obj_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obj_selector.tooltip_text = "Select the active object"
	_obj_selector.item_selected.connect(_on_object_selected)
	bar.add_child(_obj_selector)

	# Add / Remove toolbar — a single "+ Add" dropdown lists every object type so the
	# bar stays one row wide no matter how many types exist, next to Remove.
	var bar2 := HBoxContainer.new()
	_panel_body.add_child(bar2)
	var add_opt := OptionButton.new()
	add_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_opt.tooltip_text = "Add a new object of the chosen type"
	add_opt.add_item("+ Add…")            # index 0 — the placeholder header
	for entry in _ADD_TYPES:
		add_opt.add_item(entry["label"])
	add_opt.item_selected.connect(func(i: int):
		if i > 0:
			var entry: Dictionary = _ADD_TYPES[i - 1]
			_manager.callv(entry["method"], [entry["arg"]] if entry.has("arg") else [])
		add_opt.select(0))                # snap back to the header so it reads "+ Add…"
	bar2.add_child(add_opt)
	_btn(bar2, "Remove", "Delete the selected object  [Delete]", func(): _manager.remove_selected())

	# IO toolbar: presets | save | load | duplicate
	var io_bar := HBoxContainer.new()
	_panel_body.add_child(io_bar)
	_presets = PresetBrowser.new()
	_presets.picked.connect(_on_preset_picked)
	add_child(_presets)
	_btn(io_bar, "Presets…", "Browse and search the built-in presets",
		func(): _presets.open_beside(self))
	_btn(io_bar, "Save", "Save composition to a JSON file  [Ctrl+S]", func(): _open_save())
	_btn(io_bar, "Load", "Load composition from a JSON file", func(): _open_load())
	_btn(io_bar, "Dup",  "Duplicate selected object  [Ctrl+D]", func(): duplicate_selected())

	# Export toolbar: Capture | Record | Folder. Screenshot scale, record fps, and
	# record duration all live in the Capture tab (CaptureManager's schema).
	var ex_bar := HBoxContainer.new()
	_panel_body.add_child(ex_bar)
	_btn(ex_bar, "Capture", "Screenshot (UI hidden, saved to user://) — scale in the Capture tab", func(): _do_screenshot())
	_rec_button = Button.new()
	_rec_button.text = "● Rec"
	_rec_button.tooltip_text = "Start/stop image-sequence recording to user:// — UI is hidden while recording; press R to stop. fps / duration in the Capture tab"
	_rec_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rec_button.pressed.connect(_toggle_recording)
	ex_bar.add_child(_rec_button)
	# Open the folder captures/recordings are saved into (compact, non-expanding).
	var folder_btn := Button.new()
	folder_btn.text = "📁"
	folder_btn.tooltip_text = "Open the folder where screenshots & recordings are saved"
	folder_btn.pressed.connect(_open_output_folder)
	ex_bar.add_child(folder_btn)

	# Status / hint line
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(0, 14)
	_panel_body.add_child(_status_label)

	_panel_body.add_child(HSeparator.new())

	# Shortcut reminder
	var hint := Label.new()
	hint.text = "Tab cycle · H panel · F11 fullscreen · Del remove · F focus · Space anim · R record · P show · N next"
	hint.add_theme_font_size_override("font_size", 9)
	hint.modulate = Color(1, 1, 1, 0.45)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.add_child(hint)

	_panel_body.add_child(HSeparator.new())

	# Parameters split into tabs: Global (camera / scene / HUD / ring / wall / …),
	# Selection (the active object), and Capture (screenshot + recording settings).
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_body.add_child(tabs)

	# --- Global tab ---
	# Explicit section order: Scene → LED Wall → HUD Logo → Fog → Audio Reactivity,
	# then everything else. SceneEnvironment's schema carries both "Scene" and "Fog"
	# sections, so they're populated separately (filtered by title) to let Fog sit
	# after the HUD rather than immediately under Scene.
	var global_content := _make_scroll_tab(tabs, "Global")
	if _scene and _scene.has_method("get_param_schema"):
		_populate(global_content, _scene, _scene.get_param_schema(), ["Scene"])
	if _wall and _wall.has_method("get_param_schema"):
		_populate(global_content, _wall, _wall.get_param_schema())
	if _hud and _hud.has_method("get_param_schema"):
		_populate(global_content, _hud, _hud.get_param_schema())
	if _scene and _scene.has_method("get_param_schema"):
		_populate(global_content, _scene, _scene.get_param_schema(), ["Fog"])
	if _audio and _audio.has_method("get_param_schema"):
		_populate(global_content, _audio, _audio.get_param_schema())
	# Everything else, in the original relative order.
	if _camera and _camera.has_method("get_param_schema"):
		_populate(global_content, _camera, _camera.get_param_schema())
	if _gizmo and _gizmo.has_method("get_param_schema"):
		_populate(global_content, _gizmo, _gizmo.get_param_schema())
	if _influence_ctrl and _influence_ctrl.has_method("get_param_schema"):
		_populate(global_content, _influence_ctrl, _influence_ctrl.get_param_schema())
	if _skel_bind and _skel_bind.has_method("get_param_schema"):
		_populate(global_content, _skel_bind, _skel_bind.get_param_schema())
	if _two_hand and _two_hand.has_method("get_param_schema"):
		_populate(global_content, _two_hand, _two_hand.get_param_schema())
	if _postfx and _postfx.has_method("get_param_schema"):
		_populate(global_content, _postfx, _postfx.get_param_schema())
	if _perf and _perf.has_method("get_param_schema"):
		_populate(global_content, _perf, _perf.get_param_schema())

	# --- Selection tab: just the selected object's controls (show_object fills it) ---
	_object_host = _make_scroll_tab(tabs, "Selection")

	if _show:
		_build_show_tab(_make_scroll_tab(tabs, "Show"))

	# --- Capture tab: Screen Capture + Record settings (CaptureManager schema),
	# plus the LED Wall window/resolution actions duplicated here since they frame
	# what a capture will contain (they call the same WallConfig methods). ---
	if _capture and _capture.has_method("get_param_schema"):
		var capture_content := _make_scroll_tab(tabs, "Capture")
		_populate(capture_content, _capture, _capture.get_param_schema())
		if _wall and _wall.has_method("apply_resolution") and _wall.has_method("fit_to_monitor"):
			var win := _add_section(capture_content, "Window / Render")
			_add_action(win, _wall, {"name": "apply_resolution",
				"label": "Apply Resolution to Window",
				"hint": "Resize the window to the LED Wall pixel resolution (set in the LED Wall section)"})
			_add_action(win, _wall, {"name": "fit_to_monitor",
				"label": "Fit to Current Monitor",
				"hint": "Fullscreen the render to fill the monitor the window is on"})

## Show tab: transport buttons and the preset checklist, then ShowPlayer's settings.
func _build_show_tab(content: VBoxContainer) -> void:
	var body := _add_section(content, "Show")
	var bar := HBoxContainer.new()
	body.add_child(bar)
	_btn(bar, "◀ Prev", "Previous preset  [Shift+N]", func(): _show.previous())
	_show_button = Button.new()
	_show_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show_button.tooltip_text = "Play through the chosen presets. This replaces what is on screen  [P]"
	_show_button.pressed.connect(_show.toggle)
	bar.add_child(_show_button)
	_btn(bar, "Next ▶", "Next preset  [N]", func(): _show.next())
	_add_status(body, _show, {"name": "play_status", "label": "Now", "interval": 0.25})
	_show_picker = PresetBrowser.new()
	_show_picker.multi = true
	add_child(_show_picker)
	_show_picker.selection_changed.connect(_show.set_picked)
	_btn(body, "Choose Presets…", "Tick the presets that take part in the show", func():
		_show_picker.set_selection(_show.picked)
		_show_picker.open_beside(self))
	_add_status(body, _show, {"name": "picked_status", "label": "Chosen", "interval": 0.25})
	_populate(content, _show, _show.get_param_schema())
	_show.changed.connect(_on_show_changed)
	_on_show_changed()

func _on_show_changed() -> void:
	_show_button.text = "■ Stop" if _show.playing else "▶ Start"
	_show_button.disabled = _show.picked.is_empty()
	if _show.playing:
		_presets.clear_current()

## Build a scrollable tab page in `tabs` titled `title`, returning its content
## VBox to populate. The TabContainer uses the page node's name as the tab label.
func _make_scroll_tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 4)
	scroll.add_child(content)
	return content

func _btn(parent: Node, text: String, tip: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	parent.add_child(b)

# ---------------------------------------------------------------------------
# Fullscreen / clean-view mode
# ---------------------------------------------------------------------------
## Enter (or leave) the clean presentation view: the OS window goes fullscreen and
## every option below the top bar is hidden, collapsing the dock to a small chip in
## the corner that holds only the toggle. Idempotent and safe to drive from either
## the panel button or the F11 shortcut (keeps the button's pressed state in sync).
func _set_fullscreen(on: bool) -> void:
	_fullscreen = on
	if _panel_body:
		_panel_body.visible = not on
	if _title_label:
		_title_label.visible = not on
	if _fs_button and _fs_button.button_pressed != on:
		_fs_button.button_pressed = on
	# Collapse the dock to a small top-right chip (just the toggle) so it stops
	# covering the view; restore the full-height dock when leaving fullscreen.
	if on:
		custom_minimum_size.x = 0.0  # the 340 floor would otherwise keep it full-width
		offset_left = -56.0
		anchor_bottom = 0.0
		offset_bottom = 48.0
	else:
		custom_minimum_size.x = _PANEL_WIDTH
		offset_left = -float(_PANEL_WIDTH)
		anchor_bottom = 1.0
		offset_bottom = 0.0
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

## Public entry point for the F11 keyboard shortcut (InputManager).
func toggle_fullscreen() -> void:
	_set_fullscreen(not _fullscreen)

# ---------------------------------------------------------------------------
# Object list
# ---------------------------------------------------------------------------
func _refresh_object_list() -> void:
	if _obj_selector == null:
		return
	_obj_selector.clear()
	for obj in _manager.objects:
		_obj_selector.add_item(_manager.display_name(obj))
	var idx := _manager.objects.find(_manager.selected)
	if idx >= 0:
		_obj_selector.select(idx)

## A Transform section (Position + Rotation XYZ) shown above the selected object's
## schema controls. Edits the node's `position` / `rotation_degrees` directly — both
## are serialized by CompositionIO on their own (not via any object's param schema),
## so they aren't part of get_param_schema(); rendering them here gives every managed
## object manual XYZ position + orientation fields. The wide position range covers
## off-origin layouts; rotation is Euler degrees.
func _add_transform_section(host: VBoxContainer, obj: Node3D) -> void:
	var body := _add_section(host, "Transform")
	_add_vector3(body, obj, {"name": "position", "min": -1000.0, "max": 1000.0,
		"step": 0.05, "unit": "m", "hint": "World XYZ position"})
	_add_vector3(body, obj, {"name": "rotation_degrees", "label": "Rotation",
		"min": -360.0, "max": 360.0, "step": 1.0, "unit": "°",
		"hint": "Orientation (Euler degrees)"})

func _on_object_selected(index: int) -> void:
	if index >= 0 and index < _manager.objects.size():
		_manager.select(_manager.objects[index])

func show_object(obj: Node3D) -> void:
	if _object_host == null:
		return
	for c in _object_host.get_children():
		c.queue_free()
	if obj:
		_add_transform_section(_object_host, obj)
	if obj and obj.has_method("get_param_schema"):
		_populate(_object_host, obj, obj.get_param_schema())
	var idx := _manager.objects.find(obj)
	if idx >= 0 and _obj_selector and _obj_selector.selected != idx:
		_obj_selector.select(idx)

# ---------------------------------------------------------------------------
# IO actions (some are public for InputManager)
# ---------------------------------------------------------------------------
func _on_preset_picked(preset: String) -> void:
	_apply_composition(BuiltInPresets.PRESETS[preset])
	_show_status("Loaded preset: " + preset)

## Route a full-composition load through Main's animated transition (camera +
## background + surviving params glide over scene.transition_duration). Falls
## back to an instant CompositionIO.apply if Main wasn't wired in.
func _apply_composition(data: Dictionary) -> void:
	if _main and _main.has_method("apply_composition"):
		_main.apply_composition(data)
	else:
		CompositionIO.apply(data, _manager, _camera, _scene, _hud, _gizmo, _wall, _audio, _influence_ctrl, _postfx, _skel_bind, _two_hand)

func _open_save() -> void:
	_ensure_dialogs()
	_save_dlg.popup_centered()

func _open_load() -> void:
	_ensure_dialogs()
	_load_dlg.popup_centered()

func trigger_save() -> void:
	_open_save()

func _do_save(path: String) -> void:
	var data := CompositionIO.serialize(_manager, _camera, _scene, _hud, _gizmo, _wall, _audio, _influence_ctrl, _postfx, _skel_bind, _two_hand)
	var err := CompositionIO.save_json(path, data)
	_show_status("Saved: " + path.get_file() if err == OK else "Save failed (%d)" % err)

func _do_load(path: String) -> void:
	var data := CompositionIO.load_json(path)
	if data.is_empty():
		_show_status("Load failed: empty or invalid file")
		return
	_apply_composition(data)
	_presets.clear_current()
	_show_status("Loaded: " + path.get_file())

func duplicate_selected() -> void:
	if _manager.selected == null:
		return
	var type := _manager._type_label(_manager.selected)
	var data := CompositionIO.serialize_object(_manager.selected, type)
	var obj := CompositionIO.create_object(data, _manager)
	if obj:
		obj.position = _manager.selected.position + Vector3(3.5, 0.0, 0.0)
	_show_status("Duplicated " + type)

func _ensure_dialogs() -> void:
	if _save_dlg:
		return
	_save_dlg = FileDialog.new()
	_save_dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dlg.access = FileDialog.ACCESS_FILESYSTEM
	_save_dlg.filters = PackedStringArray(["*.json ; JSON Composition"])
	_save_dlg.size = Vector2i(640, 460)
	_save_dlg.title = "Save Composition"
	_save_dlg.file_selected.connect(_do_save)
	get_tree().root.add_child(_save_dlg)

	_load_dlg = FileDialog.new()
	_load_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_load_dlg.access = FileDialog.ACCESS_FILESYSTEM
	_load_dlg.filters = PackedStringArray(["*.json ; JSON Composition"])
	_load_dlg.size = Vector2i(640, 460)
	_load_dlg.title = "Load Composition"
	_load_dlg.file_selected.connect(_do_load)
	get_tree().root.add_child(_load_dlg)

# ---------------------------------------------------------------------------
# Export actions
# ---------------------------------------------------------------------------
func _do_screenshot() -> void:
	if _capture == null:
		_show_status("No capture manager connected")
		return
	_capture.take_screenshot()

## Open the OS file browser at the folder captures/recordings are written to
## (user://). shell_open on the globalized absolute path launches the system file
## manager; the dir is ensured first so it opens even before the first save.
func _open_output_folder() -> void:
	var dir := ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(dir)
	if OS.shell_open(dir) == OK:
		_show_status("Opened: " + dir)
	else:
		_show_status("Couldn't open folder: " + dir)

## Public entry point for the R keyboard shortcut (InputManager) — needed because
## recording hides the panel (and thus the Rec button), so a shortcut must be able
## to stop it.
func toggle_recording() -> void:
	_toggle_recording()

func _toggle_recording() -> void:
	if _capture == null:
		_show_status("No capture manager connected")
		return
	# CaptureManager owns the fps / duration settings; the Rec button text + status
	# are driven by its recording_started / recording_stopped signals, so a
	# duration auto-stop updates the button just like a manual stop.
	_capture.toggle_recording()

func _on_screenshot_saved(path: String) -> void:
	_show_status("Saved: " + path.get_file())

func _on_recording_started(dir: String) -> void:
	if _rec_button:
		_rec_button.text = "■ Stop"
	_show_status("Recording → " + dir.get_file())

func _on_recording_stopped(frames: int, dir: String) -> void:
	if _rec_button:
		_rec_button.text = "● Rec"
	_show_status("%d frames → %s" % [frames, dir.get_file()])

func _show_status(msg: String) -> void:
	if not _status_label:
		return
	_status_label.text = msg
	get_tree().create_timer(5.0).timeout.connect(func():
		if _status_label and _status_label.text == msg:
			_status_label.text = "")

# ---------------------------------------------------------------------------
# Schema -> controls
# ---------------------------------------------------------------------------
## Render an object's schema into `host`. When `only` is non-empty, only sections
## whose title is in it are rendered (used to split SceneEnvironment's Scene / Fog
## sections into different spots in the global order); empty renders every section.
func _populate(host: VBoxContainer, obj: Object, schema: Array, only: Array = []) -> void:
	for section in schema:
		if not only.is_empty() and not (section["title"] in only):
			continue
		var body := _add_section(host, section["title"])
		for prop in section["props"]:
			_add_control(body, obj, prop)

func _add_section(host: VBoxContainer, title: String) -> VBoxContainer:
	var sec := VBoxContainer.new()
	host.add_child(sec)
	var header := Button.new()
	header.toggle_mode = true
	header.button_pressed = true
	header.text = "▼  " + title
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	sec.add_child(header)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	sec.add_child(body)
	header.toggled.connect(func(pressed: bool):
		body.visible = pressed
		header.text = ("▼  " if pressed else "▶  ") + title)
	return body

func _add_control(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	match prop["type"]:
		"float", "int":   _add_number(body, obj, prop)
		"int_field":      _add_int_field(body, obj, prop)
		"string":         _add_string(body, obj, prop)
		"bool":           _add_bool(body, obj, prop)
		"color":          _add_color(body, obj, prop)
		"enum":           _add_enum(body, obj, prop)
		"vector3":        _add_vector3(body, obj, prop)
		"colormap_preset": _add_colormap(body, obj, prop)
		"action":         _add_action(body, obj, prop)
		"status":         _add_status(body, obj, prop)

## Append a small dimmed unit label (e.g. "s", "u", "Hz") to a slider row when the
## schema prop carries a "unit" key. No-op for unitless props. Spin-box controls
## (int_field / vector3) instead use the SpinBox's built-in `suffix`.
func _add_unit_label(row: HBoxContainer, prop: Dictionary) -> void:
	var unit: String = prop.get("unit", "")
	if unit == "":
		return
	var lbl := Label.new()
	lbl.text = unit
	lbl.custom_minimum_size = Vector2(26, 0)
	lbl.modulate = Color(1, 1, 1, 0.5)
	lbl.tooltip_text = "Unit: " + unit
	row.add_child(lbl)

func _row(body: VBoxContainer, label_text: String, tip: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	# Narrow-ish fixed column so the value-side controls (sliders, readouts, the
	# three vector3 spin boxes) keep room and don't clip off the right edge.
	label.custom_minimum_size = Vector2(88, 0)
	label.clip_text = true
	if tip:
		label.tooltip_text = tip
	row.add_child(label)
	body.add_child(row)
	return row

## A button that invokes a named method on the object (not a stored value).
## CompositionIO skips "action" props, so nothing is serialized. For a managed
## object we rebuild its controls afterward so changed properties show their new
## values (e.g. randomized seeds). Global modules (camera/scene/hud) live in the
## static section and aren't refreshed — their setters keep the view in sync.
func _add_action(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var method: String = prop["name"]
	var btn := Button.new()
	btn.text = prop.get("label", method.capitalize())
	btn.tooltip_text = prop.get("hint", "")
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func():
		if obj.has_method(method):
			obj.call(method)
		if _manager and obj in _manager.objects:
			show_object(obj))
	body.add_child(btn)

## Read-only live status readout. Calls the named method on the object for its
## current string and re-polls a few times a second so a connection that comes up
## (or drops) while the panel is open updates without reselecting. Carries no
## stored value — CompositionIO skips "status" props like it does "action".
func _add_status(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var method: String = prop["name"]
	var row := _row(body, prop.get("label", "Status"), prop.get("hint", ""))
	var value := Label.new()
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(value)
	var refresh := func():
		if is_instance_valid(obj) and obj.has_method(method):
			value.text = str(obj.call(method))
	refresh.call()
	# Poll on a timer parented to the label, so it's freed when the controls rebuild.
	var timer := Timer.new()
	timer.wait_time = prop.get("interval", 0.5)
	timer.autostart = true
	timer.timeout.connect(func(): refresh.call())
	value.add_child(timer)

func _add_number(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var is_int: bool = prop["type"] == "int"
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var slider := HSlider.new()
	slider.min_value = prop.get("min", 0.0)
	slider.max_value = prop.get("max", 1.0)
	slider.step = prop.get("step", 0.01)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value = obj.get(pname)
	row.add_child(slider)
	var readout := Label.new()
	readout.custom_minimum_size = Vector2(40, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.text = _fmt(obj.get(pname), is_int)
	row.add_child(readout)
	_add_unit_label(row, prop)

	# Capture value before drag so undo records the before/after pair. A one-slot
	# array is shared by reference across the lambdas — plain locals are captured
	# by value, so a write in one lambda wouldn't be visible to another.
	var drag_start: Array = [null]
	slider.drag_started.connect(func():
		drag_start[0] = obj.get(pname))
	slider.value_changed.connect(func(v: float):
		var out: Variant
		if is_int:
			out = int(round(v))
		else:
			out = v
		obj.set(pname, out)
		readout.text = _fmt(out, is_int))
	slider.drag_ended.connect(func(changed: bool):
		if changed and _undo != null and drag_start[0] != null:
			_undo.record_property(obj, pname, drag_start[0], obj.get(pname)))

## Integer entry as a SpinBox (typed/stepped number field) rather than a slider —
## for values you want to set exactly, like an OptiTrack rigid-body asset ID.
func _add_int_field(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var sb := SpinBox.new()
	sb.min_value = prop.get("min", 0)
	sb.max_value = prop.get("max", 9999)
	sb.step = prop.get("step", 1)
	sb.rounded = true
	sb.suffix = prop.get("unit", "")
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.value = obj.get(pname)
	row.add_child(sb)
	var before: Array = [int(obj.get(pname))]
	sb.value_changed.connect(func(v: float):
		var iv := int(round(v))
		if iv == before[0]:
			return
		obj.set(pname, iv)
		if _undo:
			_undo.record_property(obj, pname, before[0], iv)
		before[0] = iv)

## Single-line text field (e.g. an IP address). Commits on Enter or focus loss and
## records one undo step per edit session (the value at focus-in vs focus-out).
func _add_string(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var edit := LineEdit.new()
	edit.text = str(obj.get(pname))
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	var before: Array = [str(obj.get(pname))]
	edit.focus_entered.connect(func(): before[0] = str(obj.get(pname)))
	var commit := func(t: String):
		if t == before[0]:
			return
		obj.set(pname, t)
		if _undo:
			_undo.record_property(obj, pname, before[0], t)
		before[0] = t
	edit.text_submitted.connect(func(t: String): commit.call(t))
	edit.focus_exited.connect(func(): commit.call(edit.text))

func _add_bool(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var cb := CheckButton.new()
	cb.button_pressed = obj.get(pname)
	row.add_child(cb)
	cb.toggled.connect(func(p: bool):
		var old: Variant = obj.get(pname)
		obj.set(pname, p)
		if _undo:
			_undo.record_property(obj, pname, old, p))

func _add_color(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var picker := ColorPickerButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.color = obj.get(pname)
	row.add_child(picker)
	# One-slot array shared by reference across lambdas (see _add_number). pressed
	# fires before the popup appears — snapshot the pre-edit color for undo.
	var color_before: Array = [Color()]
	picker.pressed.connect(func():
		color_before[0] = obj.get(pname))
	picker.color_changed.connect(func(c: Color):
		obj.set(pname, c))
	picker.popup_closed.connect(func():
		if _undo:
			_undo.record_property(obj, pname, color_before[0], obj.get(pname)))

func _add_enum(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, pname.capitalize(), prop.get("hint", ""))
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for o in prop["options"]:
		opt.add_item(o)
	opt.selected = int(obj.get(pname))
	row.add_child(opt)
	opt.item_selected.connect(func(i: int):
		var old: Variant = obj.get(pname)
		obj.set(pname, i)
		if _undo:
			_undo.record_property(obj, pname, old, i))

func _add_vector3(body: VBoxContainer, obj: Object, prop: Dictionary) -> void:
	var pname: String = prop["name"]
	var row := _row(body, prop.get("label", pname.capitalize()), prop.get("hint", ""))
	var current: Vector3 = obj.get(pname)
	var spins: Array[SpinBox] = []
	var unit: String = prop.get("unit", "")
	for axis in 3:
		var sb := SpinBox.new()
		sb.min_value = prop.get("min", -100.0)
		sb.max_value = prop.get("max", 100.0)
		sb.step = prop.get("step", 0.05)
		sb.suffix = unit
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.value = current[axis]
		row.add_child(sb)
		spins.append(sb)
	for axis in 3:
		spins[axis].value_changed.connect(func(_v: float):
			obj.set(pname, Vector3(spins[0].value, spins[1].value, spins[2].value)))

func _add_colormap(body: VBoxContainer, obj: Object, _prop: Dictionary) -> void:
	var row := _row(body, "Colormap", "Gradient used to color this object")
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in PRESET_NAMES:
		opt.add_item(n)
	# "Custom" trails the built-in presets and reveals the inline gradient editor.
	opt.add_item("Custom…")
	var custom_idx := PRESET_NAMES.size()
	row.add_child(opt)

	# Editor host directly below the dropdown, filled only while the colormap is a
	# CUSTOM gradient; a built-in preset leaves it empty.
	var editor := VBoxContainer.new()
	editor.add_theme_constant_override("separation", 2)
	body.add_child(editor)

	var cm: GradientColormap = obj.get("colormap")
	if cm and cm.preset == GradientColormap.Preset.CUSTOM:
		opt.selected = custom_idx
	elif cm:
		var idx := PRESET_VALUES.find(cm.preset)
		opt.selected = idx if idx >= 0 else 0

	opt.item_selected.connect(func(i: int):
		if i == custom_idx:
			# Seed the custom gradient from whatever is showing now, so switching to
			# Custom starts identical and the user edits from there.
			obj.set("colormap", _custom_colormap_from(obj.get("colormap")))
		else:
			obj.set("colormap", GradientColormap.create(PRESET_VALUES[i]))
		_refresh_colormap_editor(editor, obj))

	_refresh_colormap_editor(editor, obj)

## Build a fresh preset=CUSTOM colormap whose gradient copies `src` (or a plain
## black→white ramp when there's nothing to copy). Used when the user picks
## "Custom" so editing begins from the currently-shown colors.
func _custom_colormap_from(src: GradientColormap) -> GradientColormap:
	var cm := GradientColormap.new()
	cm.preset = GradientColormap.Preset.CUSTOM
	var g := Gradient.new()
	if src and src.gradient and src.gradient.get_point_count() > 0:
		var po := PackedFloat32Array()
		var pc := PackedColorArray()
		for i in src.gradient.get_point_count():
			po.append(src.gradient.get_offset(i))
			pc.append(src.gradient.get_color(i))
		g.offsets = po
		g.colors = pc
	else:
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color.BLACK, Color.WHITE])
	cm.set_gradient(g)
	return cm

## (Re)build the inline gradient editor: a preview strip, one row per stop
## (color picker · draggable offset · remove), and an add button. Shown only for a
## CUSTOM colormap. Rows index a stable per-refresh model (creation order); the
## baked Gradient is always sorted by offset, so dragging a stop past another never
## desyncs the rows. Structural edits (add/remove) rebuild the editor.
func _refresh_colormap_editor(editor: VBoxContainer, obj: Object) -> void:
	for c in editor.get_children():
		c.queue_free()
	var cm: GradientColormap = obj.get("colormap")
	if cm == null or cm.preset != GradientColormap.Preset.CUSTOM or cm.gradient == null:
		return

	# Stable model in creation order; the baked gradient re-sorts a copy.
	var model: Array = []
	for i in cm.gradient.get_point_count():
		model.append({"off": cm.gradient.get_offset(i), "col": cm.gradient.get_color(i)})

	var strip := TextureRect.new()
	strip.texture = cm.get_texture()
	strip.custom_minimum_size = Vector2(0, 18)
	strip.stretch_mode = TextureRect.STRETCH_SCALE
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor.add_child(strip)

	for i in model.size():
		var stop_row := HBoxContainer.new()
		editor.add_child(stop_row)

		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(44, 0)
		picker.color = model[i]["col"]
		stop_row.add_child(picker)
		picker.color_changed.connect(func(c: Color):
			model[i]["col"] = c
			_apply_custom_model(cm, model))

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = model[i]["off"]
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stop_row.add_child(slider)
		slider.value_changed.connect(func(v: float):
			model[i]["off"] = v
			_apply_custom_model(cm, model))

		var rm := Button.new()
		rm.text = "✕"
		rm.tooltip_text = "Remove this stop"
		rm.disabled = model.size() <= 2  # a gradient needs at least two stops
		stop_row.add_child(rm)
		rm.pressed.connect(func():
			if model.size() > 2:
				model.remove_at(i)
				_apply_custom_model(cm, model)
				_refresh_colormap_editor(editor, obj))

	var add_btn := Button.new()
	add_btn.text = "+ Add Stop"
	add_btn.tooltip_text = "Insert a new gradient stop at the midpoint"
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(func():
		model.append({"off": 0.5, "col": Color.WHITE})
		_apply_custom_model(cm, model)
		_refresh_colormap_editor(editor, obj))
	editor.add_child(add_btn)

## Bake `model` (a list of {off, col}) into `cm`'s gradient — sorted by offset so
## interpolation is correct regardless of row order. set_gradient emits `changed`,
## which every object connects to its color re-apply, and re-bakes the shared
## preview texture in place.
func _apply_custom_model(cm: GradientColormap, model: Array) -> void:
	var sorted := model.duplicate()
	sorted.sort_custom(func(a, b): return a["off"] < b["off"])
	var g := Gradient.new()
	var po := PackedFloat32Array()
	var pc := PackedColorArray()
	for s in sorted:
		po.append(s["off"])
		pc.append(s["col"])
	g.offsets = po
	g.colors = pc
	cm.set_gradient(g)

func _fmt(v: Variant, is_int: bool) -> String:
	return ("%d" % int(v)) if is_int else ("%.2f" % float(v))

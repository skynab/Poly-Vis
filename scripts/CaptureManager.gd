extends Node
## Screenshot export and image-sequence recorder (Prompt 6.2).
##
## Attach to Main. Set ui_layer so the panel hides during still captures.
## capture() defers one frame so the 3D scene is fully rendered before grab.
## start_recording() writes numbered PNGs to user://sequence_TIMESTAMP/.
class_name CaptureManager

signal screenshot_saved(path: String)
signal recording_started(dir: String)
signal recording_stopped(frame_count: int, dir: String)

var ui_layer: CanvasLayer = null

## --- Settings (rendered in the panel's Capture tab; machine/session prefs, not
## serialized into compositions) ---
## Screenshot upscale factor (Lanczos) applied to the saved image. 1 = native res.
var capture_scale: int = 1
## Recorded image-sequence frame rate.
var record_fps: int = 24
## Auto-stop the recording after this many seconds (0 = record until stopped).
var record_duration: float = 0.0

var _recording := false
var _frame := 0
var _fps := 24
var _dir := ""
var _accum := 0.0
var _elapsed := 0.0  # seconds since the current recording started (for record_duration)

# ---------------------------------------------------------------------------
func capture(scale: int = 1) -> void:
	_set_ui(false)
	# Wait a full idle + draw cycle so the framebuffer we grab is actually rendered
	# with the UI hidden — process_frame alone can grab the previous, UI-visible frame.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_set_ui(true)
	if scale > 1:
		img.resize(img.get_width() * scale, img.get_height() * scale,
				Image.INTERPOLATE_LANCZOS)
	var ts := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://screenshot_%s.png" % ts
	img.save_png(path)
	screenshot_saved.emit(path)

## Convenience wrapper used by the panel button / Capture tab — screenshots at the
## configured `capture_scale`.
func take_screenshot() -> void:
	capture(capture_scale)

# ---------------------------------------------------------------------------
func start_recording(fps: int = 24) -> String:
	if _recording:
		stop_recording()
	_fps = fps
	_frame = 0
	_accum = 0.0
	_elapsed = 0.0
	var ts := Time.get_datetime_string_from_system().replace(":", "-")
	_dir = "user://sequence_%s" % ts
	DirAccess.make_dir_absolute(_dir)
	# Hide the UI for the whole recording so the panel/FPS overlay stay out of every
	# frame. The panel is thus hidden while recording — stop via the R shortcut
	# (InputManager) or the (now hidden) Rec button.
	_set_ui(false)
	_recording = true
	recording_started.emit(_dir)
	return _dir

func stop_recording() -> void:
	if not _recording:
		return
	_recording = false
	_set_ui(true)
	recording_stopped.emit(_frame, _dir)

## Start recording (at `record_fps`) or stop it, whichever applies. Used by the
## panel's Record button, the R shortcut, and the Capture tab action.
func toggle_recording() -> void:
	if _recording:
		stop_recording()
	else:
		start_recording(record_fps)

func is_recording() -> bool:
	return _recording

func frame_count() -> int:
	return _frame

# ---------------------------------------------------------------------------
func _set_ui(visible: bool) -> void:
	if ui_layer:
		ui_layer.visible = visible

func _process(delta: float) -> void:
	if not _recording:
		return
	_elapsed += delta
	_accum += delta
	var interval := 1.0 / _fps
	while _accum >= interval:
		_accum -= interval
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/frame_%05d.png" % [_dir, _frame])
		_frame += 1
	# Auto-stop once the configured duration elapses (0 = record until stopped).
	if record_duration > 0.0 and _elapsed >= record_duration:
		stop_recording()

## Live status for the Capture tab: idle, or elapsed / target time + frame count.
func record_status() -> String:
	if not _recording:
		return "Idle"
	if record_duration > 0.0:
		return "● REC  %.1f / %.0f s  ·  %d frames" % [_elapsed, record_duration, _frame]
	return "● REC  %.1f s  ·  %d frames" % [_elapsed, _frame]

## Schema consumed by the ParameterPanel's Capture tab. These are machine/session
## preferences (like RenderScale), deliberately NOT threaded through CompositionIO.
func get_param_schema() -> Array:
	return [
		{"title": "Screen Capture", "props": [
			{"name": "capture_scale", "type": "int", "min": 1, "max": 4, "step": 1, "unit": "×",
				"hint": "Lanczos upscale factor for the saved screenshot (1 = native resolution)"},
		]},
		{"title": "Record", "props": [
			{"name": "record_fps", "type": "int_field", "min": 1, "max": 120, "step": 1, "unit": "fps",
				"hint": "Frame rate of the recorded PNG sequence"},
			{"name": "record_duration", "type": "float", "min": 0.0, "max": 300.0, "step": 1.0, "unit": "s",
				"hint": "Auto-stop the recording after this long (0 = record until stopped)"},
			{"name": "record_status", "type": "status", "label": "Status", "interval": 0.25},
		]},
	]

extends RefCounted
## Physical/pixel description of the LED wall the visualization is displayed on.
##
## The app is meant to render onto an LED wall while a real object (tracked by
## OptiTrack) moves in front of it. To place the influence where the object
## physically is on the wall, we need the wall's real size (metres) and its pixel
## resolution. This schema-driven global module (like SceneEnvironment / HudLogo)
## holds those numbers, applies the resolution to the window, and converts a
## physical position to a normalized screen coordinate.
##
## Editable in the ParameterPanel and serialized by CompositionIO under "wall".
class_name WallConfig

## Physical wall size in metres.
var physical_width: float = 3.0
var physical_height: float = 2.0
## Native pixel resolution of the wall (the app should render at this size).
var pixel_width: int = 1920
var pixel_height: int = 1080
## Physical centre of the wall in OptiTrack/world metres — the tracked object's
## position is measured relative to this when mapping onto the wall.
var origin: Vector3 = Vector3.ZERO

func reset_defaults() -> void:
	physical_width = 3.0
	physical_height = 2.0
	pixel_width = 1920
	pixel_height = 1080
	origin = Vector3.ZERO

## Action: resize the app window to the wall's native pixel resolution so the
## render maps 1:1 to the LED panels. (Combine with F11 fullscreen on the wall's
## display for a borderless output.)
func apply_resolution() -> void:
	if pixel_width <= 0 or pixel_height <= 0:
		return
	var sz := Vector2i(pixel_width, pixel_height)
	# window_set_size is ignored while the window is maximized or fullscreen, so
	# return to windowed mode first or the resize silently does nothing.
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	# The project uses "canvas_items" stretch, which keeps a fixed 2D base size and
	# scales it to the window — so the rendered output never actually matches the new
	# size until the content-scale base is updated too. Point it at the wall
	# resolution so the scene renders 1:1 (no upscale blur).
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var root: Window = (ml as SceneTree).root
		if root:
			root.content_scale_size = sz

## Action: make the render fill the entire monitor the window is currently on.
## Goes (borderless) fullscreen on that screen and matches the content-scale base to
## the monitor's resolution so the viewing space fills it 1:1.
func fit_to_monitor() -> void:
	var screen := DisplayServer.window_get_current_screen()
	var screen_size := DisplayServer.screen_get_size(screen)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var root: Window = (ml as SceneTree).root
		if root and screen_size.x > 0 and screen_size.y > 0:
			root.content_scale_size = screen_size

## Map a physical position (metres, OptiTrack/world space) to a normalized screen
## coordinate [0,1] across the wall: X → horizontal, Y → vertical (Y measured up,
## screen V flipped). Used by InfluenceController to place a tracked influence at
## the object's real spot on the rendered wall.
func physical_to_uv(world_metres: Vector3) -> Vector2:
	var local := world_metres - origin
	var u := 0.5 + local.x / maxf(physical_width, 0.0001)
	var v := 0.5 - local.y / maxf(physical_height, 0.0001)
	return Vector2(u, v)

## Pixel aspect ratio (width / height), e.g. for matching the camera framing.
func aspect() -> float:
	return float(pixel_width) / float(pixel_height) if pixel_height != 0 else 1.0

func get_param_schema() -> Array:
	return [{
		"title": "LED Wall",
		"props": [
			{"name": "physical_width", "type": "float", "min": 0.1, "max": 50.0, "step": 0.05,
				"unit": "m", "hint": "Wall width in metres"},
			{"name": "physical_height", "type": "float", "min": 0.1, "max": 50.0, "step": 0.05,
				"unit": "m", "hint": "Wall height in metres"},
			{"name": "pixel_width", "type": "int_field", "min": 1, "max": 16384, "step": 1,
				"unit": "px", "hint": "Wall horizontal resolution"},
			{"name": "pixel_height", "type": "int_field", "min": 1, "max": 16384, "step": 1,
				"unit": "px", "hint": "Wall vertical resolution"},
			{"name": "origin", "type": "vector3", "unit": "m", "hint": "Physical wall centre (metres)"},
			{"name": "apply_resolution", "type": "action", "label": "Apply Resolution to Window",
				"hint": "Resize the window to the wall's pixel resolution"},
			{"name": "fit_to_monitor", "type": "action", "label": "Fit to Current Monitor",
				"hint": "Fullscreen the render to fill the monitor the window is on"},
		]
	}]

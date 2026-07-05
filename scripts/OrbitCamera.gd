@tool
extends Camera3D
## Orbit / pan / zoom camera controller for inspecting visualizations.
##
## Controls:
##   - Right mouse drag       : orbit around the target (3D rotation)
##   - Middle mouse drag      : pan the target
##   - Mouse wheel            : zoom (dolly toward/away from target)
class_name OrbitCamera

@export var target: Vector3 = Vector3.ZERO: set = set_target
@export_range(0.5, 100.0) var distance: float = 6.0: set = set_distance
@export_range(0.01, 5.0) var orbit_speed: float = 0.01
@export_range(0.001, 1.0) var pan_speed: float = 0.005
@export_range(1.01, 2.0) var zoom_step: float = 1.1
@export_range(0.5, 50.0) var min_distance: float = 1.0
@export_range(1.0, 500.0) var max_distance: float = 100.0

func set_target(v: Vector3) -> void:
	target = v
	if is_inside_tree():
		_update_transform()

func set_distance(v: float) -> void:
	distance = v
	if is_inside_tree():
		_update_transform()

# Default framing restored by reset_view() — the same values the camera starts at.
const DEFAULT_TARGET := Vector3.ZERO
const DEFAULT_DISTANCE := 6.0
const DEFAULT_YAW := 0.6
const DEFAULT_PITCH := 0.5

## Restore the default framing (centred target, default distance + orbit angles).
## Exposed as a panel button so a view rotated or panned into an unusable state is
## always recoverable in one click.
func reset_view() -> void:
	target = DEFAULT_TARGET
	distance = DEFAULT_DISTANCE
	_yaw = DEFAULT_YAW
	_pitch = DEFAULT_PITCH
	_update_transform()

## Schema consumed by the ParameterPanel (Prompt 4.1).
func get_param_schema() -> Array:
	return [{
		"title": "Camera",
		"props": [
			{"name": "target", "type": "vector3", "unit": "m"},
			{"name": "distance", "type": "float", "min": 0.5, "max": 100.0, "step": 0.1, "unit": "m"},
			{"name": "orbit_speed", "type": "float", "min": 0.01, "max": 5.0, "step": 0.01},
			{"name": "pan_speed", "type": "float", "min": 0.001, "max": 1.0, "step": 0.001},
		]
	}]

# Spherical coordinates (radians) around the target.
var _yaw: float = DEFAULT_YAW
var _pitch: float = DEFAULT_PITCH
const PITCH_LIMIT := 1.55  # just under PI/2 to avoid gimbal flip

func _ready() -> void:
	_update_transform()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Right drag orbits (3D rotation); middle drag pans the target.
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_orbit(event.relative)
			_update_transform()
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			_pan(event.relative)
			_update_transform()
	elif event is InputEventMouseButton and event.pressed:
		# Ignore wheel zoom when the pointer is over the UI. A ScrollContainer
		# (the parameter panel) stops consuming wheel events once it reaches its
		# scroll limit, so scrolling past the top/bottom would otherwise leak
		# through to _unhandled_input and zoom the 3D view.
		if get_viewport().gui_get_hovered_control() != null:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance / zoom_step, min_distance, max_distance)
			_update_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance * zoom_step, min_distance, max_distance)
			_update_transform()

func _orbit(delta: Vector2) -> void:
	_yaw -= delta.x * orbit_speed
	_pitch = clampf(_pitch - delta.y * orbit_speed, -PITCH_LIMIT, PITCH_LIMIT)

func _pan(delta: Vector2) -> void:
	# Pan relative to the camera's current orientation, scaled by distance.
	var right := global_transform.basis.x
	var up := global_transform.basis.y
	target += (-right * delta.x + up * delta.y) * pan_speed * distance

func _update_transform() -> void:
	var offset := Vector3(
		cos(_pitch) * sin(_yaw),
		sin(_pitch),
		cos(_pitch) * cos(_yaw)
	) * distance
	global_position = target + offset
	look_at(target, Vector3.UP)

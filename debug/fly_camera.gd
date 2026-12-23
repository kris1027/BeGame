extends Camera3D
## Free flying camera for debug builds. F4 starts it where the current camera
## stands, and F4 again hands the view back and frees the mouse. WASD moves,
## Q goes down, E goes up, the mouse looks and Shift goes four times faster.
## Loaded only by main/main.gd, and only when OS.is_debug_build() is true.

const TOGGLE_ACTION := &"debug_toggle_fly_camera"
const FAST_ACTION := &"debug_fly_fast"
## The key of every move action.
const MOVE_KEYS: Dictionary[StringName, Key] = {
	&"debug_fly_forward": KEY_W,
	&"debug_fly_back": KEY_S,
	&"debug_fly_left": KEY_A,
	&"debug_fly_right": KEY_D,
	&"debug_fly_down": KEY_Q,
	&"debug_fly_up": KEY_E,
}
## Where every move action goes, seen from the camera.
const MOVE_DIRECTIONS: Dictionary[StringName, Vector3] = {
	&"debug_fly_forward": Vector3.FORWARD,
	&"debug_fly_back": Vector3.BACK,
	&"debug_fly_left": Vector3.LEFT,
	&"debug_fly_right": Vector3.RIGHT,
	&"debug_fly_down": Vector3.DOWN,
	&"debug_fly_up": Vector3.UP,
}
const SPEED := 8.0
const FAST_MULTIPLIER := 4.0
const DEGREES_PER_PIXEL := 0.1
const MAX_PITCH_DEGREES := 89.0

var _game_camera: Camera3D


func _ready() -> void:
	# The actions live here, not in project.godot, so debug keys never ship.
	_add_key(TOGGLE_ACTION, KEY_F4)
	_add_key(FAST_ACTION, KEY_SHIFT)
	for action in MOVE_KEYS:
		_add_key(action, MOVE_KEYS[action])
	set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		if current:
			_stop()
		else:
			_start()
		get_viewport().set_input_as_handled()
	elif current and event is InputEventMouseMotion:
		_look((event as InputEventMouseMotion).screen_relative)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var direction := Vector3.ZERO
	for action in MOVE_DIRECTIONS:
		if Input.is_action_pressed(action):
			direction += MOVE_DIRECTIONS[action]
	var speed := SPEED * (FAST_MULTIPLIER if Input.is_action_pressed(FAST_ACTION) else 1.0)
	global_position += global_basis * direction.normalized() * speed * delta


func _start() -> void:
	_game_camera = get_viewport().get_camera_3d()
	if _game_camera == null:
		push_error("FlyCamera: there is no current camera to start from")
		return
	global_transform = _game_camera.global_transform
	fov = _game_camera.fov
	make_current()
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _stop() -> void:
	set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(_game_camera):
		_game_camera.make_current()
	else:
		clear_current()


func _look(pixels: Vector2) -> void:
	rotation_degrees.y -= pixels.x * DEGREES_PER_PIXEL
	rotation_degrees.x = clampf(
		rotation_degrees.x - pixels.y * DEGREES_PER_PIXEL, -MAX_PITCH_DEGREES, MAX_PITCH_DEGREES
	)


func _add_key(action: StringName, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)

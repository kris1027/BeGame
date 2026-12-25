class_name FollowCamera
extends Camera3D
## Follows a target from behind and turns with the mouse. It moves closer when
## something solid is in the way, drifts behind a moving target when you leave the
## mouse alone, and sees wider the faster they go.
##
## It never changes its target. `main` connects it with the player and the cars.

## The camera came so close that the target should not be drawn, or left again.
signal too_close_changed(too_close: bool)

## The way up to the pivot is checked from here, a height that is always free.
const CHEST_HEIGHT := 0.9
## Extra distance before the target is drawn again, so it does not flicker.
const SHOW_MARGIN := 0.1
## Slower than this the camera does not drift (metres per second).
const DRIFT_MIN_SPEED := 1.0
## At a wider angle the target runs toward the camera, which must not turn then.
const DRIFT_MAX_ANGLE := deg_to_rad(120.0)
## Behind a car it always turns at least at this share of the drift speed while the
## angle is above 90°, otherwise it would hang at exactly 180°.
const LEAST_TURN := 0.5

## All numbers for how the camera feels. `follow()` can bring others.
@export var data: FollowCameraData

var _target: CollisionObject3D
var _blocker := CameraBlocker.new()
var _can_look := false
var _can_drift := true
var _looks_back := false
var _rush := 0.0
var _is_too_close := false
var _yaw := 0.0
var _pitch := 0.0
## Where the target's feet were in the last frame.
var _feet := Vector3.ZERO
## Height of the feet, eased so kerbs do not shake the view.
var _height := 0.0
## How far the camera is from its pivot now.
var _length := 0.0
var _since_mouse := 0.0


func _ready() -> void:
	set_process(false)


## Becomes the current camera and follows `target`. Returns `false` and logs when
## `target` or the data is broken. The camera then stays still.
func setup(target: CollisionObject3D) -> bool:
	if not follow(target, data, target.global_rotation.y if target != null else 0.0):
		return false
	make_current()
	set_process(true)
	return true


## Follows `target` from now on, with the numbers of `numbers`, and jumps behind it
## looking along `facing_yaw` (radians). Returns `false` and logs when `target` or
## the data is broken. Nothing changes then.
func follow(target: CollisionObject3D, numbers: FollowCameraData, facing_yaw: float) -> bool:
	if target == null:
		push_error("FollowCamera: target is missing")
		return false
	if numbers == null:
		push_error("FollowCamera: the camera data file is missing or does not load")
		return false
	var problems := numbers.validate()
	if not problems.is_empty():
		push_error("FollowCamera: %s: %s" % [numbers.resource_path, "; ".join(problems)])
		return false
	# The old target must not stay hidden.
	if _is_too_close:
		_is_too_close = false
		too_close_changed.emit(false)
	_target = target
	data = numbers
	snap(facing_yaw)
	return true


## What the camera follows, or `null`.
func get_target() -> CollisionObject3D:
	return _target


## Lets the mouse turn the camera, or not.
func set_look(enabled: bool) -> void:
	_can_look = enabled


## Widens the view, from 0 (normal) to 1 (widest).
func set_rush(amount: float) -> void:
	_rush = clampf(amount, 0.0, 1.0)


## Lets the camera turn behind the target by itself, or not.
func set_drift(enabled: bool) -> void:
	_can_drift = enabled


## Shows what is behind at once, or the front again. The mouse does not change.
func set_look_back(enabled: bool) -> void:
	if enabled != _looks_back:
		_looks_back = enabled
		if _target != null:
			_place(INF)


## Jumps behind the target at once, looking along `facing_yaw` (radians). Does
## nothing before a good `setup()`.
func snap(facing_yaw: float) -> void:
	if _target == null:
		return
	_yaw = facing_yaw
	_pitch = deg_to_rad(data.start_pitch)
	_feet = _target.global_position
	_height = _feet.y
	_since_mouse = 0.0
	fov = data.view_angle
	_place(INF)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or not _can_look or not current:
		return
	var turn := motion.screen_relative * deg_to_rad(data.mouse_degrees_per_pixel)
	_yaw = wrapf(_yaw - turn.x, -PI, PI)
	_pitch = clampf(
		_pitch + (turn.y if data.invert_y else -turn.y),
		deg_to_rad(data.min_pitch),
		deg_to_rad(data.max_pitch)
	)
	_since_mouse = 0.0


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var feet := _target.get_global_transform_interpolated().origin
	var velocity := (feet - _feet) / delta
	_feet = feet
	_height = lerpf(_height, feet.y, _ease_weight(data.height_rate, delta))
	_drift(velocity, delta)
	var wanted_angle := lerpf(data.view_angle, data.rush_view_angle, _rush)
	fov = lerpf(fov, wanted_angle, _ease_weight(data.view_angle_rate, delta))
	_place(delta)


## How far to go toward a goal in `delta` seconds, the same at any frame rate.
func _ease_weight(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


## Turns slowly toward where the target moves, when the mouse has been still.
func _drift(velocity: Vector3, delta: float) -> void:
	_since_mouse += delta
	if (
		not _can_drift
		or _since_mouse < data.drift_delay
		or Vector2(velocity.x, velocity.z).length() < DRIFT_MIN_SPEED
	):
		return
	var heading := atan2(-velocity.x, -velocity.z)
	var angle := angle_difference(_yaw, heading)
	var share := absf(sin(angle))
	if data.settles_behind:
		if absf(angle) > PI / 2.0:
			share = maxf(share, LEAST_TURN)
		_pitch = _settle(_pitch, deg_to_rad(data.start_pitch), delta)
	elif absf(angle) > DRIFT_MAX_ANGLE:
		return
	_yaw = rotate_toward(_yaw, heading, deg_to_rad(data.drift_speed) * share * delta)


## Turns `angle` toward `goal`, slower the nearer it is.
func _settle(angle: float, goal: float, delta: float) -> float:
	var share := absf(sin(goal - angle))
	return move_toward(angle, goal, deg_to_rad(data.drift_speed) * share * delta)


## Puts the camera behind the target. It comes closer at once and goes back out
## slowly. An endless `delta` skips the easing.
func _place(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var feet := Vector3(_feet.x, _height, _feet.z)
	var chest := feet + Vector3.UP * CHEST_HEIGHT
	var head := feet + Vector3.UP * data.pivot_height
	# Under a low porch the pivot stays below it.
	var pivot := chest.move_toward(
		head, _blocker.allowed_length(space, chest, head, _target.get_rid())
	)
	var look := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	if _looks_back:
		look = Basis.from_euler(Vector3(deg_to_rad(data.start_pitch), _yaw + PI, 0.0))
	var wanted := pivot + look * Vector3(data.side_offset, 0.0, data.distance)
	var allowed := _blocker.allowed_length(space, pivot, wanted, _target.get_rid())
	if allowed < _length:
		_length = allowed
	else:
		_length = lerpf(_length, allowed, _ease_weight(data.return_rate, delta))
	global_transform = Transform3D(look, pivot.move_toward(wanted, _length))
	_update_too_close()


func _update_too_close() -> void:
	var limit := data.hide_distance + (SHOW_MARGIN if _is_too_close else 0.0)
	var is_too_close := _length < limit
	if is_too_close != _is_too_close:
		_is_too_close = is_too_close
		too_close_changed.emit(is_too_close)

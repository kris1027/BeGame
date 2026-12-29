class_name CameraDrift
extends RefCounted
## Turns the camera slowly behind a moving target when the mouse has been still.

## Slower than this the camera does not drift (metres per second).
const MIN_SPEED := 1.0
## At a wider angle the target runs toward the camera, which must not turn then.
const MAX_ANGLE := deg_to_rad(120.0)
## Behind a car it always turns at least at this share of the drift speed while the
## angle is above 90°, otherwise it would hang at exactly 180°.
const LEAST_TURN := 0.5

## Whether the camera may turn by itself.
var is_on := true

var _since_mouse := 0.0


## Starts the wait again, after the mouse moved or the camera jumped.
func wait() -> void:
	_since_mouse = 0.0


## The new pitch (x) and yaw (y) of a camera that has `look` now and follows
## something moving at `velocity`. All in radians.
func turn(look: Vector2, velocity: Vector3, data: FollowCameraData, delta: float) -> Vector2:
	_since_mouse += delta
	var is_slow := Vector2(velocity.x, velocity.z).length() < MIN_SPEED
	if not is_on or _since_mouse < data.drift_delay or is_slow:
		return look
	var most := deg_to_rad(data.drift_speed) * delta
	var heading := atan2(-velocity.x, -velocity.z)
	var angle := angle_difference(look.y, heading)
	var share := absf(sin(angle))
	if data.settles_behind:
		if absf(angle) > PI / 2.0:
			share = maxf(share, LEAST_TURN)
		# Slower the nearer it is.
		var goal := deg_to_rad(data.start_pitch)
		look.x = move_toward(look.x, goal, absf(sin(goal - look.x)) * most)
	elif absf(angle) > MAX_ANGLE:
		return look
	look.y = rotate_toward(look.y, heading, share * most)
	return look

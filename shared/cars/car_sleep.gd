class_name CarSleep
extends RefCounted
## Lets a car with nobody inside fall asleep once it stands still, so it costs no
## physics work.

## It sleeps below these speeds, after this long.
const STILL_SPEED := 0.15
const STILL_TURN := 0.15
const SLEEP_AFTER := 0.5

var _car: Car
var _still_time := 0.0


func _init(car: Car) -> void:
	_car = car


## Wakes the car and starts to count from the beginning.
func wake() -> void:
	_still_time = 0.0
	_car.sleeping = false


## Puts the car to sleep when it stood still for long enough.
func step(delta: float) -> void:
	var is_still := (
		_car.linear_velocity.length() < STILL_SPEED and _car.angular_velocity.length() < STILL_TURN
	)
	_still_time = _still_time + delta if is_still and not _car.is_driven() else 0.0
	if _still_time >= SLEEP_AFTER:
		_still_time = 0.0
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
		_car.sleeping = true

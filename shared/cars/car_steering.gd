class_name CarSteering
extends RefCounted
## Turns the front wheels: less far at speed, and a little against a slide.

## Slower than this the wheels may turn all the way.
const FREE_SPEED := 1.0
## Slower than this a car does not slide.
const SLIDE_SPEED := 3.0
## Full steering asks for a bit more than the tyres can give.
const GRIP_SHARE := 1.15
const SPARE_ANGLE := deg_to_rad(3.0)

## Where the front wheels point, in radians. Left is above 0.
var angle := 0.0

var _car: Car


func _init(car: Car) -> void:
	_car = car


## Turns the wheels toward where the controls want them.
func step(delta: float) -> void:
	var most := deg_to_rad(_car.data.max_steer)
	var goal := _car.steer * limit()
	if not _car.handbrake:
		goal -= _car.data.slide_help * slide_angle()
	angle = move_toward(angle, clampf(goal, -most, most), deg_to_rad(_car.feel.steer_rate) * delta)


## The angle between where the car points and where it goes, in radians. Above 0 it
## slides to its right. 0 for a slow car.
func slide_angle() -> float:
	var forward := absf(_car.forward_speed())
	var aside := _car.linear_velocity.dot(_car.global_basis.x)
	if Vector2(forward, aside).length() < SLIDE_SPEED:
		return 0.0
	return atan2(aside, forward)


## How far the wheels turn with full steering at this speed, in radians.
func limit() -> float:
	var most := deg_to_rad(_car.data.max_steer)
	var speed := absf(_car.forward_speed())
	if speed <= FREE_SPEED:
		return most
	var grip := _car.feel.normal_grip * _car.data.grip * GRIP_SHARE
	return minf(most, atan(CarSprings.WHEELBASE * grip / (speed * speed)) + SPARE_ANGLE)

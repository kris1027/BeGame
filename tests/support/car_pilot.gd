extends Node
## Drives a real car along a line through its controls, the way a careful player
## would. It proves the streets are good for driving, and the car good enough for
## the streets.

const CarPilot := preload("res://tests/support/car_pilot.gd")
const STRAIGHT_SPEED := 14.0
const BEND_SPEED := 6.0
## Slows down this far before a bend that turns more than `BEND_ANGLE` in 3 m.
const LOOK_AHEAD := 22.0
const BEND_ANGLE := 0.05

## How far along the line the car is.
var progress := 0.0
## The most the car was ever away from its line.
var biggest_miss := 0.0
## What the body hit after the first second, with the place.
var hits: Array[String] = []
## The highest speed reached.
var top_speed := 0.0

var _car: Car
var _line: StreetLine
var _steps := 0


## A pilot that drives `car` from the start of `line`. Put it in the tree to begin.
static func on_line(car: Car, line: StreetLine) -> CarPilot:
	var pilot := CarPilot.new()
	pilot._car = car
	pilot._line = line
	car.set_driven(true)
	return pilot


## Where a car starts on `line`, `height` metres up.
static func start_of(line: StreetLine, height: float) -> Transform3D:
	var way := line.direction_at(0.0)
	var place := Vector3(line.points[0].x, height, line.points[0].y)
	return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), place)


func _physics_process(_delta: float) -> void:
	_steps += 1
	var place := Vector2(_car.position.x, _car.position.z)
	while (
		progress < _line.length
		and (
			place.distance_to(_line.point_at(progress + 0.1))
			<= place.distance_to(_line.point_at(progress))
		)
	):
		progress += 0.1
	biggest_miss = maxf(biggest_miss, _line.distance_to(place))
	top_speed = maxf(top_speed, _car.linear_velocity.length())
	if _steps > Engine.physics_ticks_per_second:
		for body in _car.get_colliding_bodies():
			hits.append("%s at %s" % [body.get_path(), place])
	_car.set_controls(_gas(), _steer(place), false)


## Whether the car reached the end of its line.
func is_done() -> bool:
	return progress >= _line.length - 1.0


func _steer(place: Vector2) -> float:
	var speed := _car.linear_velocity.length()
	var target := _line.point_at(progress + 3.5 + speed * 0.35) - place
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _car.get_flat_yaw())
	# Left is above 0, which is the other way round seen from above.
	var angle := -Vector2(ahead.x, ahead.z).angle_to(target)
	var wanted := atan(CarSprings.WHEELBASE * 2.0 * sin(angle) / target.length())
	return wanted / _car.get_steer_limit()


func _gas() -> float:
	var wanted := BEND_SPEED if _is_bend_ahead() else STRAIGHT_SPEED
	return clampf((wanted - _car.forward_speed()) * 0.7, -1.0, 1.0)


func _is_bend_ahead() -> bool:
	for step in ceili(LOOK_AHEAD / 3.0):
		var from := progress - 3.0 + step * 3.0
		var turn := _line.direction_at(from).angle_to(_line.direction_at(from + 3.0))
		if absf(turn) > BEND_ANGLE:
			return true
	return false

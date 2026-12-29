class_name CarHeading
extends RefCounted
## Which way a car faces over the ground, also when it stands on its nose.

## Pointing straighter up or down than this, a car faces no way of its own.
const LEAST_FLAT := 0.1

var _car: Car
## The last flat direction the car faced.
var _last := Vector3.FORWARD


func _init(car: Car) -> void:
	_car = car


## Remembers which way the car faces now.
func step() -> void:
	_last = _now()


## The way it faces, as a turn around the up axis in radians. When it points straight
## up or down, the last way it faced.
func yaw() -> float:
	var flat := _now()
	return atan2(-flat.x, -flat.z)


func _now() -> Vector3:
	var flat := Vector3(-_car.global_basis.z.x, 0.0, -_car.global_basis.z.z)
	return flat.normalized() if flat.length() > LEAST_FLAT else _last

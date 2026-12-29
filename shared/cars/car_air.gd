class_name CarAir
extends RefCounted
## What moves a car where its tyres do not: it levels itself in the air, and water
## slows it down.

var _car: Car
var _water_level: float


func _init(car: Car, water_level: float) -> void:
	_car = car
	_water_level = water_level


## Whether the car stands or drives in water.
func is_in_water() -> bool:
	return _car.global_position.y < _water_level


## `is_flying` when no wheel touches the ground. Only a car with somebody inside
## levels itself.
func step(is_flying: bool) -> void:
	if is_flying and _car.is_driven():
		_level()
	if is_in_water():
		_car.apply_central_force(-_car.linear_velocity * _car.feel.water_drag * _car.mass)


## Turns toward upright, slows a tumble and tilts by the keys: W nose down, S nose
## up, A and D roll.
func _level() -> void:
	var push := _car.global_basis.y.cross(Vector3.UP) * _car.feel.air_level
	push -= _car.angular_velocity * _car.feel.air_turn_damping
	var tilt := _car.global_basis.z * _car.steer - _car.global_basis.x * _car.gas
	_car.apply_torque((push + tilt * _car.feel.air_tilt) * _car.mass)

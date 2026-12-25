class_name CarGrip
extends RefCounted
## What the tyres do to a car: hold it sideways, drive it and brake it.

## Above this speed S brakes, below it S reverses. The same for W the other way.
const TURN_AROUND_SPEED := 0.5
## Brakes fade out below this, so a car stops without a jerk.
const SOFT_STOP_SPEED := 1.0
## The engine runs out just above the top speed.
const ENGINE_REACH := 1.02
## The handbrake helps the car turn above the first speed (m/s), up to the second
## rate (radians per second).
const SPIN_FROM_SPEED := 3.0
const SPIN_UP_TO := 3.2

var _car: Car


func _init(car: Car) -> void:
	_car = car


## Pushes the car at every wheel that is down.
func step(delta: float, wheels: Array[CarSprings.Wheel], steer_angle: float) -> void:
	var up := _car.global_basis.y
	var middle := _car.global_transform * _car.center_of_mass
	var speed := _car.forward_speed()
	var drive := _drive(speed)
	var hold := _slow_down(_car.feel.handbrake_brake, speed)
	var share := _car.mass / wheels.size()
	for index in wheels.size():
		var wheel := wheels[index]
		if not wheel.is_down:
			continue
		var is_front := index < CarSprings.FRONT
		var is_held := _car.handbrake and not is_front
		var ahead := -_car.global_basis.z
		if is_front:
			ahead = ahead.rotated(up, steer_angle)
		var right := ahead.cross(wheel.normal).normalized()
		ahead = wheel.normal.cross(right)
		var aside := _car.velocity_at(wheel.point).dot(right)
		var grip := _car.data.handbrake_grip if is_held else _car.data.grip
		var most := grip * _car.feel.normal_grip * share * wheel.load
		var side_push := clampf(-share * aside / delta * _car.feel.grip_firmness, -most, most)
		var push := right * side_push + ahead * share * (hold if is_held else drive)
		# Pushing higher up keeps a hard bend from rolling the car over.
		var lift := (middle - wheel.point).dot(up) * _car.feel.tip_resistance
		_car.apply_force(push, wheel.point + up * lift - _car.global_position)
	_help_handbrake(up, speed, wheels)


## The acceleration along the car, from the engine or the brakes.
func _drive(speed: float) -> float:
	if not _car.is_driven():
		return _slow_down(_car.feel.parked_brake, speed)
	if is_zero_approx(_car.gas):
		return _slow_down(_car.feel.coast_brake, speed)
	if _car.is_braking():
		return _slow_down(_car.feel.brake, speed) * absf(_car.gas)
	if _car.gas > 0.0:
		return _car.gas * _car.data.acceleration * _engine_share(speed, _car.data.top_speed)
	var backwards := _car.data.acceleration * _car.feel.reverse_share
	return _car.gas * backwards * _engine_share(-speed, _car.feel.reverse_speed)


## Full from standing still, nothing at `top`, and slowing down above it.
func _engine_share(speed: float, top: float) -> float:
	return clampf(1.0 - pow(maxf(speed, 0.0) / (ENGINE_REACH * top), 5.0), -1.0, 1.0)


func _slow_down(strength: float, speed: float) -> float:
	return -strength * clampf(speed / SOFT_STOP_SPEED, -1.0, 1.0)


func _help_handbrake(up: Vector3, speed: float, wheels: Array[CarSprings.Wheel]) -> void:
	if not _car.handbrake or speed <= SPIN_FROM_SPEED:
		return
	var down := wheels.filter(func(wheel: CarSprings.Wheel) -> bool: return wheel.is_down).size()
	if down >= 2 and absf(_car.angular_velocity.dot(up)) < SPIN_UP_TO:
		_car.apply_torque(up * _car.steer * _car.mass * _car.data.handbrake_spin)

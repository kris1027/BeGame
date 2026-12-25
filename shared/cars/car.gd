class_name Car
extends RigidBody3D
## A car to drive: a physics body on four springs, with its own rules for grip and
## the handbrake. It faces -Z and its origin is on the ground between the wheels.
##
## It knows no feature: whoever makes it calls `setup()`, whoever drives it calls
## `set_driven()` and `set_controls()`. What is different per car comes from its
## `VehicleData`, what all cars share from `CarFeelData`.

## The car now stands somewhere else, facing `facing_yaw` (radians).
signal placed(facing_yaw: float)
## The car hit something. `strength` is the change of its speed in m/s.
signal crashed(strength: float, place: Vector3)
## The car lost health. Carries what is left.
signal health_changed(health: float)
## A sliding tyre rubbed the ground from one place to the next, which faces `up`.
signal skidded(from: Vector3, to: Vector3, up: Vector3)

## A car with nobody inside falls asleep below these speeds, after this long.
const STILL_SPEED := 0.15
const STILL_TURN := 0.15
const SLEEP_AFTER := 0.5

## The numbers of this kind of car. Set by `setup()`, read only.
var data: VehicleData
## The numbers all cars share. Set by `setup()`, read only.
var feel: CarFeelData
## Gas above 0, brake and reverse below, from -1 to 1. Set by `set_controls()`.
var gas := 0.0
## Steering from -1 to 1, left is above 0. Set by `set_controls()`.
var steer := 0.0
## Whether the handbrake is pulled. Set by `set_controls()`.
var handbrake := false

var _is_driven := false
var _still_time := 0.0
## The last flat direction the car faced.
var _heading := Vector3.FORWARD
var _meshes: Array[MeshInstance3D] = []
var _springs: CarSprings
var _steering: CarSteering
var _grip: CarGrip
var _look: CarLook
var _air: CarAir
var _recovery: CarRecovery
var _damage: CarDamage
var _bumper: CarBumper
var _effects: CarEffects
var _sound: CarSound

@onready var _lower: CollisionShape3D = $Lower


func _ready() -> void:
	_meshes.assign(find_children("*", "MeshInstance3D", true, false))


## Makes the car ready to stand and drive. `roads` may be `null`. Returns `false` and
## logs every problem when a file is broken, the car then stays asleep.
func setup(
	vehicle: VehicleData,
	car_feel: CarFeelData,
	sounds: CarSoundData,
	roads: RoadFinder,
	water_level: float
) -> bool:
	var problems := PackedStringArray()
	_check_file(problems, vehicle, "vehicle data")
	_check_file(problems, car_feel, "car feel")
	_check_file(problems, sounds, "car sounds")
	if not problems.is_empty():
		push_error("Car.setup: %s" % "; ".join(problems))
		return false
	data = vehicle
	feel = car_feel
	mass = data.mass_kg
	_springs = CarSprings.new(self)
	_steering = CarSteering.new(self)
	_grip = CarGrip.new(self)
	_look = CarLook.new(self)
	_air = CarAir.new(self, water_level)
	_recovery = CarRecovery.new(self, roads)
	_damage = CarDamage.new(self)
	_bumper = CarBumper.new(self)
	_effects = CarEffects.new(self, roads)
	_sound = CarSound.new(self, sounds)
	crashed.connect(_on_crashed)
	sleeping_state_changed.connect(_on_sleeping_changed)
	freeze = false
	return true


## Health left, from 0 to the `max_health` of its data.
func get_health() -> float:
	return _damage.health if _damage != null else 0.0


## Takes `amount` off the health. The car smokes when little is left.
func hurt(amount: float) -> void:
	_damage.hurt(amount)
	_effects.show_damage(get_health() / data.max_health)


## Ignores crashes for a moment, for a soft landing after a recovery.
func calm() -> void:
	_damage.calm()


## Puts somebody behind the wheel, or takes them out. The controls start at rest.
func set_driven(driven: bool) -> void:
	_is_driven = driven
	set_controls(0.0, 0.0, false)
	# Asleep it would not notice the keys, and not get up from its roof.
	can_sleep = not driven
	_still_time = 0.0
	sleeping = false


## Whether somebody is behind the wheel.
func is_driven() -> bool:
	return _is_driven


## `gas_wanted` from -1 (brake, then reverse) to 1, `steer_wanted` from -1 (right) to
## 1 (left). Values outside are cut off.
func set_controls(gas_wanted: float, steer_wanted: float, handbrake_wanted: bool) -> void:
	gas = clampf(gas_wanted, -1.0, 1.0)
	steer = clampf(steer_wanted, -1.0, 1.0)
	handbrake = handbrake_wanted


## Speed along the car in metres per second, below 0 when it rolls backwards.
func forward_speed() -> float:
	return -linear_velocity.dot(global_basis.z)


## Speed compared to the car's top speed, from 0 to 1.
func speed_ratio() -> float:
	return clampf(linear_velocity.length() / data.top_speed, 0.0, 1.0) if data != null else 0.0


## Which way the car faces over the ground, 1 long. When it points straight up or
## down, the last way it faced.
func get_flat_heading() -> Vector3:
	var flat := Vector3(-global_basis.z.x, 0.0, -global_basis.z.z)
	if flat.length() > 0.1:
		_heading = flat.normalized()
	return _heading


## Whether the controls slow the car down now. The handbrake counts separately.
func is_braking() -> bool:
	var speed := forward_speed()
	return (
		(gas < 0.0 and speed > CarGrip.TURN_AROUND_SPEED)
		or (gas > 0.0 and speed < -CarGrip.TURN_AROUND_SPEED)
	)


## Whether the car stands or drives in water.
func is_in_water() -> bool:
	return _air != null and _air.is_in_water()


## What every wheel does now: front left, front right, back left, back right.
func get_wheels() -> Array[CarSprings.Wheel]:
	return _springs.wheels


## How many wheels touch something.
func count_wheels_down() -> int:
	return _springs.count_down()


## Where the front wheels point, in radians. Left is above 0.
func get_steer_angle() -> float:
	return _steering.angle


## How far they turn with full steering at this speed, in radians.
func get_steer_limit() -> float:
	return _steering.limit()


## How fast the part of the car at `point` (in the world) moves.
func velocity_at(point: Vector3) -> Vector3:
	var arm := point - global_transform * center_of_mass
	return linear_velocity + angular_velocity.cross(arm)


## The place on the outside of the car nearest to `point`, both in the world.
func nearest_point(point: Vector3) -> Vector3:
	var half := (_lower.shape as BoxShape3D).size / 2.0
	var inside := (_lower.global_transform.affine_inverse() * point).clamp(-half, half)
	return _lower.global_transform * inside


## Draws only the car's shadow, or the whole car again.
func set_shadow_only(enabled: bool) -> void:
	for mesh in _meshes:
		mesh.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)


## Puts the car at `place`, standing still.
func place_at(place: Transform3D) -> void:
	if not place.is_finite():
		push_error("Car.place_at: %s is not a real place" % place)
		return
	global_transform = place.orthonormalized()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_still_time = 0.0
	sleeping = false
	get_flat_heading()
	if _recovery != null:
		_recovery.clear()
		calm()
	reset_physics_interpolation()
	placed.emit(global_rotation.y)


func _physics_process(delta: float) -> void:
	if data == null:
		return
	_damage.step(delta)
	if _recovery.is_turning():
		_recovery.turn(delta)
		return
	# Any force would wake a sleeping car.
	if sleeping:
		return
	for part in _bumper.step():
		_sound.break_part(part)
	_springs.step()
	_steering.step(delta)
	_grip.step(delta, _springs.wheels, _steering.angle)
	_air.step(_springs.count_down() == 0)
	get_flat_heading()
	_look.step(delta)
	_effects.step(delta)
	_sound.step(delta, _effects.is_sliding())
	_sleep_when_still(delta)
	if _is_driven:
		_recovery.step(delta)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _damage != null:
		_damage.read_contacts(state)


func _on_crashed(strength: float, place: Vector3) -> void:
	_sound.hit(strength, place)
	if strength >= feel.crash_from:
		_effects.spark(place)


func _on_sleeping_changed() -> void:
	if sleeping:
		_effects.rest()
		_sound.rest()


func _sleep_when_still(delta: float) -> void:
	var is_still := (
		linear_velocity.length() < STILL_SPEED and angular_velocity.length() < STILL_TURN
	)
	_still_time = _still_time + delta if is_still and not _is_driven else 0.0
	if _still_time >= SLEEP_AFTER:
		_still_time = 0.0
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		sleeping = true


func _check_file(problems: PackedStringArray, file: Resource, what: String) -> void:
	if file == null:
		problems.append("%s is missing or does not load" % what)
	else:
		DataRules.add_part(problems, file.call(&"validate"), what)

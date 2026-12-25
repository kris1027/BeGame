class_name CarSprings
extends RefCounted
## Holds a car up: a ray per wheel that pushes like a spring. It remembers for every
## wheel what it stands on, for grip, effects and the look.

## Order of the wheels: front left, front right, back left, back right.
const FRONT := 2
const WHEEL_ASIDE := 0.80
const FRONT_Z := -1.37
const BACK_Z := 1.43
const WHEELBASE := BACK_Z - FRONT_Z
const WHEEL_RADIUS := 0.3
## Where each ray starts above the ground, and how far down it goes.
const RAY_START := 0.6
const RAY_LENGTH := 0.68
const MOST_SQUEEZE := 0.5
## A spring carries at most this many times its share of the weight.
const MOST_LOAD := 4.0
const MOST_GRIP_LOAD := 1.5
## A surface that leans more than this from the car's up is a wall, not a road.
const STEEPEST := deg_to_rad(72.0)


## What one wheel does now.
class Wheel:
	extends RefCounted
	## Where the wheel stands on the ground of a still car, seen from the car.
	var foot := Vector3.ZERO
	## Whether it touches something.
	var is_down := false
	## Where it touches, in the world.
	var point := Vector3.ZERO
	## Which way the surface faces there.
	var normal := Vector3.UP
	## The push compared to a still car, for the grip.
	var load := 0.0
	## How far it hangs below its place on a still car. Below 0 is pushed in.
	var drop := 0.0


## All four wheels.
var wheels: Array[Wheel] = []

var _car: Car
var _query := PhysicsRayQueryParameters3D.new()


func _init(car: Car) -> void:
	_car = car
	for z: float in [FRONT_Z, BACK_Z]:
		for x: float in [-WHEEL_ASIDE, WHEEL_ASIDE]:
			var wheel := Wheel.new()
			wheel.foot = Vector3(x, 0.0, z)
			wheels.append(wheel)
	_query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.VEHICLES
	_query.exclude = [car.get_rid()]


## How many wheels touch something.
func count_down() -> int:
	return wheels.reduce(
		func(count: int, wheel: Wheel) -> int: return count + int(wheel.is_down), 0
	)


## Feels for the ground under every wheel and pushes the car up.
func step() -> void:
	var up := _car.global_basis.y
	var gravity := _car.get_gravity().length()
	var share := _car.mass / wheels.size()
	var turn_rate := TAU * _car.feel.spring_rate
	var stiffness := share * turn_rate * turn_rate
	var damping := 2.0 * _car.feel.spring_damping * sqrt(stiffness * share)
	# So much a still car sinks in, which puts its origin on the ground.
	var sag := gravity / (turn_rate * turn_rate)
	var space := _car.get_world_3d().direct_space_state
	for wheel in wheels:
		_feel_ground(wheel, space, up)
		if not wheel.is_down:
			continue
		var squeeze := clampf(sag - wheel.drop, 0.0, MOST_SQUEEZE)
		var speed := _car.velocity_at(wheel.point).dot(up)
		var weight := share * gravity
		var push := clampf(stiffness * squeeze - damping * speed, 0.0, MOST_LOAD * weight)
		wheel.load = clampf(push / weight, 0.0, MOST_GRIP_LOAD) if weight > 0.0 else 0.0
		_car.apply_force(up * push, wheel.point - _car.global_position)


func _feel_ground(wheel: Wheel, space: PhysicsDirectSpaceState3D, up: Vector3) -> void:
	_query.from = _car.global_transform * (wheel.foot + Vector3.UP * RAY_START)
	_query.to = _query.from - up * RAY_LENGTH
	var hit := space.intersect_ray(_query)
	wheel.is_down = not hit.is_empty() and up.angle_to(hit["normal"]) <= STEEPEST
	if wheel.is_down:
		wheel.point = hit["position"]
		wheel.normal = hit["normal"]
		wheel.drop = _query.from.distance_to(wheel.point) - RAY_START
	else:
		wheel.load = 0.0
		wheel.drop = RAY_LENGTH - RAY_START

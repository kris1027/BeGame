class_name CarRecovery
extends RefCounted
## Gets a driven car out of trouble: on its roof or side, stuck in water, or fallen
## out of the world. It turns the car upright where it is, or puts it on the nearest
## street when there is no room.

## A car that lies or hangs slower than this, for this long, needs help.
const STILL_SPEED := 1.0
const LIE_TIME := 2.0
const TURN_TIME := 0.6
## With its up tilted below this the car lies, even with its wheels at a wall.
const LYING_UP := 0.3
## Moving less than this in this time means stuck in water.
const STUCK_REACH := 2.0
const STUCK_TIME := 4.0
const LOWEST_HEIGHT := -20.0
## When every street is full, look again after this long.
const RETRY_TIME := 1.0
## A car is let go this far above the ground. Higher up it lands too hard.
const LIFT := 0.3
## The room a car needs, and how far its middle is above the place.
const ROOM := Vector3(2.1, 1.5, 4.9)
const ROOM_MIDDLE := 1.15
## When the wheels would hang this far above the ground, the car would lie on
## something again.
const MOST_HANG := 0.3
const RAY_TOP := 30.0
const RAY_DOWN := 10.0

var _car: Car
var _roads: RoadFinder
var _lie_time := 0.0
var _stuck_time := 0.0
var _stuck_from := Vector3.INF
var _retry_time := 0.0
## From 0 to 1 while the car turns upright, -1 otherwise.
var _turned := -1.0
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY


## `roads` may be `null`, then a car only gets up where it is.
func _init(car: Car, roads: RoadFinder) -> void:
	_car = car
	_roads = roads


## Whether the car is being turned upright now. Nothing else may move it then.
func is_turning() -> bool:
	return _turned >= 0.0


## Turns the car a bit further upright, and lets it go at the end.
func turn(delta: float) -> void:
	_turned = minf(_turned + delta / TURN_TIME, 1.0)
	var share := smoothstep(0.0, 1.0, _turned)
	_car.global_transform = _from.interpolate_with(_to, share)
	if _turned >= 1.0:
		_turned = -1.0
		_car.freeze = false
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
		_car.calm()


## Looks for trouble. Call it on every step of a driven car.
func step(delta: float) -> void:
	if _car.global_position.y < LOWEST_HEIGHT:
		if _retry_time <= 0.0:
			push_error("Car %s fell out of the world at %s" % [_car.name, _car.global_position])
		_go_to_street(delta)
		return
	_lie_time = _lie_time + delta if _is_lying() else 0.0
	if _lie_time >= LIE_TIME:
		_stand_up(delta)
	elif _is_stuck_in_water(delta):
		_go_to_street(delta)


## Forgets all trouble, after the car was put somewhere else.
func clear() -> void:
	_lie_time = 0.0
	_stuck_time = 0.0
	_stuck_from = _car.global_position
	_retry_time = 0.0


func _is_lying() -> bool:
	if _car.linear_velocity.length() >= STILL_SPEED:
		return false
	return _car.count_wheels_down() < 2 or _car.global_basis.y.y < LYING_UP


func _is_stuck_in_water(delta: float) -> bool:
	var is_trying := _car.is_in_water() and not is_zero_approx(_car.gas)
	if not is_trying or _car.global_position.distance_to(_stuck_from) >= STUCK_REACH:
		_stuck_time = 0.0
		_stuck_from = _car.global_position
		return false
	_stuck_time += delta
	return _stuck_time >= STUCK_TIME


func _stand_up(delta: float) -> void:
	var heading := _car.get_flat_heading()
	var turn_to := Basis(Vector3.UP, atan2(-heading.x, -heading.z))
	var middle := _car.global_transform * (Vector3.UP * ROOM_MIDDLE / 2.0)
	var place := Transform3D(turn_to, middle)
	var ground := _ground_at(middle, middle.y + ROOM.y, middle.y - RAY_DOWN)
	if ground == -INF:
		_go_to_street(delta)
		return
	place.origin.y = ground + LIFT
	if not _has_room(place) or _would_hang(place, ground):
		_go_to_street(delta)
		return
	_from = _car.global_transform.orthonormalized()
	_to = place
	_turned = 0.0
	clear()
	_car.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_car.freeze = true


## Tries the nearest places on a street, one after the other.
func _go_to_street(delta: float) -> void:
	_retry_time -= delta
	if _retry_time > 0.0 or _roads == null:
		return
	var yaw := atan2(-_car.get_flat_heading().x, -_car.get_flat_heading().z)
	for spot in _roads.spots_near(_car.global_position, yaw):
		var ground := _ground_at(spot.origin, RAY_TOP, LOWEST_HEIGHT)
		spot.origin.y = ground + LIFT
		if ground > -INF and _has_room(spot):
			_car.place_at(spot)
			return
	_retry_time = RETRY_TIME


## The height of the ground at `point`, looked for from `top` down to `bottom`.
## `-INF` when there is none.
func _ground_at(point: Vector3, top: float, bottom: float) -> float:
	var hit := _car.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(point.x, top, point.z), Vector3(point.x, bottom, point.z), PhysicsLayers.WORLD
		)
	)
	return -INF if hit.is_empty() else (hit["position"] as Vector3).y


func _has_room(place: Transform3D) -> bool:
	var box := BoxShape3D.new()
	box.size = ROOM
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = place.translated(Vector3.UP * ROOM_MIDDLE)
	query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.VEHICLES | PhysicsLayers.THIN_PROPS
	query.exclude = [_car.get_rid()]
	return _car.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Whether the ground under the middle of the car is so much higher than under its
## wheels that it would lie on its belly.
func _would_hang(place: Transform3D, ground: float) -> bool:
	var total := 0.0
	var wheels := _car.get_wheels()
	for wheel in wheels:
		var foot := place * wheel.foot
		total += maxf(_ground_at(foot, ground + ROOM.y, ground - RAY_DOWN), ground - RAY_DOWN)
	return ground - total / wheels.size() > MOST_HANG

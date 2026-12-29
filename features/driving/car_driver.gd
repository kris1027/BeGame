class_name CarDriver
extends Node
## Drives a car with the keys and counts how far it goes.

## Distance is added to the stats in steps of this many metres.
const COUNT_EVERY := 10.0

var _stats: ProgressStats
var _view: Camera3D
var _car: Car
var _has_control := false
## Whether the keys moved the car in the last step.
var _was_steering := false
var _distance := 0.0


## Gives the driver the player's progress, for the distance, and the camera that has
## to be in use for the keys to work. Returns `false` and logs when one is missing.
func setup(progress: PlayerProgress, view: Camera3D) -> bool:
	if progress == null or view == null:
		push_error("CarDriver.setup: %s is missing" % ("progress" if progress == null else "view"))
		return false
	_stats = progress.get_stats()
	_view = view
	return true


## Whether `setup()` worked.
func is_ready() -> bool:
	return _stats != null


## Takes the wheel of `car`.
func take(car: Car) -> void:
	if car == null:
		push_error("CarDriver.take: car is null")
		return
	leave()
	_car = car
	_car.set_driven(true)


## Lets go of the car, which then brakes by itself.
func leave() -> void:
	if _car == null:
		return
	_car.set_driven(false)
	_car = null
	_was_steering = false
	if _distance > 0.0:
		_stats.add_distance_driven(_distance)
		_distance = 0.0


## Turns the keys on or off. Without them the car rolls to a stop.
func set_control(enabled: bool) -> void:
	_has_control = enabled


func _physics_process(delta: float) -> void:
	if _car == null:
		return
	# The flying debug camera takes the keys away by being the current one.
	if _has_control and _view.current:
		_was_steering = true
		_steer()
	elif _was_steering:
		_was_steering = false
		_car.set_controls(0.0, 0.0, false)
	# Frozen, the car is being turned upright. That is no driving.
	if not _car.freeze:
		_count_distance(delta)


func _steer() -> void:
	var brake := Input.get_action_strength(&"car_brake")
	# With both keys held the brake wins.
	var gas := -brake if brake > 0.0 else Input.get_action_strength(&"car_gas")
	var steer := Input.get_axis(&"car_right", &"car_left")
	_car.set_controls(gas, steer, Input.is_action_pressed(&"car_handbrake"))


func _count_distance(delta: float) -> void:
	var velocity := _car.linear_velocity
	_distance += Vector2(velocity.x, velocity.z).length() * delta
	if _distance >= COUNT_EVERY:
		_stats.add_distance_driven(_distance)
		_distance = 0.0

class_name CarSwap
extends Node
## Puts the hero in a car and back beside it with one key. It joins the hero, the
## camera, the cars and the street name, which do not know each other. The feature
## for getting in and out of cars replaces it.

## How near a car must be, from the hero to its outside.
const REACH := 4.0
## Where the hero stands after getting out: left of the car's middle, a little above
## the ground. The ground is looked for from the first height down to the second.
const EXIT_ASIDE := 1.7
const EXIT_LIFT := 0.02
const EXIT_FROM := 2.0
const EXIT_DOWN := 10.0
const MIDDLE_HEIGHT := 0.7
## The camera does not turn around while the car rolls back faster than this.
const REVERSE_SPEED := -0.5

## How the camera feels while driving.
@export var drive_camera: FollowCameraData

var _player: Player
var _camera: FollowCamera
var _fleet: CarFleet
var _driver: CarDriver
var _blocks: StarterBlocks
var _walk_camera: FollowCameraData
var _car: Car
var _has_control := false
var _can_swap := false


func _ready() -> void:
	set_process(false)


## Joins everything. `fleet` and `driver` must be set up. Returns `false` and logs
## when something is missing or broken. The hero can still walk then, but gets into
## no car.
func setup(
	player: Player, camera: FollowCamera, fleet: CarFleet, driver: CarDriver, blocks: StarterBlocks
) -> bool:
	_player = player
	_camera = camera
	if player == null or camera == null:
		push_error("CarSwap.setup: player or camera is missing")
		return false
	camera.too_close_changed.connect(_on_too_close_changed)
	if fleet == null or driver == null or blocks == null:
		push_error("CarSwap.setup: fleet, driver or blocks is missing, no car can be taken")
		return false
	if not driver.is_ready():
		push_error("CarSwap.setup: the driver is not set up, no car can be taken")
		return false
	var problems := PackedStringArray(["is not set"])
	if drive_camera != null:
		problems = drive_camera.validate()
	if not problems.is_empty():
		push_error("CarSwap.setup: drive_camera: %s" % "; ".join(problems))
		return false
	_fleet = fleet
	_driver = driver
	_blocks = blocks
	_walk_camera = camera.data
	_can_swap = true
	return true


## Gives the keys to whoever the player is now: the hero, or the car. Or to nobody.
func set_control(enabled: bool) -> void:
	_has_control = enabled
	if _player != null:
		_player.set_control(enabled and _car == null)
	if _driver != null:
		_driver.set_control(enabled and _car != null)


## Puts the hero in `car`.
func take(car: Car) -> void:
	if not _can_swap or car == null or _car != null:
		push_error("CarSwap.take: no car, not set up, or already in a car")
		return
	_car = car
	_player.set_in_car(true)
	_driver.take(car)
	_camera.follow(car, drive_camera, car.global_rotation.y)
	_blocks.follow(car)
	car.placed.connect(_camera.snap)
	set_control(_has_control)
	set_process(true)


## Puts the hero beside the car they are in.
func leave() -> void:
	if _car == null:
		return
	var car := _car
	_car = null
	set_process(false)
	car.placed.disconnect(_camera.snap)
	_driver.leave()
	_player.set_in_car(false)
	var place := _exit_place(car)
	_player.place_at(place)
	_camera.set_rush(0.0)
	_camera.set_drift(true)
	_camera.set_look_back(false)
	_camera.follow(_player, _walk_camera, place.basis.get_euler().y)
	_blocks.follow(_player)
	set_control(_has_control)


func _unhandled_input(event: InputEvent) -> void:
	# While the flying debug camera is in use the keys do nothing.
	if not _can_swap or not _has_control or not _camera.current:
		return
	if not event.is_action_pressed(&"enter_car"):
		return
	get_viewport().set_input_as_handled()
	if _car != null:
		leave()
		return
	var car := _fleet.nearest_car(_player.global_position, REACH)
	if car != null:
		take(car)


func _process(_delta: float) -> void:
	_camera.set_rush(_car.speed_ratio())
	_camera.set_drift(_car.forward_speed() >= REVERSE_SPEED)
	_camera.set_look_back(
		_has_control and _camera.current and Input.is_action_pressed(&"car_look_back")
	)


## Beside the driver's door, on the ground. Measured along the flat direction the
## car faces, so it also works for a car on its side.
func _exit_place(car: Car) -> Transform3D:
	var ahead := car.get_flat_heading()
	var turn := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z))
	var middle := car.global_transform * (Vector3.UP * MIDDLE_HEIGHT)
	var beside := middle - turn.x * EXIT_ASIDE
	var from := beside + Vector3.UP * EXIT_FROM
	var hit := car.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			from, beside + Vector3.DOWN * EXIT_DOWN, PhysicsLayers.WORLD
		)
	)
	var ground: float = hit["position"].y if not hit.is_empty() else car.global_position.y
	return Transform3D(turn, Vector3(beside.x, ground + EXIT_LIFT, beside.z))


## Hides whoever the camera follows, not always the hero.
func _on_too_close_changed(too_close: bool) -> void:
	var car := _camera.get_target() as Car
	if car != null:
		car.set_shadow_only(too_close)
	else:
		_player.set_shadow_only(too_close)

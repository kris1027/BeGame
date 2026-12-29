extends Node3D
## A place to drive in for tests: a world of its own with a flat floor, or whatever
## is given instead. Cars get their controls from the test and never from keys.
##
## Counts physics steps instead of seconds, so a slow machine changes nothing.

const CarStage := preload("res://tests/support/car_stage.gd")
const FEEL_PATH := "res://shared/cars/car_feel.tres"
const SOUNDS_PATH := "res://shared/cars/car_sounds.tres"
const DATA_PATH := "res://shared/data/vehicles/%s.tres"
const FENCE := preload("res://shared/props/garden_fence.tscn")
const LAMP := preload("res://shared/models/street_lamp.tscn")
const STEPS_PER_SECOND := 120
## Room to drive for a few hundred metres in every direction.
const FLOOR := Vector3(4000.0, 2.0, 4000.0)

var _world: SubViewport


## Puts a new stage with a flat floor at height 0 in the tree. End with `close()`.
static func open() -> CarStage:
	var stage := open_on(null)
	stage.add_box(Vector3.ZERO, FLOOR)
	return stage


## Puts a new stage in the tree that has `place` to drive on instead.
static func open_on(place: Node3D) -> CarStage:
	var stage := CarStage.new()
	stage._world = SubViewport.new()
	stage._world.own_world_3d = true
	stage._world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	(Engine.get_main_loop() as SceneTree).root.add_child(stage._world)
	stage._world.add_child(stage)
	if place != null:
		stage.add_child(place)
	return stage


## The definition of the car called `id`.
static func data_of(id: String) -> VehicleData:
	return load(DATA_PATH % id) as VehicleData


## Adds a solid box and returns its body. `top` is the middle of its upper side.
func add_box(top: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	var body := StaticBody3D.new()
	body.add_child(shape)
	body.position = top - Vector3(0.0, size.y / 2.0, 0.0)
	add_child(body)
	return body


## Adds the car called `id` with nobody inside, ready to stand at `place`.
func add_car(
	id: String, place: Transform3D, roads: RoadFinder = null, water_level: float = -INF
) -> Car:
	var vehicle := data_of(id)
	var car := vehicle.scene.instantiate() as Car
	car.transform = place
	add_child(car)
	var feel := load(FEEL_PATH) as CarFeelData
	var sounds := load(SOUNDS_PATH) as CarSoundData
	car.setup(vehicle, CarWorld.new(feel, sounds, roads, water_level))
	return car


## The same, with somebody inside and rolling at `speed`.
func add_driven(
	id: String,
	place: Transform3D,
	speed: float = 0.0,
	roads: RoadFinder = null,
	water_level: float = -INF
) -> Car:
	var car := add_car(id, place, roads, water_level)
	car.set_driven(true)
	car.linear_velocity = -place.basis.z * speed
	return car


## A fence across the way of a car that drives along -Z at `x`. Returns the panel it
## hits in the middle.
func add_fence(x: float) -> BreakablePart:
	var fence := FENCE.instantiate() as GardenFence
	fence.rotation.y = PI / 2.0
	fence.position.x = x - GardenFence.panel_z(1)
	add_child(fence)
	return fence.get_node("Panel1") as BreakablePart


## A street lamp in the way of a car that drives along -Z at `x`.
func add_lamp(x: float) -> BreakablePart:
	var lamp := LAMP.instantiate() as Node3D
	lamp.position.x = x
	add_child(lamp)
	return lamp.get_node("Post") as BreakablePart


## A place on the flat floor, turned by `yaw` radians.
static func on_floor(x: float, z: float, yaw: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0.0, z))


## Waits until `count` physics steps are done.
func steps(count: int) -> void:
	for step in count:
		await get_tree().physics_frame


## Waits `time` seconds of driving.
func seconds(time: float) -> void:
	await steps(roundi(time * STEPS_PER_SECOND))


## Takes the stage away at once. Freeing waits until the end of the frame, because
## `steps()` may still be running.
func close() -> void:
	_world.get_parent().remove_child(_world)
	_world.queue_free()

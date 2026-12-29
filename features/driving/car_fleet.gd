class_name CarFleet
extends Node3D
## Every car that stands around in the world. It makes them from their spots and
## finds the nearest one to get into.

## Cars start this far above their spot and settle on their springs.
const DROP_HEIGHT := 0.02
## A car on another floor or down a slope is not near.
const REACH_UP := 2.0

## How all cars feel.
@export var feel: CarFeelData
## The sounds all cars share.
@export var sounds: CarSoundData

var _cars: Array[Car] = []

@onready var _skid_marks: SkidMarks = $SkidMarks


## Makes a car on every spot. Returns `false` and logs when a shared file is broken,
## there are no cars then. A spot whose car `game_data` does not know stays empty.
func setup(
	game_data: GameData, spots: Array[CarSpot], roads: RoadFinder, water_level: float
) -> bool:
	if game_data == null:
		push_error("CarFleet.setup: game_data is missing")
		return false
	var world := CarWorld.new(feel, sounds, roads, water_level)
	var problems := world.validate()
	if not problems.is_empty():
		push_error("CarFleet.setup: no cars, %s" % "; ".join(problems))
		return false
	for spot in spots:
		# get_vehicle() logs an id it does not know.
		var data := game_data.get_vehicle(spot.car_id)
		if data != null:
			_add_car(data, spot.place, world)
	for sample in CarEffects.make_samples():
		sample.visible = false
		add_child(sample)
	return true


## Every car there is, in the order of their spots.
func get_cars() -> Array[Car]:
	return _cars.duplicate()


## The car nearest to `point`, measured over the ground to its outside, or `null`
## when none is within `reach` metres.
func nearest_car(point: Vector3, reach: float) -> Car:
	var nearest: Car = null
	var shortest := reach
	for car in _cars:
		var way := car.nearest_point(point) - point
		var distance := Vector2(way.x, way.z).length()
		if distance <= shortest and absf(way.y) <= REACH_UP:
			nearest = car
			shortest = distance
	return nearest


func _add_car(data: VehicleData, place: Transform3D, world: CarWorld) -> void:
	var car := data.scene.instantiate() as Car
	car.name = "%s%d" % [car.name, _cars.size() + 1]
	add_child(car)
	car.place_at(place.translated(Vector3.UP * DROP_HEIGHT))
	if car.setup(data, world):
		car.skidded.connect(_skid_marks.add_strip)
		_cars.append(car)

class_name StarterBlocks
extends Node3D
## The first district: the real loop around ulica Do Wilgi. The streets, houses and
## everything else are in `built/`, made from `plan.tres` by
## `tools/make_district.sh`. It also tells the name of the street somebody is on.

## The followed target came to another place, such as `Łagiewniki, ul. Do Wilgi`.
signal place_changed(place: String)

## The plan the district was built from.
@export var plan: StreetPlan

var _finder: StreetFinder
var _target: Node3D
var _place := ""

@onready var _start: Marker3D = $District/Start
@onready var _cars: Node3D = $District/Cars
@onready var _place_timer: Timer = $PlaceTimer


func _ready() -> void:
	_place_timer.timeout.connect(_report_place)


## Where the hero starts and which way they look, in the world.
func get_player_start() -> Transform3D:
	return _start.global_transform


## Every parked car: which one and where. A marker without an id is left out.
func get_car_spots() -> Array[CarSpot]:
	var spots: Array[CarSpot] = []
	for marker: Node3D in _cars.get_children():
		if marker.has_meta(CarSpot.ID_NAME):
			spots.append(CarSpot.new(marker.get_meta(CarSpot.ID_NAME), marker.global_transform))
		else:
			push_error("StarterBlocks: %s has no %s, no car there" % [marker.name, CarSpot.ID_NAME])
	return spots


## Knows where the roads are. `null`, with an error, when there is no plan.
func get_road_finder() -> RoadFinder:
	if plan == null:
		push_error("StarterBlocks.get_road_finder: plan is not set")
		return null
	return RoadFinder.new(plan)


## The height of the river's water.
func get_water_level() -> float:
	return GroundHeight.WATER_LEVEL


## Tells the place of `target` through `place_changed`, now and whenever it changes.
## With `null` it logs and tells nothing.
func follow(target: Node3D) -> void:
	_place_timer.stop()
	_target = target
	_place = ""
	if target == null:
		push_error("StarterBlocks.follow: target is null, no place will be told")
		return
	if plan == null:
		push_error("StarterBlocks.follow: plan is not set, no place will be told")
		return
	_finder = StreetFinder.new(plan)
	_report_place()
	_place_timer.start()


func _report_place() -> void:
	if not is_instance_valid(_target):
		_place_timer.stop()
		return
	var point := to_local(_target.global_position)
	var street := _finder.street_at(Vector2(point.x, point.z))
	var place := plan.district_name
	if street != null:
		place += ", " + street.display_name
	if place != _place:
		_place = place
		place_changed.emit(place)

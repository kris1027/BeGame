class_name PlanParts
extends RefCounted
## Sorts out which parts of a `StreetPlan` can be used. A part with a broken value,
## or one that names something that does not exist, gives a problem and is left out,
## so `PlanChecks` can still measure all the others.

## One plain message per broken value or unknown name.
var problems: PackedStringArray
## The plan with only the parts that can be used.
var usable := StreetPlan.new()
## Whether `usable` has what every measurement needs.
var can_measure: bool

var _plan: StreetPlan
var _buildings: Dictionary[StringName, BuildingData]


## `buildings` holds the settings of every building there is, by id.
func _init(plan: StreetPlan, buildings: Dictionary[StringName, BuildingData]) -> void:
	_plan = plan
	_buildings = buildings
	problems = plan.validate()
	can_measure = plan.validate_frame().is_empty()
	usable.district_name = plan.district_name
	usable.corner_radius_m = plan.corner_radius_m
	usable.ground = plan.ground
	usable.start = plan.start
	usable.start_yaw = plan.start_yaw
	usable.edge = plan.edge
	usable.streets.assign(plan.streets.filter(_is_whole))
	usable.areas.assign(plan.areas.filter(_is_whole))
	usable.trees.assign(plan.trees.filter(_is_whole))
	usable.edge_rows.assign(plan.edge_rows.filter(_is_whole))
	_sort_house_rows()
	_sort_placed()


func _sort_house_rows() -> void:
	for index in _plan.house_rows.size():
		var row := _plan.house_rows[index]
		if row == null:
			continue
		var label := "house_rows[%d]" % index
		var count := problems.size()
		if _plan.find_street(row.street) == null:
			_add_unknown(label, "street", row.street)
		for id in row.buildings:
			_check_building_id(id, label)
		for id: StringName in row.cars.values():
			_check_car_id(id, label)
		var street := usable.find_street(row.street)
		if street == null or not _is_whole(row):
			continue
		if row.first_m + (row.buildings.size() - 1) * row.spacing_m > street.line().length:
			problems.append("%s: runs past the end of %s" % [label, row.street])
		if problems.size() == count:
			usable.house_rows.append(row)


func _sort_placed() -> void:
	for index in _plan.buildings.size():
		var placed := _plan.buildings[index]
		if placed == null:
			continue
		if _check_building_id(placed.building, "buildings[%d]" % index) and _is_whole(placed):
			usable.buildings.append(placed)
	for index in _plan.cars.size():
		var placed := _plan.cars[index]
		if placed == null:
			continue
		if _check_car_id(placed.car, "cars[%d]" % index) and _is_whole(placed):
			usable.cars.append(placed)
	for index in _plan.signs.size():
		var placed := _plan.signs[index]
		if placed == null:
			continue
		var street := _plan.find_street(placed.street)
		if street == null or street.display_name.is_empty():
			_add_unknown("signs[%d]" % index, "street with a name", placed.street)
		elif _is_whole(placed):
			usable.signs.append(placed)


func _check_building_id(id: StringName, label: String) -> bool:
	if not _buildings.has(id):
		_add_unknown(label, "building", id)
		return false
	return true


func _check_car_id(id: StringName, label: String) -> bool:
	if not ParkedCar.exists(id):
		_add_unknown(label, "car", id)
		return false
	return true


## An empty id is a broken value, so the part named it already.
func _add_unknown(label: String, what: String, id: StringName) -> void:
	if id != &"":
		problems.append('%s: no %s "%s"' % [label, what, id])


## Whether a part is there and has no broken value.
func _is_whole(part: Resource) -> bool:
	return part != null and (part.call(&"validate") as PackedStringArray).is_empty()

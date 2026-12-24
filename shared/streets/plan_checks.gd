class_name PlanChecks
extends RefCounted
## Checks how the parts of a `StreetPlan` stand to each other, so nothing ends up
## on a road, inside something else or on a street too steep to drive.

## Room between the walls of a building and other things.
const BUILDING_TO_STREET := 5.5
const BUILDING_TO_BUILDING := 3.5
const BUILDING_TO_RIVER := 12.0
const FENCE_TO_STREET := 0.15
const MAX_SLOPE := 0.07
const SLOPE_STEP := 2.0

var _problems := PackedStringArray()
var _plan: StreetPlan
var _buildings: Dictionary[StringName, BuildingData]
var _layout: PlanLayout


## One plain message per problem of `plan`, or an empty array when all is well.
## `buildings` holds the settings of every building there is, by id. Has no side
## effects.
static func find_problems(
	plan: StreetPlan, buildings: Dictionary[StringName, BuildingData]
) -> PackedStringArray:
	var problems := plan.validate()
	if not problems.is_empty():
		return problems
	var checks := PlanChecks.new()
	checks._plan = plan
	checks._buildings = buildings
	checks._check_names()
	# Without knowing what is meant, nothing can be measured.
	if checks._problems.is_empty():
		checks._layout = PlanLayout.new(plan, buildings)
		checks._check_buildings()
		checks._check_fences()
		checks._check_cars()
		checks._check_signs()
		checks._check_slopes()
	return checks._problems


func _check_names() -> void:
	for index in _plan.house_rows.size():
		var row := _plan.house_rows[index]
		var label := "house_rows[%d]" % index
		var street := _plan.find_street(row.street)
		if street == null:
			_problems.append('%s: no street "%s"' % [label, row.street])
		elif row.first_m + (row.buildings.size() - 1) * row.spacing_m > street.line().length:
			_problems.append("%s: runs past the end of %s" % [label, row.street])
		for id in row.buildings:
			_check_building_id(id, label)
		for id: StringName in row.cars.values():
			_check_car_id(id, label)
	for index in _plan.buildings.size():
		_check_building_id(_plan.buildings[index].building, "buildings[%d]" % index)
	for index in _plan.cars.size():
		_check_car_id(_plan.cars[index].car, "cars[%d]" % index)
	for index in _plan.signs.size():
		var street := _plan.find_street(_plan.signs[index].street)
		if street == null or street.display_name.is_empty():
			var id := _plan.signs[index].street
			_problems.append('signs[%d]: no street with a name "%s"' % [index, id])


func _check_building_id(id: StringName, label: String) -> void:
	if not _buildings.has(id):
		_problems.append('%s: no building "%s"' % [label, id])


func _check_car_id(id: StringName, label: String) -> void:
	if not ParkedCar.exists(id):
		_problems.append('%s: no car "%s"' % [label, id])


func _check_buildings() -> void:
	var placed := _layout.buildings()
	var river: StreetLine
	if not _plan.ground.river.is_empty():
		river = StreetLine.new(_plan.ground.river)
	for index in placed.size():
		var label := _label(placed[index])
		var walls := _layout.pads[index].outline(-FlatPad.MARGIN)
		for layer: PlanRegions.Layer in [
			PlanRegions.Layer.ROAD, PlanRegions.Layer.TRAM_BED, PlanRegions.Layer.PAVEMENT
		]:
			var room := _layout.regions.layers[layer].distance_to_shape(walls)
			var name: String = PlanRegions.Layer.keys()[layer].to_lower()
			_check_room(room, BUILDING_TO_STREET, label, name)
		if river != null:
			_check_room(_distance_to_line(walls, river), BUILDING_TO_RIVER, label, "the river")
		var own := FlatRegion.from_shape(walls)
		for other in index:
			var room := own.distance_to_shape(_layout.pads[other].outline(-FlatPad.MARGIN))
			_check_room(room, BUILDING_TO_BUILDING, label, _label(placed[other]))
		if own.has_point(_plan.start):
			_problems.append("start %s is inside %s" % [_plan.start, label])


func _check_fences() -> void:
	for plot in _layout.plots:
		if plot.fence == &"":
			continue
		var label := "the fence of %s at %s" % [plot.building, plot.front]
		var half := GardenFence.POST_SIZE.x / 2.0
		var first := plot.on_fence(GardenFence.post_z(0) + half)
		var last := plot.on_fence(GardenFence.post_z(GardenFence.POST_COUNT) - half)
		var aside := first.direction_to(last).orthogonal() * half
		var outline := PackedVector2Array(
			[first - aside, last - aside, last + aside, first + aside]
		)
		var room := INF
		for layer: PlanRegions.Layer in [PlanRegions.Layer.ROAD, PlanRegions.Layer.PAVEMENT]:
			room = minf(room, _layout.regions.layers[layer].distance_to_shape(outline))
		_check_room(room, FENCE_TO_STREET, label, "a street")


func _check_cars() -> void:
	var outlines: Array[PackedVector2Array] = []
	for car in _layout.cars():
		var place := Vector2(car.place.origin.x, car.place.origin.z)
		var yaw := rad_to_deg(car.place.basis.get_euler().y)
		var outline := ParkedCar.outline(place, yaw)
		var label := _label(car)
		if _layout.regions.streets.distance_to_shape(outline) <= 0.0:
			_problems.append("%s stands on a road" % label)
		var own := FlatRegion.from_shape(outline)
		for pad in _layout.pads:
			if own.distance_to_shape(pad.outline(-FlatPad.MARGIN)) <= 0.0:
				_problems.append("%s touches a building" % label)
		for other in outlines:
			if own.distance_to_shape(other) <= 0.0:
				_problems.append("%s touches another car" % label)
		outlines.append(outline)


func _check_signs() -> void:
	for index in _plan.signs.size():
		var place := _plan.signs[index].position
		if _layout.regions.layers[PlanRegions.Layer.ROAD].has_point(place):
			_problems.append("signs[%d] at %s stands on a road" % [index, place])


## One problem per street, at its steepest place inside the edge of the map.
func _check_slopes() -> void:
	for street in _plan.streets:
		var line := street.line()
		var steepest := 0.0
		var where := Vector2.ZERO
		for step in floori(line.length / SLOPE_STEP):
			var from := line.point_at(step * SLOPE_STEP)
			var to := line.point_at((step + 1) * SLOPE_STEP)
			if not Geometry2D.is_point_in_polygon(from, _plan.edge):
				continue
			var climb := (
				_layout.height.height_at(to.x, to.y) - _layout.height.height_at(from.x, from.y)
			)
			var slope := absf(climb) / maxf(from.distance_to(to), 0.01)
			if slope > steepest:
				steepest = slope
				where = from
		if steepest > MAX_SLOPE:
			_problems.append(
				(
					"%s is %.1f%% steep at %s, at most %.0f%%"
					% [street.id, steepest * 100.0, where, MAX_SLOPE * 100.0]
				)
			)


func _check_room(room: float, needed: float, label: String, other: String) -> void:
	if room < needed:
		_problems.append("%s is %.2f m from %s, needs %s" % [label, room, other, needed])


func _distance_to_line(shape: PackedVector2Array, line: StreetLine) -> float:
	if not Geometry2D.intersect_polyline_with_polygon(line.points, shape).is_empty():
		return 0.0
	var closest := INF
	var region := FlatRegion.from_shape(shape)
	for point in line.points:
		closest = minf(closest, region.distance_to(point))
	for corner in shape:
		closest = minf(closest, line.distance_to(corner))
	return closest


func _label(thing: Placement) -> String:
	return "%s at (%.1f, %.1f)" % [thing.id, thing.place.origin.x, thing.place.origin.z]

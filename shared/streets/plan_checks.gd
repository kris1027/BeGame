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
## An `EdgeRow` may miss the edge of the map by this much.
const ROW_TO_EDGE := 0.5

var _problems := PackedStringArray()
var _plan: StreetPlan
var _layout: PlanLayout


## One plain message per problem of `plan`, or an empty array when all is well.
## `buildings` holds the settings of every building there is, by id. Parts that are
## broken themselves are named and left out, all others are still measured. Has no
## side effects.
static func find_problems(
	plan: StreetPlan, buildings: Dictionary[StringName, BuildingData]
) -> PackedStringArray:
	var parts := PlanParts.new(plan, buildings)
	if not parts.can_measure:
		return parts.problems
	var checks := PlanChecks.new()
	checks._problems = parts.problems
	checks._plan = parts.usable
	checks._layout = PlanLayout.new(parts.usable, buildings)
	checks._check_buildings()
	checks._check_fences()
	checks._check_cars()
	checks._check_signs()
	checks._check_slopes()
	checks._check_edge_rows()
	return checks._problems


func _check_buildings() -> void:
	var placed := _layout.buildings()
	var river := _plan.ground.river_line()
	for index in placed.size():
		var label := _label(placed[index])
		var walls := _layout.pads[index].outline(-FlatPad.MARGIN)
		for layer in PlanRegions.STREET_LAYERS:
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
		var outline := plot.fence_outline()
		var room := INF
		for layer: PlanRegions.Layer in [PlanRegions.Layer.ROAD, PlanRegions.Layer.PAVEMENT]:
			room = minf(room, _layout.regions.layers[layer].distance_to_shape(outline))
		_check_room(room, FENCE_TO_STREET, label, "a street")


func _check_cars() -> void:
	var outlines: Array[PackedVector2Array] = []
	for car in _layout.cars():
		var place := Vector2(car.place.origin.x, car.place.origin.z)
		var yaw := rad_to_deg(car.place.basis.get_euler().y)
		var outline := FlatRegion.rectangle(place, ParkedCar.SIZE / 2.0, yaw)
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
	for placed in _plan.signs:
		if _layout.regions.layers[PlanRegions.Layer.ROAD].has_point(placed.position):
			_problems.append(
				"the sign of %s at %s stands on a road" % [placed.street, placed.position]
			)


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


## A row anywhere else would leave a hole in what ends the map.
func _check_edge_rows() -> void:
	for row in _plan.edge_rows:
		var kind: String = EdgeRow.Kind.keys()[row.kind].to_lower()
		var label := "%s from %s to %s" % [kind, row.from, row.to]
		var inward := StreetLine.right_of(row.from.direction_to(row.to))
		if not _is_along_edge(row):
			_problems.append("%s must lie along one side of edge" % label)
		elif not Geometry2D.is_point_in_polygon((row.from + row.to) / 2.0 + inward, _plan.edge):
			_problems.append("%s has the map on its left, swap from and to" % label)


func _is_along_edge(row: EdgeRow) -> bool:
	for index in _plan.edge.size():
		var side := StreetLine.new(
			PackedVector2Array([_plan.edge[index], _plan.edge[(index + 1) % _plan.edge.size()]])
		)
		if side.distance_to(row.from) <= ROW_TO_EDGE and side.distance_to(row.to) <= ROW_TO_EDGE:
			return true
	return false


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

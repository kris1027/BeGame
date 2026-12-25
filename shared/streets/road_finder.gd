class_name RoadFinder
extends RefCounted
## Knows where the roads of a district are: the nearest places to put a car, and
## whether the ground is hard. Points are places in the world, only x and z count.

## From one place on a street to the next.
const SPOT_EVERY := 4.0
## Places keep this far from the edge of the map.
const FROM_EDGE := 4.0
const MOST_SPOTS := 8

## One strip of hard ground along each street.
var _lines: Array[StreetLine] = []
var _reaches: PackedFloat32Array = []
## Hard ground that is not a street.
var _areas: Array[PackedVector2Array] = []
## Every place on a named street, and which way the street goes there.
var _spots := PackedVector2Array()
var _ways := PackedVector2Array()


func _init(plan: StreetPlan) -> void:
	for street in plan.streets:
		var line := street.line()
		_lines.append(line)
		_reaches.append(street.width_m / 2.0 + street.pavement_m)
		if not street.display_name.is_empty():
			_add_spots(line, plan.edge)
	for area in plan.areas:
		if area.kind != GroundArea.Kind.GRASS_STRIP:
			_areas.append(area.points)


## Up to `MOST_SPOTS` places on named streets, nearest to `point` first. Each faces
## along its street, in the direction closest to `yaw` (radians). Their height is 0,
## measure the ground there yourself.
func spots_near(point: Vector3, yaw: float) -> Array[Transform3D]:
	var from := Vector2(point.x, point.z)
	var order := range(_spots.size())
	order.sort_custom(
		func(a: int, b: int) -> bool:
			return _spots[a].distance_squared_to(from) < _spots[b].distance_squared_to(from)
	)
	var found: Array[Transform3D] = []
	for index: int in order.slice(0, MOST_SPOTS):
		var along := atan2(-_ways[index].x, -_ways[index].y)
		if absf(angle_difference(along, yaw)) > PI / 2.0:
			along += PI
		var place := Vector3(_spots[index].x, 0.0, _spots[index].y)
		found.append(Transform3D(Basis(Vector3.UP, along), place))
	return found


## Whether `point` is on a street, a pavement, a parking lot or the tram bed.
func is_hard(point: Vector3) -> bool:
	var place := Vector2(point.x, point.z)
	for index in _lines.size():
		if _lines[index].distance_to(place) <= _reaches[index]:
			return true
	return _areas.any(
		func(area: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(place, area)
	)


func _add_spots(line: StreetLine, edge: PackedVector2Array) -> void:
	for step in floori(line.length / SPOT_EVERY) + 1:
		var spot := line.point_at(step * SPOT_EVERY)
		if _is_well_inside(spot, edge):
			_spots.append(spot)
			_ways.append(line.direction_at(step * SPOT_EVERY))


func _is_well_inside(spot: Vector2, edge: PackedVector2Array) -> bool:
	if not Geometry2D.is_point_in_polygon(spot, edge):
		return false
	for index in edge.size():
		var side := Geometry2D.get_closest_point_to_segment(
			spot, edge[index], edge[(index + 1) % edge.size()]
		)
		if side.distance_to(spot) < FROM_EDGE:
			return false
	return true

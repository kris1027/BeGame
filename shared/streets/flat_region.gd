class_name FlatRegion
extends RefCounted
## A shape on the plan that may have several parts and holes, like all roads
## together with the blocks of houses between them. Points are (x, z).
##
## Every line runs the same way round, holes too: a hole is kept as the solid shape
## that is missing. A part inside a hole is not supported and logged.

## The outer lines. They never overlap.
var outers: Array[PackedVector2Array] = []
## What is missing from them.
var holes: Array[PackedVector2Array] = []


## A region from one street, `width` wide, with straight ends.
static func from_line(points: PackedVector2Array, width: float) -> FlatRegion:
	var region := FlatRegion.new()
	for polygon in Geometry2D.offset_polyline(
		points, width / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT
	):
		region.add(polygon)
	return region


## A region that is just one closed shape.
static func from_shape(shape: PackedVector2Array) -> FlatRegion:
	var region := FlatRegion.new()
	region.add(shape)
	return region


## The corners of a rectangle around `middle`, turned by `yaw` degrees. `half_size`
## reaches from the middle to its sides.
static func rectangle(middle: Vector2, half_size: Vector2, yaw: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		# Seen from above with z down, a turn goes the other way round.
		corners.append(middle + (corner * half_size).rotated(-deg_to_rad(yaw)))
	return corners


## Joins `polygon` to the region. Parts it connects become one.
func add(polygon: PackedVector2Array) -> void:
	var joined := _same_way_round(polygon)
	var apart: Array[PackedVector2Array] = []
	var kept_holes: Array[PackedVector2Array] = []
	for hole in holes:
		for piece in Geometry2D.clip_polygons(hole, joined):
			if Geometry2D.is_polygon_clockwise(piece):
				push_error("FlatRegion.add: a part inside a hole is not supported")
			else:
				kept_holes.append(piece)
	for outer in outers:
		var merged_outers: Array[PackedVector2Array] = []
		var new_holes: Array[PackedVector2Array] = []
		_sort(Geometry2D.merge_polygons(joined, outer), merged_outers, new_holes)
		if merged_outers.size() == 1:
			joined = merged_outers[0]
			kept_holes.append_array(new_holes)
		else:
			apart.append(outer)
	apart.append(joined)
	outers = apart
	holes = kept_holes


## Joins every part of `other`, which must have no holes.
func add_region(other: FlatRegion) -> void:
	for outer in other.outers:
		add(outer)


## Another region with the same shape. Changing one leaves the other alone.
func copy() -> FlatRegion:
	var region := FlatRegion.new()
	region.outers = outers.duplicate()
	region.holes = holes.duplicate()
	return region


## The region with every edge moved out by `distance`, or in when it is negative.
## Corners on the side it moves to become round. Holes that close are gone.
func grown(distance: float) -> FlatRegion:
	var region := FlatRegion.new()
	for outer in outers:
		_sort(
			Geometry2D.offset_polygon(outer, distance, Geometry2D.JOIN_ROUND),
			region.outers,
			region.holes
		)
	for hole in holes:
		_sort(Geometry2D.offset_polygon(hole, -distance, Geometry2D.JOIN_ROUND), region.holes, [])
	return region


## The region with its inner corners filled by a curve of `radius`.
func rounded(radius: float) -> FlatRegion:
	return copy() if radius <= 0.0 else grown(radius).grown(-radius)


## The part of the region inside `frame`, which must have no dents.
func inside(frame: PackedVector2Array) -> FlatRegion:
	var region := FlatRegion.new()
	for outer in outers:
		region.outers.append_array(Geometry2D.intersect_polygons(outer, frame))
	if not region.outers.is_empty():
		for hole in holes:
			region.holes.append_array(Geometry2D.intersect_polygons(hole, frame))
	return region


## Whether the region covers nothing at all.
func is_empty() -> bool:
	return outers.is_empty()


## Whether `point` lies on the region.
func has_point(point: Vector2) -> bool:
	for hole in holes:
		if Geometry2D.is_point_in_polygon(point, hole):
			return false
	for outer in outers:
		if Geometry2D.is_point_in_polygon(point, outer):
			return true
	return false


## From `point` to the region, 0 on it.
func distance_to(point: Vector2) -> float:
	return 0.0 if has_point(point) else _distance_to_lines(point)


## The smallest distance between the region and a closed shape, 0 when they touch.
func distance_to_shape(shape: PackedVector2Array) -> float:
	var closest := INF
	for corner in shape:
		closest = minf(closest, distance_to(corner))
	for line: PackedVector2Array in outers + holes:
		for index in line.size():
			var next := line[(index + 1) % line.size()]
			if Geometry2D.is_point_in_polygon(line[index], shape):
				return 0.0
			for side in shape.size():
				var end := shape[(side + 1) % shape.size()]
				if (
					Geometry2D.segment_intersects_segment(line[index], next, shape[side], end)
					!= null
				):
					return 0.0
				var near := Geometry2D.get_closest_point_to_segment(line[index], shape[side], end)
				closest = minf(closest, near.distance_to(line[index]))
	return closest


func _distance_to_lines(point: Vector2) -> float:
	var closest := INF
	for line: PackedVector2Array in outers + holes:
		for index in line.size():
			var near := Geometry2D.get_closest_point_to_segment(
				point, line[index], line[(index + 1) % line.size()]
			)
			closest = minf(closest, near.distance_to(point))
	return closest


## Godot marks a hole by listing its corners the other way round.
static func _sort(
	polygons: Array[PackedVector2Array],
	solids: Array[PackedVector2Array],
	missing: Array[PackedVector2Array]
) -> void:
	for polygon in polygons:
		if Geometry2D.is_polygon_clockwise(polygon):
			missing.append(_same_way_round(polygon))
		else:
			solids.append(polygon)


static func _same_way_round(polygon: PackedVector2Array) -> PackedVector2Array:
	var corners := polygon.duplicate()
	if Geometry2D.is_polygon_clockwise(corners):
		corners.reverse()
	return corners

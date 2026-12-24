class_name StreetLine
extends RefCounted
## A line on the ground made of straight pieces, measured in metres from its
## start: the smoothed middle of a street, or a route to drive or walk.
## Points are (x, z), as in the plan.

## The corners of the line.
var points: PackedVector2Array
## The whole length.
var length := 0.0

## The distance from the start to every corner.
var _distances := PackedFloat32Array()


func _init(corners: PackedVector2Array) -> void:
	# Two bends that share a piece meet in its middle and give that point twice.
	for corner in corners:
		if not points.is_empty():
			if corner.is_equal_approx(points[-1]):
				continue
			length += points[-1].distance_to(corner)
		points.append(corner)
		_distances.append(length)


## The place `distance` metres from the start, never beyond the ends.
func point_at(distance: float) -> Vector2:
	var piece := _piece_at(distance)
	var piece_length := _distances[piece + 1] - _distances[piece]
	var share := clampf((distance - _distances[piece]) / piece_length, 0.0, 1.0)
	return points[piece].lerp(points[piece + 1], share)


## Which way the line goes there, 1 long.
func direction_at(distance: float) -> Vector2:
	var piece := _piece_at(distance)
	return points[piece].direction_to(points[piece + 1])


## The place `distance` metres from the start and `offset` metres to the right of
## the line. A negative offset is to the left.
func beside(distance: float, offset: float) -> Vector2:
	return point_at(distance) + right_of(direction_at(distance)) * offset


## From `point` to the nearest place on the line.
func distance_to(point: Vector2) -> float:
	return nearest(point).distance_to(point)


## The place on the line nearest to `point`.
func nearest(point: Vector2) -> Vector2:
	var best := points[0]
	for index in points.size() - 1:
		var candidate := Geometry2D.get_closest_point_to_segment(
			point, points[index], points[index + 1]
		)
		if candidate.distance_squared_to(point) < best.distance_squared_to(point):
			best = candidate
	return best


## The right hand side of somebody going along `direction`, seen from above with
## north (-Z) at the top.
static func right_of(direction: Vector2) -> Vector2:
	return Vector2(-direction.y, direction.x)


## Replaces every corner by a quadratic curve that starts and ends `radius` metres
## from it, in `steps` equal steps. Where that does not fit it starts in the middle
## of the piece.
static func smoothed(corners: PackedVector2Array, radius: float, steps: int) -> StreetLine:
	var radii := PackedFloat32Array()
	radii.resize(corners.size())
	radii.fill(radius)
	return smoothed_each(corners, radii, steps)


## The same with a radius for every corner. The first and last are not used.
static func smoothed_each(
	corners: PackedVector2Array, radii: PackedFloat32Array, steps: int
) -> StreetLine:
	var smooth := PackedVector2Array([corners[0]])
	for index in range(1, corners.size() - 1):
		var corner := corners[index]
		if radii[index] <= 0.0:
			smooth.append(corner)
			continue
		var start := _toward(corner, corners[index - 1], radii[index])
		var end := _toward(corner, corners[index + 1], radii[index])
		for step in steps + 1:
			var share := float(step) / steps
			smooth.append(start.lerp(corner, share).lerp(corner.lerp(end, share), share))
	smooth.append(corners[-1])
	return StreetLine.new(smooth)


static func _toward(corner: Vector2, other: Vector2, radius: float) -> Vector2:
	return corner.move_toward(other, minf(radius, corner.distance_to(other) / 2.0))


func _piece_at(distance: float) -> int:
	var next := _distances.bsearch(distance, false)
	return clampi(next - 1, 0, points.size() - 2)

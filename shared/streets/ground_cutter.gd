class_name GroundCutter
extends RefCounted
## Cuts the ground of a plan into small flat pieces that each lie in one square of
## the grid and on one layer. Neighbours share every corner, so no gap is left
## between them once they are lifted to their heights.

## Side of a square of the grid.
const SQUARE_M := 4.0
## A square with a hole inside is halved at most this often.
const MAX_HALVINGS := 8

var _pieces: Array[GroundPiece] = []
var _size: Rect2
var _squares: Vector2i
var _regions: PlanRegions
var _corners: SharedCorners


## Cuts the ground of `size` into the layers of `regions`, and once more along
## the outlines in `pads`.
static func cut(
	size: Rect2, regions: PlanRegions, pads: Array[PackedVector2Array]
) -> Array[GroundPiece]:
	var cutter := GroundCutter.new()
	cutter._size = size
	cutter._squares = Vector2i((size.size / SQUARE_M).ceil())
	cutter._corners = SharedCorners.new(size.position, SQUARE_M)
	var shapes := regions.layers.duplicate()
	var pad_region := FlatRegion.new()
	pad_region.outers = pads
	shapes.append(pad_region)
	cutter._split(Rect2i(Vector2i.ZERO, cutter._squares), shapes)
	var whole: Array[GroundPiece] = []
	for piece in cutter._pieces:
		for outline in cutter._corners.complete(piece):
			whole.append(GroundPiece.new(piece.layer, outline))
	return whole


## Halves `squares` until nothing is left to cut in it, or it is one square.
func _split(squares: Rect2i, shapes: Array[FlatRegion]) -> void:
	var frame := _frame(squares)
	var inside: Array[FlatRegion] = []
	var is_plain := true
	for shape in shapes:
		var part := shape if shape.is_empty() else shape.inside(frame)
		is_plain = is_plain and part.is_empty()
		inside.append(part)
	if is_plain:
		for x in range(squares.position.x, squares.end.x):
			for y in range(squares.position.y, squares.end.y):
				_add_piece(_frame(Rect2i(x, y, 1, 1)), PlanRegions.Layer.GRASS, false)
	elif squares.size == Vector2i.ONE:
		_cut_square(frame, inside, 0)
	else:
		var axis := squares.size.max_axis_index()
		var half := squares.size
		half[axis] = squares.size[axis] / 2
		var next := squares.position
		next[axis] += half[axis]
		_split(Rect2i(squares.position, half), inside)
		_split(Rect2i(next, squares.end - next), inside)


func _frame(squares: Rect2i) -> PackedVector2Array:
	var from := _size.position + Vector2(squares.position) * SQUARE_M
	var to := (_size.position + Vector2(squares.end) * SQUARE_M).min(_size.end)
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])


func _cut_square(frame: PackedVector2Array, shapes: Array[FlatRegion], halvings: int) -> void:
	var rest: Array[PackedVector2Array] = [frame]
	var layers: Array[Array] = []
	var pads := shapes[-1]
	for layer in PlanRegions.Layer.GRASS:
		var on_layer: Array[PackedVector2Array] = []
		if not shapes[layer].is_empty():
			on_layer = _overlap(rest, shapes[layer])
			rest = _without(rest, shapes[layer])
		layers.append(on_layer)
	layers.append(rest)
	for layer: int in [PlanRegions.Layer.DRIVE, PlanRegions.Layer.GRASS]:
		if not pads.is_empty():
			layers[layer] = _overlap(layers[layer], pads) + _without(layers[layer], pads)
	for on_layer in layers:
		if on_layer.any(Geometry2D.is_polygon_clockwise):
			_halve_square(frame, shapes, halvings)
			return
	for layer in layers.size():
		for polygon: PackedVector2Array in layers[layer]:
			_add_piece(polygon, layer as PlanRegions.Layer, true)


## Godot cannot fill a shape with a hole, but half of it has none.
func _halve_square(frame: PackedVector2Array, shapes: Array[FlatRegion], halvings: int) -> void:
	if halvings == MAX_HALVINGS:
		push_error("GroundCutter: a hole at %s could not be cut open" % frame[0])
		return
	var axis := halvings % 2
	var low := frame[0]
	var high := frame[2]
	var middle := (low[axis] + high[axis]) / 2.0
	for half in 2:
		var from := low
		var to := high
		if half == 0:
			to[axis] = middle
		else:
			from[axis] = middle
		var part := PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
		var inside: Array[FlatRegion] = []
		for shape in shapes:
			inside.append(shape.inside(part))
		_cut_square(part, inside, halvings + 1)


func _overlap(polygons: Array[PackedVector2Array], region: FlatRegion) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for polygon in polygons:
		for outer in region.outers:
			found.append_array(Geometry2D.intersect_polygons(polygon, outer))
	return _clipped(found, region.holes)


func _without(polygons: Array[PackedVector2Array], region: FlatRegion) -> Array[PackedVector2Array]:
	var left := _clipped(polygons, region.outers)
	for polygon in polygons:
		for hole in region.holes:
			left.append_array(Geometry2D.intersect_polygons(polygon, hole))
	return left


func _clipped(
	polygons: Array[PackedVector2Array], away: Array[PackedVector2Array]
) -> Array[PackedVector2Array]:
	var left := polygons
	for shape in away:
		var next: Array[PackedVector2Array] = []
		for polygon in left:
			next.append_array(Geometry2D.clip_polygons(polygon, shape))
		left = next
	return left


func _add_piece(polygon: PackedVector2Array, layer: PlanRegions.Layer, is_cut: bool) -> void:
	var piece := GroundPiece.from_metres(layer, polygon)
	if is_cut:
		_corners.register(piece)
	if piece.corners.size() >= 3:
		_pieces.append(piece)

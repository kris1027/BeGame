class_name SharedCorners
extends RefCounted
## Makes neighbouring pieces of ground use exactly the same corners, so no gap is
## left between them once they are lifted to their heights. Works in the squares
## of the grid the ground was cut into.

## Corners closer than this are the same, and a corner this close to a side lies
## on it, in millimetres.
const WELD := 2

var _origin: Vector2i
var _side: int
## The corners registered so far that are not on the grid.
var _known: Dictionary[Vector2i, bool] = {}
## The registered corners in and on the border of each square.
var _corners_in: Dictionary[Vector2i, Dictionary] = {}


## For a grid that starts at `origin` with squares of `side` metres.
func _init(origin: Vector2, side: float) -> void:
	_origin = Vector2i(origin * GroundPiece.MM)
	_side = int(side * GroundPiece.MM)


## Moves corners of `piece` that are a hair away from known ones onto them, and
## remembers the others.
func register(piece: GroundPiece) -> void:
	var corners: Array[Vector2i] = []
	for corner in piece.corners:
		var welded := _welded(corner)
		if corners.is_empty() or welded != corners[-1]:
			corners.append(welded)
	while corners.size() > 1 and corners[0] == corners[-1]:
		corners.pop_back()
	piece.corners = corners
	if corners.size() < 3:
		return
	for corner in corners:
		for square in _squares_at(corner):
			var in_square: Dictionary = _corners_in.get_or_add(square, {})
			in_square[corner] = true


## Adds the corners of neighbours that lie on a side of `piece`. Call it when all
## pieces are registered.
func complete(piece: GroundPiece) -> void:
	var nearby: Dictionary = _corners_in.get(_square_of(piece), {})
	if nearby.is_empty():
		return
	var corners: Array[Vector2i] = []
	for index in piece.corners.size():
		var from := piece.corners[index]
		corners.append(from)
		corners.append_array(
			_between(from, piece.corners[(index + 1) % piece.corners.size()], nearby)
		)
	piece.corners = corners


func _welded(corner: Vector2i) -> Vector2i:
	if _known.has(corner):
		return corner
	for x in range(-WELD, WELD + 1):
		for y in range(-WELD, WELD + 1):
			var near := corner + Vector2i(x, y)
			if _known.has(near) or _is_on_grid(near):
				return near
	_known[corner] = true
	return corner


func _is_on_grid(corner: Vector2i) -> bool:
	var local := corner - _origin
	return local.x % _side == 0 and local.y % _side == 0


## The square that `piece` lies in. The middle of its box is never on a border.
func _square_of(piece: GroundPiece) -> Vector2i:
	var box := Rect2i(piece.corners[0], Vector2i.ZERO)
	for corner in piece.corners:
		box = box.expand(corner)
	return _squares_at(box.get_center())[0]


## The square `corner` lies in, and the ones whose border it is on.
func _squares_at(corner: Vector2i) -> Array[Vector2i]:
	var local := corner - _origin
	@warning_ignore("integer_division")
	var square := local / _side
	var squares: Array[Vector2i] = [square]
	if local.x % _side == 0:
		squares.append(square - Vector2i(1, 0))
	if local.y % _side == 0:
		squares.append(square - Vector2i(0, 1))
	if squares.size() == 3:
		squares.append(square - Vector2i.ONE)
	return squares


func _between(from: Vector2i, to: Vector2i, nearby: Dictionary) -> Array[Vector2i]:
	var side := Vector2(to - from)
	var length := side.length()
	var found: Array[Vector2i] = []
	for corner: Vector2i in nearby:
		if corner == from or corner == to:
			continue
		var way := Vector2(corner - from)
		var along := way.dot(side) / length
		if along > 0.0 and along < length and absf(way.cross(side)) / length <= WELD:
			found.append(corner)
	found.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (a - from).length_squared() < (b - from).length_squared()
	)
	return found

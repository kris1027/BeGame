class_name SharedCorners
extends RefCounted
## Makes neighbouring pieces of ground use exactly the same corners, so no gap is
## left between them once they are lifted to their heights. Works in the squares
## of the grid the ground was cut into.

## Corners closer than this are the same, in millimetres.
const WELD := 2
## A corner this close to a side lies on it. More than `WELD`, because either may
## have moved by that much.
const ON_SIDE := 2 * WELD

var _origin: Vector2i
var _side: int
## The corners registered so far.
var _known: Dictionary[Vector2i, bool] = {}
## The registered corners in and on the border of each square.
var _corners_in: Dictionary[Vector2i, Dictionary] = {}


## For a grid that starts at `origin` with squares of `side` metres.
func _init(origin: Vector2, side: float) -> void:
	_origin = Vector2i((origin * GroundPiece.MM).round())
	_side = roundi(side * GroundPiece.MM)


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


## The outlines of `piece` with the corners of neighbours that lie on its sides.
## Mostly one, more when parts of it only touch in a corner, and none when it is
## too thin to have an inside. Call it when all pieces are registered.
func complete(piece: GroundPiece) -> Array[Array]:
	var nearby: Dictionary = _corners_in.get(_square_of(piece), {})
	if nearby.is_empty():
		return [piece.corners]
	var corners: Array[Vector2i] = []
	for index in piece.corners.size():
		var from := piece.corners[index]
		var to := piece.corners[(index + 1) % piece.corners.size()]
		corners.append(from)
		corners.append_array(_between(from, to, nearby))
	return _loops(corners)


## Splits an outline wherever it comes back to a corner it was at before.
func _loops(corners: Array[Vector2i]) -> Array[Array]:
	var loops: Array[Array] = []
	var open: Array[Vector2i] = []
	for corner in corners:
		var before := open.find(corner)
		if before != -1:
			loops.append(open.slice(before))
			open.resize(before)
		open.append(corner)
	loops.append(open)
	return loops.filter(func(loop: Array) -> bool: return loop.size() >= 3)


func _welded(corner: Vector2i) -> Vector2i:
	# First onto a line of the grid. Beside it, the next square would not know it.
	var settled := Vector2i(_on_line(corner.x, _origin.x), _on_line(corner.y, _origin.y))
	if _known.has(settled):
		return settled
	for x in range(-WELD, WELD + 1):
		for y in range(-WELD, WELD + 1):
			var near := settled + Vector2i(x, y)
			if _known.has(near):
				return near
	_known[settled] = true
	return settled


## Moves a coordinate onto the nearest line of the grid when it is a hair away.
func _on_line(value: int, origin: int) -> int:
	var beyond := posmod(value - origin + WELD, _side) - WELD
	return value - beyond if beyond <= WELD else value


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
	# Along a line of the grid only corners right on it count, because those are
	# the ones the next square knows too.
	var is_on_grid := (
		(from.x == to.x and posmod(from.x - _origin.x, _side) == 0)
		or (from.y == to.y and posmod(from.y - _origin.y, _side) == 0)
	)
	var reach := 0 if is_on_grid else ON_SIDE
	var found: Array[Vector2i] = []
	for corner: Vector2i in nearby:
		if corner == from or corner == to:
			continue
		var way := Vector2(corner - from)
		var along := way.dot(side) / length
		if along > 0.0 and along < length and absf(way.cross(side)) / length <= reach:
			found.append(corner)
	found.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (a - from).length_squared() < (b - from).length_squared()
	)
	return found

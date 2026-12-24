class_name GroundBuilder
extends RefCounted
## Turns the flat shapes of a `StreetPlan` into one mesh with two surfaces. The
## first is the ground itself, solid once `GroundBody` loads it. The second is the
## paint on top, lane dashes and rails, which nothing can touch.

const MATERIAL := preload("res://shared/look/ground.tres")

var _height: GroundHeight
var _surface := GroundSurface.new()
var _pieces: Array[GroundPiece]
var _heights: Dictionary[Vector2i, float] = {}


## The mesh for `plan` with its ground lifted to `height`. `regions` saves working
## the flat shapes out again. The plan must be valid.
static func build(plan: StreetPlan, height: GroundHeight, regions: PlanRegions = null) -> ArrayMesh:
	var builder := GroundBuilder.new()
	builder._height = height
	builder._pieces = GroundCutter.cut(
		plan.ground.size,
		regions if regions != null else PlanRegions.new(plan),
		height.pad_outlines()
	)
	for piece in builder._pieces:
		builder._add_piece(piece)
	builder._add_upright_faces(plan.ground.size)
	var mesh := ArrayMesh.new()
	builder._surface.commit(mesh, MATERIAL)
	GroundPaint.add_to(mesh, plan, height, MATERIAL)
	return mesh


func _add_piece(piece: GroundPiece) -> void:
	var outline := PackedVector2Array()
	var corners := PackedInt32Array()
	for corner in piece.corners:
		# In millimetres from the first corner, because Godot refuses tiny shapes.
		outline.append(Vector2(corner - piece.corners[0]))
		var key := Vector3i(corner.x, corner.y, piece.layer)
		corners.append(
			_surface.shared_corner(
				key, _lifted(corner, piece.layer), PlanRegions.COLORS[piece.layer]
			)
		)
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		var place := GroundPiece.to_metres(piece.corners[0])
		push_error("GroundBuilder: a piece at %s could not be filled" % place)
	for index in range(0, triangles.size(), 3):
		_surface.add_triangle(
			corners[triangles[index]], corners[triangles[index + 1]], corners[triangles[index + 2]]
		)


## The place in the world of a corner that lies on `layer`.
func _lifted(corner: Vector2i, layer: PlanRegions.Layer) -> Vector3:
	var place := GroundPiece.to_metres(corner)
	if not _heights.has(corner):
		_heights[corner] = _height.height_at(place.x, place.y)
	return Vector3(place.x, _heights[corner] + PlanRegions.HEIGHTS[layer], place.y)


## Closes every step between two layers, like the side of a kerb.
func _add_upright_faces(size: Rect2) -> void:
	# Each side of a piece, by its first and second corner.
	var layers: Dictionary[Vector4i, int] = {}
	for piece in _pieces:
		for index in piece.corners.size():
			var a := piece.corners[index]
			var b := piece.corners[(index + 1) % piece.corners.size()]
			layers[Vector4i(a.x, a.y, b.x, b.y)] = piece.layer
	var inside := size.grow(-0.01)
	for side in layers:
		var a := Vector2i(side.x, side.y)
		var b := Vector2i(side.z, side.w)
		# The neighbour goes around the other way.
		var other: int = layers.get(Vector4i(b.x, b.y, a.x, a.y), -1)
		if other == -1:
			if inside.has_point((GroundPiece.to_metres(a) + GroundPiece.to_metres(b)) / 2.0):
				push_error("GroundBuilder: the ground is open at %s" % GroundPiece.to_metres(a))
			continue
		if PlanRegions.HEIGHTS[layers[side]] <= PlanRegions.HEIGHTS[other]:
			continue
		var low := other as PlanRegions.Layer
		var high := layers[side] as PlanRegions.Layer
		var along := Vector2(b - a)
		_surface.add_quad(
			PackedVector3Array(
				[_lifted(a, low), _lifted(b, low), _lifted(b, high), _lifted(a, high)]
			),
			Vector3(along.y, 0.0, -along.x),
			PlanRegions.COLORS[high]
		)

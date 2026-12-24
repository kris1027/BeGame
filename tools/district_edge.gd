extends RefCounted
## What ends the map: garages, a noise wall, a concrete fence, roadworks, the pipe
## the river runs into, and a hidden wall along all of it.

const DistrictShapes := preload("res://tools/district_shapes.gd")
const GARAGE := Vector3(3.0, 2.6, 6.0)
const DOOR := Vector3(2.4, 2.1, 0.06)
const ROOF := Vector3(3.0, 0.12, 6.3)
## Which door color comes next, so the row looks lived in.
const DOOR_ORDER: Array[int] = [0, 2, 1, 1, 0, 2, 0, 1, 2, 2]
const NOISE_PANEL := Vector3(4.0, 4.0, 0.3)
const FENCE_PANEL := Vector3(2.0, 2.5, 0.08)
const FENCE_POST := Vector3(0.18, 2.6, 0.2)
const BOARD := Vector3(2.0, 1.0, 0.1)
## Every row runs so that the map is on its right hand side.
const GARAGE_ROWS: Array[Array] = [
	[Vector2(-158, -246), Vector2(-20, -246)], [Vector2(-8, -246), Vector2(203, -246)]
]
const NOISE_ROWS: Array[Array] = [[Vector2(239.2, -246), Vector2(112.8, 150)]]
const FENCE_ROWS: Array[Array] = [[Vector2(78, 150), Vector2(38.3, 171.7)]]
const BOARD_ROWS: Array[Array] = [
	[Vector2(-20, -246), Vector2(-8, -246)],
	[Vector2(203, -246), Vector2(239.2, -246)],
	[Vector2(112.8, 150), Vector2(78, 150)],
]
## The opening of the pipe, and the concrete around it.
const PIPE := Vector2(4.0, 2.0)
const PIPE_WALL := Vector3(7.0, 2.7, 8.0)
const HIDDEN_WALL_WIDTH := 0.5
const HIDDEN_WALL_FROM := -8.0
const HIDDEN_WALL_TO := 25.0
## A row that is further from the edge of the plan belongs to another plan.
const ON_EDGE := 0.5

var _plan: StreetPlan
var _height: GroundHeight
var _root: Node3D


func _init(plan: StreetPlan, height: GroundHeight) -> void:
	_plan = plan
	_height = height


## The finished node. The caller owns it.
func build() -> Node3D:
	_root = Node3D.new()
	_root.name = "Edge"
	var garages: Array[ArrayMesh] = []
	for color: StringName in Palette.FENCES:
		garages.append(_garage(Palette.FENCES[color]))
	var behind := AABB(Vector3(-GARAGE.x / 2.0, 0.0, -GARAGE.z), GARAGE)
	_add_rows("Garages", GARAGE_ROWS, garages, behind, DOOR_ORDER)
	var noise: Array[ArrayMesh] = [
		_block(NOISE_PANEL, Palette.FENCES[&"green"]), _block(NOISE_PANEL, Palette.LEAVES[&"dark"])
	]
	_add_rows("NoiseWall", NOISE_ROWS, noise, _on_line(NOISE_PANEL), [0, 1])
	var fence: Array[ArrayMesh] = [_fence_panel()]
	var fence_box := Vector3(FENCE_PANEL.x, FENCE_PANEL.y, FENCE_POST.z)
	_add_rows("PanelFence", FENCE_ROWS, fence, _on_line(fence_box), [0])
	var boards: Array[ArrayMesh] = [
		_block(BOARD, Palette.ROADWORKS_RED), _block(BOARD, Palette.TRIM)
	]
	_add_rows("Roadworks", BOARD_ROWS, boards, _on_line(BOARD), [0, 1])
	_add_pipe()
	_add_hidden_wall()
	return _root


## Puts copies side by side along every row, the last one squeezed to fit. `order`
## says which of `meshes` comes next. `solid` is the box of one copy.
func _add_rows(
	kind: String, rows: Array[Array], meshes: Array[ArrayMesh], solid: AABB, order: Array[int]
) -> void:
	var places: Array[Array] = []
	for mesh in meshes:
		places.append([])
	for row in rows:
		if _is_on_edge(row[0]) and _is_on_edge(row[1]):
			var line := StreetLine.new(PackedVector2Array(row))
			for index in ceili(line.length / solid.size.x - 0.01):
				places[order[index % order.size()]].append(_place(line, index, solid))
	for index in meshes.size():
		if places[index].is_empty():
			continue
		var copies := MeshCopies.new()
		copies.name = "%s%d" % [kind, index + 1]
		copies.mesh = meshes[index]
		copies.places.assign(places[index])
		copies.solid = solid
		_root.add_child(copies)


## Copy number `index` of a row. It stands on the lowest ground under it, so
## there is never a gap.
func _place(line: StreetLine, index: int, solid: AABB) -> Transform3D:
	var from := index * solid.size.x
	var to := minf(from + solid.size.x, line.length)
	var way := line.direction_at(from)
	var inward := StreetLine.right_of(way)
	var lowest := INF
	for along: float in [from, to]:
		for aside: float in [solid.position.z, solid.end.z]:
			var corner := line.point_at(along) + inward * aside
			lowest = minf(lowest, _height.height_at(corner.x, corner.y))
	var middle := line.point_at((from + to) / 2.0)
	var squeeze := (to - from) / solid.size.x
	var turn := Basis(
		Vector3(way.x, 0.0, way.y) * squeeze, Vector3.UP, Vector3(inward.x, 0.0, inward.y)
	)
	return Transform3D(turn, Vector3(middle.x, lowest, middle.y))


func _garage(door: Color) -> ArrayMesh:
	var shapes := DistrictShapes.new()
	var middle := Vector3(0.0, 0.0, -GARAGE.z / 2.0)
	var walls := GARAGE - Vector3.UP * ROOF.y
	shapes.add_block(middle, walls, Palette.CONCRETE)
	shapes.add_block(middle + Vector3.UP * walls.y, ROOF, Palette.BASE)
	shapes.add_block(Vector3(0.0, 0.05, 0.0), DOOR, door)
	return shapes.finish()


## A concrete panel with ribs across, and the post at its start.
func _fence_panel() -> ArrayMesh:
	var shapes := DistrictShapes.new()
	shapes.add_block(Vector3.ZERO, FENCE_PANEL, Palette.CONCRETE)
	for rib in 4:
		var foot := Vector3(0.0, 0.2 + rib * 0.6, 0.0)
		shapes.add_block(foot, Vector3(FENCE_PANEL.x, 0.3, 0.14), Palette.CONCRETE)
	shapes.add_block(Vector3(-FENCE_PANEL.x / 2.0, 0.0, 0.0), FENCE_POST, Palette.BASE)
	return shapes.finish()


func _block(size: Vector3, color: Color) -> ArrayMesh:
	var shapes := DistrictShapes.new()
	shapes.add_block(Vector3.ZERO, size, color)
	return shapes.finish()


func _on_line(size: Vector3) -> AABB:
	return AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), size)


## The river ends in a pipe under the road: a concrete block with a dark mouth.
func _add_pipe() -> void:
	var river := _plan.ground.river
	if river.is_empty():
		return
	var shapes := DistrictShapes.new()
	shapes.add_block(Vector3(0.0, 0.0, PIPE_WALL.z / 2.0), PIPE_WALL, Palette.BASE)
	shapes.add_block(Vector3.ZERO, Vector3(PIPE.x, PIPE.y, 0.06), Palette.GLASS)
	var way := river[-2].direction_to(river[-1])
	var pipe := MeshCopies.new()
	pipe.name = "Pipe"
	pipe.mesh = shapes.finish()
	var bed := Vector3(river[-1].x, _height.height_at(river[-1].x, river[-1].y), river[-1].y)
	pipe.places = [Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), bed)]
	pipe.solid = AABB(Vector3(-PIPE_WALL.x / 2.0, 0.0, 0.0), PIPE_WALL)
	_root.add_child(pipe)


## Nobody gets past it, but the camera does not notice it.
func _add_hidden_wall() -> void:
	var body := StaticBody3D.new()
	body.name = "HiddenWall"
	body.collision_layer = PhysicsLayers.THIN_PROPS
	body.collision_mask = 0
	for index in _plan.edge.size():
		var from := _plan.edge[index]
		var to := _plan.edge[(index + 1) % _plan.edge.size()]
		var box := BoxShape3D.new()
		var tall := HIDDEN_WALL_TO - HIDDEN_WALL_FROM
		# A little longer than its side, so the corners are closed.
		var length := from.distance_to(to) + HIDDEN_WALL_WIDTH
		box.size = Vector3(HIDDEN_WALL_WIDTH, tall, length)
		var shape := CollisionShape3D.new()
		shape.name = "Side%d" % (index + 1)
		shape.shape = box
		var middle := (from + to) / 2.0
		var way := from.direction_to(to)
		shape.rotation.y = atan2(way.x, way.y)
		shape.position = Vector3(middle.x, HIDDEN_WALL_FROM + tall / 2.0, middle.y)
		body.add_child(shape)
	_root.add_child(body)


func _is_on_edge(point: Vector2) -> bool:
	for index in _plan.edge.size():
		var near := Geometry2D.get_closest_point_to_segment(
			point, _plan.edge[index], _plan.edge[(index + 1) % _plan.edge.size()]
		)
		if near.distance_to(point) <= ON_EDGE:
			return true
	return false

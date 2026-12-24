class_name BuildingBuilder
extends RefCounted
## Turns one `BuildingData` into a mesh and a scene. It picks the shape and joins
## all its boxes into two surfaces: one matte, one glass, both colored per vertex.
##
## The shapes and the wear describe a building through the `add_*` functions.
## Sizes are in metres. The front wall stands at z = 0 and faces -Z, x = 0 is its
## middle and y = 0 the ground. "Front" is how far a part's face stands out.

const WALL_MATERIAL := preload("res://shared/look/building_wall.tres")
const GLASS_MATERIAL := preload("res://shared/look/building_glass.tres")

const FRAME_EDGE := 0.12
const FRAME_FRONT := 0.07
const GLASS_FRONT := 0.09
const BAR_WIDTH := 0.07
const BAR_FRONT := 0.12
const SILL_EXTRA_WIDTH := 0.3
const SILL_HEIGHT := 0.08
const SILL_DROP := 0.14
const SILL_FRONT := 0.19
const RAIL_THICKNESS := 0.06

## The building being built.
var data: BuildingData
## The kind of building it is.
var shape: BuildingShape
## Width, height and depth of the walls.
var walls: Vector3
## Every part on the front wall, as seen on that wall. Wear keeps clear of them.
var front_parts: Array[Rect2] = []
## The glass of every front window a roller blind may cover.
var front_windows: Array[Rect2] = []

var _matte := BuildingSurface.new()
var _glass := BuildingSurface.new()


## The mesh of a building, with one matte and one glass surface. Logs with
## `push_error` and returns `null` when `building` breaks a rule.
static func build_mesh(building: BuildingData) -> ArrayMesh:
	if building == null:
		push_error("BuildingBuilder.build_mesh: data is null")
		return null
	var problems := building.validate()
	if not problems.is_empty():
		push_error("BuildingBuilder.build_mesh: %s: %s" % [building.id, "; ".join(problems)])
		return null
	var builder := BuildingBuilder.new()
	builder.data = building
	builder.shape = _shape_for(building.kind)
	builder.walls = builder.shape.wall_size(building)
	builder.add_box(_wall_box(building), Palette.WALLS[building.wall])
	builder.shape.add_base(builder)
	builder.shape.add_parts(builder)
	BuildingWear.add_to(builder)
	var mesh := ArrayMesh.new()
	builder._matte.commit(mesh, WALL_MATERIAL)
	builder._glass.commit(mesh, GLASS_MATERIAL)
	return mesh


## The finished scene around `mesh`: the drawn walls, one collision box and the
## shapes only the camera notices. The caller owns it. Logs with `push_error` and
## returns `null` when either is missing.
static func build_scene(building: BuildingData, mesh: ArrayMesh) -> Node3D:
	if building == null or mesh == null:
		push_error("BuildingBuilder.build_scene: data or mesh is missing")
		return null
	var root := Node3D.new()
	root.name = String(building.id).to_pascal_case()
	var drawn := MeshInstance3D.new()
	drawn.name = "Walls"
	drawn.mesh = mesh
	root.add_child(drawn)
	var body := StaticBody3D.new()
	body.name = "Body"
	root.add_child(body)
	var wall_box := _wall_box(building)
	var box := BoxShape3D.new()
	box.size = wall_box.size
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = box
	collision.position = wall_box.get_center()
	body.add_child(collision)
	var camera_body := _camera_body(building)
	root.add_child(camera_body)
	for node: Node in [drawn, body, collision, camera_body] + camera_body.get_children():
		node.owner = root
	return root


## Width and depth of the walls on the ground.
static func footprint(building: BuildingData) -> Vector2:
	var size := _shape_for(building.kind).wall_size(building)
	return Vector2(size.x, size.z)


static func _camera_body(building: BuildingData) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CameraBody"
	body.collision_layer = PhysicsLayers.CAMERA_ONLY
	body.collision_mask = 0
	for corners in _shape_for(building.kind).camera_shapes(building):
		var hull := ConvexPolygonShape3D.new()
		hull.points = corners
		var collision := CollisionShape3D.new()
		collision.name = "Shape%d" % (body.get_child_count() + 1)
		collision.shape = hull
		body.add_child(collision)
	return body


## The only place that turns a kind into its shape.
static func _shape_for(kind: BuildingData.Kind) -> BuildingShape:
	return HouseShape.new() if kind == BuildingData.Kind.HOUSE else BlockShape.new()


static func _wall_box(building: BuildingData) -> AABB:
	var size := _shape_for(building.kind).wall_size(building)
	return AABB(Vector3(-size.x / 2.0, 0.0, 0.0), size)


## Adds a box.
func add_box(box: AABB, color: Color) -> void:
	_matte.add_box(box, color)


## Adds a closed shape with flat sides, given as the corners of two opposite ends
## in the same order.
func add_solid(near: PackedVector3Array, far: PackedVector3Array, color: Color) -> void:
	_matte.add_solid(near, far, color)


## Adds one flat face that is seen from the side `outward` points to.
func add_face(points: PackedVector3Array, outward: Vector3, color: Color) -> void:
	_matte.add_face(points, outward, color)


## Lays a thin box on the front wall, or on the back wall with `on_back`.
## `centre` is x and height, `front` how far it stands out.
func add_panel(
	centre: Vector2, size: Vector2, front: float, color: Color, on_back: bool = false
) -> void:
	_matte.add_box(_panel_box(centre, size, front, on_back), color)
	if not on_back:
		front_parts.append(Rect2(centre - size / 2.0, size))


## Adds a balcony rail: a front and two sides that reach back to the wall.
func add_rail(centre: Vector2, size: Vector2, front: float, color: Color) -> void:
	var outer := _panel_box(centre, size, front, false)
	var side := Vector3(RAIL_THICKNESS, size.y, front)
	_matte.add_box(AABB(outer.position, Vector3(size.x, size.y, RAIL_THICKNESS)), color)
	_matte.add_box(AABB(outer.position, side), color)
	_matte.add_box(AABB(outer.position + Vector3(size.x - side.x, 0.0, 0.0), side), color)
	front_parts.append(Rect2(centre - size / 2.0, size))


## Adds a window with its frame, bar and sill to the front and the back wall.
## `size` is the glass. `can_have_blind` lets wear roll a blind down on the front.
func add_window(centre: Vector2, size: Vector2, can_have_blind: bool = true) -> void:
	var frame := size + Vector2.ONE * FRAME_EDGE * 2.0
	var sill_centre := centre - Vector2(0.0, size.y / 2.0 + SILL_DROP)
	var sill := Vector2(size.x + SILL_EXTRA_WIDTH, SILL_HEIGHT)
	for on_back: bool in [false, true]:
		add_panel(centre, frame, FRAME_FRONT, Palette.TRIM, on_back)
		add_panel(centre, Vector2(BAR_WIDTH, size.y), BAR_FRONT, Palette.TRIM, on_back)
		add_panel(sill_centre, sill, SILL_FRONT, Palette.TRIM, on_back)
		_glass.add_box(_panel_box(centre, size, GLASS_FRONT, on_back), Palette.GLASS)
	if can_have_blind:
		front_windows.append(Rect2(centre - size / 2.0, size))


func _panel_box(centre: Vector2, size: Vector2, front: float, on_back: bool) -> AABB:
	var z := walls.z if on_back else -front
	return AABB(
		Vector3(centre.x - size.x / 2.0, centre.y - size.y / 2.0, z), Vector3(size.x, size.y, front)
	)

extends Node3D
## The street side of one garden plot, 17 metres long: posts with panels between
## them, a gap for the drive and the drive itself.
##
## The root stands at the plot's centre and the fence runs along Z. Every post is
## one `MultiMesh` and every panel another, so a fence costs two draw commands.
## The last panel reaches the first post of the next plot.

## Which way the house stands from the fence: `WEST` is -X, `EAST` is +X.
enum HouseSide { WEST = -1, EAST = 1 }

const POST_COUNT := 6
const POST_SPACING := 2.83
const FIRST_POST_Z := 8.5
const POST_SIZE := Vector3(0.35, 1.35, 0.35)
const PANEL_SIZE := Vector3(0.06, 1.1, POST_SPACING - POST_SIZE.z)
## The panel left out for the drive, counted from 0.
const DRIVE_PANEL := 2
const DRIVE_WIDTH := 2.5
const DRIVE_HEIGHT := 0.02
## From the fence line to the edge of the pavement, and to the house front.
const DRIVE_TO_PAVEMENT := 0.4
const DRIVE_TO_HOUSE := 5.6

## Which `Palette.FENCES` color the panels have.
@export var panel_color: StringName = &"wood"
## The side of the fence the house and the drive are on.
@export var house_side: HouseSide = HouseSide.EAST
## Adds a closing post. Turn it on for the last plot in a row.
@export var end_post: bool = false

@onready var _posts: MultiMeshInstance3D = $Posts
@onready var _panels: MultiMeshInstance3D = $Panels
@onready var _drive: MeshInstance3D = $Drive
@onready var _body: StaticBody3D = $Body


func _ready() -> void:
	if not Palette.FENCES.has(panel_color):
		push_error('GardenFence %s: "%s" is not a Palette.FENCES color' % [name, panel_color])
		return
	var posts: Array[Vector3] = []
	for index in POST_COUNT + (1 if end_post else 0):
		posts.append(Vector3(0.0, POST_SIZE.y / 2.0, _post_z(index)))
	var panels: Array[Vector3] = []
	for index in POST_COUNT:
		if index != DRIVE_PANEL:
			panels.append(Vector3(0.0, PANEL_SIZE.y / 2.0, _panel_z(index)))
	_posts.multimesh = _copies(POST_SIZE, Palette.FENCE_POST, posts)
	_panels.multimesh = _copies(PANEL_SIZE, Palette.FENCES[panel_color], panels)
	_add_drive()
	_add_collision(0, DRIVE_PANEL)
	_add_collision(DRIVE_PANEL + 1, POST_COUNT)


func _post_z(index: int) -> float:
	return FIRST_POST_Z - index * POST_SPACING


func _panel_z(index: int) -> float:
	return _post_z(index) - POST_SPACING / 2.0


func _box(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _copies(size: Vector3, color: Color, places: Array[Vector3]) -> MultiMesh:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = _box(size, color)
	copies.instance_count = places.size()
	for index in places.size():
		copies.set_instance_transform(index, Transform3D(Basis.IDENTITY, places[index]))
	return copies


func _add_drive() -> void:
	var length := DRIVE_TO_PAVEMENT + DRIVE_TO_HOUSE
	_drive.mesh = _box(Vector3(length, DRIVE_HEIGHT, DRIVE_WIDTH), Palette.PAVEMENT)
	_drive.position = Vector3(
		house_side * (length / 2.0 - DRIVE_TO_PAVEMENT), DRIVE_HEIGHT / 2.0, _panel_z(DRIVE_PANEL)
	)


## One box over the fence from post `from` to post `to`.
func _add_collision(from: int, to: int) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(POST_SIZE.x, POST_SIZE.y, _post_z(from) - _post_z(to) + POST_SIZE.z)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0.0, POST_SIZE.y / 2.0, (_post_z(from) + _post_z(to)) / 2.0)
	_body.add_child(shape)

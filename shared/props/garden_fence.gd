class_name GardenFence
extends Node3D
## The street side of one garden plot, 17 metres long: posts with panels between
## them and a gap for the drive.
##
## The root stands at the middle of the fence, on the ground, and the fence runs
## along Z. Posts and panels follow a slope in steps. Every post is one `MultiMesh`
## and every panel another, so a fence costs two draw commands. The last panel
## reaches the first post of the next plot.
##
## A fast car knocks over single panels, each with the post at its +Z end.

const POST_COUNT := 6
const POST_SPACING := 2.83
const FIRST_POST_Z := 8.5
const POST_SIZE := Vector3(0.35, 1.35, 0.35)
const PANEL_SIZE := Vector3(0.06, 1.1, POST_SPACING - POST_SIZE.z)
## The panel left out for the drive, counted from 0.
const DRIVE_PANEL := 2
## How much one panel slows a car down, in N·s.
const TOUGHNESS := 2500.0

## Which `Palette.FENCES` color the panels have.
@export var panel_color: StringName = &"wood"
## Adds a closing post. Turn it on for the last plot in a row.
@export var end_post: bool = false
## The ground under every post, compared to the root. The last one is where the
## next plot starts.
@export var post_heights: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

@onready var _posts: MultiMeshInstance3D = $Posts
@onready var _panels: MultiMeshInstance3D = $Panels


func _ready() -> void:
	if not Palette.FENCES.has(panel_color):
		push_error('GardenFence %s: "%s" is not a Palette.FENCES color' % [name, panel_color])
		return
	if post_heights.size() != POST_COUNT + 1:
		push_error("GardenFence %s: needs %d post_heights" % [name, POST_COUNT + 1])
		return
	var posts: Array[Transform3D] = []
	for index in POST_COUNT + (1 if end_post else 0):
		var middle := Vector3(0.0, post_heights[index] + POST_SIZE.y / 2.0, post_z(index))
		posts.append(Transform3D(Basis.IDENTITY, middle))
	var panels: Array[Transform3D] = []
	for index in POST_COUNT:
		if index != DRIVE_PANEL:
			# On the lower side, so no gap shows under a panel.
			var ground := minf(post_heights[index], post_heights[index + 1])
			var middle := Vector3(0.0, ground + PANEL_SIZE.y / 2.0, panel_z(index))
			panels.append(Transform3D(Basis.IDENTITY, middle))
	_posts.multimesh = _copies(POST_SIZE, Palette.FENCE_POST, posts)
	_panels.multimesh = _copies(PANEL_SIZE, Palette.FENCES[panel_color], panels)
	for index in POST_COUNT:
		if index != DRIVE_PANEL:
			# There is no copy for the drive, so later panels have a lower number.
			var copy := index if index < DRIVE_PANEL else index - 1
			_hide_when_broken(_add_part(index), copy, panels[copy], index, posts[index])


## Where post `index` stands along the fence.
static func post_z(index: int) -> float:
	return FIRST_POST_Z - index * POST_SPACING


## The middle of panel `index` along the fence.
static func panel_z(index: int) -> float:
	return post_z(index) - POST_SPACING / 2.0


func _copies(size: Vector3, color: Color, places: Array[Transform3D]) -> MultiMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return MeshCopies.filled(mesh, places)


## The solid box over panel `index` and the posts at both ends, which can break.
func _add_part(index: int) -> BreakablePart:
	var low := minf(post_heights[index], post_heights[index + 1])
	var middle := (post_heights[index] + post_heights[index + 1]) / 2.0
	var box := BoxShape3D.new()
	box.size = Vector3(POST_SIZE.x, middle - low + POST_SIZE.y, POST_SPACING + POST_SIZE.z)
	var shape := CollisionShape3D.new()
	shape.shape = box
	var part := BreakablePart.new()
	part.name = "Panel%d" % index
	part.collision_layer = PhysicsLayers.WORLD | PhysicsLayers.BREAKABLE
	part.collision_mask = 0
	part.toughness = TOUGHNESS
	part.piece_mesh = _panels.multimesh.mesh
	part.position = Vector3(0.0, low + box.size.y / 2.0, panel_z(index))
	part.add_child(shape)
	add_child(part)
	return part


## A broken panel is gone together with its post, until it stands again.
func _hide_when_broken(
	part: BreakablePart, copy: int, panel: Transform3D, post_index: int, post: Transform3D
) -> void:
	part.broken.connect(
		func(_velocity: Vector3) -> void:
			var gone := Transform3D(Basis.from_scale(Vector3.ZERO))
			_panels.multimesh.set_instance_transform(copy, gone)
			_posts.multimesh.set_instance_transform(post_index, gone)
	)
	part.mended.connect(
		func() -> void:
			_panels.multimesh.set_instance_transform(copy, panel)
			_posts.multimesh.set_instance_transform(post_index, post)
	)

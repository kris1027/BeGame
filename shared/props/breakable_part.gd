class_name BreakablePart
extends StaticBody3D
## Something a fast car knocks over: one fence panel or one lamp. It throws a
## `LoosePiece`, and stands again later, when nobody is near, looks at it or stands in
## its place.

## It was knocked over by something moving at `velocity`.
signal broken(velocity: Vector3)
## It stands again.
signal mended

## It stands again after this long, when the camera is further away than this.
const MEND_AFTER := 20.0
const MEND_DISTANCE := 80.0
const CHECK_EVERY := 1.0

## How much a car is slowed down by it.
@export_range(0.0, 20000.0, 100.0, "or_greater", "suffix:N·s") var toughness: float = 0.0
## Whether it sounds like metal. Otherwise like wood.
@export var is_metal: bool = false
## What it looks like. Hidden while it is broken, and copied for the piece.
@export var model: Node3D
## What the piece looks like, for a part without a `model`. The middle of the mesh is
## at the middle of the part's shape.
@export var piece_mesh: Mesh

var _broken_for := -1.0
var _since_check := 0.0
var _shape: CollisionShape3D


func _ready() -> void:
	set_physics_process(false)
	for child in get_children():
		if child is CollisionShape3D:
			_shape = child
			return
	push_error("BreakablePart %s has no shape" % name)


## Whether it lies on the ground now.
func is_broken() -> bool:
	return _broken_for >= 0.0


## Knocks it over. Does nothing when it is broken already.
func knock(velocity: Vector3) -> void:
	if is_broken() or _shape == null:
		return
	_broken_for = 0.0
	_since_check = 0.0
	_shape.disabled = true
	_throw_piece(velocity)
	if model != null:
		model.visible = false
	set_physics_process(true)
	broken.emit(velocity)


func _physics_process(delta: float) -> void:
	_broken_for += delta
	_since_check += delta
	if _since_check < CHECK_EVERY:
		return
	_since_check = 0.0
	if _broken_for >= MEND_AFTER and not _is_watched() and _is_place_free():
		_mend()


func _mend() -> void:
	_broken_for = -1.0
	_shape.disabled = false
	if model != null:
		model.visible = true
	set_physics_process(false)
	mended.emit()


func _throw_piece(velocity: Vector3) -> void:
	var look: Node3D
	var place := _shape.global_transform
	if model != null:
		look = model.duplicate() as Node3D
		look.transform = place.affine_inverse() * model.global_transform
	else:
		look = MeshInstance3D.new()
		(look as MeshInstance3D).mesh = piece_mesh
	var solid := _shape.shape
	if piece_mesh != null:
		solid = BoxShape3D.new()
		(solid as BoxShape3D).size = piece_mesh.get_aabb().size
	LoosePiece.throw(self, look, solid, place, velocity)


## Whether the camera is near, or looks this way.
func _is_watched() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var middle := _shape.global_position
	return (
		camera.global_position.distance_to(middle) <= MEND_DISTANCE
		or camera.is_position_in_frustum(middle)
	)


func _is_place_free() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.collision_mask = PhysicsLayers.VEHICLES | PhysicsLayers.PEOPLE
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

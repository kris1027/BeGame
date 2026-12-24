class_name MeshCopies
extends MultiMeshInstance3D
## Many copies of one mesh, drawn in one go, such as a row of garages. Each copy
## may be solid.
##
## The copies are filled in when the scene loads, because the tool that places them
## runs without a screen, and Godot cannot save them there.

## What to copy.
@export var mesh: Mesh
## Where every copy goes.
@export var places: Array[Transform3D] = []
## The solid box of every copy, in its own space. Without a size nothing is solid.
@export var solid: AABB
## The physics layers of the boxes.
@export_flags_3d_physics var solid_layer: int = PhysicsLayers.WORLD


func _ready() -> void:
	if mesh == null:
		push_error("MeshCopies %s: mesh is not set" % name)
		return
	multimesh = filled(mesh, places)
	if solid.has_volume():
		_add_body()


## A `MultiMesh` with one copy of `what` at each of `where`.
static func filled(what: Mesh, where: Array[Transform3D]) -> MultiMesh:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = what
	copies.instance_count = where.size()
	for index in where.size():
		copies.set_instance_transform(index, where[index])
	return copies


func _add_body() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = solid_layer
	body.collision_mask = 0
	for place in places:
		# A copy cut to fit is squeezed. Its box gets that size, not that scale.
		var box := BoxShape3D.new()
		box.size = solid.size * place.basis.get_scale()
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.transform = Transform3D(place.basis.orthonormalized(), place * solid.get_center())
		body.add_child(shape)
	add_child(body)

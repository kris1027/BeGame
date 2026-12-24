class_name GroundBody
extends StaticBody3D
## The solid side of a ground mesh. It is made when the scene loads, from the first
## surface only, so the paint on top is never felt.

## The mesh made by `GroundBuilder`.
@export var mesh: ArrayMesh


func _ready() -> void:
	if mesh == null:
		push_error("GroundBody %s: mesh is missing, nothing to stand on" % name)
		return
	var arrays := mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var faces := PackedVector3Array()
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		faces.append(positions[index])
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = ground
	add_child(shape)

class_name BuildingSurface
extends RefCounted
## Collects flat colored faces and turns them into one surface of a mesh.
## Every face gets its own corners, so edges stay sharp.

var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## Adds one flat, convex face that is seen from the side `outward` points to.
func add_face(points: PackedVector3Array, outward: Vector3, color: Color) -> void:
	var corners := points.duplicate()
	# Godot draws the side whose corners run clockwise.
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if normal.dot(outward) < 0.0:
		corners.reverse()
		normal = -normal
	var first := _positions.size()
	for corner in corners:
		_positions.append(corner)
		_normals.append(normal)
		_colors.append(color)
	for index in range(1, corners.size() - 1):
		_indices.append_array([first, first + index, first + index + 1])


## Adds a closed convex shape from the corners of two opposite ends, given in the
## same order.
func add_solid(near: PackedVector3Array, far: PackedVector3Array, color: Color) -> void:
	var middle := Vector3.ZERO
	for index in near.size():
		middle += (near[index] + far[index]) / (near.size() * 2.0)
	add_face(near, near[0] - middle, color)
	add_face(far, far[0] - middle, color)
	for index in near.size():
		var next := (index + 1) % near.size()
		var side := PackedVector3Array([near[index], near[next], far[next], far[index]])
		var side_middle := (near[index] + near[next] + far[next] + far[index]) / 4.0
		add_face(side, side_middle - middle, color)


## Adds a box.
func add_box(box: AABB, color: Color) -> void:
	var right := Vector3(box.size.x, 0.0, 0.0)
	var up := Vector3(0.0, box.size.y, 0.0)
	var start := box.position
	var near := PackedVector3Array([start, start + right, start + right + up, start + up])
	var far := near.duplicate()
	for index in far.size():
		far[index] += Vector3(0.0, 0.0, box.size.z)
	add_solid(near, far, color)


## Adds everything collected to `mesh` as one surface with `material`.
func commit(mesh: ArrayMesh, material: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)

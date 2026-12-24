class_name GroundSurface
extends RefCounted
## Collects the triangles of the ground and turns them into one surface of a mesh.
## Pieces that lie at the same height share their corners, so slopes look smooth
## and the file stays small. Upright faces get their own corners and stay sharp.

var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
## The place of a shared corner: x and z in millimetres, and its layer.
var _shared: Dictionary[Vector3i, int] = {}


## The index of the corner of `layer` at `key`, added with these values when new.
func shared_corner(key: Vector3i, position: Vector3, color: Color) -> int:
	if not _shared.has(key):
		_shared[key] = _add_corner(position, Vector3.ZERO, color)
	return _shared[key]


## Whether no triangle was added yet.
func is_empty() -> bool:
	return _indices.is_empty()


## Adds a triangle between shared corners, seen from above.
func add_triangle(a: int, b: int, c: int) -> void:
	var normal := (_positions[c] - _positions[a]).cross(_positions[b] - _positions[a])
	if normal.y < 0.0:
		add_triangle(a, c, b)
		return
	_indices.append_array([a, b, c])
	# Not made 1 long yet, so bigger triangles count for more.
	for index: int in [a, b, c]:
		_normals[index] += normal


## Adds one flat face with four corners that is seen from the side `outward`
## points to.
func add_quad(corners: PackedVector3Array, outward: Vector3, color: Color) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	var points := corners.duplicate()
	if normal.dot(outward) < 0.0:
		points.reverse()
		normal = -normal
	var first := _positions.size()
	for point in points:
		_add_corner(point, normal, color)
	_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


## Adds everything collected to `mesh` as one surface with `material`.
func commit(mesh: ArrayMesh, material: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for index in _normals.size():
		_normals[index] = _normals[index].normalized()
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


func _add_corner(position: Vector3, normal: Vector3, color: Color) -> int:
	_positions.append(position)
	_normals.append(normal)
	_colors.append(color)
	return _positions.size() - 1

extends RefCounted
## Builds one mesh out of colored boxes, for the simple things in a district.

const MATERIAL := preload("res://shared/look/ground.tres")
const SIDES: Array[Vector3] = [
	Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK
]

var _surface := GroundSurface.new()


## Adds a box with its middle at `place`.
func add_box(place: Transform3D, size: Vector3, color: Color) -> void:
	for side in SIDES:
		var across := Vector3(side.y, side.z, side.x)
		var along := side.cross(across)
		var corners := PackedVector3Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(place * ((side + across * corner.x + along * corner.y) * size / 2.0))
		_surface.add_quad(corners, place.basis * side, color)


## Adds a box that is not turned, with the middle of its lower side at `foot`.
func add_block(foot: Vector3, size: Vector3, color: Color) -> void:
	add_box(Transform3D(Basis.IDENTITY, foot + Vector3.UP * size.y / 2.0), size, color)


## Everything added so far as a mesh.
func finish() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not _surface.is_empty():
		_surface.commit(mesh, MATERIAL)
	return mesh

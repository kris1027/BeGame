extends RefCounted
## Reads, compares and writes the built files of one building. Shared by
## `tools/make_buildings.gd` and the test that keeps the built files up to date.

const POSITION_TOLERANCE := 0.001
const COLOR_TOLERANCE := 0.01
## Where a `.res` file names its type, and the flag that says it stores an id.
const RES_TYPE_NAME_OFFSET := 24
const RES_HAS_ID_FLAG := 2


## Where the finished scene of building `id` goes inside `folder`.
static func scene_path(folder: String, id: String) -> String:
	return folder.path_join(id + ".tscn")


## Where the mesh of building `id` goes inside `folder`.
static func mesh_path(folder: String, id: String) -> String:
	return folder.path_join(id + "_mesh.res")


## The id of the building that a built scene or mesh called `file` belongs to.
static func id_of(file: String) -> String:
	return file.trim_suffix("_mesh.res").trim_suffix(".tscn")


## Compares the files in `folder` with what `data` builds now. Returns the first
## difference as a plain message, or an empty string when nothing differs.
static func find_difference(folder: String, data: BuildingData, expected: ArrayMesh) -> String:
	var paths: Array[String] = [scene_path(folder, data.id), mesh_path(folder, data.id)]
	for path in paths:
		if not FileAccess.file_exists(path):
			return "%s is missing" % path
		if read_file_id(path) != path.hash():
			return "%s has the wrong file id" % path
	var mesh := ResourceLoader.load(paths[1], "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	if mesh == null:
		return "%s does not load as a mesh" % paths[1]
	var difference := compare_meshes(mesh, expected)
	if not difference.is_empty():
		return "%s: %s" % [paths[1], difference]
	difference = _compare_scene(paths[0], paths[1], data, expected)
	return "" if difference.is_empty() else "%s: %s" % [paths[0], difference]


## The id stored in the file at `path`, or `ResourceUID.INVALID_ID`. Godot itself
## only knows an id after an import, so this reads the file. A scene names its id
## in its first line. A `.res` file starts with a magic word and five numbers,
## then its type name, import offset, flags and id.
static func read_file_id(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ResourceUID.INVALID_ID
	if path.get_extension() == "tscn":
		var header := file.get_line()
		return ResourceUID.text_to_id(header.get_slice('uid="', 1).get_slice('"', 0))
	if file.get_buffer(4).get_string_from_ascii() != "RSRC":
		return ResourceUID.INVALID_ID
	file.seek(RES_TYPE_NAME_OFFSET)
	file.seek(RES_TYPE_NAME_OFFSET + 4 + file.get_32())
	file.get_64()
	var has_id := (file.get_32() & RES_HAS_ID_FLAG) != 0
	return file.get_64() if has_id else ResourceUID.INVALID_ID


## Compares two building meshes corner by corner. Returns the first difference,
## or an empty string.
static func compare_meshes(actual: ArrayMesh, expected: ArrayMesh) -> String:
	if actual.get_surface_count() != expected.get_surface_count():
		return "surface count differs"
	for surface in expected.get_surface_count():
		var a := actual.surface_get_arrays(surface)
		var b := expected.surface_get_arrays(surface)
		var a_positions: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b_positions: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
		var a_colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var b_colors: PackedColorArray = b[Mesh.ARRAY_COLOR]
		if a_positions.size() != b_positions.size() or a_colors.size() != b_colors.size():
			return "surface %d: corner count differs" % surface
		for index in b_positions.size():
			if a_positions[index].distance_to(b_positions[index]) > POSITION_TOLERANCE:
				return "surface %d: corner %d moved" % [surface, index]
			if not _is_same_color(a_colors[index], b_colors[index]):
				return "surface %d: corner %d has another color" % [surface, index]
	return ""


## Writes the mesh and the scene with file ids made from their paths, so a
## rebuilt building keeps its ids. Returns the problem, or an empty string.
static func save(folder: String, data: BuildingData, mesh: ArrayMesh) -> String:
	var path := mesh_path(folder, data.id)
	var problem := save_with_id(mesh, path)
	if not problem.is_empty():
		return problem
	mesh.take_over_path(path)
	var root := BuildingBuilder.build_scene(data, mesh)
	if root == null:
		return "the scene could not be built"
	var scene := PackedScene.new()
	var error := scene.pack(root)
	root.free()
	if error != OK:
		return "the scene could not be packed: %s" % error_string(error)
	return save_with_id(scene, scene_path(folder, data.id))


## Saves `resource` at `path` with a file id made from that path, so saving it
## again keeps the id. Returns the problem, or an empty string.
static func save_with_id(resource: Resource, path: String) -> String:
	var error := ResourceSaver.save(resource, path)
	if error == OK:
		error = ResourceSaver.set_uid(path, path.hash())
	if error != OK:
		return "could not save %s: %s" % [path, error_string(error)]
	# Godot reports no error when it cannot set an id, which happens outside res://.
	if read_file_id(path) != path.hash():
		return "could not set the file id of %s, the folder must be inside res://" % path
	return ""


static func _compare_scene(
	path: String, expected_mesh_path: String, data: BuildingData, mesh: ArrayMesh
) -> String:
	var scene := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if scene == null or not scene.can_instantiate():
		return "does not load as a scene"
	var actual := scene.instantiate()
	var expected := BuildingBuilder.build_scene(data, mesh)
	var difference := ""
	var actual_walls := actual.get_node_or_null("Walls") as MeshInstance3D
	var actual_shape := actual.get_node_or_null("Body/Shape") as CollisionShape3D
	var expected_shape := expected.get_node("Body/Shape") as CollisionShape3D
	if actual_walls == null or actual_walls.mesh == null:
		difference = "the Walls mesh is missing"
	elif actual_walls.mesh.resource_path != expected_mesh_path:
		difference = "Walls uses another mesh"
	elif actual_shape == null or not actual_shape.shape is BoxShape3D:
		difference = "the collision box is missing"
	elif not (actual_shape.shape as BoxShape3D).size.is_equal_approx(
		(expected_shape.shape as BoxShape3D).size
	):
		difference = "the collision box has another size"
	elif not actual_shape.position.is_equal_approx(expected_shape.position):
		difference = "the collision box moved"
	else:
		difference = compare_camera_bodies(
			actual.get_node_or_null("CameraBody") as StaticBody3D,
			expected.get_node("CameraBody") as StaticBody3D
		)
	actual.free()
	expected.free()
	return difference


## Compares the camera only shapes of two buildings. Returns the first
## difference, or an empty string.
static func compare_camera_bodies(actual: StaticBody3D, expected: StaticBody3D) -> String:
	if actual == null:
		return "the CameraBody is missing"
	if (
		actual.collision_layer != expected.collision_layer
		or actual.collision_mask != expected.collision_mask
	):
		return "the CameraBody has another layer or mask"
	if actual.get_child_count() != expected.get_child_count():
		return "the CameraBody has another number of shapes"
	for index in expected.get_child_count():
		var wanted := expected.get_child(index) as CollisionShape3D
		var found := actual.get_child(index) as CollisionShape3D
		var hull := found.shape as ConvexPolygonShape3D if found != null else null
		if hull == null or not found.transform.is_equal_approx(wanted.transform):
			return "CameraBody shape %d is missing or moved" % (index + 1)
		if not _are_same_points(hull.points, (wanted.shape as ConvexPolygonShape3D).points):
			return "CameraBody shape %d has other corners" % (index + 1)
	return ""


static func _are_same_points(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	if a.size() != b.size():
		return false
	for index in b.size():
		if a[index].distance_to(b[index]) > POSITION_TOLERANCE:
			return false
	return true


static func _is_same_color(a: Color, b: Color) -> bool:
	return (
		absf(a.r - b.r) <= COLOR_TOLERANCE
		and absf(a.g - b.g) <= COLOR_TOLERANCE
		and absf(a.b - b.b) <= COLOR_TOLERANCE
	)

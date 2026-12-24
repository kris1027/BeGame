extends RefCounted
## Writes the built files of a district and tells whether they are up to date.
## Shared by `tools/make_district.gd` and the test that keeps them so.
##
## The files hold a fingerprint of everything they were made from. Comparing that
## is enough: the same sources always give the same district.

const BuildingFiles := preload("res://tools/building_files.gd")
const SCENE_FILE := "district.tscn"
const GROUND_FILE := "ground_mesh.res"
const WIRES_FILE := "wires_mesh.res"
## The metadata on the scene's root that holds the fingerprint.
const HASH_NAME := &"source_hash"
## Folders whose files decide what a district looks like. Ids that Godot keeps
## beside scripts do not count.
const SOURCE_FOLDERS: Array[String] = [
	"res://shared/streets",
	"res://shared/buildings",
	"res://shared/buildings/data",
	"res://shared/props",
]
const SOURCE_FILES: Array[String] = ["res://shared/look/palette.gd"]
const TOOLS_FOLDER := "res://tools"
const TOOL_NAMES: Array[String] = ["make_district", "district_"]
const SOURCE_TYPES: Array[String] = ["gd", "tscn", "tres"]


## The fingerprint of the plan at `plan_path` and of all code and data that turn
## it into a district.
static func fingerprint(plan_path: String) -> String:
	var paths := PackedStringArray([plan_path])
	paths.append_array(SOURCE_FILES)
	for folder in SOURCE_FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in SOURCE_TYPES:
				paths.append(folder.path_join(file))
	for file in DirAccess.get_files_at(TOOLS_FOLDER):
		if file.get_extension() != "uid" and TOOL_NAMES.any(file.begins_with):
			paths.append(TOOLS_FOLDER.path_join(file))
	paths.sort()
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	for path in paths:
		context.update(path.to_utf8_buffer())
		var content := FileAccess.get_file_as_bytes(path)
		if not content.is_empty():
			context.update(content)
	return context.finish().hex_encode()


## Whether all files in `folder` are there and were made from `wanted`.
static func is_up_to_date(folder: String, wanted: String) -> bool:
	for file: String in [SCENE_FILE, GROUND_FILE, WIRES_FILE]:
		if not FileAccess.file_exists(folder.path_join(file)):
			return false
	var scene := (
		ResourceLoader.load(folder.path_join(SCENE_FILE), "", ResourceLoader.CACHE_MODE_IGNORE)
		as PackedScene
	)
	if scene == null or not scene.can_instantiate():
		return false
	var root := scene.instantiate()
	var found: Variant = root.get_meta(HASH_NAME, "")
	root.free()
	return found == wanted


## Writes the meshes and the scene around them, marked with `source_hash`. The
## scene must use exactly these meshes. Returns the problem, or an empty string.
static func save(
	folder: String, root: Node3D, ground: ArrayMesh, wires: ArrayMesh, source_hash: String
) -> String:
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		return "%s: %s" % [folder, error_string(error)]
	var meshes: Dictionary[String, ArrayMesh] = {GROUND_FILE: ground, WIRES_FILE: wires}
	for file in meshes:
		var path := folder.path_join(file)
		var problem := BuildingFiles.save_with_id(meshes[file], path)
		if not problem.is_empty():
			return problem
		meshes[file].take_over_path(path)
	root.set_meta(HASH_NAME, source_hash)
	var scene := PackedScene.new()
	error = scene.pack(root)
	if error != OK:
		return "the scene could not be packed: %s" % error_string(error)
	return BuildingFiles.save_with_id(scene, folder.path_join(SCENE_FILE))

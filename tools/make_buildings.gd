extends SceneTree
## Builds every settings file in `shared/buildings/data/` into a mesh and a scene
## in `shared/buildings/built/`. Start it through `tools/make_buildings.sh`.
##
## A broken settings file is named with its problem and skipped, the others are
## still built, and the exit code is 1. Files that did not change are not written
## again. `-- --data=<folder> --out=<folder>` uses other folders (for tests).

const BuildingFiles := preload("res://tools/building_files.gd")
const DATA_ARGUMENT := "--data="
const OUT_ARGUMENT := "--out="

var _data_folder := "res://shared/buildings/data"
var _out_folder := "res://shared/buildings/built"
var _problems := 0


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(DATA_ARGUMENT):
			_data_folder = argument.trim_prefix(DATA_ARGUMENT)
		elif argument.begins_with(OUT_ARGUMENT):
			_out_folder = argument.trim_prefix(OUT_ARGUMENT)
		else:
			_report("unknown argument %s" % argument)
	if _problems == 0:
		_build_all()
	quit(1 if _problems > 0 else 0)


func _build_all() -> void:
	if not DirAccess.dir_exists_absolute(_data_folder):
		_report("%s: folder not found" % _data_folder)
		return
	var error := DirAccess.make_dir_recursive_absolute(_out_folder)
	if error != OK:
		_report("%s: %s" % [_out_folder, error_string(error)])
		return
	var ids := PackedStringArray()
	for file in DirAccess.get_files_at(_data_folder):
		if file.get_extension() == "tres":
			ids.append(file.get_basename())
			_build(_data_folder.path_join(file))
	if ids.is_empty():
		_report("%s: no building files" % _data_folder)
	_report_leftovers(ids)


func _build(path: String) -> void:
	var data := load(path) as BuildingData
	if data == null:
		_report("%s: does not load as BuildingData" % path)
		return
	var problems := data.validate()
	if data.id != path.get_file().get_basename():
		problems.append('id "%s" must equal the file name' % data.id)
	if not problems.is_empty():
		_report("%s: %s" % [path, "; ".join(problems)])
		return
	var mesh := BuildingBuilder.build_mesh(data)
	if mesh == null:
		_report("%s: no mesh was built" % path)
		return
	if BuildingFiles.find_difference(_out_folder, data, mesh).is_empty():
		print("%s: unchanged" % data.id)
		return
	var problem := BuildingFiles.save(_out_folder, data, mesh)
	if not problem.is_empty():
		_report("%s: %s" % [path, problem])
		return
	print("%s: built" % data.id)


## Names built files whose settings file is gone. Deleting them is up to you.
func _report_leftovers(ids: PackedStringArray) -> void:
	for file in DirAccess.get_files_at(_out_folder):
		var id := file.trim_suffix("_mesh.res").trim_suffix(".tscn")
		if not ids.has(id):
			_report("%s has no settings file, delete it" % _out_folder.path_join(file))


func _report(problem: String) -> void:
	_problems += 1
	printerr("PROBLEM %s" % problem)

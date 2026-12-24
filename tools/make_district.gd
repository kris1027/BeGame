extends SceneTree
## Builds a `StreetPlan` into a finished scene. Start it through
## `tools/make_district.sh`.
##
## A broken plan is refused: every problem is named, nothing is written and the
## exit code is 1. A district that is up to date is left alone, unless `--force` is
## given. `--plan=<file> --out=<folder>` uses other places (for tests).

const DistrictBuilder := preload("res://tools/district_builder.gd")
const DistrictFiles := preload("res://tools/district_files.gd")
const BUILDINGS_FOLDER := "res://shared/buildings/data"
const PLAN_ARGUMENT := "--plan="
const OUT_ARGUMENT := "--out="
const FORCE_ARGUMENT := "--force"

var _plan_path := "res://features/starter_blocks/plan.tres"
var _out_folder := "res://features/starter_blocks/built"
var _force := false


func _initialize() -> void:
	var problems := _read_arguments()
	if problems.is_empty():
		problems = _build()
	for problem in problems:
		printerr("PROBLEM %s" % problem)
	quit(0 if problems.is_empty() else 1)


func _read_arguments() -> PackedStringArray:
	var problems := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(PLAN_ARGUMENT):
			_plan_path = argument.trim_prefix(PLAN_ARGUMENT)
		elif argument.begins_with(OUT_ARGUMENT):
			_out_folder = argument.trim_prefix(OUT_ARGUMENT)
		elif argument == FORCE_ARGUMENT:
			_force = true
		else:
			problems.append("unknown argument %s" % argument)
	return problems


func _build() -> PackedStringArray:
	var source_hash := DistrictFiles.fingerprint(_plan_path)
	if not _force and DistrictFiles.is_up_to_date(_out_folder, source_hash):
		print("%s: unchanged" % _out_folder)
		return []
	var plan := load(_plan_path) as StreetPlan
	if plan == null:
		return ["%s: does not load as StreetPlan" % _plan_path]
	var problems := PackedStringArray()
	var buildings := _load_buildings(problems)
	problems.append_array(PlanChecks.find_problems(plan, buildings))
	if not problems.is_empty():
		return problems
	var builder := DistrictBuilder.new(plan, buildings)
	var root := builder.build()
	if not builder.problems.is_empty():
		root.free()
		return builder.problems
	var problem := DistrictFiles.save(
		_out_folder, root, builder.ground_mesh, builder.wires_mesh, source_hash
	)
	root.free()
	if not problem.is_empty():
		return [problem]
	print("%s: built" % _out_folder)
	return []


## The settings of every building there is, by id. Adds a problem for every file
## that is broken.
func _load_buildings(problems: PackedStringArray) -> Dictionary[StringName, BuildingData]:
	var buildings: Dictionary[StringName, BuildingData] = {}
	for file in DirAccess.get_files_at(BUILDINGS_FOLDER):
		if file.get_extension() != "tres":
			continue
		var path := BUILDINGS_FOLDER.path_join(file)
		var data := load(path) as BuildingData
		if data == null:
			problems.append("%s: does not load as BuildingData" % path)
		else:
			buildings[data.id] = data
	return buildings

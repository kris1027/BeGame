extends SceneTree
## Headless unit test runner. Finds every `test_*.gd` file under `res://tests/`,
## runs each `test_*()` method in it, and exits non zero when any check fails.
##
## Run it from the project folder (import first on a fresh checkout):
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
## Name files after `--` to run only those, for example `-- test_player_jump.gd`.
## Runs of different files may go side by side.
## The last line reads `Results: N passed, M failed`. CI also treats a run with
## no passing checks as a failure, so a runner that silently skips everything
## cannot go green.
##
## A test may `await` (a frame for a layout to settle, for example).

const TESTS_DIR := "res://tests"
const BASE_SCRIPT := "res://tests/test_case.gd"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	# Nodes added to the tree only work once the first frame has started.
	await process_frame
	var own_path: String = get_script().resource_path
	var only := OS.get_cmdline_user_args()
	for path in _test_files(TESTS_DIR):
		if path == own_path or not (only.is_empty() or path.get_file() in only):
			continue
		await _run_file(path)
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _run_file(path: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_failed += 1
		push_error("FAIL %s: does not load or compile" % path)
		return
	if not _extends_base(script):
		_failed += 1
		push_error('FAIL %s: must extend "%s"' % [path, BASE_SCRIPT])
		return
	print("%s" % path.get_file())
	for method in script.get_script_method_list():
		var name: String = method["name"]
		if not name.begins_with("test_"):
			continue
		# A fresh instance per test, so no state leaks from one test to the next.
		var case: RefCounted = script.new()
		var finished: Variant = await case.call(name)
		var case_failed := int(case.get("failed"))
		_passed += int(case.get("passed"))
		_failed += case_failed
		if finished != true:
			_failed += 1
			push_error("FAIL %s.%s: did not return true (runtime error?)" % [path, name])
		elif case_failed > 0:
			print("  FAIL  %s" % name)
		else:
			print("  ok    %s" % name)


func _extends_base(script: Script) -> bool:
	var base := script.get_base_script()
	while base != null:
		if base.resource_path == BASE_SCRIPT:
			return true
		base = base.get_base_script()
	return false


func _test_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.begins_with("test_") and file.get_extension() == "gd" and file != "test_case.gd":
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			out.append_array(_test_files(dir.path_join(sub)))
	return out

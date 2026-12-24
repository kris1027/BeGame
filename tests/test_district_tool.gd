extends "res://tests/test_case.gd"
## The tool that makes the district: up to date files, no needless writing and
## refused plans (spec 0005 AC-13, AC-14).

const DistrictFiles := preload("res://tools/district_files.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const FILES: Array[String] = ["district.tscn", "ground_mesh.res", "wires_mesh.res"]


## Fails when somebody changed the plan, a building or the tool without building.
func test_built_district_is_up_to_date() -> bool:
	var wanted := DistrictFiles.fingerprint(DistrictStage.PLAN_PATH)
	expect_true(
		DistrictFiles.is_up_to_date(DistrictStage.BUILT_FOLDER, wanted),
		"the built district matches its sources (else run tools/make_district.sh)"
	)
	expect_true(
		not DistrictFiles.is_up_to_date(DistrictStage.BUILT_FOLDER, "other"),
		"other sources are noticed"
	)
	expect_true(not DistrictFiles.is_up_to_date("res://tests", wanted), "missing files are noticed")
	return true


## A second run on the same plan leaves every file alone.
func test_second_run_changes_nothing() -> bool:
	var before := _checksums()
	var result := _run_tool([])
	expect_eq(result[0], 0, "exit code")
	expect_true("unchanged" in result[1], "says so: %s" % result[1])
	expect_eq(_checksums(), before, "no file changed")
	return true


func _checksums() -> PackedStringArray:
	var sums := PackedStringArray()
	for file in FILES:
		sums.append(FileAccess.get_md5(DistrictStage.BUILT_FOLDER.path_join(file)))
	return sums


## The exit code and everything the tool printed.
func _run_tool(arguments: Array[String]) -> Array:
	var output := []
	var all := ["--headless", "--path", ProjectSettings.globalize_path("res://")]
	all.append_array(["--script", "res://tools/make_district.gd", "--"])
	all.append_array(arguments)
	var code := OS.execute(OS.get_executable_path(), all, output, true)
	return [code, "".join(output)]

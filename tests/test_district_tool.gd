extends "res://tests/test_case.gd"
## The tool that makes the district: up to date files, no needless writing and
## refused plans (spec 0005 AC-13, AC-14).

const BuildingFiles := preload("res://tools/building_files.gd")
const DistrictFiles := preload("res://tools/district_files.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const PLANS_FOLDER := "res://tests/fixtures/streets"
const OUT_FOLDER := "res://.godot/test_district"
## The one problem each broken plan has.
const BROKEN_PLANS: Dictionary[String, String] = {
	"b_bad_value": "width_m must be",
	"c_same_neighbours": "dom_kremowy stands twice",
	"d_unknown_street": 'no street "other_street"',
	"e_row_too_long": "runs past the end",
	"f_unknown_building": 'no building "dom_nowy"',
	"g_unknown_car": 'no car "tank"',
	"h_unknown_sign_street": 'no street with a name "other_street"',
	"i_building_on_street": "from pavement, needs 5.5",
	"j_buildings_too_close": "from dom_piaskowy at (37.0, -11.0), needs 3.5",
	"k_building_at_river": "from the river, needs 12",
	"l_fence_on_street": "the fence of dom_kremowy",
	"m_car_on_road": "stands on a road",
	"n_cars_touch": "touches another car",
	"o_sign_on_road": "stands on a road",
	"p_start_in_building": "is inside dom_bezowy",
	"q_steep_street": "% steep",
	"r_car_in_building": "touches a building",
	"s_row_off_edge": "must lie along one side of edge",
	"t_row_backwards": "has the map on its left",
}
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


## Every rule names its one problem in a plan that breaks only that rule.
func test_broken_plans() -> bool:
	var buildings := DistrictStage.buildings()
	var good := load(PLANS_FOLDER.path_join("a_good.tres")) as StreetPlan
	expect_eq(PlanChecks.find_problems(good, buildings), PackedStringArray(), "the good plan")
	expect_eq(
		DirAccess.get_files_at(PLANS_FOLDER).size(), BROKEN_PLANS.size() + 1, "all plans are used"
	)
	for name in BROKEN_PLANS:
		var plan := load(PLANS_FOLDER.path_join(name + ".tres")) as StreetPlan
		var problems := PlanChecks.find_problems(plan, buildings)
		expect_eq(problems.size(), 1, "%s gives %s" % [name, problems])
		expect_true(BROKEN_PLANS[name] in "".join(problems), "%s says why: %s" % [name, problems])
	return true


## A broken part does not hide what is wrong with the others.
func test_all_problems_at_once() -> bool:
	var plan := load(PLANS_FOLDER.path_join("m_car_on_road.tres")).duplicate() as StreetPlan
	plan.district_name = ""
	var unknown := PlacedBuilding.new()
	unknown.building = &"dom_nowy"
	unknown.position = Vector2(60, 60)
	unknown.yaw = 0.0
	plan.buildings = [plan.buildings[0], unknown, null]
	var row := EdgeRow.new()
	row.from = Vector2(0, 0)
	row.to = Vector2(10, 0)
	plan.edge_rows = [row]
	plan.streets = [plan.streets[0], null]
	var problems := PlanChecks.find_problems(plan, DistrictStage.buildings())
	expect_eq(problems.size(), 6, "every problem: %s" % problems)
	for wanted: String in [
		"district_name",
		"streets[1] is empty",
		"buildings[2] is empty",
		"dom_nowy",
		"stands on a road",
		"side of edge"
	]:
		expect_true(wanted in "\n".join(problems), "%s is named in %s" % [wanted, problems])
	return true


## The real tool refuses every broken plan with its one problem and writes nothing.
func test_tool_refuses_broken_plans() -> bool:
	_clear_out_folder()
	for name in BROKEN_PLANS:
		var path := PLANS_FOLDER.path_join(name + ".tres")
		var refused := _run_tool(["--plan=" + path, "--out=" + OUT_FOLDER])
		var output: String = refused[1]
		expect_eq(refused[0], 1, "exit code for %s" % name)
		expect_eq(output.count("PROBLEM"), 1, "%s gives one problem: %s" % [name, output])
		expect_true(BROKEN_PLANS[name] in output, "%s says why: %s" % [name, output])
		expect_true(not DirAccess.dir_exists_absolute(OUT_FOLDER), "%s writes nothing" % name)
	return true


## The real tool builds a good plan, with file ids that stay the same.
func test_tool_on_a_good_plan() -> bool:
	_clear_out_folder()
	var out := "--out=" + OUT_FOLDER
	var plan := "--plan=" + PLANS_FOLDER
	var built := _run_tool([plan.path_join("a_good.tres"), out])
	expect_eq(built[0], 0, "exit code for a good plan: %s" % built[1])
	for file in FILES:
		var path := OUT_FOLDER.path_join(file)
		expect_eq(BuildingFiles.read_file_id(path), path.hash(), "%s file id" % file)
	var ground := FileAccess.get_md5(OUT_FOLDER.path_join("ground_mesh.res"))
	_run_tool([plan.path_join("a_good.tres"), out, "--force"])
	expect_eq(
		FileAccess.get_md5(OUT_FOLDER.path_join("ground_mesh.res")), ground, "the same ground again"
	)
	expect_eq(_run_tool(["--what"])[0], 1, "exit code for an unknown argument")
	_clear_out_folder()
	return true


func _clear_out_folder() -> void:
	for file in FILES:
		if FileAccess.file_exists(OUT_FOLDER.path_join(file)):
			DirAccess.remove_absolute(OUT_FOLDER.path_join(file))
	if DirAccess.dir_exists_absolute(OUT_FOLDER):
		DirAccess.remove_absolute(OUT_FOLDER)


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

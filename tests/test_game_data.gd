extends "res://tests/test_case.gd"
## Locks how `GameData` finds, checks and serves definitions (spec 0002 AC-1 to
## AC-4). Some checks hit `push_error` paths on purpose; the runner counts
## failed checks, not error lines.

const Shipped := preload("res://tests/support/shipped_data.gd")
const TEMP_DIR := "user://test_game_data_vehicles/"


## The shipped folders load with no problems and serve every sample by id.
func test_shipped_folders_load_cleanly() -> bool:
	var data := GameData.new()
	var problems := data.load_folders(Shipped.VEHICLES_DIR, Shipped.WEAPONS_DIR)
	expect_eq(problems, PackedStringArray(), "no problems loading the shipped folders")
	expect_eq(_ids(data.all_vehicles()), ["sedan", "sports"], "vehicles, sorted by id")
	expect_eq(_ids(data.all_weapons()), ["fists", "pistol", "smg"], "weapons, sorted by id")
	expect_eq(data.get_vehicle(&"sedan").top_speed, 38.0, "sedan served by id")
	expect_eq(data.get_weapon(&"pistol").max_ammo, 120, "pistol served by id")
	return true


## A new valid file in the folder shows up on the next load, with no code change.
func test_adding_a_file_adds_a_vehicle() -> bool:
	_clear_temp_dir()
	DirAccess.make_dir_recursive_absolute(TEMP_DIR)
	var sedan := load(Shipped.VEHICLES_DIR + "sedan.tres") as VehicleData
	ResourceSaver.save(sedan, TEMP_DIR + "a_sedan.tres")
	var data := GameData.new()
	expect_eq(data.load_folders(TEMP_DIR, Shipped.WEAPONS_DIR).size(), 0, "one file loads")
	expect_eq(data.all_vehicles().size(), 1, "one vehicle")
	var copy := sedan.duplicate() as VehicleData
	copy.id = &"sedan_copy"
	ResourceSaver.save(copy, TEMP_DIR + "b_sedan_copy.tres")
	expect_eq(data.load_folders(TEMP_DIR, Shipped.WEAPONS_DIR).size(), 0, "two files load")
	expect_eq(data.all_vehicles().size(), 2, "the new file adds a vehicle")
	expect_true(data.has_vehicle(&"sedan_copy"), "the new vehicle is found by id")
	_clear_temp_dir()
	return true


## Each broken fixture is left out with one problem naming its file, and the
## good fixtures still load.
func test_broken_files_are_reported_and_left_out() -> bool:
	var data := GameData.new()
	var problems := data.load_folders(Shipped.FIXTURE_VEHICLES_DIR, Shipped.FIXTURE_WEAPONS_DIR)
	expect_eq(problems.size(), 5, "five problems: four bad vehicle files, one bad weapon file")
	var expected_files := [
		"b_negative_speed.tres",
		"c_missing_scene.tres",
		"d_duplicate_id.tres",
		"e_weapon_in_wrong_folder.tres",
		"b_no_scenes.tres",
	]
	for i in mini(problems.size(), expected_files.size()):
		expect_true(problems[i].contains(expected_files[i]), "problem %d names its file" % i)
	expect_true(problems[0].contains("top_speed"), "negative speed problem names the field")
	expect_true(problems[1].contains("scene is missing"), "missing scene problem says so")
	expect_true(problems[2].contains("already used"), "duplicate id problem says so")
	expect_true(problems[3].contains("not a VehicleData"), "wrong type problem says so")
	expect_eq(_ids(data.all_vehicles()), ["fixture_car"], "only the good vehicle loads")
	expect_eq(data.get_vehicle(&"fixture_car").top_speed, 30.0, "the first file wins its id")
	expect_eq(_ids(data.all_weapons()), ["fixture_pistol"], "only the good weapon loads")
	return true


## A missing folder, or one with no valid file, is a problem.
func test_missing_folder_is_a_problem() -> bool:
	var data := GameData.new()
	var problems := data.load_folders("res://tests/fixtures/data/nope/", Shipped.WEAPONS_DIR)
	expect_eq(problems.size(), 1, "one problem for the missing folder")
	expect_true(problems[0].contains("nope"), "the problem names the folder")
	expect_eq(data.all_weapons().size(), 3, "the other folder still loads")
	return true


## add_vehicle() and add_weapon() report problems through their return value.
func test_add_reports_problems() -> bool:
	var data := GameData.new()
	var sedan := load(Shipped.VEHICLES_DIR + "sedan.tres") as VehicleData
	expect_eq(data.add_vehicle(sedan), "", "a valid vehicle is added")
	expect_true(data.add_vehicle(sedan).contains("already used"), "the same id again refused")
	expect_eq(data.add_vehicle(null), "not a VehicleData", "null refused")
	var broken := sedan.duplicate() as VehicleData
	broken.id = &"broken"
	broken.mass_kg = -1.0
	expect_true(data.add_vehicle(broken).contains("mass_kg"), "invalid data refused")
	expect_true(not data.has_vehicle(&"broken"), "invalid data not added")
	var pistol := load(Shipped.WEAPONS_DIR + "pistol.tres") as WeaponData
	expect_eq(data.add_weapon(pistol), "", "a valid weapon is added")
	expect_eq(data.add_weapon(null), "not a WeaponData", "null weapon refused")
	return true


## has_*() answers quietly; get_*() of an unknown id returns null.
func test_unknown_ids() -> bool:
	var data := Shipped.game_data()
	expect_true(not data.has_vehicle(&"nope"), "has_vehicle(nope) is false")
	expect_true(not data.has_weapon(&"nope"), "has_weapon(nope) is false")
	expect_eq(data.get_vehicle(&"nope"), null, "get_vehicle(nope) is null")
	expect_eq(data.get_weapon(&"nope"), null, "get_weapon(nope) is null")
	return true


## all_*() returns a new array each call, so callers cannot change the catalog.
func test_all_returns_a_copy() -> bool:
	var data := Shipped.game_data()
	data.all_vehicles().clear()
	expect_eq(data.all_vehicles().size(), 2, "clearing the returned array changes nothing")
	return true


func _ids(items: Array) -> Array[String]:
	var out: Array[String] = []
	for item: Resource in items:
		out.append(String(item.get("id")))
	return out


func _clear_temp_dir() -> void:
	if not DirAccess.dir_exists_absolute(TEMP_DIR):
		return
	for file_name in DirAccess.get_files_at(TEMP_DIR):
		DirAccess.remove_absolute(TEMP_DIR + file_name)
	DirAccess.remove_absolute(TEMP_DIR)

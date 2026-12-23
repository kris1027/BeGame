extends "res://tests/test_case.gd"
## The building settings, the mesh made from them and the built files (spec 0003
## AC-3 to AC-6).

const BuildingFiles := preload("res://tools/building_files.gd")
const DATA_DIR := "res://shared/buildings/data"
const BUILT_DIR := "res://shared/buildings/built"
const FIXTURE_DIR := "res://tests/fixtures/buildings"
## Inside the project, because Godot sets file ids only there, and ignored by git.
const OUT_DIR := "res://.godot/test_buildings"
const SHIPPED: Array[String] = [
	"blok_niski", "dom_kremowy", "dom_parterowy", "dom_piaskowy", "wiezowiec"
]


## The five buildings are there, and settings and built files belong together.
func test_shipped_files_are_complete() -> bool:
	var settings := PackedStringArray()
	for file in DirAccess.get_files_at(DATA_DIR):
		settings.append(file.get_basename())
	for id in SHIPPED:
		expect_true(settings.has(id), "%s ships" % id)
	for file in DirAccess.get_files_at(BUILT_DIR):
		var id := file.trim_suffix("_mesh.res").trim_suffix(".tscn")
		expect_true(settings.has(id), "%s has a settings file" % file)
	return true


## Fails when somebody changed a settings file or the builder without building.
func test_built_files_match_their_settings() -> bool:
	for file in DirAccess.get_files_at(DATA_DIR):
		var data := load(DATA_DIR.path_join(file)) as BuildingData
		expect_eq(data.validate(), PackedStringArray(), "%s validates" % file)
		expect_eq(String(data.id), file.get_basename(), "%s id" % file)
		var mesh := BuildingBuilder.build_mesh(data)
		var again := BuildingBuilder.build_mesh(data)
		expect_eq(mesh.get_surface_count(), 2, "%s surfaces" % file)
		expect_eq(BuildingFiles.compare_meshes(mesh, again), "", "%s builds the same twice" % file)
		expect_eq(
			BuildingFiles.find_difference(BUILT_DIR, data, mesh),
			"",
			"%s is up to date (else run tools/make_buildings.sh)" % file
		)
	return true


## A changed setting is noticed, so the check above is worth something.
func test_changed_settings_are_noticed() -> bool:
	var changes: Dictionary[String, Variant] = {
		"width_m": 10.5, "wall": &"sage", "wear_seed": 77, "floors": 1
	}
	for field in changes:
		var data := _house()
		data.set(field, changes[field])
		var mesh := BuildingBuilder.build_mesh(data)
		var difference := BuildingFiles.find_difference(BUILT_DIR, data, mesh)
		expect_true(not difference.is_empty(), "a new %s is noticed" % field)
	return true


## Every face is seen from outside, and the collision box covers the walls only.
func test_house_scene() -> bool:
	var data := _house()
	expect_eq(BuildingBuilder.build_scene(data, null), null, "no scene without a mesh")
	expect_eq(BuildingBuilder.build_mesh(null), null, "no mesh without data")
	var root := BuildingBuilder.build_scene(data, BuildingBuilder.build_mesh(data))
	var shape := root.get_node("Body/Shape") as CollisionShape3D
	expect_eq((shape.shape as BoxShape3D).size, Vector3(10.0, 6.4, 10.0), "collision box size")
	expect_eq(shape.position, Vector3(0.0, 3.2, 5.0), "collision box place")
	var box := (root.get_node("Walls") as MeshInstance3D).mesh.get_aabb()
	expect_near(box.position.y, 0.0, 0.001, "stands on the ground")
	expect_near(box.position.z, -1.35, 0.001, "the porch faces -Z")
	root.free()
	return true


## Every legal size builds, not only the shipped ones.
func test_size_limits_build() -> bool:
	for width: float in [8.0, 14.0]:
		for floors: int in [1, 2]:
			for gable: bool in [false, true]:
				var house := _house()
				house.width_m = width
				house.floors = floors
				house.gable_to_street = gable
				house.wear = 1.0
				var label := "house %s m, %d floors" % [width, floors]
				expect_true(BuildingBuilder.build_mesh(house) != null, label)
	for width: float in [20.0, 60.0]:
		for floors: int in [3, 12]:
			var block := _block()
			block.width_m = width
			block.floors = floors
			block.wear = 1.0
			var label := "block %s m, %d floors" % [width, floors]
			expect_true(BuildingBuilder.build_mesh(block) != null, label)
	return true


## Each broken setting gives one problem and no mesh.
func test_broken_settings_are_refused() -> bool:
	var house_cases: Dictionary[String, Variant] = {
		"id": &"Bad Id",
		"width_m": 2.0,
		"floors": 5,
		"wall": &"pink",
		"roof": &"",
		"accent": &"orange",
		"wear": -1.0,
		"wear_seed": -1,
	}
	for field in house_cases:
		var house := _house()
		house.set(field, house_cases[field])
		_expect_one_problem(house, field)
	var block_cases: Dictionary[String, Variant] = {
		"width_m": 61.0, "floors": 13, "accent": &"", "roof": &"tile", "gable_to_street": true
	}
	for field in block_cases:
		var block := _block()
		block.set(field, block_cases[field])
		_expect_one_problem(block, field)
	var nan_wear := _house()
	nan_wear.wear = NAN
	_expect_one_problem(nan_wear, "NAN wear")
	expect_true(not BuildingData.new().validate().is_empty(), "an empty file is refused")
	return true


## The real tool, run on one good and one broken file, then again.
func test_tool_skips_broken_files() -> bool:
	_clear_out_folder()
	var first := _run_tool()
	expect_eq(first[0], 1, "exit code with a broken file")
	expect_true("b_too_narrow.tres: width_m" in first[1], "names the file and the problem")
	expect_eq(
		DirAccess.get_files_at(OUT_DIR),
		PackedStringArray(["a_good_house.tscn", "a_good_house_mesh.res"]),
		"only the good building is written"
	)
	var scene_path := OUT_DIR.path_join("a_good_house.tscn")
	var before := FileAccess.get_md5(scene_path)
	var second := _run_tool()
	expect_true("a_good_house: unchanged" in second[1], "a second run changes nothing")
	expect_eq(FileAccess.get_md5(scene_path), before, "the scene file is untouched")
	expect_eq(BuildingFiles.read_file_id(scene_path), scene_path.hash(), "scene file id")
	var mesh_path := OUT_DIR.path_join("a_good_house_mesh.res")
	expect_eq(BuildingFiles.read_file_id(mesh_path), mesh_path.hash(), "mesh file id")
	_clear_out_folder()
	return true


func _expect_one_problem(data: BuildingData, label: String) -> void:
	expect_eq(data.validate().size(), 1, "%s gives one problem" % label)
	expect_eq(BuildingBuilder.build_mesh(data), null, "%s gives no mesh" % label)


## The exit code and everything the tool printed.
func _run_tool() -> Array:
	var output := []
	var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://")]
	arguments.append_array(["--script", "res://tools/make_buildings.gd", "--"])
	arguments.append_array(["--data=" + FIXTURE_DIR, "--out=" + OUT_DIR])
	var code := OS.execute(OS.get_executable_path(), arguments, output, true)
	return [code, "".join(output)]


func _clear_out_folder() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		return
	for file in DirAccess.get_files_at(OUT_DIR):
		DirAccess.remove_absolute(OUT_DIR.path_join(file))
	DirAccess.remove_absolute(OUT_DIR)


func _house() -> BuildingData:
	return load(DATA_DIR.path_join("dom_kremowy.tres")).duplicate() as BuildingData


func _block() -> BuildingData:
	return load(DATA_DIR.path_join("blok_niski.tres")).duplicate() as BuildingData

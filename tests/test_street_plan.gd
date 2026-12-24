extends "res://tests/test_case.gd"
## The rules of every part of a `StreetPlan`, and the lines worked out from it
## (spec 0005 AC-13).

const DistrictStage := preload("res://tests/support/district_stage.gd")


## The plan in the game breaks no rule.
func test_shipped_plan_is_valid() -> bool:
	expect_eq(DistrictStage.plan().validate(), PackedStringArray(), "the shipped plan")
	return true


## A file that leaves out numbers is refused, never filled in with a guess.
func test_empty_parts_are_refused() -> bool:
	var parts: Array[Resource] = [
		StreetPlan.new(),
		StreetData.new(),
		GroundData.new(),
		GroundProfile.new(),
		GroundMound.new(),
		GroundArea.new(),
		HouseRow.new(),
		PlacedBuilding.new(),
		PlacedCar.new(),
		PlacedSign.new(),
		TreeGroup.new(),
		EdgeRow.new(),
	]
	for part in parts:
		var name: String = (part.get_script() as Script).get_global_name()
		expect_true(not (part.call(&"validate") as PackedStringArray).is_empty(), name)
	return true


## Each broken value gives exactly one problem.
func test_broken_values() -> bool:
	var one_point := PackedVector2Array([Vector2.ZERO])
	var twice := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ONE])
	_expect_problems(
		_street,
		{
			"id": [&"Bad Id", &""],
			"points": [one_point, twice],
			"width_m": [2.9, 15.1, NAN],
			"bend_radius_m": [-0.1, 60.1],
			"pavement_m": [-0.1, 5.1],
			"lamp_spacing_m": [-1.0, NAN],
			"lamp_offset_m": [0.0, 3.0, NAN],
		}
	)
	_expect_problems(
		_row,
		{
			"street": [&""],
			"first_m": [-1.0, INF],
			"spacing_m": [0.0],
			"setback_m": [0.0],
			"buildings": [[&"a", &"a"] as Array[StringName]],
			"fence": [&"pink"],
			"cars": [{2: &"sedan"} as Dictionary[int, StringName]],
		}
	)
	var trees := func() -> TreeGroup:
		var group := TreeGroup.new()
		group.area = Rect2(0, 0, 10, 10)
		group.count = 1
		group.tree_seed = 0
		return group
	_expect_problems(trees, {"area": [Rect2()], "count": [0], "tree_seed": [-1]})
	var edge_row := func() -> EdgeRow: return DistrictStage.plan().edge_rows[0].duplicate()
	var other_end := DistrictStage.plan().edge_rows[0].to
	_expect_problems(edge_row, {"kind": [9], "from": [Vector2.INF, other_end], "to": [Vector2.INF]})
	var mound := func() -> GroundMound: return DistrictStage.plan().ground.mounds[0].duplicate()
	_expect_problems(mound, {"centre": [Vector2.INF], "radius_m": [0.0], "height_m": [-1.0, NAN]})
	_expect_problems(
		func() -> StreetPlan: return DistrictStage.plan().duplicate(),
		{
			"district_name": [" "],
			"streets": [[] as Array[StreetData]],
			"corner_radius_m": [-1.0, 16.0],
			"ground": [null],
			"start": [Vector2.INF, Vector2(1000, 0)],
			"start_yaw": [NAN],
			"edge": [one_point],
		}
	)
	return true


## Ground lines need the right order and the same number of points.
func test_broken_ground() -> bool:
	var ground := DistrictStage.plan().ground.duplicate() as GroundData
	var profiles := ground.profiles.duplicate()
	profiles.reverse()
	ground.profiles = profiles
	expect_eq(ground.validate().size(), 1, "profiles from south to north")
	ground = DistrictStage.plan().ground.duplicate() as GroundData
	var short := ground.profiles[1].duplicate() as GroundProfile
	short.points = short.points.slice(1)
	ground.profiles = [ground.profiles[0], short]
	expect_eq(ground.validate().size(), 1, "another number of points")
	ground = DistrictStage.plan().ground.duplicate() as GroundData
	ground.size = Rect2()
	expect_eq(ground.validate().size(), 1, "no size")
	var tram_bed := GroundArea.new()
	tram_bed.kind = GroundArea.Kind.TRAM_BED
	tram_bed.points = [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]
	expect_eq(tram_bed.validate().size(), 1, "a tram bed with three corners")
	return true


## Rows and signs name a street by id, so an id may be there only once.
func test_two_streets_with_one_id() -> bool:
	var plan := DistrictStage.plan().duplicate() as StreetPlan
	plan.streets = [plan.streets[0], plan.streets[0]]
	expect_eq(plan.validate().size(), 1, "the id is named once")
	return true


## A bend starts its radius before the corner, or in the middle of a short piece.
func test_smooth_lines() -> bool:
	var corners := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 20)])
	var line := StreetLine.smoothed(corners, 30.0, 8)
	expect_eq(line.points.size(), 11, "8 pieces make the bend")
	expect_eq(line.points[1], Vector2(70, 0), "starts 30 m before the corner")
	expect_eq(line.points[9], Vector2(100, 10), "ends in the middle of the short piece")
	expect_true(line.distance_to(Vector2(100, 0)) > 5.0, "stays away from the corner")
	var sharp := StreetLine.smoothed(corners, 0.0, 8)
	expect_eq(sharp.points, corners, "no radius changes nothing")
	expect_near(sharp.length, 120.0, 0.001, "length")
	expect_eq(sharp.point_at(110.0), Vector2(100, 10), "a place on the line")
	expect_eq(sharp.point_at(999.0), Vector2(100, 20), "never past the end")
	# Going east, south is on the right.
	expect_eq(sharp.beside(50.0, 5.0), Vector2(50, 5), "right of the line")
	return true


func _street() -> StreetData:
	return DistrictStage.plan().streets[0].duplicate() as StreetData


func _row() -> HouseRow:
	var row := HouseRow.new()
	row.street = &"do_wilgi"
	row.first_m = 10.0
	row.spacing_m = 17.0
	row.setback_m = 11.0
	row.buildings = [&"a", &"b"]
	row.fence = &"wood"
	row.cars = {1: &"sedan"}
	return row


func _expect_problems(make: Callable, cases: Dictionary[String, Array]) -> void:
	var good: Resource = make.call()
	expect_eq(good.call(&"validate"), PackedStringArray(), "%s starts valid" % good)
	for field in cases:
		for value: Variant in cases[field]:
			var broken: Resource = make.call()
			broken.set(field, value)
			var problems: PackedStringArray = broken.call(&"validate")
			expect_eq(problems.size(), 1, "%s = %s gives %s" % [field, value, problems])

extends "res://tests/test_case.gd"
## The real sedan drives the outer loop both ways, with all other cars around (spec
## 0005 AC-4, AC-5, spec 0006 AC-18).

const DistrictStage := preload("res://tests/support/district_stage.gd")
const CarPilot := preload("res://tests/support/car_pilot.gd")
const CarStage := preload("res://tests/support/car_stage.gd")
## Through these places, back to where the lap began.
const CLOCKWISE: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0, -100),
	Vector2(-13, -214),
	Vector2(191, -190),
	Vector2(202, -190),
	Vector2(121.6, 62),
	Vector2(72, 42),
	Vector2(0, 40),
	Vector2(0, -25),
]
const COUNTERCLOCKWISE: Array[Vector2] = [
	Vector2(0, -25),
	Vector2(0, 40),
	Vector2(72, 42),
	Vector2(131.6, 62),
	Vector2(212, -190),
	Vector2(191, -190),
	Vector2(-13, -214),
	Vector2(0, -100),
	Vector2(0, -25),
]
## The car keeps this far right of the line, but not on Zakopiańska, where the
## places are the middle of the right lanes already.
const KEEP_RIGHT := 1.5
const FAST_ROAD_X := 121.0
const CORNER_M := 9.0
const WIDE_CORNER := Vector2(0, 40)
## The street itself bends this wide there.
const WIDE_CORNER_M := 30.0
const CORNER_STEPS := 8
const MAX_MISS := 2.0
const MAX_STEPS := 12000


## Both laps at once, each in a world of its own.
func test_car_drives_the_loop() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var laps: Dictionary[String, CarPilot] = {}
	var stages: Array[CarStage] = []
	for lap: String in ["clockwise", "counterclockwise"]:
		var blocks := DistrictStage.blocks()
		var stage := CarStage.open_on(blocks)
		stages.append(stage)
		DistrictStage.add_fleet(blocks)
		var line := _route(CLOCKWISE if lap == "clockwise" else COUNTERCLOCKWISE)
		var start := CarPilot.start_of(line, blocks.get_player_start().origin.y + 0.1)
		laps[lap] = CarPilot.on_line(stage.add_car("sedan", start), line)
		stage.add_child(laps[lap])
	var steps := 0
	while (
		steps < MAX_STEPS
		and laps.values().any(func(car: CarPilot) -> bool: return not car.is_done())
	):
		await tree.physics_frame
		steps += 1
	for lap in laps:
		var car := laps[lap]
		expect_true(car.is_done(), "%s: got %.0f m far" % [lap, car.progress])
		expect_true(car.biggest_miss <= MAX_MISS, "%s: %.2f m off" % [lap, car.biggest_miss])
		expect_true(car.hits.is_empty(), "%s: hit %s" % [lap, car.hits.slice(0, 3)])
		expect_eq(
			_broken_parts(stages[laps.keys().find(lap)]), [] as Array[String], "%s: broke" % lap
		)
		expect_true(car.top_speed > 13.0, "%s: top speed %.1f" % [lap, car.top_speed])
	for stage in stages:
		stage.close()
	return true


## The names of all fences and lamps that lie on the ground.
func _broken_parts(stage: CarStage) -> Array[String]:
	var names: Array[String] = []
	for part: BreakablePart in stage.find_children("*", "BreakablePart", true, false):
		if part.is_broken():
			names.append(String(part.get_path()))
	return names


## The line to drive through `places`: every piece moved to its side of the road,
## and joined again by curves.
func _route(places: Array[Vector2]) -> StreetLine:
	var from: Array[Vector2] = []
	var to: Array[Vector2] = []
	for index in places.size() - 1:
		var a := places[index]
		var b := places[index + 1]
		var is_fast_road := a.x > FAST_ROAD_X and b.x > FAST_ROAD_X
		var aside := StreetLine.right_of(a.direction_to(b)) * (0.0 if is_fast_road else KEEP_RIGHT)
		from.append(a + aside)
		to.append(b + aside)
	var corners := PackedVector2Array([from[0]])
	var radii := PackedFloat32Array([0.0])
	for index in range(1, from.size()):
		var meeting: Variant = Geometry2D.line_intersects_line(
			from[index - 1], to[index - 1] - from[index - 1], from[index], to[index] - from[index]
		)
		corners.append(meeting)
		# The inside of a bend starts a little later than its middle.
		var turn := (to[index - 1] - from[index - 1]).cross(to[index] - from[index])
		var wide := WIDE_CORNER_M - KEEP_RIGHT * signf(turn)
		radii.append(wide if places[index] == WIDE_CORNER else CORNER_M)
	corners.append(to[-1])
	radii.append(0.0)
	return StreetLine.smoothed_each(corners, radii, CORNER_STEPS)

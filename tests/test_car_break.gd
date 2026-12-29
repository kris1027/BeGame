extends "res://tests/test_case.gd"
## What a car knocks over, what it costs, and what always holds (spec 0006 AC-10).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const TREE := preload("res://shared/models/tree.tscn")
const CARS: Array[String] = ["sedan", "sports"]
const KMH := 3.6
const HIT_TIME := 2.0


## From 15 km/h a fence and a lamp break and cost little speed. Slower they stop a car.
func test_speed_decides() -> bool:
	for id in CARS:
		var stage := CarStage.open()
		var tries: Array[Dictionary] = []
		for thing: String in ["fence", "lamp"]:
			for speed_kmh: float in [11.0, 16.0, 29.0, 50.0, 90.0]:
				var x := tries.size() * 40.0
				var part := stage.add_fence(x) if thing == "fence" else stage.add_lamp(x)
				var car := stage.add_driven(id, CarStage.on_floor(x, 5.0), speed_kmh / KMH)
				var label := "%s, %s at %d km/h" % [id, thing, speed_kmh]
				tries.append({"car": car, "part": part, "speed": speed_kmh, "label": label})
				part.broken.connect(
					func(velocity: Vector3) -> void: tries[-1][label] = velocity.length()
				)
		for step in roundi(HIT_TIME * CarStage.STEPS_PER_SECOND):
			for try in tries:
				# Gas for the speed, so it arrives as fast as it started.
				var car: Car = try["car"]
				var part: BreakablePart = try["part"]
				if not part.is_broken():
					try["before"] = car.forward_speed()
					var missing: float = try["speed"] / KMH - car.forward_speed()
					car.set_controls(clampf(missing, 0.0, 1.0), 0.0, false)
				elif not try.has("after"):
					try["after"] = car.forward_speed()
					car.set_controls(0.3, 0.0, false)
			await stage.steps(1)
		for try in tries:
			var part: BreakablePart = try["part"]
			var car: Car = try["car"]
			var is_fast: bool = try["speed"] >= 15.0
			expect_eq(part.is_broken(), is_fast, "%s breaks" % try["label"])
			if is_fast:
				var share: float = try.get("after", 0.0) / try["before"]
				expect_true(share >= 0.59, "%s keeps %.2f of its speed" % [try["label"], share])
				expect_true(car.position.z < -1.0, "%s: drives through" % try["label"])
				expect_eq(car.get_health(), car.data.max_health - 10.0, "%s: health" % try["label"])
			else:
				expect_true(car.position.z > 2.0, "%s is stopped" % try["label"])
		stage.close()
	return true


## At an angle a car breaks one panel after the other. Together they are one hit, which
## costs at most 40% of the speed, and the next panel does not stop it.
func test_angled_hits() -> bool:
	for id in CARS:
		for angle: float in [30.0, 45.0, 60.0]:
			for speed_kmh: float in [16.0, 20.0, 30.0, 60.0]:
				await _hit_at_an_angle(id, angle, speed_kmh)
	return true


## Trees and buildings stop a car at any speed.
func test_trees_and_walls_hold() -> bool:
	var stage := CarStage.open()
	var tree := TREE.instantiate() as Node3D
	stage.add_child(tree)
	stage.add_box(Vector3(40.0, 4.0, -1.0), Vector3(10.0, 4.0, 2.0))
	for x: float in [0.0, 40.0]:
		var car := stage.add_driven("sedan", CarStage.on_floor(x, 8.0), 50.0 / KMH)
		var furthest := INF
		for step in 2 * CarStage.STEPS_PER_SECOND:
			await stage.steps(1)
			furthest = minf(furthest, car.position.z)
		expect_true(furthest > 1.9, "stopped at %.1f" % furthest)
	stage.close()
	return true


## Nothing gets a car over the edge of the map, not even at 150 km/h.
func test_edge_holds() -> bool:
	var blocks := DistrictStage.blocks()
	var stage := CarStage.open_on(blocks)
	await stage.steps(2)
	var edge := DistrictStage.plan().edge
	var south := DistrictStage.plan().find_street(&"zakopianska_south").line()
	var way := south.direction_at(0.0)
	var start := south.nearest(Vector2(105.0, 105.0))
	var turn := Basis(Vector3.UP, atan2(-way.x, -way.y))
	var place := Transform3D(turn, DistrictStage.on_ground(stage, start))
	var car := stage.add_driven("sports", place, 150.0 / KMH)
	car.set_controls(1.0, 0.0, false)
	var furthest := car.position.z
	for step in 4 * CarStage.STEPS_PER_SECOND:
		await stage.steps(1)
		furthest = maxf(furthest, car.position.z)
		var point := Vector2(car.position.x, car.position.z)
		if not Geometry2D.is_point_in_polygon(point, edge):
			expect_true(false, "got out at %s" % point)
			break
	# Its nose is 2.25 m further, and the edge is there at 150.
	expect_true(furthest > 145.0, "it did reach the edge: %.1f" % furthest)
	stage.close()
	return true


func _hit_at_an_angle(id: String, angle: float, speed_kmh: float) -> void:
	var label := "%s, %d degrees at %d km/h" % [id, angle, speed_kmh]
	var stage := CarStage.open()
	var fence := stage.add_fence(0.0).get_parent()
	var panels := fence.find_children("Panel*", "BreakablePart", false, false)
	var turn := Basis(Vector3.UP, deg_to_rad(angle))
	var car := stage.add_driven(id, Transform3D(turn, turn.z * 7.0), speed_kmh / KMH)
	var before := 0.0
	var broken := 0
	var slowest := INF
	for step in roundi(3.0 * CarStage.STEPS_PER_SECOND):
		var speed := car.linear_velocity.length()
		if broken == 0:
			before = speed
		car.set_controls(
			clampf(speed_kmh / KMH - speed, 0.0, 1.0) if broken == 0 else 0.3, 0, false
		)
		await stage.steps(1)
		broken = panels.filter(func(part: BreakablePart) -> bool: return part.is_broken()).size()
		if broken > 0:
			slowest = minf(slowest, car.linear_velocity.length())
	expect_true(broken > 0, "%s: breaks something" % label)
	expect_true(slowest / before >= 0.59, "%s: keeps %.2f" % [label, slowest / before])
	expect_true(car.position.z < -2.0, "%s: gets through: %s" % [label, car.position])
	stage.close()

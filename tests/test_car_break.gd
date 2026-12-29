extends "res://tests/test_case.gd"
## Fences and lamps that fall over and come back, and what never does (spec 0006
## AC-10, AC-11).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const FENCE := preload("res://shared/props/garden_fence.tscn")
const LAMP := preload("res://shared/models/street_lamp.tscn")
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
				var part := _add_fence(stage, x) if thing == "fence" else _add_lamp(stage, x)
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


## A fence breaks panel by panel. The hero and the camera see the same as before.
func test_fence_parts() -> bool:
	var stage := CarStage.open()
	var part := _add_fence(stage, 0.0)
	var fence := part.get_parent() as GardenFence
	var parts := fence.find_children("Panel*", "BreakablePart", false, false)
	expect_eq(parts.size(), 5, "five panels")
	for panel: BreakablePart in parts:
		expect_eq(
			panel.collision_layer,
			PhysicsLayers.WORLD | PhysicsLayers.BREAKABLE,
			"world and breakable"
		)
	var lamp := _add_lamp(stage, 60.0)
	var lamp_layers := PhysicsLayers.THIN_PROPS | PhysicsLayers.BREAKABLE
	expect_eq(lamp.collision_layer, lamp_layers, "thin_props and breakable")
	part.knock(Vector3.FORWARD * 10.0)
	part.knock(Vector3.FORWARD * 10.0)
	expect_eq(part.find_children("*", "LoosePiece", false, false).size(), 1, "one piece only")
	var others := parts.filter(func(panel: BreakablePart) -> bool: return panel.is_broken())
	expect_eq(others.size(), 1, "the other panels stand")
	await stage.steps(2)
	var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 4.0), 5.0)
	await stage.seconds(1.5)
	expect_true(car.position.z < -1.0, "the gap is open: %s" % car.position)
	stage.close()
	return true


## Pieces are in nobody's way, are gone after 20 seconds, and there are never many.
func test_loose_pieces() -> bool:
	var stage := CarStage.open()
	var lamp := _add_lamp(stage, 0.0)
	lamp.knock(Vector3.FORWARD * 10.0)
	var piece := lamp.find_children("*", "LoosePiece", false, false)[0] as LoosePiece
	expect_eq(piece.collision_layer, 0, "on no layer")
	expect_eq(piece.collision_mask, PhysicsLayers.WORLD, "touches only the world")
	expect_true(not lamp.model.visible, "the standing lamp is hidden")
	await stage.seconds(3.0)
	expect_true(piece.position.y > -0.2 and piece.position.y < 1.5, "lies on the ground")
	expect_true(piece.position.z < -3.0, "thrown the way the car went: %s" % piece.position)
	await stage.seconds(16.5)
	expect_true(is_instance_valid(piece), "still there")
	await stage.seconds(1.0)
	expect_true(not is_instance_valid(piece), "gone after 20 seconds")
	for index in 45:
		_add_lamp(stage, index * 5.0).knock(Vector3.FORWARD)
	expect_eq(LoosePiece.count(), LoosePiece.MOST_PIECES, "at most 40")
	stage.close()
	return true


## A lamp comes back only after 20 seconds, further than 80 m away, unseen, and with
## nothing in its place.
func test_coming_back() -> bool:
	var stage := CarStage.open()
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 2.0, 0.0)
	stage.add_child(camera)
	camera.make_current()
	var lamps: Dictionary[String, BreakablePart] = {}
	var places: Dictionary[String, Vector3] = {
		"near": Vector3(0.0, 0.0, 79.0),
		"far": Vector3(0.0, 0.0, 85.0),
		"seen": Vector3(0.0, 0.0, -85.0),
		"taken": Vector3(30.0, 0.0, 85.0),
	}
	for label in places:
		lamps[label] = _add_lamp(stage, 0.0)
		(lamps[label].get_parent() as Node3D).position = places[label]
	await stage.steps(2)
	for label in lamps:
		lamps[label].knock(Vector3.FORWARD)
	var car := stage.add_car("sedan", CarStage.on_floor(30.0, 85.0))
	await stage.seconds(19.0)
	expect_true(lamps["far"].is_broken(), "not before 20 seconds")
	await stage.seconds(3.0)
	for label in lamps:
		expect_eq(lamps[label].is_broken(), label != "far", "%s is broken" % label)
	expect_true(lamps["far"].model.visible, "and you can see it")
	car.free()
	camera.rotation.y = PI
	await stage.seconds(1.5)
	expect_true(not lamps["seen"].is_broken(), "once you look away")
	camera.rotation.y = 0.0
	camera.position.z = -10.0
	await stage.seconds(1.5)
	expect_true(not lamps["taken"].is_broken(), "once the car is gone")
	expect_true(not lamps["near"].is_broken(), "once you are far")
	stage.close()
	return true


## A fence across the way of a car that drives along -Z at `x`. Returns the panel it
## hits in the middle.
func _add_fence(stage: CarStage, x: float) -> BreakablePart:
	var fence := FENCE.instantiate() as GardenFence
	fence.rotation.y = PI / 2.0
	fence.position.x = x - GardenFence.panel_z(1)
	stage.add_child(fence)
	return fence.get_node("Panel1") as BreakablePart


func _add_lamp(stage: CarStage, x: float) -> BreakablePart:
	var lamp := LAMP.instantiate() as Node3D
	lamp.position.x = x
	stage.add_child(lamp)
	return lamp.get_node("Post") as BreakablePart

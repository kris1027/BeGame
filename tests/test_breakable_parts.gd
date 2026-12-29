extends "res://tests/test_case.gd"
## Fences and lamps that lie around and come back (spec 0006 AC-11).

const CarStage := preload("res://tests/support/car_stage.gd")


## A fence breaks panel by panel. The hero and the camera see the same as before.
func test_fence_parts() -> bool:
	var stage := CarStage.open()
	var part := stage.add_fence(0.0)
	var fence := part.get_parent() as GardenFence
	var parts := fence.find_children("Panel*", "BreakablePart", false, false)
	expect_eq(parts.size(), 5, "five panels")
	for panel: BreakablePart in parts:
		expect_eq(
			panel.collision_layer,
			PhysicsLayers.WORLD | PhysicsLayers.BREAKABLE,
			"world and breakable"
		)
	var lamp := stage.add_lamp(60.0)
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
	var lamp := stage.add_lamp(0.0)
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
		stage.add_lamp(index * 5.0).knock(Vector3.FORWARD)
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
		lamps[label] = stage.add_lamp(0.0)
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

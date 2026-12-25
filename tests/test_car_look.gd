extends "res://tests/test_case.gd"
## Wheels, lean and rear lights, which only show what the car does (spec 0006 AC-6,
## AC-15).

const CarStage := preload("res://tests/support/car_stage.gd")
const CARS: Array[String] = ["sedan", "sports"]


## Taking the model apart moves nothing.
func test_parts_stay_in_place() -> bool:
	var stage := CarStage.open()
	for id in CARS:
		var plain := CarStage.data_of(id).scene.instantiate() as Car
		var turned := Transform3D(Basis(Vector3.UP, 1.0), Vector3(30.0, 0.0, 5.0))
		plain.transform = turned
		stage.add_child(plain)
		var before := _boxes(plain)
		plain.free()
		var car := stage.add_car(id, turned)
		var after := _boxes(car)
		expect_eq(after.size(), before.size(), "%s keeps all parts" % id)
		for part in before:
			expect_true(after[part].is_equal_approx(before[part]), "%s: %s" % [id, part])
		car.free()
	stage.close()
	return true


## Front wheels steer, all roll, and those at the back stop with the handbrake.
func test_wheels() -> bool:
	var stage := CarStage.open()
	for id in CARS:
		var car := stage.add_driven(id, CarStage.on_floor(0.0, 0.0), 6.0)
		var front := car.get_node("Hub1") as Node3D
		var back := car.get_node("Hub3") as Node3D
		car.set_controls(0.0, 1.0, false)
		await stage.seconds(0.4)
		var side := front.basis.x
		expect_true(atan2(-side.z, side.x) > 0.3, "%s: front wheels turn left" % id)
		expect_near(back.basis.x.x, 1.0, 0.001, "%s: back wheels do not" % id)
		car.set_controls(0.0, 0.0, false)
		await stage.seconds(0.5)
		var before := [front.basis, back.basis]
		await stage.steps(1)
		var turn := car.forward_speed() / 0.3 / CarStage.STEPS_PER_SECOND
		var top := back.basis * (before[1] as Basis).inverse() * Vector3.UP
		expect_near(-asin(top.z), turn, 0.01, "%s: rolls forward as fast as it drives" % id)
		expect_true(not front.basis.is_equal_approx(before[0]), "%s: in front too" % id)
		car.set_controls(0.0, 0.0, true)
		await stage.steps(1)
		before = [front.basis, back.basis]
		await stage.steps(3)
		expect_eq(back.basis, before[1], "%s: the handbrake stops them" % id)
		expect_true(not front.basis.is_equal_approx(before[0]), "%s: not in front" % id)
		car.free()
	stage.close()
	return true


## The body leans to the outside, the sedan more, and only the body.
func test_lean() -> bool:
	var stage := CarStage.open()
	var leans: Dictionary[String, float] = {}
	for id in CARS:
		var car := stage.add_driven(id, CarStage.on_floor(0.0, 0.0), 15.0)
		car.set_controls(0.3, 1.0, false)
		await stage.seconds(1.0)
		leans[id] = -rad_to_deg((car.get_node("Body") as Node3D).rotation.z)
		expect_true(leans[id] <= CarStage.data_of(id).body_lean, "%s: not too far" % id)
		expect_near((car.get_node("Hub3") as Node3D).rotation.z, 0.0, 0.001, "wheels do not lean")
		car.set_controls(-1.0, 0.0, false)
		await stage.seconds(0.3)
		expect_true((car.get_node("Body") as Node3D).rotation.x < -0.005, "%s: nose down" % id)
		car.free()
	expect_true(leans["sports"] > 1.0, "the sports car leans to the right: %s" % leans)
	expect_true(leans["sedan"] > leans["sports"] * 1.4, "and the sedan more")
	stage.close()
	return true


## Bright while braking or on the handbrake, for one car alone.
func test_rear_lights() -> bool:
	var stage := CarStage.open()
	var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 0.0), 15.0)
	var other := stage.add_driven("sedan", CarStage.on_floor(9.0, 0.0), 15.0)
	for controls: Array in [[1.0, false, false], [-1.0, false, true], [0.0, true, true]]:
		car.set_controls(controls[0], 0.0, controls[1])
		await stage.steps(2)
		expect_eq(_is_glowing(car), controls[2], "lights with %s" % [controls])
		expect_true(not _is_glowing(other), "the other car stays dark")
	stage.close()
	return true


func _is_glowing(car: Car) -> bool:
	var mesh := (car.get_node("Body") as Node3D).get_child(0) as MeshInstance3D
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface) as StandardMaterial3D
		if material.resource_name == "TailLights":
			return material.emission_energy_multiplier > 0.0
	return false


## The box around each part in the world, by the name of its mesh.
func _boxes(car: Car) -> Dictionary[String, AABB]:
	var boxes: Dictionary[String, AABB] = {}
	for mesh: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		boxes[mesh.name] = mesh.global_transform * mesh.get_aabb()
	return boxes

extends "res://tests/test_case.gd"
## Jumps, and what a car does in the air (spec 0006 AC-9).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const CARS: Array[String] = ["sedan", "sports"]
const ON_SIDE := Vector3(0.0, 0.0, PI / 2.0)
## South of the big mound, looking at it.
const JUMP_START := Vector2(38.0, 150.0)
const MOUND := Vector2(38.0, 118.0)


## Over the big mound at three speeds each car lands on its wheels.
func test_jumps() -> bool:
	var stage := CarStage.open_on(DistrictStage.ground())
	await stage.steps(2)
	for id in CARS:
		for speed_kmh: float in [43.0, 65.0, 90.0]:
			var label := "%s at %d km/h" % [id, speed_kmh]
			var place := DistrictStage.on_ground(stage, JUMP_START)
			var car := stage.add_driven(id, Transform3D(Basis.IDENTITY, place), speed_kmh / 3.6)
			car.set_controls(1.0, 0.0, false)
			var flown := 0
			var landed_for := 0
			for step in 8 * CarStage.STEPS_PER_SECOND:
				await stage.steps(1)
				if car.position.z > MOUND.y + 2.0:
					# At the wanted speed when it takes off.
					car.set_controls(clampf(speed_kmh / 3.6 - car.forward_speed(), -1, 1), 0, false)
					continue
				car.set_controls(1.0, 0.0, false)
				if car.springs.count_down() == 0:
					flown += 1
					landed_for = 0
				elif flown > 0:
					landed_for += 1
				if landed_for >= 2 * CarStage.STEPS_PER_SECOND:
					break
			expect_true(flown > 20, "%s flies: %d steps" % [label, flown])
			expect_eq(car.springs.count_down(), 4, "%s: all wheels down after" % label)
			var tilt := rad_to_deg(car.global_basis.y.angle_to(Vector3.UP))
			expect_true(tilt < 25.0, "%s: tilted %.0f°" % [label, tilt])
			car.free()
	stage.close()
	return true


## In the air a car levels itself, and each key tilts it its own way.
func test_air() -> bool:
	var stage := CarStage.open()
	var high := Vector3.UP * 60.0
	var tilted := stage.add_driven("sedan", Transform3D(Basis.from_euler(ON_SIDE * 0.8), high))
	await stage.seconds(2.5)
	var tilt := rad_to_deg(tilted.global_basis.y.angle_to(Vector3.UP))
	expect_true(tilt < 25.0, "levels itself: %.0f°" % tilt)
	tilted.free()
	for controls: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var car := stage.add_driven("sedan", Transform3D(Basis.IDENTITY, high))
		car.set_controls(controls.x, controls.y, false)
		await stage.seconds(0.6)
		var nose := -car.global_basis.z.y
		var left := -car.global_basis.x.y
		if controls.x != 0.0:
			expect_true(-nose * controls.x > 0.05, "gas %d: nose %.2f" % [controls.x, nose])
		else:
			expect_true(-left * controls.y > 0.05, "steer %d: left %.2f" % [controls.y, left])
		car.free()
	stage.close()
	return true

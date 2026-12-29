extends "res://tests/test_case.gd"
## Smoke, dust and skid marks (spec 0006 AC-12, AC-15).

const CarStage := preload("res://tests/support/car_stage.gd")


## No smoke, then light below half, then dark below a quarter, on a sleeping car too.
func test_damage_smoke() -> bool:
	var stage := CarStage.open()
	var car := stage.add_car("sedan", CarStage.on_floor(0.0, 0.0))
	car.hurt(500.0)
	expect_eq(_puffs(car).size(), 0, "none at half")
	car.hurt(1.0)
	expect_eq(_color(_puffs(car)[0]), Palette.SMOKE_LIGHT, "light below half")
	car.hurt(250.0)
	await stage.seconds(2.0)
	expect_eq(_puffs(car).size(), 1, "one smoke")
	expect_eq(_color(_puffs(car)[0]), Palette.SMOKE_DARK, "dark below a quarter")
	expect_true(car.sleeping and _puffs(car)[0].emitting, "goes on while the car sleeps")
	stage.close()
	return true


## A slide smokes and leaves marks on a road. On grass it throws dust instead.
func test_slide_effects() -> bool:
	for is_hard: bool in [true, false]:
		var stage := CarStage.open()
		var roads := null if is_hard else RoadFinder.new(StreetPlan.new())
		var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 0.0), 17.0, roads)
		var marks: Array[float] = []
		car.skidded.connect(
			func(from: Vector3, to: Vector3, up: Vector3) -> void:
				marks.append(from.distance_to(to))
				expect_true(up.y > 0.99 and absf(from.y) < 0.01, "marks lie on the ground")
		)
		car.set_controls(1.0, 0.0, false)
		await stage.seconds(0.3)
		expect_eq(marks.size(), 0, "no marks straight on")
		car.set_controls(0.0, 1.0, true)
		await stage.seconds(0.6)
		var colors: Array[Color] = []
		for puffs in _puffs(car):
			if puffs.emitting:
				colors.append(_color(puffs))
		if is_hard:
			expect_eq(colors, [Palette.SMOKE_LIGHT, Palette.SMOKE_LIGHT], "smoke, hard ground")
			expect_true(marks.size() > 10 and marks.max() <= 0.6, "marks: %d" % marks.size())
		else:
			expect_eq(colors, [Palette.DUST, Palette.DUST], "dust on soft ground")
			expect_eq(marks.size(), 0, "no marks on grass")
		car.set_driven(false)
		await stage.seconds(5.0)
		expect_true(car.sleeping, "falls asleep after")
		for puffs in _puffs(car):
			expect_true(not puffs.emitting, "and everything stops")
		stage.close()
	return true


func _puffs(car: Car) -> Array[Puffs]:
	var found: Array[Puffs] = []
	for node in car.get_children():
		if node is Puffs and not node.is_queued_for_deletion() and not (node as Puffs).one_shot:
			found.append(node)
	return found


func _color(puffs: Puffs) -> Color:
	return ((puffs.mesh as SphereMesh).material as StandardMaterial3D).albedo_color

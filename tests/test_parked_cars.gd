extends "res://tests/test_case.gd"
## Parked cars that sleep, and what a car shoves (spec 0006 AC-2, AC-6, AC-17).

const CarStage := preload("res://tests/support/car_stage.gd")
const MainStage := preload("res://tests/support/main_stage.gd")
const PLAYER := preload("res://features/player/player.tscn")


## All 12 cars sleep, on slopes too. A hit wakes one, shoves it, and no other.
func test_parked_cars_sleep_and_wake() -> bool:
	var game := await MainStage.open()
	await game.steps(2 * CarStage.STEPS_PER_SECOND)
	var cars := game.fleet.get_cars()
	expect_eq(cars.size(), 12, "cars")
	for car in cars:
		expect_true(car.sleeping, "%s sleeps" % car.name)
	game.close()
	var stage := CarStage.open()
	var parked := stage.add_car("sedan", CarStage.on_floor(0.0, 0.0))
	var neighbour := stage.add_car("sedan", CarStage.on_floor(0.0, -9.0 - 4.75))
	await stage.seconds(2.0)
	expect_true(parked.sleeping and neighbour.sleeping, "both sleep")
	var ram := stage.add_driven("sports", CarStage.on_floor(0.0, 8.0), 15.0)
	await stage.seconds(3.0)
	expect_true(parked.position.length() > 2.0, "shoved %.1f m" % parked.position.length())
	expect_true(neighbour.sleeping, "its neighbour sleeps on")
	expect_true(ram.position.z > parked.position.z, "the other car did not drive through")
	stage.close()
	return true


## The heavy sedan shoves the sports car further than the other way round.
func test_weight() -> bool:
	var shoved: Dictionary[String, float] = {}
	for pair: Array in [["sedan", "sports"], ["sports", "sedan"]]:
		var stage := CarStage.open()
		var parked := stage.add_car(pair[1], CarStage.on_floor(0.0, 0.0))
		var ram := stage.add_driven(pair[0], CarStage.on_floor(0.0, 6.0), 15.0)
		await stage.seconds(3.0)
		shoved[pair[1]] = parked.position.length()
		expect_true(ram.global_basis.y.y > 0.9, "the %s stays on its wheels" % pair[0])
		stage.close()
	expect_true(shoved["sports"] > shoved["sedan"] * 1.1, "shoved %s" % shoved)
	return true


## A rolling car pushes the hero aside, and never over or into the ground.
func test_car_pushes_the_hero() -> bool:
	for speed: float in [2.0, 5.0, 12.0, 25.0]:
		var stage := CarStage.open()
		var view := Camera3D.new()
		stage.add_child(view)
		var hero := PLAYER.instantiate() as Player
		stage.add_child(hero)
		hero.setup(view, CarStage.on_floor(0.3, -8.0))
		var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 0.0), speed)
		var lowest := INF
		for step in 3 * CarStage.STEPS_PER_SECOND:
			await stage.steps(1)
			car.set_controls(clampf(speed - car.forward_speed(), 0.0, 1.0), 0.0, false)
			lowest = minf(lowest, hero.position.y)
		expect_true(lowest > -0.05, "stays on the floor at %d m/s: %.2f" % [speed, lowest])
		expect_true(hero.position.distance_to(Vector3(0.3, 0.0, -8.0)) > 0.5, "is pushed")
		var inside := car.global_transform.affine_inverse() * (hero.position + Vector3.UP * 0.9)
		var is_out := absf(inside.x) > 0.9 or absf(inside.z) > 2.3
		expect_true(is_out, "is not in the car at %d m/s: %s" % [speed, inside])
		expect_true(car.forward_speed() > speed * 0.8, "and does not stop the car")
		stage.close()
	return true

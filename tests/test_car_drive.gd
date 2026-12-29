extends "res://tests/test_case.gd"
## How both cars drive on a flat floor and on Zakopiańska (spec 0006 AC-3 to AC-6).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const CARS: Array[String] = ["sedan", "sports"]
const KMH := 3.6
## Standing still on the northbound road, looking along it.
const ROAD_START := Vector2(111.7, 130.0)
const ROAD_YAW := deg_to_rad(-17.7)
const ROAD_LENGTH := 340.0


## From a standstill along the real road, 340 m with full gas.
func test_top_speed() -> bool:
	var wanted: Dictionary[String, Vector2] = {
		"sedan": Vector2(105.0, 115.0), "sports": Vector2(143.0, 158.0)
	}
	var stages: Dictionary[String, CarStage] = {}
	var cars: Dictionary[String, Car] = {}
	for id in CARS:
		stages[id] = CarStage.open_on(DistrictStage.ground())
	await stages["sedan"].steps(2)
	for id in CARS:
		var place := DistrictStage.on_ground(stages[id], ROAD_START)
		cars[id] = stages[id].add_driven(id, Transform3D(Basis(Vector3.UP, ROAD_YAW), place))
		cars[id].set_controls(1.0, 0.0, false)
	var start := cars["sedan"].position
	var reached: Dictionary[String, float] = {}
	for step in 30 * CarStage.STEPS_PER_SECOND:
		await stages["sedan"].steps(1)
		for id in CARS:
			if not reached.has(id) and cars[id].position.distance_to(start) >= ROAD_LENGTH:
				reached[id] = cars[id].forward_speed() * KMH
		if reached.size() == CARS.size():
			break
	for id in CARS:
		var speed: float = reached.get(id, 0.0)
		expect_true(
			speed >= wanted[id].x and speed <= wanted[id].y, "%s reaches %.1f km/h" % [id, speed]
		)
		stages[id].close()
	return true


## Without the handbrake a car follows its wheels, in a circle of the right size.
func test_turning_circle() -> bool:
	var wanted: Dictionary[String, Vector2] = {
		"sedan": Vector2(6.7, 8.3), "sports": Vector2(5.7, 7.1)
	}
	var stage := CarStage.open()
	for id in CARS:
		var car := stage.add_driven(id, CarStage.on_floor(0.0, 0.0), 10.0)
		var speeds := 0.0
		var turns := 0.0
		var widest_slide := 0.0
		for step in 2 * CarStage.STEPS_PER_SECOND:
			car.set_controls((10.0 - car.linear_velocity.length()) * 4.0, 1.0, false)
			await stage.steps(1)
			widest_slide = maxf(widest_slide, absf(_slide(car)))
			if step >= CarStage.STEPS_PER_SECOND / 2:
				speeds += car.linear_velocity.length()
				turns += car.angular_velocity.y
				expect_near(car.linear_velocity.length(), 10.0, 1.0 / KMH, "%s keeps 36 km/h" % id)
		var radius := speeds / turns
		expect_true(
			radius >= wanted[id].x and radius <= wanted[id].y, "%s radius %.2f m" % [id, radius]
		)
		expect_true(widest_slide < 20.0, "%s does not spin: %.1f°" % [id, widest_slide])
		car.free()
	stage.close()
	return true


## At every speed full steering gives a bend and not a spin, to both sides.
func test_no_spin_without_handbrake() -> bool:
	var stage := CarStage.open()
	var cars: Dictionary[Car, String] = {}
	for id in CARS:
		for speed: float in [15.0, 22.0, 30.0]:
			for side: float in [-1.0, 1.0]:
				var place := CarStage.on_floor(cars.size() * 300.0 - 1700.0, 0.0)
				var car := stage.add_driven(id, place, speed)
				car.set_controls(0.3, side, false)
				cars[car] = "%s at %d m/s" % [id, speed]
	for step in 3 * CarStage.STEPS_PER_SECOND:
		await stage.steps(1)
		for car in cars:
			if absf(_slide(car)) > 25.0 or car.global_basis.y.y < 0.9:
				expect_true(false, "%s spins or tips" % cars[car])
				cars.erase(car)
				break
	expect_eq(cars.size(), 12, "all cars stay in their bend")
	stage.close()
	return true


## A short pull on the handbrake turns the car, and it grips again after.
func test_handbrake_turn() -> bool:
	var least: Dictionary[String, float] = {"sedan": 70.0, "sports": 105.0}
	var stage := CarStage.open()
	var turned: Dictionary[String, float] = {}
	for id in CARS:
		var car := stage.add_driven(id, CarStage.on_floor(0.0, 0.0), 17.0)
		car.set_controls(0.0, 1.0, true)
		turned[id] = await _turn_of(stage, car, 0.75)
		expect_true(turned[id] >= least[id], "%s turns %.0f°" % [id, turned[id]])
		car.set_controls(1.0, 0.0, false)
		await stage.seconds(1.0)
		expect_true(absf(_slide(car)) < 5.0, "%s grips again: %.1f°" % [id, _slide(car)])
		expect_true(car.global_basis.y.y > 0.95, "%s stays on its wheels" % id)
		car.free()
	expect_true(turned["sports"] > turned["sedan"] + 15.0, "the sports car turns more")
	stage.close()
	return true


## S brakes, then reverses, no faster than it may. W brakes a car that rolls back.
func test_brake_and_reverse() -> bool:
	var stage := CarStage.open()
	var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 0.0), 20.0)
	car.set_controls(-1.0, 0.0, false)
	expect_true(car.is_braking(), "S brakes first")
	await stage.seconds(1.0)
	expect_near(car.forward_speed(), 6.0, 0.6, "slowed down by 14 m/s²")
	await stage.seconds(5.0)
	expect_true(not car.is_braking(), "then S reverses")
	expect_near(car.forward_speed(), -9.0, 0.4, "as fast as it goes backwards")
	car.set_controls(1.0, 0.0, false)
	expect_true(car.is_braking(), "W brakes a car that rolls back")
	await stage.seconds(1.5)
	expect_true(car.forward_speed() > 1.0, "and drives on: %.1f" % car.forward_speed())
	car.set_controls(0.0, 0.0, false)
	await stage.seconds(12.0)
	expect_near(car.linear_velocity.length(), 0.0, 0.05, "without keys it stops")
	expect_near(car.position.y, 0.0, 0.02, "and stands on the ground")
	stage.close()
	return true


## Broken files are refused with every problem in one message.
func test_broken_files_are_refused() -> bool:
	var stage := CarStage.open()
	var data := CarStage.data_of("sedan")
	var feel := load(CarStage.FEEL_PATH) as CarFeelData
	var sounds := load(CarStage.SOUNDS_PATH) as CarSoundData
	for files: Array in [
		[null, feel, sounds],
		[data, null, sounds],
		[data, CarFeelData.new(), sounds],
		[data, feel, CarSoundData.new()],
	]:
		var car := data.scene.instantiate() as Car
		stage.add_child(car)
		expect_true(
			not car.setup(files[0], CarWorld.new(files[1], files[2], null, -INF)), "refused"
		)
		car.position.y = 5.0
		await stage.steps(20)
		expect_near(car.position.y, 5.0, 0.001, "and it stays where it is")
		car.free()
	stage.close()
	return true


## Degrees between where the car points and where it goes.
func _slide(car: Car) -> float:
	var aside := car.linear_velocity.dot(car.global_basis.x)
	return rad_to_deg(atan2(aside, car.forward_speed()))


## How far the car turns in `time` seconds, in degrees.
func _turn_of(stage: CarStage, car: Car, time: float) -> float:
	var turned := 0.0
	for step in roundi(time * CarStage.STEPS_PER_SECOND):
		var before := car.global_rotation.y
		await stage.steps(1)
		turned += angle_difference(before, car.global_rotation.y)
	return rad_to_deg(turned)

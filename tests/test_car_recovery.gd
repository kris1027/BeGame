extends "res://tests/test_case.gd"
## Never stuck: cars on their roof, in the river and below the world (spec 0006 AC-7,
## AC-8).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const CARS: Array[String] = ["sedan", "sports"]
const ON_ROOF := Vector3(0.0, 0.0, PI)
const ON_SIDE := Vector3(0.0, 0.0, PI / 2.0)


## On its roof and on both sides, it gets up in the same place and the same way.
func test_gets_up() -> bool:
	var stage := CarStage.open()
	var cars: Dictionary[Car, String] = {}
	for id in CARS:
		for turn: Vector3 in [ON_ROOF, ON_SIDE, -ON_SIDE, Vector3(PI / 2.0, 0.0, 0.0)]:
			var place := Transform3D(Basis.from_euler(turn), Vector3(cars.size() * 20.0, 1.8, 0.0))
			cars[stage.add_driven(id, place)] = "%s turned %s" % [id, turn]
	# Fallen over, and not up yet.
	await stage.seconds(2.5)
	var health: Dictionary[Car, float] = {}
	for car in cars:
		health[car] = car.get_health()
	await stage.seconds(4.0)
	for car in cars:
		expect_eq(car.get_health(), health[car], "%s: getting up costs no health" % cars[car])
		_expect_stands(car, cars[car])
		var from := Vector3(roundf(car.position.x / 20.0) * 20.0, 0.0, 0.0)
		expect_true(car.position.distance_to(from) < 4.0, "%s: same place" % cars[car])
	stage.close()
	return true


## Put somewhere else in the middle of getting up, it stays there and drives on.
func test_place_while_getting_up() -> bool:
	var stage := CarStage.open()
	var place := Transform3D(Basis.from_euler(ON_ROOF), Vector3.UP * 1.6)
	var car := stage.add_driven("sedan", place)
	for step in 5 * CarStage.STEPS_PER_SECOND:
		if car.freeze:
			break
		await stage.steps(1)
	expect_true(car.freeze, "is getting up")
	await stage.steps(10)
	car.place_at(CarStage.on_floor(50.0, 0.0))
	await stage.seconds(1.5)
	_expect_stands(car, "placed")
	expect_near(car.position.x, 50.0, 0.1, "stays where it was put")
	stage.close()
	return true


## A car nobody sits in stays on its roof, and gets up when somebody gets in.
func test_waits_for_a_driver() -> bool:
	var stage := CarStage.open()
	var car := stage.add_car("sedan", Transform3D(Basis.from_euler(ON_ROOF), Vector3.UP * 1.6))
	await stage.seconds(5.0)
	expect_true(car.global_basis.y.y < -0.9, "still on its roof")
	expect_true(car.sleeping, "and asleep")
	car.set_driven(true)
	await stage.seconds(3.5)
	_expect_stands(car, "with a driver")
	stage.close()
	return true


## With its wheels at a wall it has all wheels down, and still lies on its side.
func test_wheels_at_a_wall() -> bool:
	var stage := CarStage.open()
	stage.add_box(Vector3(1.05, 4.0, 0.0), Vector3(2.0, 4.0, 20.0))
	var place := Transform3D(Basis.from_euler(ON_SIDE), Vector3(0.0, 1.1, 0.0))
	var car := stage.add_driven("sedan", place, 0.0, _roads())
	await stage.seconds(5.0)
	_expect_stands(car, "from the wall")
	stage.close()
	return true


## Without room it stands on the nearest street instead: between two walls, and on a
## block that holds up its belly.
func test_no_room() -> bool:
	for trouble: String in ["walls", "block"]:
		var stage := CarStage.open()
		var turns: Array[float] = []
		var height := 1.6
		var turn := ON_ROOF
		if trouble == "walls":
			for side: float in [-1.0, 1.0]:
				stage.add_box(Vector3(50.0 + side * 1.55, 3.0, 50.0), Vector3(1.0, 3.0, 9.0))
		else:
			stage.add_box(Vector3(50.0, 1.0, 50.0), Vector3(1.0, 1.0, 1.0))
			height = 1.0
			turn = Vector3.ZERO
		var place := Transform3D(Basis.from_euler(turn), Vector3(50.0, height, 50.0))
		var car := stage.add_driven("sedan", place, 0.0, _roads())
		car.placed.connect(func(yaw: float) -> void: turns.append(yaw))
		await stage.seconds(4.0)
		_expect_stands(car, trouble)
		expect_near(car.position.x, 0.0, 0.5, "%s: on the street" % trouble)
		expect_eq(turns.size(), 1, "%s: told once" % trouble)
		expect_near(turns[0], 0.0, 0.1, "%s: facing the way it did" % trouble)
		stage.close()
	return true


## A full place on the street is left out.
func test_street_places_must_be_free() -> bool:
	var stage := CarStage.open()
	var roads := _roads()
	var nearest := roads.spots_near(Vector3(0.0, 0.0, 50.0), 0.0)[0].origin
	var other := stage.add_car("sedan", Transform3D(Basis.IDENTITY, nearest))
	var car := stage.add_driven("sedan", CarStage.on_floor(30.0, 50.0), 0.0, roads)
	await stage.steps(5)
	car.position = Vector3(0.0, -25.0, 50.0)
	await stage.seconds(1.0)
	_expect_stands(car, "fell out")
	expect_true(car.position.distance_to(other.position) > 3.0, "not in the other car")
	expect_true(car.position.distance_to(nearest) < 14.0, "but near")
	stage.close()
	return true


## Both cars drive out of the river at three places.
func test_out_of_the_river() -> bool:
	var stage := CarStage.open_on(DistrictStage.ground())
	await stage.steps(2)
	var plan := DistrictStage.plan()
	var river := StreetLine.new(plan.ground.river)
	var cars: Dictionary[Car, String] = {}
	var placed: Array[String] = []
	for id in CARS:
		for share: float in [0.3, 0.5, 0.7]:
			var point := river.point_at(river.length * share + (4.0 if id == "sports" else -4.0))
			var place := DistrictStage.on_ground(stage, point) + Vector3.UP * 0.1
			var turn := Basis(Vector3.UP, -PI / 2.0)
			var car := stage.add_driven(
				id, Transform3D(turn, place), 0.0, RoadFinder.new(plan), GroundHeight.WATER_LEVEL
			)
			car.set_controls(1.0, 0.0, false)
			cars[car] = "%s at %s" % [id, point]
			car.placed.connect(func(_yaw: float) -> void: placed.append(cars[car]))
	await stage.steps(5)
	for car in cars:
		expect_true(car.is_in_water(), "%s starts in the water" % cars[car])
	await stage.seconds(5.0)
	for car in cars:
		expect_true(not car.is_in_water(), "%s is out: %s" % [cars[car], car.position])
	expect_eq(placed, [] as Array[String], "by itself")
	stage.close()
	return true


## Water slows a car, and one that cannot get out comes back to the street.
func test_stuck_in_water() -> bool:
	var stage := CarStage.open()
	stage.add_box(Vector3(60.0, 3.0, 40.0), Vector3(10.0, 3.0, 1.0))
	var car := stage.add_driven("sedan", CarStage.on_floor(60.0, 50.0), 0.0, _roads(), 1.0)
	var idle := stage.add_driven("sedan", CarStage.on_floor(90.0, 50.0), 10.0, _roads(), 1.0)
	var dry := stage.add_driven("sedan", CarStage.on_floor(120.0, 50.0), 10.0, _roads())
	await stage.seconds(1.0)
	expect_true(idle.forward_speed() < dry.forward_speed() * 0.6, "water slows a car")
	car.set_controls(1.0, 0.0, false)
	await stage.seconds(3.0)
	expect_near(car.position.x, 60.0, 1.0, "tries for a while")
	await stage.seconds(4.0)
	expect_near(car.position.x, 0.0, 1.0, "then stands on the street")
	expect_near(idle.position.x, 90.0, 1.0, "one that does not try stays")
	stage.close()
	return true


func _expect_stands(car: Car, label: String) -> void:
	expect_eq(car.springs.count_down(), 4, "%s: on its wheels" % label)
	expect_true(car.global_basis.y.y > 0.95, "%s: upright" % label)
	expect_true(not car.freeze, "%s: free to drive" % label)


## One straight street along x = 0.
func _roads() -> RoadFinder:
	var street := StreetData.new()
	street.id = &"test"
	street.display_name = "ul. Testowa"
	street.points = PackedVector2Array([Vector2(0, 200), Vector2(0, -200)])
	street.width_m = 6.0
	street.bend_radius_m = 0.0
	street.pavement_m = 0.0
	var plan := StreetPlan.new()
	plan.streets = [street]
	plan.edge = PackedVector2Array(
		[Vector2(-500, -500), Vector2(500, -500), Vector2(500, 500), Vector2(-500, 500)]
	)
	return RoadFinder.new(plan)

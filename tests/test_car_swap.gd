extends "res://tests/test_case.gd"
## Getting in and out in the real game, the keys and the stats (spec 0006 AC-1, AC-16,
## AC-19).

const CarStage := preload("res://tests/support/car_stage.gd")
const MainStage := preload("res://tests/support/main_stage.gd")

var _game: MainStage


## Walk to a car, F, drive, F, and walk again.
func test_drive_a_car() -> bool:
	_game = await MainStage.open()
	var car := _game.fleet.get_cars()[0]
	_game.press(KEY_F)
	expect_true(not car.is_driven() and _game.hero.visible, "F far from every car does nothing")
	_stand_beside(car, 4.4)
	_game.press(KEY_F)
	expect_true(not car.is_driven(), "nor just too far")
	_stand_beside(car, 3.6)
	_game.press(KEY_F)
	expect_true(car.is_driven() and not _game.hero.visible, "F gets in")
	expect_eq(_game.camera.get_target(), car, "the camera follows the car")
	expect_eq(_game.hero.collision_layer, 0, "the hero is on no layer")
	var stats := _game.stats()
	var from := car.position
	var hero_from := _game.hero.position
	# Backwards, off the drive it stands on.
	Input.action_press(&"car_brake")
	Input.action_press(&"move_forward")
	await _game.steps(200)
	Input.action_release(&"car_brake")
	Input.action_release(&"move_forward")
	await _game.steps(200)
	expect_true(car.position.distance_to(from) > 5.0, "the keys drive the car")
	expect_eq(_game.hero.position, hero_from, "and not the hero")
	var counted := stats.get_distance_driven_m()
	_game.press(KEY_F)
	expect_true(not car.is_driven() and _game.hero.visible, "F gets out")
	expect_eq(_game.camera.get_target(), _game.hero, "the camera follows the hero")
	var beside := car.global_transform.affine_inverse() * _game.hero.position
	expect_near(beside.x, -1.7, 0.2, "on the left side: %s" % beside)
	expect_near(_game.hero.position.y, car.position.y, 0.4, "standing on the ground")
	expect_true(stats.get_distance_driven_m() > counted, "the rest is counted")
	var walked_from := _game.hero.position
	Input.action_press(&"move_forward")
	await _game.steps(60)
	Input.action_release(&"move_forward")
	expect_true(_game.hero.position.distance_to(walked_from) > 1.0, "the hero walks again")
	_game.close()
	return true


## The stats grow by the driven way, and a car that is put elsewhere adds nothing.
func test_distance() -> bool:
	_game = await MainStage.open()
	var stats := _game.stats()
	var swap := _game.swap
	var car := _game.fleet.get_cars()[0]
	swap.take(car)
	car.place_at(_game.above_ground(0.0, 30.0))
	var before := car.position
	Input.action_press(&"car_gas")
	await _game.steps(300)
	Input.action_release(&"car_gas")
	var way := car.position.distance_to(before)
	car.place_at(_game.above_ground(0.0, 0.0))
	swap.leave()
	expect_near(stats.get_distance_driven_m(), way, 1.0, "driven %.0f m" % way)
	_game.close()
	return true


## Being turned upright by the recovery is no driving.
func test_getting_up_is_no_distance() -> bool:
	_game = await MainStage.open()
	var car := _game.fleet.get_cars()[0]
	_game.swap.take(car)
	var place := _game.above_ground(0.0, 30.0, 1.5)
	car.place_at(Transform3D(Basis(Vector3.BACK, PI), place.origin))
	var rolled := 0.0
	var has_turned := false
	for step in 5 * CarStage.STEPS_PER_SECOND:
		await _game.steps(1)
		has_turned = has_turned or car.freeze
		if not car.freeze:
			var velocity := car.linear_velocity
			rolled += Vector2(velocity.x, velocity.z).length() / CarStage.STEPS_PER_SECOND
	expect_true(has_turned and car.global_basis.y.y > 0.9, "it got up")
	_game.swap.leave()
	expect_near(_game.stats().get_distance_driven_m(), rolled, 0.1, "only what it rolled")
	_game.close()
	return true


## The HUD names the street of the car.
func test_street_name_follows_the_car() -> bool:
	_game = await MainStage.open()
	var swap := _game.swap
	var places: Array[String] = []
	var blocks := _game.main.get_node("StarterBlocks") as StarterBlocks
	blocks.place_changed.connect(func(place: String) -> void: places.append(place))
	var car := _game.fleet.get_cars()[0]
	swap.take(car)
	car.place_at(_game.above_ground(90.0, -202.0, 1.0))
	await _game.steps(60)
	expect_true("Ciesielska" in places[-1], "the car's street: %s" % places)
	swap.leave()
	expect_true("Ciesielska" in places[-1], "and the hero's, beside it")
	_game.close()
	return true


## Esc and the flying camera take the keys away from the car.
func test_no_keys_without_the_mouse() -> bool:
	_game = await MainStage.open()
	var car := _game.fleet.get_cars()[0]
	_game.swap.take(car)
	Input.action_press(&"car_gas")
	await _game.steps(10)
	expect_eq(car.gas, 1.0, "W is gas")
	Input.action_press(&"car_brake")
	await _game.steps(2)
	expect_eq(car.gas, -1.0, "with both the brake wins")
	Input.action_release(&"car_brake")
	_game.press(KEY_ESCAPE)
	await _game.steps(2)
	expect_eq(car.gas, 0.0, "Esc lets go of the gas")
	_game.press(KEY_F)
	expect_true(car.is_driven(), "F does nothing then")
	(_game.main.get_node("MouseCapture") as MouseCapture).start()
	_game.press(KEY_F4)
	await _game.steps(2)
	expect_eq(car.gas, 0.0, "nor does W reach the car while flying")
	_game.press(KEY_F)
	expect_true(car.is_driven(), "or F")
	Input.action_release(&"car_gas")
	_game.close()
	return true


## With a broken feel file there are no cars, F does nothing, and walking works.
func test_broken_feel_file() -> bool:
	_game = await MainStage.open(CarFeelData.new())
	expect_eq(_game.fleet.get_cars().size(), 0, "no cars")
	_game.press(KEY_F)
	expect_true(_game.hero.visible, "F does nothing")
	Input.action_press(&"move_forward")
	await _game.steps(60)
	Input.action_release(&"move_forward")
	expect_true(_game.hero.position.z < 7.0, "the hero walks: %s" % _game.hero.position)
	_game.close()
	return true


## Puts the hero `distance` metres from the side of `car`.
func _stand_beside(car: Car, distance: float) -> void:
	var aside := car.global_basis.x.normalized() * (0.975 + distance)
	_game.hero.place_at(Transform3D(Basis.IDENTITY, car.position + aside + Vector3.UP * 0.05))

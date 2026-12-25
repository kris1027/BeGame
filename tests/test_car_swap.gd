extends "res://tests/test_case.gd"
## Getting in and out in the real main scene, the parked cars, the stats and the
## camera behind a car (spec 0006 AC-1, AC-2, AC-13, AC-16, AC-17, AC-19).

const MAIN := preload("res://main/main.tscn")
const CarStage := preload("res://tests/support/car_stage.gd")
const PLAYER := preload("res://features/player/player.tscn")
const CAMERA := preload("res://features/follow_camera/follow_camera.tscn")
const DRIVE_CAMERA := preload("res://features/driving/drive_camera.tres")
const FRAME := 1.0 / 60.0

var _main: Node
var _hero: Player
var _camera: FollowCamera
var _fleet: CarFleet


## Walk to a car, F, drive, F, and walk again.
func test_drive_a_car() -> bool:
	await _open()
	var car := _fleet.get_cars()[0]
	_press(KEY_F)
	expect_true(not car.is_driven() and _hero.visible, "F far from every car does nothing")
	_stand_beside(car, 4.4)
	_press(KEY_F)
	expect_true(not car.is_driven(), "nor just too far")
	_stand_beside(car, 3.6)
	_press(KEY_F)
	expect_true(car.is_driven() and not _hero.visible, "F gets in")
	expect_eq(_camera.get_target(), car, "the camera follows the car")
	expect_eq(_hero.collision_layer, 0, "the hero is on no layer")
	var progress: PlayerProgress = _main.get("progress")
	var from := car.position
	var hero_from := _hero.position
	# Backwards, off the drive it stands on.
	Input.action_press(&"car_brake")
	Input.action_press(&"move_forward")
	await _steps(200)
	Input.action_release(&"car_brake")
	Input.action_release(&"move_forward")
	await _steps(200)
	expect_true(car.position.distance_to(from) > 5.0, "the keys drive the car")
	expect_eq(_hero.position, hero_from, "and not the hero")
	var counted := progress.get_stats().get_distance_driven_m()
	_press(KEY_F)
	expect_true(not car.is_driven() and _hero.visible, "F gets out")
	expect_eq(_camera.get_target(), _hero, "the camera follows the hero")
	var beside := car.global_transform.affine_inverse() * _hero.position
	expect_near(beside.x, -1.7, 0.2, "on the left side: %s" % beside)
	expect_near(_hero.position.y, car.position.y, 0.4, "standing on the ground")
	expect_true(progress.get_stats().get_distance_driven_m() > counted, "the rest is counted")
	var walked_from := _hero.position
	Input.action_press(&"move_forward")
	await _steps(60)
	Input.action_release(&"move_forward")
	expect_true(_hero.position.distance_to(walked_from) > 1.0, "the hero walks again")
	_main.free()
	return true


## The stats grow by the driven way, and a car that is put elsewhere adds nothing.
func test_distance() -> bool:
	await _open()
	var stats := (_main.get("progress") as PlayerProgress).get_stats()
	var swap := _main.get_node("CarSwap") as CarSwap
	var car := _fleet.get_cars()[0]
	swap.take(car)
	car.place_at(CarStage.on_floor(0.0, 30.0).translated(Vector3.UP * 0.3 + _height(0.0, 30.0)))
	var before := car.position
	Input.action_press(&"car_gas")
	await _steps(300)
	Input.action_release(&"car_gas")
	var way := car.position.distance_to(before)
	car.place_at(CarStage.on_floor(0.0, 0.0).translated(Vector3.UP * 0.3 + _height(0.0, 0.0)))
	swap.leave()
	expect_near(stats.get_distance_driven_m(), way, 1.0, "driven %.0f m" % way)
	_main.free()
	return true


## The HUD names the street of the car.
func test_street_name_follows_the_car() -> bool:
	await _open()
	var swap := _main.get_node("CarSwap") as CarSwap
	var places: Array[String] = []
	var blocks := _main.get_node("StarterBlocks") as StarterBlocks
	blocks.place_changed.connect(func(place: String) -> void: places.append(place))
	var car := _fleet.get_cars()[0]
	swap.take(car)
	car.place_at(CarStage.on_floor(90.0, -202.0).translated(Vector3.UP + _height(90.0, -202.0)))
	await _steps(60)
	expect_true("Ciesielska" in places[-1], "the car's street: %s" % places)
	swap.leave()
	expect_true("Ciesielska" in places[-1], "and the hero's, beside it")
	_main.free()
	return true


## Esc and the flying camera take the keys away from the car.
func test_no_keys_without_the_mouse() -> bool:
	await _open()
	var car := _fleet.get_cars()[0]
	(_main.get_node("CarSwap") as CarSwap).take(car)
	Input.action_press(&"car_gas")
	await _steps(10)
	expect_eq(car.gas, 1.0, "W is gas")
	Input.action_press(&"car_brake")
	await _steps(2)
	expect_eq(car.gas, -1.0, "with both the brake wins")
	Input.action_release(&"car_brake")
	_press(KEY_ESCAPE)
	await _steps(2)
	expect_eq(car.gas, 0.0, "Esc lets go of the gas")
	_press(KEY_F)
	expect_true(car.is_driven(), "F does nothing then")
	(_main.get_node("MouseCapture") as MouseCapture).start()
	_press(KEY_F4)
	await _steps(2)
	expect_eq(car.gas, 0.0, "nor does W reach the car while flying")
	_press(KEY_F)
	expect_true(car.is_driven(), "or F")
	Input.action_release(&"car_gas")
	_main.free()
	return true


## All 12 cars sleep, on slopes too. A hit wakes one, shoves it, and no other.
func test_parked_cars_sleep_and_wake() -> bool:
	await _open()
	await _steps(2 * CarStage.STEPS_PER_SECOND)
	var cars := _fleet.get_cars()
	expect_eq(cars.size(), 12, "cars")
	for car in cars:
		expect_true(car.sleeping, "%s sleeps" % car.name)
	_main.free()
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


## Swings back after a second, in every direction, but not in reverse.
func test_camera_settles() -> bool:
	var stage := await _open_camera()
	_camera.snap(0.0)
	_look(Vector2(600.0, 200.0))
	var turned := _camera.rotation.y
	_roll(Vector3.FORWARD * 15.0, 0.9)
	expect_near(_camera.rotation.y, turned, 0.0001, "waits for a second")
	_roll(Vector3.FORWARD * 15.0, 2.5)
	expect_near(_camera.rotation_degrees.y, 0.0, 2.0, "then swings back")
	expect_near(_camera.rotation_degrees.x, -10.0, 1.0, "up and down too")
	_camera.snap(PI)
	_roll(Vector3.FORWARD * 15.0, 3.0)
	expect_near(_camera.rotation_degrees.y, 0.0, 2.0, "even from the front")
	_camera.set_drift(false)
	_roll(Vector3.BACK * 5.0, 3.0)
	expect_near(_camera.rotation_degrees.y, 0.0, 2.0, "stays when told to, for reversing")
	stage.close()
	return true


## Looks behind at once and back, and widens with speed.
func test_camera_look_back_and_rush() -> bool:
	var stage := await _open_camera()
	_camera.snap(0.0)
	_roll(Vector3.FORWARD * 15.0, 0.5)
	var before := _camera.rotation_degrees
	_camera.set_look_back(true)
	expect_near(absf(_camera.rotation_degrees.y), 180.0, 0.1, "behind at once")
	expect_near(_camera.rotation_degrees.x, -10.0, 0.1, "level")
	expect_true(_camera.position.z < _hero.position.z - 4.0, "from the front of the car")
	_camera.set_look_back(false)
	expect_near(_camera.rotation_degrees.y, before.y, 0.1, "and back at once")
	_camera.set_rush(1.0)
	_roll(Vector3.FORWARD * 15.0, 3.0)
	expect_near(_camera.fov, 82.0, 0.1, "widest at top speed")
	stage.close()
	return true


## In the real game the camera does not turn around while reversing.
func test_camera_in_reverse() -> bool:
	await _open()
	var car := _fleet.get_cars()[0]
	(_main.get_node("CarSwap") as CarSwap).take(car)
	car.place_at(CarStage.on_floor(0.0, -20.0).translated(Vector3.UP * 0.3 + _height(0.0, -20.0)))
	expect_near(_camera.rotation_degrees.y, 0.0, 0.1, "snaps behind a placed car")
	Input.action_press(&"car_brake")
	await _steps(300)
	Input.action_release(&"car_brake")
	expect_true(car.forward_speed() < -5.0, "it reverses: %.1f" % car.forward_speed())
	expect_near(_camera.rotation_degrees.y, 0.0, 10.0, "still looks ahead")
	_main.free()
	return true


## With a broken feel file there are no cars, F does nothing, and walking works.
func test_broken_feel_file() -> bool:
	_main = MAIN.instantiate()
	var broken := CarFeelData.new()
	(_main.get_node("CarFleet") as CarFleet).feel = broken
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_hero = _main.get_node("Player") as Player
	await _steps(5)
	expect_eq((_main.get_node("CarFleet") as CarFleet).get_cars().size(), 0, "no cars")
	_press(KEY_F)
	expect_true(_hero.visible, "F does nothing")
	Input.action_press(&"move_forward")
	await _steps(60)
	Input.action_release(&"move_forward")
	expect_true(_hero.position.z < 7.0, "the hero walks: %s" % _hero.position)
	_main.free()
	return true


## The drives that measure the speed of the game really drive, and slide (AC-20).
func test_measured_drives() -> bool:
	for route: String in TestDrive.STARTS:
		await _open()
		var drive := TestDrive.new()
		_main.add_child(drive)
		expect_true(drive.start(route, _fleet, _main.get_node("CarSwap") as CarSwap), route)
		var car := _fleet.get_cars()[0]
		var from := car.position
		var most_slide := 0.0
		for step in 450:
			await _steps(1)
			var velocity := car.linear_velocity
			if velocity.length() > 5.0:
				most_slide = maxf(most_slide, absf(car.global_basis.x.dot(velocity.normalized())))
		expect_true(car.position.distance_to(from) > 30.0, "%s covers ground" % route)
		var is_right := most_slide > 0.5 if route == TestDrive.SLIDING else most_slide < 0.1
		expect_true(is_right, "%s slides as planned: %.2f" % [route, most_slide])
		_main.free()
	return true


func _open() -> void:
	_main = MAIN.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_hero = _main.get_node("Player") as Player
	_camera = _main.get_node("FollowCamera") as FollowCamera
	_fleet = _main.get_node("CarFleet") as CarFleet
	await _steps(5)


## A camera behind a hero who stands in for a car, on a floor with nothing else.
## Frames are run by hand.
func _open_camera() -> CarStage:
	var stage := CarStage.open()
	_hero = PLAYER.instantiate() as Player
	stage.add_child(_hero)
	_camera = CAMERA.instantiate() as FollowCamera
	stage.add_child(_camera)
	expect_true(_camera.setup(_hero), "setup works")
	expect_true(_camera.follow(_hero, DRIVE_CAMERA, 0.0), "follows like a car")
	_camera.set_look(true)
	_camera.set_process(false)
	await stage.steps(2)
	return stage


func _roll(velocity: Vector3, seconds: float) -> void:
	for frame in roundi(seconds / FRAME):
		_hero.position += velocity * FRAME
		_hero.reset_physics_interpolation()
		_camera._process(FRAME)


func _look(pixels: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = pixels
	motion.relative = pixels
	_camera.get_viewport().push_input(motion)
	_camera._process(FRAME)


## Puts the hero `distance` metres from the side of `car`.
func _stand_beside(car: Car, distance: float) -> void:
	var aside := car.global_basis.x.normalized() * (0.975 + distance)
	_hero.place_at(Transform3D(Basis.IDENTITY, car.position + aside + Vector3.UP * 0.05))


## The height of the ground there, as a way up.
func _height(x: float, z: float) -> Vector3:
	var hit := _hero.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(x, 60.0, z), Vector3(x, -20.0, z), PhysicsLayers.WORLD
		)
	)
	return Vector3.UP * (hit["position"] as Vector3).y


func _steps(count: int) -> void:
	for step in count:
		await (Engine.get_main_loop() as SceneTree).physics_frame


func _press(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	(Engine.get_main_loop() as SceneTree).root.push_input(key)

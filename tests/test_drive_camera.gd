extends "res://tests/test_case.gd"
## The camera behind a car (spec 0006 AC-13).

const CarStage := preload("res://tests/support/car_stage.gd")
const MainStage := preload("res://tests/support/main_stage.gd")
const PLAYER := preload("res://features/player/player.tscn")
const CAMERA := preload("res://features/follow_camera/follow_camera.tscn")
const DRIVE_CAMERA := preload("res://features/driving/drive_camera.tres")
const FRAME := 1.0 / 60.0

var _hero: Player
var _camera: FollowCamera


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
	var game := await MainStage.open()
	var car := game.fleet.get_cars()[0]
	game.swap.take(car)
	car.place_at(game.above_ground(0.0, -20.0))
	expect_near(game.camera.rotation_degrees.y, 0.0, 0.1, "snaps behind a placed car")
	Input.action_press(&"car_brake")
	await game.steps(300)
	Input.action_release(&"car_brake")
	expect_true(car.forward_speed() < -5.0, "it reverses: %.1f" % car.forward_speed())
	expect_near(game.camera.rotation_degrees.y, 0.0, 10.0, "still looks ahead")
	game.close()
	return true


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

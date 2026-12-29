extends "res://tests/test_case.gd"
## The follow camera on the real street: walls, drift, mouse and view angle (spec
## 0004 AC-3, AC-8, AC-9, AC-10, AC-12, AC-14).

const DistrictStage := preload("res://tests/support/district_stage.gd")
const PLAYER := preload("res://features/player/player.tscn")
const CAMERA := preload("res://features/follow_camera/follow_camera.tscn")
const FRAME := 1.0 / 60.0
## Places for the hero, each close to something solid, as x, metres above the
## ground, and z.
const SPOTS: Dictionary[String, Vector3] = {
	"on the road": Vector3(0.0, 0.0, 8.0),
	"against a one floor house": Vector3(10.6, 0.0, -36.2),
	"in front of its door": Vector3(10.0, 0.0, -32.7),
	"jumping under its porch": Vector3(10.4, 1.0, -32.7),
	"behind it": Vector3(21.4, 0.0, -32.7),
	"under a balcony": Vector3(10.3, 0.0, -67.2),
	"jumping under a balcony": Vector3(10.3, 1.0, -67.2),
	"between two houses": Vector3(15.0, 0.0, -75.2),
	"at the block": Vector3(-17.6, 0.0, -25.0),
	"at a fence": Vector3(6.0, 0.0, -52.0),
	"beside the sedan": Vector3(7.3, 0.0, -66.8),
	"behind the sedan": Vector3(4.4, 0.0, -65.3),
	"on the sedan": Vector3(7.3, 1.4, -65.3),
	"beside the sports car": Vector3(7.3, 0.0, -15.8),
	"beside a lamp": Vector3(4.35, 0.0, -14.5),
	"at a garage": Vector3(50.0, 0.0, -245.4),
	"at the noise wall": Vector3(160.1, 0.0, 0.0),
	"at the concrete fence": Vector3(57.9, 0.0, 160.4),
}
const LAMP := Vector2(4.7, -12.5)

var _stage: Node3D
var _hero: Player
var _camera: FollowCamera


## In 12 directions and 3 heights the camera is never inside anything, and never
## behind something that hides the whole hero.
func test_never_inside_anything() -> bool:
	await _open(true)
	var ball := SphereShape3D.new()
	ball.radius = 0.19
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = CameraBlocker.MASK
	var closest := INF
	var spots: Dictionary[String, Vector3] = {}
	for spot in SPOTS:
		spots[spot] = _feet(spot)
	var tree := _stage.get_node("StarterBlocks/District/Trees").get_child(0) as Node3D
	spots["at a tree"] = tree.position + Vector3(0.6, 0.0, 0.0)
	for spot in spots:
		for direction in 12:
			for pitch: float in [-60.0, -10.0, 30.0]:
				_place(spots[spot], deg_to_rad(direction * 30.0), pitch)
				query.transform = Transform3D(Basis.IDENTITY, _camera.position)
				var hits := _camera.get_world_3d().direct_space_state.intersect_shape(query, 1)
				var label := "%s, direction %d, pitch %d" % [spot, direction * 30, pitch]
				expect_true(hits.is_empty(), "%s touches %s" % [label, hits])
				closest = minf(closest, _distance())
	expect_true(closest < 0.9, "some places bring the camera very close")
	_close()
	return true


## A roof stops the camera, a lamp does not.
func test_roofs_block_and_lamps_do_not() -> bool:
	await _open(true)
	_place(_feet("on the road"), 0.0, -10.0)
	var full := _distance()
	expect_near(full, Vector2(3.6, 0.35).length(), 0.01, "full distance in the open")
	_place(_feet("beside a lamp"), 0.0, -10.0)
	expect_near(_distance(), full, 0.01, "a lamp changes nothing")
	var height := _hero.position.y + 1.0
	var hits := _hero.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(LAMP.x, height, LAMP.y - 2.0),
			Vector3(LAMP.x, height, LAMP.y + 2.0),
			_hero.collision_mask
		)
	)
	expect_true(not hits.is_empty(), "but the lamp is solid for the hero")
	_place(_feet("against a one floor house"), PI / 2.0, -60.0)
	expect_true(_distance() < full - 0.5, "the roof stops a steep look down")
	_close()
	return true


## Comes closer at once, goes back out slowly, and tells when it is too close.
func test_easing_and_hiding() -> bool:
	await _open(true)
	var states: Array[bool] = []
	_camera.too_close_changed.connect(func(too_close: bool) -> void: states.append(too_close))
	_place(_feet("on the road"), 0.0, -10.0)
	# With their back to a house.
	_hero.position = _feet("against a one floor house")
	_hero.reset_physics_interpolation()
	_look(Vector2(-900.0, 0.0))
	_camera._process(FRAME)
	expect_eq(states, [true] as Array[bool], "too close is told once")
	_look(Vector2(1800.0, 0.0))
	_camera._process(FRAME)
	expect_true(_distance() < 1.2, "still close one frame later")
	var before := _distance()
	for frame in 90:
		_camera._process(FRAME)
		expect_true(_distance() >= before - 0.001, "only goes out")
		before = _distance()
	expect_near(before, Vector2(3.6, 0.35).length(), 0.05, "back at full distance")
	expect_eq(states, [true, false] as Array[bool], "and told when it is over")
	_close()
	return true


## Up and down stop at the limits, left and right do not, and the hero stays.
func test_mouse_look() -> bool:
	await _open(false)
	_place(Vector3.ZERO, 0.0, -10.0)
	_look(Vector2(100.0, 0.0))
	_camera._process(FRAME)
	expect_near(_camera.rotation_degrees.y, -10.0, 0.01, "mouse right looks right")
	expect_eq((_hero.get_node("Hero") as Node3D).rotation.y, 0.0, "the hero does not turn")
	_look(Vector2(0.0, 5000.0))
	_camera._process(FRAME)
	expect_near(_camera.rotation_degrees.x, -60.0, 0.01, "lowest look")
	_look(Vector2(0.0, -5000.0))
	_camera._process(FRAME)
	expect_near(_camera.rotation_degrees.x, 30.0, 0.01, "highest look")
	_camera.set_look(false)
	_look(Vector2(100.0, 100.0))
	_camera._process(FRAME)
	expect_near(_camera.rotation_degrees.y, -10.0, 0.01, "a free mouse does not look")
	_close()
	return true


## Drift waits, turns behind the hero, stops for the mouse, and never turns toward
## a hero who runs at the camera or stands still.
func test_drift() -> bool:
	await _open(false)
	_place(Vector3.ZERO, 0.0, -10.0)
	_walk(Vector3.RIGHT * 5.0, 1.4)
	expect_near(_camera.rotation.y, 0.0, 0.0001, "no drift before the delay")
	_walk(Vector3.RIGHT * 5.0, 1.0)
	var turned := rad_to_deg(_camera.rotation.y)
	expect_true(turned < -25.0 and turned > -40.0, "drifts right, by %.1f°" % turned)
	expect_near(_camera.rotation_degrees.x, -10.0, 0.01, "up and down never drift")
	_look(Vector2(0.0, 1.0))
	var before := _camera.rotation.y
	_walk(Vector3.RIGHT * 5.0, 1.4)
	expect_near(_camera.rotation.y, before, 0.0001, "the mouse stops the drift")
	_walk(Vector3.RIGHT * 5.0, 12.0)
	expect_near(_camera.rotation_degrees.y, -90.0, 2.0, "ends up behind the hero")
	_place(Vector3.ZERO, 0.0, -10.0)
	_walk(Vector3(1.0, 0.0, 3.0), 4.0)
	expect_near(_camera.rotation.y, 0.0, 0.0001, "no drift toward the camera")
	_walk(Vector3.RIGHT * 0.5, 4.0)
	expect_near(_camera.rotation.y, 0.0, 0.0001, "no drift when nearly still")
	_close()
	return true


## The view widens smoothly for a sprint and comes back.
func test_rush_view() -> bool:
	await _open(false)
	_place(Vector3.ZERO, 0.0, -10.0)
	expect_near(_camera.fov, 65.0, 0.001, "normal view")
	for pair: Array in [[1.0, 70.0], [0.5, 67.5], [0.0, 65.0]]:
		_camera.set_rush(pair[0])
		var biggest_change := 0.0
		for frame in 90:
			var before := _camera.fov
			_camera._process(FRAME)
			biggest_change = maxf(biggest_change, absf(_camera.fov - before))
		expect_near(_camera.fov, pair[1], 0.05, "view angle, rush %s" % pair[0])
		expect_true(biggest_change < 0.6, "changes without a jump, rush %s" % pair[0])
	_close()
	return true


## The frame rate does not change how kerbs are smoothed.
func test_height_is_smoothed() -> bool:
	await _open(false)
	var heights: Array[float] = []
	for frames: int in [6, 24]:
		_place(Vector3.ZERO, 0.0, -10.0)
		var before := _camera.position.y
		_hero.position.y = 0.11
		_hero.reset_physics_interpolation()
		for frame in frames:
			_camera._process(0.1 / frames)
		heights.append(_camera.position.y - before)
	expect_true(heights[0] > 0.06 and heights[0] < 0.09, "a kerb is smoothed: %s" % heights[0])
	expect_near(heights[0], heights[1], 0.001, "the same at 60 and 240 frames per second")
	_close()
	return true


## Without a target or with broken data the camera refuses and stays still.
func test_broken_setup() -> bool:
	await _open(false)
	var camera := CAMERA.instantiate() as FollowCamera
	_stage.add_child(camera)
	expect_true(not camera.setup(null), "no target is refused")
	camera.data = null
	expect_true(not camera.setup(_hero), "no data is refused")
	camera.data = FollowCameraData.new()
	expect_true(not camera.setup(_hero), "broken data is refused")
	camera.snap(1.0)
	expect_eq(camera.transform, Transform3D.IDENTITY, "stays still")
	_close()
	return true


## The hero never gets `setup()`, so tests put them where they want.
func _open(with_street: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_stage = Node3D.new()
	tree.root.add_child(_stage)
	if with_street:
		var blocks := DistrictStage.blocks()
		_stage.add_child(blocks)
		DistrictStage.add_fleet(blocks)
	_hero = PLAYER.instantiate() as Player
	_stage.add_child(_hero)
	_camera = CAMERA.instantiate() as FollowCamera
	_stage.add_child(_camera)
	expect_true(_camera.setup(_hero), "setup works")
	_camera.set_look(true)
	# Frames are run by hand, so time does not depend on the machine.
	_camera.set_process(false)
	for step in 2:
		await tree.physics_frame


func _close() -> void:
	_stage.free()


## Where the hero's feet are at one of `SPOTS`.
func _feet(spot: String) -> Vector3:
	var place := SPOTS[spot]
	return DistrictStage.on_ground(_stage, Vector2(place.x, place.z)) + Vector3.UP * place.y


func _place(feet: Vector3, yaw: float, pitch: float) -> void:
	_hero.place_at(Transform3D(Basis.IDENTITY, feet))
	_camera.snap(yaw)
	_look(Vector2(0.0, (_camera.data.start_pitch - pitch) / _camera.data.mouse_degrees_per_pixel))
	_camera._process(FRAME)


## Moves the mouse by `pixels`.
func _look(pixels: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = pixels
	motion.relative = pixels
	_camera.get_viewport().push_input(motion)


func _walk(velocity: Vector3, seconds: float) -> void:
	for frame in roundi(seconds / FRAME):
		_hero.position += velocity * FRAME
		_hero.reset_physics_interpolation()
		_camera._process(FRAME)


## From the camera to the point above the hero that it turns around. Under a low
## porch the camera lowers that point, and this is a little off.
func _distance() -> float:
	return _camera.position.distance_to(_hero.position + Vector3.UP * _camera.data.pivot_height)

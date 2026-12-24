extends "res://tests/test_case.gd"
## How the hero runs, turns, takes kerbs and meets parked cars (spec 0004 AC-1,
## AC-2, AC-3, AC-6, AC-12).

const WalkStage := preload("res://tests/support/walk_stage.gd")
const STREET := preload("res://features/sample_street/sample_street.tscn")
## 0.15 seconds.
const QUICK_STEPS := 18
const KERB_HEIGHT := 0.11
const ANGLES: Array[float] = [0.0, 30.0, 60.0, 80.0]
const SPEEDS: Dictionary[float, Array] = {5.0: [], 7.5: [&"sprint"], 1.6: [&"walk"]}


## Each speed is right, and reached and left quickly.
func test_speeds() -> bool:
	var stage := WalkStage.open()
	var hero := stage.add_hero(Vector3.ZERO)
	var signals: Array[bool] = []
	hero.sprinting_changed.connect(func(sprinting: bool) -> void: signals.append(sprinting))
	await stage.steps(3)
	for speed in SPEEDS:
		_hold_move(stage, SPEEDS[speed])
		await stage.steps(QUICK_STEPS)
		var early := stage.flat_speed(hero)
		await stage.steps(QUICK_STEPS)
		expect_near(stage.flat_speed(hero), speed, speed * 0.05, "speed %s" % speed)
		if speed <= 5.0:
			expect_near(early, speed, speed * 0.05, "%s is reached in 0.15 s" % speed)
		stage.hold([])
		await stage.steps(QUICK_STEPS)
		if speed <= 5.0:
			expect_near(stage.flat_speed(hero), 0.0, 0.01, "%s stops in 0.15 s" % speed)
		await stage.steps(QUICK_STEPS)
	expect_eq(signals, [true, false] as Array[bool], "sprinting is told once on and once off")
	stage.hold([&"move_forward", &"move_right"])
	await stage.steps(40)
	expect_near(stage.flat_speed(hero), 5.0, 0.05, "diagonal is not faster")
	stage.hold([&"move_forward", &"sprint", &"walk"])
	await stage.steps(40)
	expect_near(stage.flat_speed(hero), 7.5, 0.05, "sprint wins over walk")
	stage.close()
	return true


## The keys follow the camera, and only the model turns.
func test_direction_follows_the_camera() -> bool:
	var stage := WalkStage.open()
	var yaw := PI / 2.0
	var hero := stage.add_hero(Vector3.ZERO, yaw)
	var model := hero.get_node("Hero") as Node3D
	await stage.steps(3)
	var ways: Dictionary[StringName, Vector3] = {
		&"move_forward": Vector3.LEFT,
		&"move_right": Vector3.FORWARD,
		&"move_back": Vector3.RIGHT,
		&"move_left": Vector3.BACK,
	}
	for action in ways:
		stage.hold([action])
		# Half a turn takes 0.25 s.
		await stage.steps(8)
		var facing := -model.global_basis.z
		if action != &"move_forward":
			expect_true(facing.dot(ways[action]) < 0.99, "%s turns smoothly" % action)
		await stage.steps(35)
		expect_true(hero.velocity.normalized().dot(ways[action]) > 0.999, "%s moves" % action)
		expect_true((-model.global_basis.z).dot(ways[action]) > 0.999, "%s faces" % action)
	stage.hold([])
	await stage.steps(30)
	expect_true((-model.global_basis.z).dot(Vector3.BACK) > 0.999, "keeps facing when standing")
	expect_eq(hero.basis, Basis.IDENTITY, "the body never turns")
	stage.close()
	return true


## Without control, or with another camera in use, the keys do nothing.
func test_no_control() -> bool:
	var stage := WalkStage.open()
	var hero := stage.add_hero(Vector3.ZERO)
	await stage.steps(3)
	_hold_move(stage, [])
	await stage.steps(30)
	hero.set_control(false)
	Input.action_press(&"jump")
	await stage.steps(30)
	expect_near(stage.flat_speed(hero), 0.0, 0.01, "stops when control is taken")
	expect_near(hero.position.y, 0.0, 0.02, "does not jump")
	hero.set_control(true)
	await stage.steps(30)
	expect_near(hero.position.y, 0.0, 0.02, "the old press is forgotten")
	expect_near(stage.flat_speed(hero), 5.0, 0.05, "moves again")
	var other := Camera3D.new()
	hero.get_parent().add_child(other)
	other.make_current()
	await stage.steps(30)
	expect_near(stage.flat_speed(hero), 0.0, 0.01, "stops when another camera is in use")
	stage.close()
	return true


## Up and down a kerb at every speed and angle, without slowing or leaving the
## floor.
func test_kerbs() -> bool:
	for speed in SPEEDS:
		await _check_kerbs(speed)
	return true


## You can stand on both parked cars, and their sides stop you.
func test_parked_cars_are_solid() -> bool:
	var stage := WalkStage.open()
	stage.add_child(STREET.instantiate())
	# The middle of each car, and the height of its roof.
	var cars: Dictionary[String, Vector3] = {
		"sedan": Vector3(1.9, 1.36, -4.65), "sports car": Vector3(-1.9, 1.275, -17.3)
	}
	var on_top: Dictionary[String, Player] = {}
	var beside: Dictionary[String, Player] = {}
	for car in cars:
		var roof := cars[car]
		on_top[car] = stage.add_hero(roof + Vector3.UP * 0.3)
		# From the middle of the road, running at the side of the car.
		var way := signf(roof.x)
		beside[car] = stage.add_hero(Vector3(-way * 0.5, 0.05, roof.z), -way * PI / 2.0)
	await stage.steps(60)
	for car in cars:
		expect_true(on_top[car].is_on_floor(), "stands on the %s" % car)
		expect_near(on_top[car].position.y, cars[car].y, 0.03, "height on the %s" % car)
	_hold_move(stage, [])
	await stage.steps(90)
	for car in cars:
		var x := absf(beside[car].position.x)
		expect_true(beside[car].position.x * cars[car].x > 0.0, "gets to the %s" % car)
		# The side is at 0.925 and the hero is 0.35 wide to each side.
		expect_near(x, 0.575, 0.05, "the side of the %s stops the hero" % car)
	stage.close()
	return true


func _check_kerbs(speed: float) -> void:
	var stage := WalkStage.open()
	var labels: Dictionary[Player, String] = {}
	var ends: Dictionary[Player, float] = {}
	var steps := 0
	for index in ANGLES.size():
		var angle := deg_to_rad(ANGLES[index])
		# A third of a second before the edge, so the hero has their full speed.
		var across := speed * cos(angle)
		var ahead := across * 0.35 + 0.35
		steps = maxi(steps, ceili((ahead + 0.6) / across * Engine.physics_ticks_per_second))
		var x := index * 30.0 - 45.0
		var up := stage.add_hero(Vector3(x, 0.0, ahead), angle)
		labels[up] = "up at %s°, %s m/s" % [ANGLES[index], speed]
		ends[up] = KERB_HEIGHT
		var down := stage.add_hero(Vector3(x, KERB_HEIGHT, 40.0 + ahead), angle)
		labels[down] = "down at %s°, %s m/s" % [ANGLES[index], speed]
		ends[down] = 0.0
	stage.add_box(Vector3(0.0, KERB_HEIGHT, -10.0), Vector3(150.0, KERB_HEIGHT, 20.0))
	stage.add_box(Vector3(0.0, KERB_HEIGHT, 50.0), Vector3(150.0, KERB_HEIGHT, 20.0))
	await stage.steps(3)
	_hold_move(stage, SPEEDS[speed])
	await stage.steps(QUICK_STEPS + 6)
	var slowest: Dictionary[Player, float] = {}
	var air_steps: Dictionary[Player, int] = {}
	var highest: Dictionary[Player, float] = {}
	for step in steps:
		await stage.steps(1)
		for hero in labels:
			slowest[hero] = minf(slowest.get(hero, INF), stage.flat_speed(hero))
			air_steps[hero] = air_steps.get(hero, 0) + (0 if hero.is_on_floor() else 1)
			highest[hero] = maxf(highest.get(hero, 0.0), hero.position.y)
	for hero in labels:
		var label := labels[hero]
		expect_true(slowest[hero] >= speed * 0.95, "%s slowed to %.2f" % [label, slowest[hero]])
		expect_eq(air_steps[hero], 0, "%s, steps in the air" % label)
		expect_true(
			highest[hero] < KERB_HEIGHT + 0.02, "%s hopped to %.3f" % [label, highest[hero]]
		)
		expect_near(hero.position.y, ends[hero], 0.02, "%s, height after" % label)
	stage.close()


func _hold_move(stage: WalkStage, extra: Array) -> void:
	var actions: Array[StringName] = [&"move_forward"]
	actions.append_array(extra)
	stage.hold(actions)

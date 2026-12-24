extends "res://tests/test_case.gd"
## Jumps, falls, the way back to the start and broken data (spec 0004 AC-4, AC-5,
## AC-13, AC-14).

const WalkStage := preload("res://tests/support/walk_stage.gd")
const FENCE := preload("res://features/sample_street/garden_fence.tscn")
const EDGE_HEIGHT := 3.0


## One press gives one jump of the right height, and landing tells the speed.
func test_jump_height() -> bool:
	var stage := _stage()
	var hero := stage.add_hero(Vector3.ZERO)
	var landings: Array[float] = []
	await stage.steps(3)
	hero.landed.connect(func(speed: float) -> void: landings.append(speed))
	Input.action_press(&"jump")
	var highest := await _highest(stage, hero, 200)
	expect_true(highest >= 1.4 and highest <= 1.55, "jump height %.3f m" % highest)
	expect_eq(landings.size(), 1, "one press, held down, gives one jump")
	expect_near(landings[0], 8.0, 0.3, "landing speed")
	stage.close()
	return true


## Over a real garden fence: from a run, and standing right against it.
func test_jump_over_a_fence() -> bool:
	var stage := _stage()
	stage.add_child(FENCE.instantiate())
	var running := stage.add_hero(Vector3(-4.7, 0.0, 6.0), -PI / 2.0)
	var standing := stage.add_hero(Vector3(-0.6, 0.0, 6.0), -PI / 2.0)
	await stage.steps(3)
	stage.hold([&"move_forward"])
	await stage.steps(75)
	expect_true(standing.position.x < -0.5, "the fence is solid")
	Input.action_press(&"jump")
	await stage.steps(120)
	for hero: Player in [running, standing]:
		var label := "running" if hero == running else "standing"
		expect_true(hero.position.x > 0.6, "%s, got to x = %.2f" % [label, hero.position.x])
		expect_near(hero.position.y, 0.0, 0.05, "%s, back on the ground" % label)
	stage.close()
	return true


## In the air speed stays, and the keys bend the jump only a little.
func test_air_control() -> bool:
	var stage := _stage()
	var hero := stage.add_hero(Vector3.ZERO)
	await stage.steps(3)
	stage.hold([&"move_forward", &"sprint"])
	await stage.steps(40)
	Input.action_press(&"jump")
	await stage.steps(5)
	stage.hold([])
	await stage.steps(30)
	expect_true(not hero.is_on_floor(), "still in the air")
	expect_near(stage.flat_speed(hero), 7.5, 0.05, "speed stays without keys")
	stage.hold([&"move_right"])
	await stage.steps(20)
	expect_true(hero.velocity.x > 0.5 and hero.velocity.x < 3.0, "bends a little")
	expect_true(hero.velocity.z < -4.0, "still goes forward")
	stage.close()
	return true


## A press works 0.08 s after the edge, and not 0.15 s after it.
func test_late_jump() -> bool:
	for pair: Array in [[10, true], [18, false]]:
		var stage := _stage()
		stage.add_box(Vector3(0.0, EDGE_HEIGHT, 5.0), Vector3(10.0, 0.5, 10.0))
		var hero := stage.add_hero(Vector3(0.0, EDGE_HEIGHT, 1.0))
		await stage.steps(3)
		stage.hold([&"move_forward"])
		while hero.is_on_floor():
			await stage.steps(1)
		# Godot shows a press made by code one step later.
		await stage.steps(pair[0] - 2)
		Input.action_press(&"jump")
		await stage.steps(2)
		expect_eq(hero.velocity.y > 0.0, pair[1], "press %d steps after the edge" % pair[0])
		await stage.steps(12)
		Input.action_release(&"jump")
		Input.action_press(&"jump")
		await stage.steps(2)
		expect_true(hero.velocity.y < 8.0 - 0.5, "no second jump in the air")
		stage.close()
	return true


## A press 0.1 s before landing works, and 0.2 s before does not.
func test_early_jump() -> bool:
	var fall_steps := await _drop(-1)
	expect_true(fall_steps > 30, "a long enough fall")
	expect_eq(await _drop(fall_steps - 12), 1, "a press 0.1 s before landing jumps")
	expect_eq(await _drop(fall_steps - 24), 0, "a press 0.2 s before landing is too early")
	return true


## Falling out of the world puts the hero back, standing still.
func test_return_to_start() -> bool:
	var stage := _stage()
	var hero := stage.add_hero(Vector3(3.0, 0.0, 4.0), PI / 3.0)
	await stage.steps(3)
	var yaws: Array[float] = []
	hero.teleported.connect(func(yaw: float) -> void: yaws.append(yaw))
	stage.hold([&"move_forward"])
	await stage.steps(20)
	hero.place_at(Transform3D(Basis.IDENTITY, Vector3(50.0, -21.0, 50.0)))
	await stage.steps(1)
	expect_eq(hero.position, Vector3(3.0, 0.0, 4.0), "back at the start")
	expect_eq(hero.velocity, Vector3.ZERO, "standing still")
	expect_eq(yaws.size(), 2, "both moves are told")
	expect_near(yaws[-1], PI / 3.0, 0.001, "faces as at the start")
	await hero.get_tree().process_frame
	var drawn := hero.get_global_transform_interpolated().origin
	expect_true(drawn.distance_to(hero.position) < 0.2, "drawn at the start, no streak")
	var before := hero.position
	hero.place_at(Transform3D(Basis.IDENTITY, Vector3(NAN, 0.0, 0.0)))
	expect_eq(hero.position, before, "a place that is not finite is refused")
	stage.close()
	return true


## Broken data or no camera: placed at the start, and nothing moves.
func test_broken_setup() -> bool:
	var stage := _stage()
	var start := Transform3D(Basis(Vector3.UP, 1.0), Vector3(2.0, 0.0, 2.0))
	var broken := HeroMoveData.new()
	for pair: Array in [
		[broken, true], [null, true], [load("res://features/player/hero_move.tres"), false]
	]:
		var hero := stage.add_idle_hero()
		hero.data = pair[0]
		var view := hero.get_parent().get_node("View") as Camera3D
		expect_true(not hero.setup(view if pair[1] else null, start), "setup refuses")
		hero.set_control(true)
		stage.hold([&"move_forward", &"jump"])
		await stage.steps(10)
		expect_eq(hero.position, start.origin, "stays at the start")
		expect_near((hero.get_node("Hero") as Node3D).rotation.y, 1.0, 0.001, "faces as asked")
	stage.close()
	return true


## Drops a hero from 1.5 m and presses jump after `press_after` steps. Returns the
## steps until landing without a press, else the number of jumps.
func _drop(press_after: int) -> int:
	var stage := _stage()
	var hero := stage.add_hero(Vector3(0.0, 1.5, 0.0))
	var landings: Array[float] = []
	hero.landed.connect(func(speed: float) -> void: landings.append(speed))
	var count := 0
	while landings.is_empty():
		if count == press_after:
			Input.action_press(&"jump")
		await stage.steps(1)
		count += 1
	await stage.steps(3)
	var jumps := 1 if hero.velocity.y > 0.0 else 0
	stage.close()
	return count if press_after < 0 else jumps


func _highest(stage: WalkStage, hero: Player, steps: int) -> float:
	var highest := 0.0
	for step in steps:
		await stage.steps(1)
		highest = maxf(highest, hero.position.y)
	return highest


func _stage() -> WalkStage:
	var stage := WalkStage.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(stage)
	stage.add_box(Vector3.ZERO, Vector3(200.0, 1.0, 200.0))
	return stage

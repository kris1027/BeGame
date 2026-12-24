extends "res://tests/test_case.gd"
## Who has the mouse, alone and in the real main scene (spec 0004 AC-1, AC-11).

const MAIN := preload("res://main/main.tscn")


## Counts the clicks that nothing after it in the tree used up.
class ClickCounter:
	extends Node
	var clicks := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			clicks += 1


## Esc frees, a click takes back and is used up, leaving the window frees.
func test_free_and_capture() -> bool:
	var root := (Engine.get_main_loop() as SceneTree).root
	var mouse := MouseCapture.new()
	var states: Array[bool] = []
	mouse.captured_changed.connect(func(captured: bool) -> void: states.append(captured))
	var counter := ClickCounter.new()
	root.add_child(counter)
	root.add_child(mouse)
	mouse.start()
	expect_eq(states, [true] as Array[bool], "start takes the mouse")
	_click(root)
	expect_eq(counter.clicks, 1, "a click while playing goes on to the game")
	_press_escape(root)
	expect_eq(states[-1], false, "Esc frees")
	_press_escape(root)
	expect_eq(states.size(), 2, "Esc while free changes nothing")
	_click(root, MOUSE_BUTTON_WHEEL_UP)
	expect_eq(states.size(), 2, "the wheel is not a click")
	_click(root)
	expect_eq(states[-1], true, "a click takes it back")
	# One more than before is the wheel.
	expect_eq(counter.clicks, 2, "and that click does nothing else")
	mouse.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect_eq(states[-1], false, "leaving the window frees")
	expect_eq(states.size(), 4, "every change is told once")
	mouse.free()
	counter.free()
	return true


## The game starts at (0, 0, 8) with the camera behind the hero, and the keys only
## work while the mouse is captured.
func test_main_scene() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN.instantiate()
	tree.root.add_child(main)
	var hero := main.get_node("Player") as Player
	var camera := main.get_node("FollowCamera") as FollowCamera
	var start := (main.get_node("StarterBlocks") as StarterBlocks).get_player_start()
	expect_eq(Vector2(start.origin.x, start.origin.z), Vector2(0.0, 8.0), "start on Do Wilgi")
	expect_true((-start.basis.z).is_equal_approx(Vector3.FORWARD), "looking north")
	expect_eq(hero.position, start.origin, "start point")
	expect_true(camera.current, "the follow camera is in use")
	expect_near(camera.position.z, 8.0 + 3.6 * cos(deg_to_rad(10.0)), 0.05, "camera behind")
	expect_near(camera.position.x, 0.35, 0.05, "camera a little to the right")
	Input.action_press(&"move_forward")
	await _steps(30)
	expect_true(hero.position.z < 7.5, "W runs away from the camera")
	_press_escape(tree.root)
	await _steps(30)
	expect_near(hero.velocity.length(), 0.0, 0.01, "Esc stops the hero")
	_click(tree.root)
	await _steps(30)
	expect_near(hero.velocity.length(), 5.0, 0.05, "a click gives control back")
	Input.action_release(&"move_forward")
	main.free()
	return true


## The flying camera takes keys, Esc and clicks away, and gives the view back.
func test_flying_camera() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN.instantiate()
	tree.root.add_child(main)
	var hero := main.get_node("Player") as Player
	var camera := main.get_node("FollowCamera") as FollowCamera
	await _steps(5)
	_press_key(tree.root, KEY_F4)
	expect_true(not camera.current, "F4 flies")
	Input.action_press(&"move_forward")
	await _steps(30)
	expect_near(hero.position.z, 8.0, 0.01, "the hero stays while flying")
	_press_escape(tree.root)
	_press_key(tree.root, KEY_F4)
	expect_true(camera.current, "F4 again follows the hero")
	await _steps(30)
	expect_true(hero.position.z < 7.5, "Esc while flying did not take control away")
	Input.action_release(&"move_forward")
	main.free()
	return true


func _steps(count: int) -> void:
	for step in count:
		await (Engine.get_main_loop() as SceneTree).physics_frame


func _press_escape(viewport: Viewport) -> void:
	_press_key(viewport, KEY_ESCAPE)


func _press_key(viewport: Viewport, keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	viewport.push_input(key)


func _click(viewport: Viewport, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	viewport.push_input(click)

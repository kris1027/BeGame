extends RefCounted
## The real game for tests: the main scene in the tree, and the parts the tests ask for.

const MainStage := preload("res://tests/support/main_stage.gd")
const MAIN := preload("res://main/main.tscn")

var main: Node
var hero: Player
var camera: FollowCamera
var fleet: CarFleet
var swap: CarSwap


## Starts the game and waits until it runs. End with `close()`. With `feel` the cars
## use that instead of the shipped file.
static func open(feel: CarFeelData = null) -> MainStage:
	var game := MainStage.new()
	game.main = MAIN.instantiate()
	game.hero = game.main.get_node("Player") as Player
	game.camera = game.main.get_node("FollowCamera") as FollowCamera
	game.fleet = game.main.get_node("CarFleet") as CarFleet
	game.swap = game.main.get_node("CarSwap") as CarSwap
	if feel != null:
		game.fleet.feel = feel
	(Engine.get_main_loop() as SceneTree).root.add_child(game.main)
	await game.steps(5)
	return game


## What the player did so far.
func stats() -> ProgressStats:
	return (main.get("progress") as PlayerProgress).get_stats()


## A place `lift` metres above the ground, looking along -Z.
func above_ground(x: float, z: float, lift: float = 0.3) -> Transform3D:
	var ground := GroundRay.height_at(hero.get_world_3d(), Vector3(x, 0.0, z))
	return Transform3D(Basis.IDENTITY, Vector3(x, ground + lift, z))


## Waits until `count` physics steps are done.
func steps(count: int) -> void:
	for step in count:
		await (Engine.get_main_loop() as SceneTree).physics_frame


## Presses a key once.
func press(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	(Engine.get_main_loop() as SceneTree).root.push_input(key)


## Ends the game.
func close() -> void:
	main.free()

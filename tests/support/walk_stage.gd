extends Node3D
## A place to walk in for tests. Every hero gets a camera in a viewport of their
## own, so many of them move at once from the same keys, each in the direction
## their camera looks. Heroes pass through each other.
##
## Counts physics steps instead of seconds, so a slow machine changes nothing.

const WalkStage := preload("res://tests/support/walk_stage.gd")
const PLAYER_SCENE := preload("res://features/player/player.tscn")
const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"jump", &"sprint", &"walk"
]


## Puts a new stage with flat ground in the tree. End with `close()`.
static func open() -> WalkStage:
	var stage := open_on(null)
	stage.add_box(Vector3.ZERO, Vector3(200.0, 1.0, 200.0))
	return stage


## Puts a new stage in the tree that has `place` to walk on instead.
static func open_on(place: Node3D) -> WalkStage:
	var stage := WalkStage.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(stage)
	if place != null:
		stage.add_child(place)
	return stage


## Adds a solid box and returns its body. `top` is the middle of its upper side.
func add_box(top: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	var body := StaticBody3D.new()
	body.add_child(shape)
	body.position = top - Vector3(0.0, size.y / 2.0, 0.0)
	add_child(body)
	return body


## Adds a hero at `place` who may move, with a camera that looks along `yaw`.
func add_hero(place: Vector3, yaw: float = 0.0) -> Player:
	var player := add_idle_hero()
	var view := player.get_parent().get_node("View") as Camera3D
	view.rotation.y = yaw
	player.setup(view, Transform3D(Basis(Vector3.UP, yaw), place))
	player.set_control(true)
	return player


## Adds a hero that `setup()` was not called on, beside a camera called `View`.
func add_idle_hero() -> Player:
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var view := Camera3D.new()
	view.name = "View"
	viewport.add_child(view)
	view.make_current()
	var player := PLAYER_SCENE.instantiate() as Player
	viewport.add_child(player)
	return player


## Turns the camera of `player`, and with it the way the keys lead, to `yaw`.
static func turn_view(player: Player, yaw: float) -> void:
	(player.get_parent().get_node("View") as Camera3D).rotation.y = yaw


## Waits until `count` physics steps are done. The next step has not run yet, so
## keys changed after this count from that step on.
func steps(count: int) -> void:
	for step in count:
		await get_tree().physics_frame


## Holds exactly these keys and lets go of all others.
func hold(actions: Array[StringName]) -> void:
	for action in ACTIONS:
		if action in actions:
			Input.action_press(action)
		else:
			Input.action_release(action)


## Lets go of every key and takes the stage away at once. Freeing waits until the
## end of the frame, because `steps()` may still be running.
func close() -> void:
	hold([])
	get_parent().remove_child(self)
	queue_free()


## Speed over the ground, without up and down.
static func flat_speed(player: Player) -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()

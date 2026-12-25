class_name Player
extends CharacterBody3D
## The hero: turns the move keys into running, sprinting, walking and jumping.
##
## W, A, S and D follow the direction of the `view` camera. Only the `Hero` model
## turns, never the body. `main` gives control, moves the hero with `place_at()`
## and listens to the signals.

## The hero touched the ground, falling at `speed` metres per second.
signal landed(speed: float)
## The hero started or stopped sprinting.
signal sprinting_changed(sprinting: bool)
## The hero was put somewhere else and now faces `facing_yaw` (radians).
signal teleported(facing_yaw: float)

## Below this height the hero fell out of the world.
const LOWEST_HEIGHT := -20.0

## All numbers for how the hero moves.
@export var data: HeroMoveData

var _view: Camera3D
var _start := Transform3D.IDENTITY
var _jump_timer: JumpTimer
var _has_control := false
var _is_sprinting := false
## Walk, run or sprint speed. Chosen on the ground and kept in the air.
var _chosen_speed := 0.0
var _facing_yaw := 0.0
var _meshes: Array[MeshInstance3D] = []
var _own_layer := 0

@onready var _hero: Node3D = $Hero
@onready var _animation_player: AnimationPlayer = $Hero/Model/AnimationPlayer
@onready var _animation: HeroAnimation = $HeroAnimation


func _ready() -> void:
	_meshes.assign(_hero.find_children("*", "MeshInstance3D", true, false))
	_own_layer = collision_layer
	set_physics_process(false)


## Puts the hero at `start` and turns movement on. The move keys follow `view`.
## Returns `false` and logs when `view` or the data is broken. The hero then
## stands still at `start`.
func setup(view: Camera3D, start: Transform3D) -> bool:
	place_at(start)
	if view == null:
		push_error("Player.setup: view is missing")
		return false
	if data == null:
		push_error("Player.setup: the hero_move data file is missing or does not load")
		return false
	var problems := data.validate()
	if not problems.is_empty():
		push_error("Player.setup: %s: %s" % [data.resource_path, "; ".join(problems)])
		return false
	_view = view
	_start = start
	_chosen_speed = data.run_speed
	_jump_timer = JumpTimer.new(data.late_jump_time, data.early_jump_time)
	_animation.setup(_animation_player, data)
	set_physics_process(true)
	return true


## Turns the keys on or off. Without control the hero slows down and stops.
func set_control(enabled: bool) -> void:
	_has_control = enabled


## Moves the hero to `place`, standing still and facing its -Z.
func place_at(place: Transform3D) -> void:
	if not place.is_finite():
		push_error("Player.place_at: %s is not a real place" % place)
		return
	global_position = place.origin
	_facing_yaw = place.basis.get_euler().y
	_hero.rotation.y = _facing_yaw
	velocity = Vector3.ZERO
	if _jump_timer != null:
		_jump_timer.clear()
	reset_physics_interpolation()
	teleported.emit(_facing_yaw)


## Draws only the hero's shadow, or the whole hero again.
func set_shadow_only(enabled: bool) -> void:
	for mesh in _meshes:
		mesh.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)


## Takes the hero out of the world while they sit in a car, or puts them back.
func set_in_car(enabled: bool) -> void:
	visible = not enabled
	collision_layer = 0 if enabled else _own_layer
	velocity = Vector3.ZERO
	_set_sprinting(false)
	# Without a good `setup()` the hero never moves.
	set_physics_process(not enabled and _view != null)


func _physics_process(delta: float) -> void:
	if global_position.y < LOWEST_HEIGHT:
		push_error("Player: fell out of the world at %s, back to the start" % global_position)
		place_at(_start)
		return
	# The flying debug camera takes the keys away by being the current one.
	var is_controlled := _has_control and _view.current
	var direction := _wanted_direction() if is_controlled else Vector3.ZERO
	var was_on_floor := is_on_floor()
	if was_on_floor:
		_chosen_speed = _speed_for_keys() if is_controlled else data.run_speed
	_change_flat_velocity(direction, was_on_floor, delta)
	var jumped := _change_height_velocity(is_controlled, was_on_floor, delta)
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		landed.emit(fall_speed)
	_turn(direction, delta)
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	_set_sprinting(
		(
			_chosen_speed == data.sprint_speed
			and not direction.is_zero_approx()
			and flat_speed > data.run_speed
		)
	)
	_animation.update(delta, flat_speed, is_on_floor(), jumped)


## Where the keys point in the world, at most 1 long.
func _wanted_direction() -> Vector3:
	var keys := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return Vector3(keys.x, 0.0, keys.y).rotated(Vector3.UP, _view.global_rotation.y)


func _speed_for_keys() -> float:
	if Input.is_action_pressed(&"sprint"):
		return data.sprint_speed
	if Input.is_action_pressed(&"walk"):
		return data.walk_speed
	return data.run_speed


func _change_flat_velocity(direction: Vector3, on_floor: bool, delta: float) -> void:
	# With no key held in the air the hero keeps their speed.
	if not on_floor and direction.is_zero_approx():
		return
	var acceleration := data.ground_acceleration if on_floor else data.air_acceleration
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * _chosen_speed, acceleration * delta)
	velocity.x = flat.x
	velocity.z = flat.z


## Jumps or falls. Returns `true` on the step of a jump.
func _change_height_velocity(is_controlled: bool, on_floor: bool, delta: float) -> bool:
	if not is_controlled:
		_jump_timer.clear()
	elif Input.is_action_just_pressed(&"jump"):
		_jump_timer.press()
	if _jump_timer.step(delta, on_floor):
		velocity.y = data.jump_speed
		return true
	if not on_floor:
		velocity.y -= data.gravity * delta
	return false


func _turn(direction: Vector3, delta: float) -> void:
	if not direction.is_zero_approx():
		_facing_yaw = atan2(-direction.x, -direction.z)
	_hero.rotation.y = rotate_toward(
		_hero.rotation.y, _facing_yaw, deg_to_rad(data.turn_speed) * delta
	)


func _set_sprinting(sprinting: bool) -> void:
	if sprinting != _is_sprinting:
		_is_sprinting = sprinting
		sprinting_changed.emit(sprinting)

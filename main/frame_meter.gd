class_name FrameMeter
extends Node
## Measures how fast the game draws, prints the result and quits. `main` adds it
## only when the game is started with `-- --measure`:
##   <game> --disable-vsync --resolution 1920x1080 -- --measure
## It measures at the start, or where `--measure-at=x,z,yaw` puts the hero first.

## The word after `--` that turns the meter on.
const ARGUMENT := "--measure"
## Says where to measure: x and z in metres, and the way to look in degrees.
const PLACE_ARGUMENT := "--measure-at="
## A ray from here to there finds the ground.
const HIGHEST := 60.0
const LOWEST := -20.0
## Frames skipped first, while the game still loads and warms up.
const WARM_UP_FRAMES := 120
const MEASURED_FRAMES := 600

var _frame := 0
var _started_usec := 0
var _draw_commands := 0
var _player: Player
## x, z and yaw. Empty to measure at the start.
var _place := PackedFloat64Array()


## Reads where to put `player` first from the command line.
func setup(player: Player) -> void:
	_player = player
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with(PLACE_ARGUMENT):
			continue
		_place = argument.trim_prefix(PLACE_ARGUMENT).split_floats(",")
		if _place.size() != 3:
			push_error("FrameMeter: %s needs x,z,yaw, measuring at the start" % argument)
			_place.clear()


## Moves the hero in the first physics step, when the ground is solid.
func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	if _place.is_empty():
		return
	var above := Vector3(_place[0], HIGHEST, _place[1])
	var below := Vector3(_place[0], LOWEST, _place[1])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(above, below, PhysicsLayers.WORLD)
	)
	if hit.is_empty():
		push_error("FrameMeter: no ground at %s, measuring at the start" % above)
		return
	var turn := Basis(Vector3.UP, deg_to_rad(_place[2]))
	_player.place_at(Transform3D(turn, hit["position"] + Vector3.UP * 0.02))


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == WARM_UP_FRAMES:
		_started_usec = Time.get_ticks_usec()
	elif _frame > WARM_UP_FRAMES:
		_draw_commands += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if _frame == WARM_UP_FRAMES + MEASURED_FRAMES:
		_report()
		get_tree().quit()


func _report() -> void:
	var elapsed_ms := (Time.get_ticks_usec() - _started_usec) / 1000.0
	var size := DisplayServer.window_get_size()
	print(
		(
			"FrameMeter: %d x %d, %.2f ms per frame, %d draw commands"
			% [
				size.x,
				size.y,
				elapsed_ms / MEASURED_FRAMES,
				roundi(float(_draw_commands) / MEASURED_FRAMES),
			]
		)
	)

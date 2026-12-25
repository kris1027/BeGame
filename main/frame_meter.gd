class_name FrameMeter
extends Node
## Measures how fast the game draws, prints the result and quits. `main` adds it
## only when the game is started with `-- --measure`:
##   <game> --disable-vsync --resolution 1920x1080 -- --measure
## It measures at the start, or where `--measure-at=x,z,yaw` puts the hero first.
## `-- --measure-drive=zakopianska` or `=wilgi` measures a drive by `TestDrive`.

## The word after `--` that turns the meter on.
const ARGUMENT := "--measure"
## Says where to measure: x and z in metres, and the way to look in degrees.
const PLACE_ARGUMENT := "--measure-at="
## Turns the meter on for a drive, with the name of its route.
const DRIVE_ARGUMENT := "--measure-drive="
## A ray from here to there finds the ground.
const HIGHEST := 60.0
const LOWEST := -20.0
## Frames skipped first, while the game still loads and warms up.
const WARM_UP_FRAMES := 120
const MEASURED_FRAMES := 600
## A drive is measured for so long instead, to see most of its route.
const DRIVE_USEC := 10_000_000

var _frame := 0
var _started_usec := 0
var _last_usec := 0
var _slowest_usec := 0
var _draw_commands := 0
var _player: Player
var _fleet: CarFleet
var _swap: CarSwap
## x, z and yaw. Empty to measure at the start.
var _place := PackedFloat64Array()
## Empty to measure standing still.
var _route := ""


## Whether the command line asks for a measurement.
static func is_wanted() -> bool:
	for argument in OS.get_cmdline_user_args():
		if argument == ARGUMENT or argument.begins_with(DRIVE_ARGUMENT):
			return true
	return false


## Reads from the command line where to put `player` first, or which route to drive
## with a car of `fleet`, taken through `swap`.
func setup(player: Player, fleet: CarFleet, swap: CarSwap) -> void:
	_player = player
	_fleet = fleet
	_swap = swap
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(DRIVE_ARGUMENT):
			_route = argument.trim_prefix(DRIVE_ARGUMENT)
		if not argument.begins_with(PLACE_ARGUMENT):
			continue
		_place = argument.trim_prefix(PLACE_ARGUMENT).split_floats(",")
		if _place.size() != 3:
			push_error("FrameMeter: %s needs x,z,yaw, measuring at the start" % argument)
			_place.clear()


## Moves the hero, or starts the drive, in the first physics step, when the ground
## is solid.
func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	if not _route.is_empty():
		var drive := TestDrive.new()
		add_child(drive)
		if not drive.start(_route, _fleet, _swap):
			get_tree().quit(1)
		return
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
	var now := Time.get_ticks_usec()
	if _frame == WARM_UP_FRAMES:
		_started_usec = now
	elif _frame > WARM_UP_FRAMES:
		_draw_commands += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_slowest_usec = maxi(_slowest_usec, now - _last_usec)
		if _is_done(now):
			_report(now)
			get_tree().quit()
			set_process(false)
	_last_usec = now


func _is_done(now: int) -> bool:
	if _route.is_empty():
		return _frame == WARM_UP_FRAMES + MEASURED_FRAMES
	return now - _started_usec >= DRIVE_USEC


func _report(now: int) -> void:
	var frames := _frame - WARM_UP_FRAMES
	var size := DisplayServer.window_get_size()
	print(
		(
			"FrameMeter: %d x %d, %.2f ms per frame, slowest %.2f ms, %d draw commands"
			% [
				size.x,
				size.y,
				(now - _started_usec) / 1000.0 / frames,
				_slowest_usec / 1000.0,
				roundi(float(_draw_commands) / frames),
			]
		)
	)

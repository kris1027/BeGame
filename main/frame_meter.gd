class_name FrameMeter
extends Node
## Measures how fast the game draws, prints the result and quits. `main` adds it
## only when the game is started with `-- --measure`:
##   <game> --disable-vsync --resolution 1920x1080 -- --measure

## The word after `--` that turns the meter on.
const ARGUMENT := "--measure"
## Frames skipped first, while the game still loads and warms up.
const WARM_UP_FRAMES := 120
const MEASURED_FRAMES := 600

var _frame := 0
var _started_usec := 0
var _draw_commands := 0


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

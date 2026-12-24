class_name MouseCapture
extends Node
## Decides whether the game has the mouse. Esc or leaving the window frees it, a
## click takes it back. `main` turns the hero and the camera off while it is free.

## The game took the mouse, or gave it back.
signal captured_changed(captured: bool)

## The wheel does not count as a click.
const CLICKS: Array[MouseButton] = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]

## Kept here because a run without a window may not change `Input.mouse_mode`.
var _is_captured := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_set_captured(false)


func _unhandled_input(event: InputEvent) -> void:
	if _is_captured:
		if event.is_action_pressed(&"free_mouse"):
			_set_captured(false)
			get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in CLICKS:
		_set_captured(true)
		get_viewport().set_input_as_handled()


## Takes the mouse at the start of the game.
func start() -> void:
	_set_captured(true)


func _set_captured(captured: bool) -> void:
	# Always set, because the flying debug camera may have taken the mouse itself.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	if captured != _is_captured:
		_is_captured = captured
		captured_changed.emit(captured)

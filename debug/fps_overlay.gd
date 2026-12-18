extends CanvasLayer
## Frame rate display for debug builds. F3 shows or hides it.
## Loaded only by main/main.gd, and only when OS.is_debug_build() is true.

const TOGGLE_ACTION := &"debug_toggle_fps"
const REFRESH_SECONDS := 0.25

var _since_refresh := 0.0

@onready var _label: Label = $Label


func _ready() -> void:
	# The action lives here, not in project.godot, so debug keys never ship.
	if not InputMap.has_action(TOGGLE_ACTION):
		InputMap.add_action(TOGGLE_ACTION)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F3
		InputMap.action_add_event(TOGGLE_ACTION, key)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_since_refresh += delta
	if _since_refresh >= REFRESH_SECONDS:
		_since_refresh = 0.0
		_refresh()


func _refresh() -> void:
	var fps := Engine.get_frames_per_second()
	var drawn := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_label.text = "FPS %d\ndrawn %d\nobjects %d" % [fps, drawn, objects]

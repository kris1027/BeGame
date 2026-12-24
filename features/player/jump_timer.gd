class_name JumpTimer
extends RefCounted
## Forgives jump presses that come a little late or a little early. A jump still
## works shortly after leaving an edge, and a press just before landing is
## remembered. One press gives one jump.

var _late_time: float
var _early_time: float
var _late_left := 0.0
var _early_left := 0.0


func _init(late_time: float, early_time: float) -> void:
	_late_time = late_time
	_early_time = early_time


## Remembers a press.
func press() -> void:
	_early_left = _early_time


## Call once per physics step. Returns `true` when the hero must jump now, and
## then forgets both the press and the floor.
func step(delta: float, on_floor: bool) -> bool:
	if on_floor:
		_late_left = _late_time
	if _early_left > 0.0 and _late_left > 0.0:
		clear()
		return true
	_early_left -= delta
	_late_left -= delta
	return false


## Forgets everything.
func clear() -> void:
	_early_left = 0.0
	_late_left = 0.0

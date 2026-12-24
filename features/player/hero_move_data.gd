class_name HeroMoveData
extends Resource
## Every number behind how the hero moves. `Player` reads it from
## `hero_move.tres`, so you tune the feel there and never in code.
##
## Numbers default to 0, so one left out of the file fails `validate()`.

const MAX_JUMP_WINDOW := 0.5

@export_group("Speed")
## Speed while the walk key is held.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m/s") var walk_speed: float = 0.0
## Normal speed.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m/s") var run_speed: float = 0.0
## Speed while the sprint key is held.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m/s") var sprint_speed: float = 0.0
## Used on the ground to speed up, slow down and change direction.
@export_range(0.1, 200.0, 0.1, "or_greater", "suffix:m/s²") var ground_acceleration: float = 0.0
## The same in the air. With no key held in the air, speed stays as it is.
@export_range(0.1, 200.0, 0.1, "or_greater", "suffix:m/s²") var air_acceleration: float = 0.0
## How fast the model turns to where the hero moves.
@export_range(1.0, 2000.0, 1.0, "or_greater", "suffix:°/s") var turn_speed: float = 0.0

@export_group("Jump")
## Upward speed at the start of a jump.
@export_range(0.1, 30.0, 0.1, "or_greater", "suffix:m/s") var jump_speed: float = 0.0
## How fast the hero falls faster.
@export_range(0.1, 100.0, 0.1, "or_greater", "suffix:m/s²") var gravity: float = 0.0
## A jump still works this long after leaving an edge.
@export_range(0.01, 0.5, 0.01, "suffix:s") var late_jump_time: float = 0.0
## A press this long before landing still gives a jump.
@export_range(0.01, 0.5, 0.01, "suffix:s") var early_jump_time: float = 0.0

@export_group("Animation")
## Speed at which the feet of the walking clip do not slide.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m/s") var walk_clip_speed: float = 0.0
## Speed at which the feet of the running clip do not slide.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m/s") var run_clip_speed: float = 0.0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_positive(problems, walk_speed, "walk_speed")
	_check_faster(problems, run_speed, walk_speed, "run_speed", "walk_speed")
	_check_faster(problems, sprint_speed, run_speed, "sprint_speed", "run_speed")
	DataRules.check_positive(problems, ground_acceleration, "ground_acceleration")
	DataRules.check_positive(problems, air_acceleration, "air_acceleration")
	DataRules.check_positive(problems, turn_speed, "turn_speed")
	DataRules.check_positive(problems, jump_speed, "jump_speed")
	DataRules.check_positive(problems, gravity, "gravity")
	_check_jump_window(problems, late_jump_time, "late_jump_time")
	_check_jump_window(problems, early_jump_time, "early_jump_time")
	DataRules.check_positive(problems, walk_clip_speed, "walk_clip_speed")
	DataRules.check_positive(problems, run_clip_speed, "run_clip_speed")
	return problems


## One problem at most: a speed that is not above 0 is not compared as well, and
## an endless `slower` has its own problem already.
func _check_faster(
	problems: PackedStringArray, value: float, slower: float, field: String, slower_field: String
) -> void:
	var count := problems.size()
	DataRules.check_positive(problems, value, field)
	if problems.size() == count and is_finite(slower) and value <= slower:
		problems.append("%s must be above %s (%s), got %s" % [field, slower_field, slower, value])


func _check_jump_window(problems: PackedStringArray, value: float, field: String) -> void:
	if not is_finite(value) or value <= 0.0 or value > MAX_JUMP_WINDOW:
		problems.append(
			"%s must be above 0 and at most %s, got %s" % [field, MAX_JUMP_WINDOW, value]
		)

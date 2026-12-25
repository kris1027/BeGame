class_name FollowCameraData
extends Resource
## Every number behind how the follow camera feels. `FollowCamera` reads it from
## `follow_camera.tres` on foot and gets another file while driving, so you tune
## the feel there and never in code.
##
## Numbers default to 0, so one left out of the file fails `validate()`. Where 0
## is a good value the default is `NAN` instead.

const PITCH_LIMIT := 89.0
const VIEW_ANGLES := Vector2(30.0, 110.0)

@export_group("Place")
## How far behind the hero the camera stands.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:m") var distance: float = 0.0
## How far to the right of the hero it stands. Below 0 is left.
@export_range(-2.0, 2.0, 0.05, "or_less", "or_greater", "suffix:m") var side_offset: float = NAN
## Height above the feet that the camera turns around.
@export_range(0.1, 5.0, 0.05, "or_greater", "suffix:m") var pivot_height: float = 0.0
## How fast the camera follows up and down. Lower smooths kerbs more.
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:/s") var height_rate: float = 0.0
## How fast the camera eases back out after a wall.
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:/s") var return_rate: float = 0.0
## Closer than this only the hero's shadow is drawn.
@export_range(0.1, 5.0, 0.05, "or_greater", "suffix:m") var hide_distance: float = 0.0

@export_group("Look")
## Furthest the camera looks down. Below 0 is down.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var min_pitch: float = 0.0
## Furthest the camera looks up.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var max_pitch: float = 0.0
## Where it looks at the start.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var start_pitch: float = 0.0
## Mouse speed.
@export_range(0.01, 1.0, 0.01, "or_greater", "suffix:°/px") var mouse_degrees_per_pixel: float = 0.0
## Moving the mouse up looks down.
@export var invert_y: bool = false

@export_group("Drift")
## Time without mouse movement before the camera drifts behind the hero.
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:s") var drift_delay: float = NAN
## Fastest drift. 0 turns drift off.
@export_range(0.0, 360.0, 1.0, "or_greater", "suffix:°/s") var drift_speed: float = NAN

## For a car: settles behind the target in every direction, up and down too, even
## when it drives toward the camera.
@export var settles_behind: bool = false

@export_group("View angle")
## Normal view angle, from top to bottom.
@export_range(30.0, 110.0, 1.0, "suffix:°") var view_angle: float = 0.0
## The wider one in a rush: sprinting, or a car at its top speed.
@export_range(30.0, 110.0, 1.0, "suffix:°") var rush_view_angle: float = 0.0
## How fast it changes between the two.
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:/s") var view_angle_rate: float = 0.0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_positive(problems, distance, "distance")
	if not is_finite(side_offset):
		problems.append("side_offset must be a number, got %s" % side_offset)
	DataRules.check_positive(problems, pivot_height, "pivot_height")
	DataRules.check_positive(problems, height_rate, "height_rate")
	DataRules.check_positive(problems, return_rate, "return_rate")
	_check_hide_distance(problems)
	_check_pitches(problems)
	DataRules.check_positive(problems, mouse_degrees_per_pixel, "mouse_degrees_per_pixel")
	DataRules.check_not_negative(problems, drift_delay, "drift_delay")
	DataRules.check_not_negative(problems, drift_speed, "drift_speed")
	_check_view_angles(problems)
	DataRules.check_positive(problems, view_angle_rate, "view_angle_rate")
	return problems


## One problem at most: broken numbers are not compared as well.
func _check_hide_distance(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_positive(problems, hide_distance, "hide_distance")
	if problems.size() == count and hide_distance >= distance and distance > 0.0:
		problems.append(
			"hide_distance must be below distance (%s), got %s" % [distance, hide_distance]
		)


func _check_pitches(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_between(problems, min_pitch, -PITCH_LIMIT, PITCH_LIMIT, "min_pitch")
	DataRules.check_between(problems, max_pitch, -PITCH_LIMIT, PITCH_LIMIT, "max_pitch")
	if problems.size() > count:
		return
	if min_pitch >= max_pitch:
		problems.append("min_pitch must be below max_pitch (%s), got %s" % [max_pitch, min_pitch])
	else:
		DataRules.check_between(problems, start_pitch, min_pitch, max_pitch, "start_pitch")


func _check_view_angles(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_between(problems, view_angle, VIEW_ANGLES.x, VIEW_ANGLES.y, "view_angle")
	if problems.size() == count:
		DataRules.check_between(
			problems, rush_view_angle, view_angle, VIEW_ANGLES.y, "rush_view_angle"
		)

class_name StreetData
extends Resource
## One street of a `StreetPlan`: the line along its middle, its widths and lamps.
## Later the traffic follows the same line.

const WIDTH := Vector2(3.0, 15.0)
const BEND_RADIUS := Vector2(0.0, 60.0)
const PAVEMENT := Vector2(0.0, 5.0)
## How many straight pieces make one bend.
const BEND_STEPS := 8

## Unique name inside the plan.
@export var id: StringName = &""
## The name on signs and on the HUD. Empty for a piece the HUD never names.
@export var display_name: String = ""
## The middle of the street as (x, z), in the order that decides left and right.
@export var points: PackedVector2Array
## The road surface, without pavements.
@export var width_m: float = 0.0
## How far before and after a corner its bend starts.
@export var bend_radius_m: float = -1.0
## Width of the pavement on both sides. 0 for none.
@export var pavement_m: float = -1.0
## Whether kerbs are rounded where this street meets others.
@export var rounds_corners: bool = true
## Paints a dashed line along the middle.
@export var centre_dashes: bool = false
## From one lamp to the next. 0 for no lamps.
@export var lamp_spacing_m: float = -1.0
## How far the lamps stand from the middle, positive to the right.
@export var lamp_offset_m: float = 0.0


## The middle of the street with its bends rounded.
func line() -> StreetLine:
	return StreetLine.smoothed(points, bend_radius_m, BEND_STEPS)


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, id)
	DataRules.check_points(problems, points, 2, "points")
	for index in range(1, points.size()):
		if points[index].is_equal_approx(points[index - 1]):
			problems.append("points has the same place twice: %s" % points[index])
	DataRules.check_between(problems, width_m, WIDTH.x, WIDTH.y, "width_m")
	DataRules.check_between(problems, bend_radius_m, BEND_RADIUS.x, BEND_RADIUS.y, "bend_radius_m")
	DataRules.check_between(problems, pavement_m, PAVEMENT.x, PAVEMENT.y, "pavement_m")
	if lamp_spacing_m != 0.0:
		DataRules.check_positive(problems, lamp_spacing_m, "lamp_spacing_m")
		# A broken width has its own problem already.
		if width_m <= WIDTH.y and not absf(lamp_offset_m) > width_m / 2.0:
			problems.append("lamp_offset_m %s puts the lamps on the road" % lamp_offset_m)
	return problems

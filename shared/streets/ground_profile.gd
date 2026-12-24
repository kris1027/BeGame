class_name GroundProfile
extends Resource
## The height of the ground along one line from west to east.

## Where the line lies, north is negative.
@export var z: float = NAN
## Heights as (x, height), from west to east.
@export var points: PackedVector2Array


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_number(problems, z, "z")
	DataRules.check_points(problems, points, 2, "points")
	for index in range(1, points.size()):
		if points[index].x <= points[index - 1].x:
			problems.append("points must go from west to east, see x = %s" % points[index].x)
	return problems

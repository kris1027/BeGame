class_name GroundMound
extends Resource
## A round heap of earth to run and drive over.

## The middle as (x, z).
@export var centre: Vector2 = Vector2.INF
## From the middle to where the ground is flat again.
@export var radius_m: float = 0.0
## Height of the top above the ground around it.
@export var height_m: float = 0.0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_points(problems, PackedVector2Array([centre]), 1, "centre")
	DataRules.check_positive(problems, radius_m, "radius_m")
	DataRules.check_positive(problems, height_m, "height_m")
	return problems

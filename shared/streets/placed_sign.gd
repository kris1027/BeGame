class_name PlacedSign
extends Resource
## One street sign. It shows the name of its street.

## The id of the street.
@export var street: StringName = &""
## Its post as (x, z).
@export var position: Vector2 = Vector2.INF
## Turn in degrees. At 0 the text faces south (+Z).
@export var yaw: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, street)
	DataRules.check_points(problems, PackedVector2Array([position]), 1, "position")
	DataRules.check_number(problems, yaw, "yaw")
	return problems

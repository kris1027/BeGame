class_name PlacedBuilding
extends Resource
## One building that stands on its own, away from the house rows.

## The id of the building, a file in `shared/buildings/data/`.
@export var building: StringName = &""
## The middle of its front as (x, z).
@export var position: Vector2 = Vector2.INF
## Turn in degrees. At 0 the front faces north (-Z).
@export var yaw: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, building)
	DataRules.check_points(problems, PackedVector2Array([position]), 1, "position")
	DataRules.check_number(problems, yaw, "yaw")
	return problems

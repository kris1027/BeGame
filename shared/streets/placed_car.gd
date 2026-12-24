class_name PlacedCar
extends Resource
## One parked car that does not stand on the drive of a house.

## The id of the car, it stands for `shared/props/parked_<id>.tscn`.
@export var car: StringName = &""
## Its middle as (x, z).
@export var position: Vector2 = Vector2.INF
## Turn in degrees. At 0 the nose points north (-Z).
@export var yaw: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, car)
	DataRules.check_points(problems, PackedVector2Array([position]), 1, "position")
	DataRules.check_number(problems, yaw, "yaw")
	return problems

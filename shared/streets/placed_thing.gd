class_name PlacedThing
extends Resource
## What everything placed by hand in a plan has: where it stands and which way it
## is turned. Used through `PlacedBuilding`, `PlacedCar` and `PlacedSign`.

## Where it stands, as (x, z). Each kind says which part of it that is.
@export var position: Vector2 = Vector2.INF
## Turn in degrees. Each kind says what faces where at 0.
@export var yaw: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_points(problems, PackedVector2Array([position]), 1, "position")
	DataRules.check_number(problems, yaw, "yaw")
	return problems

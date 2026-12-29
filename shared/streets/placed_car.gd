class_name PlacedCar
extends PlacedThing
## One parked car that does not stand on the drive of a house. `position` is its
## middle, and at yaw 0 the nose points north (-Z).

## The id of the car, it stands for `shared/data/vehicles/<id>.tres`.
@export var car: StringName = &""


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := super()
	DataRules.check_id(problems, car)
	return problems

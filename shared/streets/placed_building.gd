class_name PlacedBuilding
extends PlacedThing
## One building that stands on its own, away from the house rows. `position` is the
## middle of its front, and at yaw 0 the front faces north (-Z).

## The id of the building, a file in `shared/buildings/data/`.
@export var building: StringName = &""


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := super()
	DataRules.check_id(problems, building)
	return problems

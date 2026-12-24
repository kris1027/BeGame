class_name PlacedSign
extends PlacedThing
## One street sign. It shows the name of its street. `position` is its post, and at
## yaw 0 the text faces south (+Z).

## The id of the street.
@export var street: StringName = &""


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := super()
	DataRules.check_id(problems, street)
	return problems

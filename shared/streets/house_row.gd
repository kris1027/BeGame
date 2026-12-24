class_name HouseRow
extends Resource
## Buildings side by side along one street, each with its front to that street.
## With a fence every house also gets a drive, where a car may stand.

## A side of the street, seen along its points.
enum StreetSide { LEFT, RIGHT }

## The id of the street.
@export var street: StringName = &""
## The side they stand on.
@export var side: StreetSide = StreetSide.LEFT
## From the start of the street to the middle of the first plot.
@export var first_m: float = -1.0
## From the middle of one plot to the next.
@export var spacing_m: float = 0.0
## From the middle of the street to the fronts.
@export var setback_m: float = 0.0
## Building ids in the order of the street.
@export var buildings: Array[StringName] = []
## A name in `Palette.FENCES`. Empty for no fence and no drives.
@export var fence: StringName = &""
## Place in the row, counted from 0, to the id of the car on that drive.
@export var cars: Dictionary[int, StringName] = {}


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, street)
	if not StreetSide.values().has(side):
		problems.append("side %d is unknown" % side)
	if not (is_finite(first_m) and first_m >= 0.0):
		problems.append("first_m must be 0 or more, got %s" % first_m)
	DataRules.check_positive(problems, spacing_m, "spacing_m")
	DataRules.check_positive(problems, setback_m, "setback_m")
	if buildings.is_empty():
		problems.append("buildings must not be empty")
	for index in range(1, buildings.size()):
		if buildings[index] == buildings[index - 1]:
			problems.append("%s stands twice side by side, at %d" % [buildings[index], index])
	if fence != &"" and not Palette.FENCES.has(fence):
		problems.append('fence "%s" must be one of %s' % [fence, ", ".join(Palette.FENCES.keys())])
	for place in cars:
		if place < 0 or place >= buildings.size():
			problems.append("cars names place %d, the row has %d" % [place, buildings.size()])
		elif fence == &"":
			problems.append("cars needs a fence, only then there are drives")
	return problems

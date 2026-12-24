class_name GroundData
extends Resource
## The shape of the ground of a district, before the buildings make it flat under
## themselves. `GroundHeight` turns it into a height at any point.

## Height lines from north to south, all with the same number of points.
@export var profiles: Array[GroundProfile] = []
## The middle of the river as (x, z). Empty for no river.
@export var river: PackedVector2Array
## Heaps of earth.
@export var mounds: Array[GroundMound] = []
## The whole ground as x and z.
@export var size: Rect2


## The middle of the river as a line, or `null` without a river.
func river_line() -> StreetLine:
	return null if river.is_empty() else StreetLine.new(river)


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if profiles.size() < 2:
		problems.append("profiles needs at least 2, got %d" % profiles.size())
	if profiles.has(null) or mounds.has(null):
		problems.append("profiles and mounds must not have empty places")
		return problems
	for index in profiles.size():
		DataRules.add_part(problems, profiles[index].validate(), "profiles[%d]" % index)
		if index > 0:
			_check_pair(problems, index)
	if not river.is_empty():
		DataRules.check_points(problems, river, 2, "river")
	for index in mounds.size():
		DataRules.add_part(problems, mounds[index].validate(), "mounds[%d]" % index)
	if not size.is_finite() or not size.has_area():
		problems.append("size must have an area, got %s" % size)
	return problems


func _check_pair(problems: PackedStringArray, index: int) -> void:
	if profiles[index].z <= profiles[index - 1].z:
		problems.append("profiles[%d] must lie south of the one before" % index)
	if profiles[index].points.size() != profiles[0].points.size():
		problems.append("profiles[%d] must have as many points as the first" % index)

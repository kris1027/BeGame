class_name TreeGroup
extends Resource
## Trees spread at random over an area. The same seed always gives the same trees.

## Where they may stand, as x and z.
@export var area: Rect2
## How many to plant. Fewer when there is no more room.
@export var count: int = 0
## Picks the places, sizes and colors.
@export var tree_seed: int = -1


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if not area.is_finite() or not area.has_area():
		problems.append("area must have a size, got %s" % area)
	if count < 1:
		problems.append("count must be 1 or more, got %d" % count)
	if tree_seed < 0:
		problems.append("tree_seed must be 0 or more, got %d" % tree_seed)
	return problems

class_name EdgeRow
extends Resource
## One piece of what ends the map, such as a row of garages. It lies along one side
## of the plan's `edge`, and `PlanChecks` refuses it anywhere else.

## What stands in the row.
enum Kind {
	GARAGES,  ## Garages with their doors to the map.
	NOISE_WALL,  ## A high wall of green panels.
	PANEL_FENCE,  ## A concrete fence.
	ROADWORKS,  ## Red and white boards across a road.
}

## What stands in the row.
@export var kind: Kind = Kind.GARAGES
## Where it starts, as (x, z). Going from here to `to`, the map is on the right.
@export var from: Vector2 = Vector2.INF
## Where it ends, as (x, z).
@export var to: Vector2 = Vector2.INF


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if not Kind.values().has(kind):
		problems.append("kind %d is unknown" % kind)
	DataRules.check_points(problems, PackedVector2Array([from]), 1, "from")
	DataRules.check_points(problems, PackedVector2Array([to]), 1, "to")
	if problems.is_empty() and from.is_equal_approx(to):
		problems.append("from and to must be two places, got %s twice" % from)
	return problems

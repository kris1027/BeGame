class_name GroundArea
extends Resource
## A piece of ground that is not a street but has its own surface.

## What the piece is.
enum Kind {
	PARKING,  ## Parking lot, joined to the road without a kerb.
	TRAM_BED,  ## The ground under the tram tracks.
	GRASS_STRIP,  ## The raised strip between two roads.
	PAVEMENT,  ## A pavement away from its street.
}

## What the piece is.
@export var kind: Kind = Kind.PARKING
## The corners as (x, z). A tram bed is a strip with 4, starting with a short side.
@export var points: PackedVector2Array


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if not Kind.values().has(kind):
		problems.append("kind %d is unknown" % kind)
	DataRules.check_points(problems, points, 3, "points")
	# The tracks run from the middle of one short side to the other.
	if kind == Kind.TRAM_BED and points.size() != 4:
		problems.append("points must be 4 corners for a tram bed, got %d" % points.size())
	return problems

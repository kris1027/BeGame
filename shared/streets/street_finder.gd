class_name StreetFinder
extends RefCounted
## Tells which street a moving point is on. It remembers the last answer, so the
## name does not flicker where two streets meet. Use one finder per thing followed.

## Further than this from its road, a point is on no street.
const MAX_DISTANCE := 25.0
## Another street must be this much nearer to take over.
const HEAD_START := 3.0

var _streets: Array[StreetData] = []
var _lines: Array[StreetLine] = []
var _current := -1


## Streets without a name are never found.
func _init(plan: StreetPlan) -> void:
	for street in plan.streets:
		if not street.display_name.is_empty():
			_streets.append(street)
			_lines.append(street.line())


## The street at `point` (x, z), or `null` when none is near.
func street_at(point: Vector2) -> StreetData:
	var nearest := -1
	var shortest := INF
	for index in _streets.size():
		var distance := _distance(index, point)
		if distance < shortest:
			nearest = index
			shortest = distance
	if shortest > MAX_DISTANCE:
		_current = -1
		return null
	if _current >= 0:
		var kept := _distance(_current, point)
		if kept > MAX_DISTANCE or shortest <= kept - HEAD_START:
			_current = nearest
	else:
		_current = nearest
	return _streets[_current]


## From `point` to the edge of the road, 0 on it.
func _distance(index: int, point: Vector2) -> float:
	return maxf(0.0, _lines[index].distance_to(point) - _streets[index].width_m / 2.0)

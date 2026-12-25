class_name GroundHeight
extends RefCounted
## The height of the ground at any place of a district. Nothing else decides a
## height: the ground mesh, the houses, fences, lamps and cars all ask here.

## The river pulls the ground down to `RIVER_LEVEL`, from the first distance to
## its middle, fully at the second.
const VALLEY := Vector2(45.0, 10.0)
const RIVER_LEVEL := -2.5
## The top of the river's water. No other ground inside the edge lies lower.
const WATER_LEVEL := -4.0
## The bed is dug this much deeper, from the first distance, fully at the second.
const BED := Vector2(9.0, 3.5)
const BED_DEPTH := 2.0
## A mound is flat on top up to this distance from its middle.
const MOUND_TOP := 1.5
## The ground returns from a pad to its own height over this distance.
const PAD_BLEND := 5.0

var _profiles: Array[GroundProfile]
var _mounds: Array[GroundMound]
var _river: StreetLine
var _pads: Array[FlatPad]


## Takes the shape of the ground and the pads, and gives every pad its height.
func _init(ground: GroundData, pads: Array[FlatPad] = []) -> void:
	_profiles = ground.profiles
	_mounds = ground.mounds
	_river = ground.river_line()
	_pads = pads
	for pad in pads:
		pad.height = _natural_height(pad.front)


## The height of the ground at `x`, `z`.
func height_at(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var natural := _natural_height(point)
	var strongest := 0.0
	var total := 0.0
	var blended := 0.0
	for pad in _pads:
		var distance := pad.distance_to(point)
		if distance <= 0.0:
			return pad.height
		if distance >= PAD_BLEND:
			continue
		var weight := smoothstep(PAD_BLEND, 0.0, distance)
		if weight >= 1.0:
			return pad.height
		strongest = maxf(strongest, weight)
		total += weight / (1.0 - weight)
		blended += pad.height * weight / (1.0 - weight)
	return natural if total <= 0.0 else lerpf(natural, blended / total, strongest)


## The outlines of all pads, where the ground turns from sloped to level.
func pad_outlines() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for pad in _pads:
		outlines.append(pad.outline())
	return outlines


## Which way is up on the ground around `point`, measured over `reach` metres.
func up_at(point: Vector2, reach: float) -> Vector3:
	var east := height_at(point.x + reach, point.y) - height_at(point.x - reach, point.y)
	var south := height_at(point.x, point.y + reach) - height_at(point.x, point.y - reach)
	return Vector3(-east, 2.0 * reach, -south).normalized()


## The height without any building.
func _natural_height(point: Vector2) -> float:
	var height := _profile_height(point)
	if _river != null:
		var distance := _river.distance_to(point)
		if distance < VALLEY.x:
			var pull := smoothstep(VALLEY.x, VALLEY.y, distance)
			height = lerpf(height, minf(height, RIVER_LEVEL), pull)
			height -= BED_DEPTH * smoothstep(BED.x, BED.y, distance)
	for mound in _mounds:
		var distance := mound.centre.distance_to(point)
		height += mound.height_m * smoothstep(mound.radius_m, MOUND_TOP, distance)
	return height


func _profile_height(point: Vector2) -> float:
	var south := 1
	while south < _profiles.size() - 1 and _profiles[south].z < point.y:
		south += 1
	var above := _profiles[south - 1]
	var below := _profiles[south]
	var share := clampf(inverse_lerp(above.z, below.z, point.y), 0.0, 1.0)
	var before := above.points[0].lerp(below.points[0], share)
	if point.x <= before.x:
		return before.y
	for index in range(1, above.points.size()):
		var after := above.points[index].lerp(below.points[index], share)
		if point.x < after.x:
			var t := inverse_lerp(before.x, after.x, point.x)
			return lerpf(before.y, after.y, 0.5 * t + 0.5 * smoothstep(0.0, 1.0, t))
		before = after
	return before.y

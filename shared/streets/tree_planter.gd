class_name TreePlanter
extends RefCounted
## Spreads the trees of a `StreetPlan` over their areas, away from streets,
## buildings, the river and each other. The same plan always gives the same trees.

const TO_STREET := 2.0
const TO_BUILDING := 2.0
const TO_FENCE := 2.0
const TO_RIVER := 10.0
const TO_MOUND := 14.0
const TO_TREE := 5.0
## A group stops after this many tries for every tree it should have.
const TRIES := 20
const SIZES := Vector2(0.8, 1.3)
const STREET_LAYERS: Array[PlanRegions.Layer] = [
	PlanRegions.Layer.ROAD, PlanRegions.Layer.TRAM_BED, PlanRegions.Layer.PAVEMENT
]

var _plan: StreetPlan
var _layout: PlanLayout
var _river: StreetLine
var _places := PackedVector2Array()


func _init(plan: StreetPlan, layout: PlanLayout) -> void:
	_plan = plan
	_layout = layout
	if not plan.ground.river.is_empty():
		_river = StreetLine.new(plan.ground.river)


## Every tree of every group. A group with no more room has fewer than it asks for.
func plant() -> Array[Placement]:
	var trees: Array[Placement] = []
	_places.clear()
	for group in _plan.trees:
		var random := RandomNumberGenerator.new()
		random.seed = group.tree_seed
		var left := group.count
		for attempt in group.count * TRIES:
			if left == 0:
				break
			var share := Vector2(random.randf(), random.randf())
			var point := group.area.position + group.area.size * share
			if _is_free(point):
				trees.append(_tree(point, random))
				_places.append(point)
				left -= 1
	return trees


func _tree(point: Vector2, random: RandomNumberGenerator) -> Placement:
	var colors := Palette.LEAVES.keys()
	var leaves: StringName = colors[random.randi_range(0, colors.size() - 1)]
	var turn := Basis(Vector3.UP, random.randf() * TAU)
	var size := random.randf_range(SIZES.x, SIZES.y)
	var origin := Vector3(point.x, _layout.height.height_at(point.x, point.y), point.y)
	var place := Transform3D(turn.scaled(Vector3.ONE * size), origin)
	return Placement.new(&"", place, {&"leaves": leaves})


func _is_free(point: Vector2) -> bool:
	return _is_open_ground(point) and not _is_near_building(point)


## Away from streets, the river, mounds and other trees.
func _is_open_ground(point: Vector2) -> bool:
	for place in _places:
		if place.distance_to(point) < TO_TREE:
			return false
	for mound in _plan.ground.mounds:
		if mound.centre.distance_to(point) < TO_MOUND:
			return false
	if _river != null and _river.distance_to(point) < TO_RIVER:
		return false
	for layer in STREET_LAYERS:
		if _layout.regions.layers[layer].distance_to(point) < TO_STREET:
			return false
	return true


func _is_near_building(point: Vector2) -> bool:
	for pad in _layout.pads:
		if pad.distance_to(point) + FlatPad.MARGIN < TO_BUILDING:
			return true
	for plot in _layout.plots:
		if plot.fence != &"" and _distance_to_fence(plot, point) < TO_FENCE:
			return true
	return false


func _distance_to_fence(plot: HousePlot, point: Vector2) -> float:
	var first := plot.on_fence(GardenFence.post_z(0))
	var last := plot.on_fence(GardenFence.post_z(GardenFence.POST_COUNT))
	return Geometry2D.get_closest_point_to_segment(point, first, last).distance_to(point)

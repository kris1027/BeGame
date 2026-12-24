class_name PlanRegions
extends RefCounted
## The flat shapes of everything on the ground of a plan, layer by layer. A higher
## layer is cut out of all below it, so every place has exactly one layer.

## The layers, highest first.
enum Layer { ROAD, TRAM_BED, KERB, PAVEMENT, GRASS_STRIP, DRIVE, GRASS }

## What belongs to a street. Nothing may stand too close to it.
const STREET_LAYERS: Array[Layer] = [Layer.ROAD, Layer.TRAM_BED, Layer.PAVEMENT]
const KERB_WIDTH := 0.2
const KERB_HEIGHT := 0.11
const DRIVE_HEIGHT := 0.02
## How far every layer lies above the ground.
const HEIGHTS: Array[float] = [0.0, 0.0, KERB_HEIGHT, KERB_HEIGHT, KERB_HEIGHT, DRIVE_HEIGHT, 0.0]
const COLORS: Array[Color] = [
	Palette.ROAD,
	Palette.CONCRETE,
	Palette.KERB,
	Palette.PAVEMENT,
	Palette.GRASS,
	Palette.PAVEMENT,
	Palette.GRASS,
]

## One region for every layer but the grass, which is all that is left. They
## overlap: what lies on top counts.
var layers: Array[FlatRegion] = []
## All streets without the parking lots, which are part of the road layer too.
var streets: FlatRegion


func _init(plan: StreetPlan) -> void:
	streets = _join_streets(plan)
	for index in Layer.GRASS:
		layers.append(FlatRegion.new())
	layers[Layer.ROAD] = streets.copy()
	layers[Layer.KERB] = streets.grown(KERB_WIDTH)
	layers[Layer.PAVEMENT] = _join_pavements(plan)
	for area in plan.areas:
		match area.kind:
			GroundArea.Kind.PARKING:
				layers[Layer.ROAD].add(area.points)
			GroundArea.Kind.TRAM_BED:
				layers[Layer.TRAM_BED].add(area.points)
			GroundArea.Kind.GRASS_STRIP:
				layers[Layer.GRASS_STRIP].add(area.points)
			GroundArea.Kind.PAVEMENT:
				layers[Layer.PAVEMENT].add(area.points)
	for plot in HousePlot.all_of(plan):
		if plot.fence != &"":
			layers[Layer.DRIVE].add(plot.drive())


## What the ground is made of at `point`.
func layer_at(point: Vector2) -> Layer:
	for index in layers.size():
		if layers[index].has_point(point):
			return index as Layer
	return Layer.GRASS


## How far the surface at `point` lies above the ground.
func rise_at(point: Vector2) -> float:
	return HEIGHTS[layer_at(point)]


## All streets joined. Kerbs are rounded only where a street asks for it.
func _join_streets(plan: StreetPlan) -> FlatRegion:
	var region := FlatRegion.new()
	for street in plan.streets:
		if street.rounds_corners:
			region.add_region(FlatRegion.from_line(street.line().points, street.width_m))
	region = region.rounded(plan.corner_radius_m)
	for street in plan.streets:
		if not street.rounds_corners:
			region.add_region(FlatRegion.from_line(street.line().points, street.width_m))
	return region


## Its corners share their middle with those of the kerb, so a pavement keeps its
## width around them. That makes their radius smaller by that width.
func _join_pavements(plan: StreetPlan) -> FlatRegion:
	var region := FlatRegion.new()
	var widest := 0.0
	for street in plan.streets:
		if street.pavement_m > 0.0:
			var width := street.width_m + 2.0 * street.pavement_m
			region.add_region(FlatRegion.from_line(street.line().points, width))
			widest = maxf(widest, street.pavement_m)
	return region.rounded(plan.corner_radius_m - widest)

class_name BlockShape
extends BuildingShape
## The parts of a block of flats: equal stair sections with a painted strip,
## windows, balconies and an entrance each, under a flat roof.
## Every size is from the block table in spec 0003, in metres.

const DEPTH := 12.0
const BASE_HEIGHT := 1.1
const GROUND_HEIGHT := 1.6
const FLOOR_HEIGHT := 2.8
const SECTION_MIN_WIDTH := 10.0
const ROOF_EDGE_HEIGHT := 0.35
const ROOF_EDGE_FRONT := 0.15
const STRIP_WIDTH := 3.2
const STRIP_FRONT := 0.06
const WINDOW := Vector2(1.3, 1.35)
const FIRST_WINDOW_HEIGHT := 2.65
## How far a window is from the middle of its section, as a share of its width.
const WINDOW_ASIDE := 0.36
const BALCONY_WINDOW := Vector2(2.0, 1.9)
const BALCONY_WINDOW_DROP := 0.1
const BALCONY_SLAB := Vector2(3.0, 0.14)
const BALCONY_SLAB_DROP := 1.25
const BALCONY_SLAB_FRONT := 1.35
const RAIL := Vector2(3.0, 0.95)
const RAIL_DROP := 0.72
const RAIL_FRONT := 1.36
const RAIL_DARKER := 0.15
const ENTRANCE := Vector2(1.6, 2.3)
const ENTRANCE_HEIGHT := 1.25
const ENTRANCE_FRONT := 0.14


func _init() -> void:
	base_height = BASE_HEIGHT
	most_patches = 30.0
	patch_color = Palette.BARE_PANEL
	patch_top_gap = ROOF_EDGE_HEIGHT / 2.0


## Width, height and depth of the walls.
func wall_size(building: BuildingData) -> Vector3:
	return Vector3(building.width_m, GROUND_HEIGHT + FLOOR_HEIGHT * building.floors, DEPTH)


## Adds every part but the walls and the base to `builder`.
func add_parts(builder: BuildingBuilder) -> void:
	var walls := builder.walls
	var edge := Vector3(ROOF_EDGE_FRONT, 0.0, ROOF_EDGE_FRONT)
	var roof_corner := Vector3(-walls.x / 2.0, walls.y - ROOF_EDGE_HEIGHT / 2.0, 0.0)
	builder.add_box(
		AABB(roof_corner - edge, Vector3(walls.x, ROOF_EDGE_HEIGHT, walls.z) + edge * 2.0),
		Palette.CONCRETE
	)
	for middle in _section_middles(builder.data):
		_add_section(builder, middle, walls.x / _section_count(builder.data))


## One tall shape around the balconies of each stair section.
func camera_shapes(building: BuildingData) -> Array[PackedVector3Array]:
	var lowest_slab := _window_height(1) - BALCONY_SLAB_DROP
	var highest_rail := _window_height(building.floors - 1) - RAIL_DROP
	var shapes: Array[PackedVector3Array] = []
	for middle in _section_middles(building):
		shapes.append(
			_balcony_corners(middle, lowest_slab, BALCONY_SLAB, highest_rail, RAIL, RAIL_FRONT)
		)
	return shapes


static func _section_count(building: BuildingData) -> int:
	return floori(building.width_m / SECTION_MIN_WIDTH)


## Where the middle of each stair section is along the front wall.
static func _section_middles(building: BuildingData) -> PackedFloat32Array:
	var count := _section_count(building)
	var middles := PackedFloat32Array()
	for section in count:
		middles.append(building.width_m * ((section + 0.5) / count - 0.5))
	return middles


static func _window_height(floor_index: int) -> float:
	return FIRST_WINDOW_HEIGHT + FLOOR_HEIGHT * floor_index


static func _add_section(builder: BuildingBuilder, middle: float, width: float) -> void:
	var strip := Vector2(STRIP_WIDTH, builder.walls.y - BASE_HEIGHT)
	var strip_centre := Vector2(middle, BASE_HEIGHT + strip.y / 2.0)
	for on_back: bool in [false, true]:
		builder.add_panel(
			strip_centre, strip, STRIP_FRONT, Palette.ACCENTS[builder.data.accent], on_back
		)
	builder.add_panel(Vector2(middle, ENTRANCE_HEIGHT), ENTRANCE, ENTRANCE_FRONT, Palette.DOOR)
	for floor_index in builder.data.floors:
		var y := _window_height(floor_index)
		for side: float in [-1.0, 1.0]:
			builder.add_window(Vector2(middle + side * WINDOW_ASIDE * width, y), WINDOW)
		if floor_index > 0:
			_add_balcony(builder, Vector2(middle, y))


static func _add_balcony(builder: BuildingBuilder, centre: Vector2) -> void:
	builder.add_window(centre - Vector2(0.0, BALCONY_WINDOW_DROP), BALCONY_WINDOW)
	var slab_centre := centre - Vector2(0.0, BALCONY_SLAB_DROP)
	builder.add_panel(slab_centre, BALCONY_SLAB, BALCONY_SLAB_FRONT, Palette.TRIM)
	var rail_color := Palette.WALLS[builder.data.wall].darkened(RAIL_DARKER)
	builder.add_rail(centre - Vector2(0.0, RAIL_DROP), RAIL, RAIL_FRONT, rail_color)

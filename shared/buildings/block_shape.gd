class_name BlockShape
extends RefCounted
## The parts of a block of flats: equal stair sections with a painted strip,
## windows, balconies and an entrance each, under a flat roof.
## Every size is from the block table in spec 0003, in metres.

const DEPTH := 12.0
const BASE_HEIGHT := 1.1
const BASE_FRONT := 0.03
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
const RAIL_DARKER := 0.15


## Width, height and depth of the walls.
static func wall_size(building: BuildingData) -> Vector3:
	return Vector3(building.width_m, GROUND_HEIGHT + FLOOR_HEIGHT * building.floors, DEPTH)


## Adds every part but the walls to `builder`.
static func add_to(builder: BuildingBuilder) -> void:
	var walls := builder.walls
	var base := AABB(Vector3(-walls.x / 2.0, 0.0, 0.0), Vector3(walls.x, BASE_HEIGHT, walls.z))
	base.position -= Vector3(BASE_FRONT, 0.0, BASE_FRONT)
	base.size += Vector3(BASE_FRONT, 0.0, BASE_FRONT) * 2.0
	builder.add_box(base, Palette.BASE)
	var edge := Vector3(ROOF_EDGE_FRONT, 0.0, ROOF_EDGE_FRONT)
	var roof_corner := Vector3(-walls.x / 2.0, walls.y - ROOF_EDGE_HEIGHT / 2.0, 0.0)
	builder.add_box(
		AABB(roof_corner - edge, Vector3(walls.x, ROOF_EDGE_HEIGHT, walls.z) + edge * 2.0),
		Palette.CONCRETE
	)
	var sections := floori(walls.x / SECTION_MIN_WIDTH)
	var section_width := walls.x / sections
	for section in sections:
		_add_section(builder, -walls.x / 2.0 + section_width * (section + 0.5), section_width)


static func _add_section(builder: BuildingBuilder, middle: float, width: float) -> void:
	var strip := Vector2(STRIP_WIDTH, builder.walls.y - BASE_HEIGHT)
	var strip_centre := Vector2(middle, BASE_HEIGHT + strip.y / 2.0)
	for on_back: bool in [false, true]:
		builder.add_panel(
			strip_centre, strip, STRIP_FRONT, Palette.ACCENTS[builder.data.accent], on_back
		)
	builder.add_panel(Vector2(middle, 1.25), Vector2(1.6, 2.3), 0.14, Palette.DOOR)
	for floor_index in builder.data.floors:
		var y := FIRST_WINDOW_HEIGHT + FLOOR_HEIGHT * floor_index
		for side: float in [-1.0, 1.0]:
			builder.add_window(Vector2(middle + side * WINDOW_ASIDE * width, y), WINDOW)
		if floor_index > 0:
			_add_balcony(builder, Vector2(middle, y))


static func _add_balcony(builder: BuildingBuilder, centre: Vector2) -> void:
	builder.add_window(centre - Vector2(0.0, BALCONY_WINDOW_DROP), BALCONY_WINDOW)
	builder.add_panel(centre - Vector2(0.0, 1.25), Vector2(3.0, 0.14), 1.35, Palette.TRIM)
	var rail_color := Palette.WALLS[builder.data.wall].darkened(RAIL_DARKER)
	builder.add_rail(centre - Vector2(0.0, 0.72), Vector2(3.0, 0.95), 1.36, rail_color)

class_name HouseShape
extends BuildingShape
## The parts of a family house: pitched roof, three columns of windows, a door
## with steps, a balcony when there are two floors, and a chimney.
## Every size is from the family house table in spec 0003, in metres.

const DEPTH := 10.0
const BASE_HEIGHT := 0.6
const FLOOR_HEIGHT := 2.9
const COLUMNS := 3
const WINDOW := Vector2(1.35, 1.35)
const WINDOW_ABOVE_FLOOR := 1.55
const ATTIC_WINDOW := Vector2(1.1, 1.2)
const ATTIC_WINDOW_ABOVE_WALL := 1.5
const BALCONY_WINDOW := Vector2(1.5, 1.9)
const BALCONY_SLAB := Vector2(3.0, 0.15)
const BALCONY_SLAB_DROP := 1.2
const BALCONY_SLAB_FRONT := 1.2
const RAIL := Vector2(3.0, 0.9)
const RAIL_DROP := 0.65
const RAIL_FRONT := 1.21
const DOOR_FRAME := Vector2(1.3, 2.3)
const DOOR_FRAME_HEIGHT := 1.7
const DOOR_FRAME_FRONT := 0.09
const DOOR := Vector2(1.05, 2.1)
const DOOR_HEIGHT := 1.62
const DOOR_FRONT := 0.13
const STEPS := Vector2(2.0, 0.5)
const STEPS_HEIGHT := 0.25
const STEPS_FRONT := 1.3
const PORCH := Vector2(2.2, 0.15)
const PORCH_HEIGHT := 2.95
const PORCH_FRONT := 1.35
## Height of the pointed end, as a share of its base.
const GABLE_RISE := 0.42
const ROOF_SLOPE := 2.0 * GABLE_RISE
const ROOF_THICKNESS := 0.22
const EAVES := 0.7
const GABLE_OVERHANG := 0.5
const CHIMNEY := Vector3(0.6, 1.6, 0.6)
const CHIMNEY_ASIDE := 0.22
const CHIMNEY_BEHIND := 1.0
## How deep the chimney sinks into the roof at its lowest side.
const CHIMNEY_SINK := 0.1


func _init() -> void:
	base_height = BASE_HEIGHT
	most_patches = 12.0
	patch_color = Palette.EXPOSED_BRICK
	# The roof slopes down in front of the wall top and would cut a patch there.
	patch_top_gap = 0.175


## Width, height and depth of the walls, without the roof.
func wall_size(building: BuildingData) -> Vector3:
	return Vector3(building.width_m, _wall_height(building), DEPTH)


## Adds every part but the walls and the base to `builder`.
func add_parts(builder: BuildingBuilder) -> void:
	_add_windows(builder)
	_add_entrance(builder)
	if builder.data.floors > 1:
		_add_balcony(builder)
	_add_roof(builder)
	_add_chimney(builder)


## The filled roof, the porch and the balcony.
func camera_shapes(building: BuildingData) -> Array[PackedVector3Array]:
	var place := _roof_place(building)
	var roof := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var near := _roof_slab(building, side)
		# Leaves out the ridge's lower edge, which lies inside the filled roof.
		roof.append_array(place * near.slice(0, 3))
		roof.append_array(place * _far_end(near).slice(0, 3))
	var shapes: Array[PackedVector3Array] = [
		roof,
		_front_corners(
			0.0, PORCH.x, PORCH_HEIGHT - PORCH.y / 2.0, PORCH_HEIGHT + PORCH.y / 2.0, PORCH_FRONT
		),
	]
	if building.floors > 1:
		var y := _window_height(1)
		var bottom := y - BALCONY_SLAB_DROP - BALCONY_SLAB.y / 2.0
		var top := y - RAIL_DROP + RAIL.y / 2.0
		shapes.append(_front_corners(0.0, RAIL.x, bottom, top, RAIL_FRONT))
	return shapes


static func _add_windows(builder: BuildingBuilder) -> void:
	var column_width := builder.walls.x / COLUMNS
	for floor_index in builder.data.floors:
		var y := _window_height(floor_index)
		for side: float in [-1.0, 1.0]:
			builder.add_window(Vector2(side * column_width, y), WINDOW)
	if builder.data.gable_to_street:
		var attic := Vector2(0.0, builder.walls.y + ATTIC_WINDOW_ABOVE_WALL)
		builder.add_window(attic, ATTIC_WINDOW, false)


static func _add_entrance(builder: BuildingBuilder) -> void:
	builder.add_panel(Vector2(0.0, DOOR_FRAME_HEIGHT), DOOR_FRAME, DOOR_FRAME_FRONT, Palette.TRIM)
	builder.add_panel(Vector2(0.0, DOOR_HEIGHT), DOOR, DOOR_FRONT, Palette.DOOR)
	builder.add_panel(Vector2(0.0, STEPS_HEIGHT), STEPS, STEPS_FRONT, Palette.CONCRETE)
	builder.add_panel(Vector2(0.0, PORCH_HEIGHT), PORCH, PORCH_FRONT, _roof_color(builder))


static func _add_balcony(builder: BuildingBuilder) -> void:
	var centre := Vector2(0.0, _window_height(1))
	builder.add_window(centre, BALCONY_WINDOW)
	var slab_centre := centre - Vector2(0.0, BALCONY_SLAB_DROP)
	builder.add_panel(slab_centre, BALCONY_SLAB, BALCONY_SLAB_FRONT, Palette.CONCRETE)
	builder.add_rail(centre - Vector2(0.0, RAIL_DROP), RAIL, RAIL_FRONT, Palette.DOOR)


static func _add_roof(builder: BuildingBuilder) -> void:
	var building := builder.data
	var place := _roof_place(building)
	var half := _roof_half_size(building)
	var ridge := half.x * ROOF_SLOPE
	for end: float in [-1.0, 1.0]:
		var gable := PackedVector3Array(
			[
				Vector3(-half.x, 0.0, end * half.y),
				Vector3(half.x, 0.0, end * half.y),
				Vector3(0.0, ridge, end * half.y),
			]
		)
		var wall_color := Palette.WALLS[building.wall]
		builder.add_face(place * gable, place.basis * Vector3(0.0, 0.0, end), wall_color)
	for side: float in [-1.0, 1.0]:
		var near := _roof_slab(building, side)
		builder.add_solid(place * near, place * _far_end(near), _roof_color(builder))


## The roof is worked out for a ridge along Z. This turns it when the ridge runs
## along the street, and puts it on the walls.
static func _roof_place(building: BuildingData) -> Transform3D:
	return Transform3D(
		Basis.IDENTITY if building.gable_to_street else Basis(Vector3.UP, PI / 2.0),
		Vector3(0.0, _wall_height(building), DEPTH / 2.0)
	)


## Half the base of the pointed end, and half the length of the ridge.
static func _roof_half_size(building: BuildingData) -> Vector2:
	var half := Vector2(building.width_m, DEPTH) / 2.0
	return half if building.gable_to_street else Vector2(half.y, half.x)


## The corners of one roof slab at its near end: eave, eave top, ridge top, ridge.
static func _roof_slab(building: BuildingData, side: float) -> PackedVector3Array:
	var half := _roof_half_size(building)
	var stretch := sqrt(1.0 + ROOF_SLOPE * ROOF_SLOPE)
	var out := ROOF_THICKNESS / stretch
	var eave := Vector3(side * (half.x + EAVES), -EAVES * ROOF_SLOPE, -half.y - GABLE_OVERHANG)
	return PackedVector3Array(
		[
			eave,
			eave + Vector3(side * ROOF_SLOPE * out, out, 0.0),
			Vector3(0.0, half.x * ROOF_SLOPE + ROOF_THICKNESS * stretch, eave.z),
			Vector3(0.0, half.x * ROOF_SLOPE, eave.z),
		]
	)


## The same corners at the other end of the roof.
static func _far_end(near: PackedVector3Array) -> PackedVector3Array:
	return Transform3D.FLIP_Z * near


## The chimney reaches down into the roof, so it never floats above a slope.
static func _add_chimney(builder: BuildingBuilder) -> void:
	var walls := builder.walls
	var to_street := builder.data.gable_to_street
	var ridge := walls.y + GABLE_RISE * (walls.x if to_street else walls.z)
	var x := CHIMNEY_ASIDE * walls.x
	var from_ridge := (x if to_street else CHIMNEY_BEHIND) + CHIMNEY.x / 2.0
	var top := ridge + CHIMNEY.y / 2.0
	var bottom := minf(ridge - CHIMNEY.y / 2.0, ridge - from_ridge * ROOF_SLOPE - CHIMNEY_SINK)
	var corner := Vector3(
		x - CHIMNEY.x / 2.0, bottom, walls.z / 2.0 + CHIMNEY_BEHIND - CHIMNEY.z / 2.0
	)
	builder.add_box(AABB(corner, Vector3(CHIMNEY.x, top - bottom, CHIMNEY.z)), Palette.CHIMNEY)


static func _wall_height(building: BuildingData) -> float:
	return BASE_HEIGHT + FLOOR_HEIGHT * building.floors


static func _window_height(floor_index: int) -> float:
	return BASE_HEIGHT + FLOOR_HEIGHT * floor_index + WINDOW_ABOVE_FLOOR


static func _roof_color(builder: BuildingBuilder) -> Color:
	return Palette.ROOFS[builder.data.roof]

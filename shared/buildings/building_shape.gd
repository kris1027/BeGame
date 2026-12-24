@abstract class_name BuildingShape
extends RefCounted
## What differs between kinds of building: how big the walls are, which parts go
## on them, and how they wear. `HouseShape` and `BlockShape` fill it in, and
## `BuildingBuilder` picks one.

## How far the base stands out on every side.
const BASE_FRONT := 0.03

## Height of the darker base around the building.
var base_height: float
## Patches on the front at full wear.
var most_patches: float
## Color of what shows where the plaster fell off.
var patch_color: Color
## Height below the wall top that patches stay out of.
var patch_top_gap: float

## Width, height and depth of the walls, without the roof.
@abstract func wall_size(building: BuildingData) -> Vector3

## Adds every part but the walls and the base to `builder`.
@abstract func add_parts(builder: BuildingBuilder) -> void

## The parts outside the walls that only the camera must not enter. One list of
## corners per closed shape without dents, in the building's own space.
@abstract func camera_shapes(building: BuildingData) -> Array[PackedVector3Array]


## Adds the base, all around the walls.
func add_base(builder: BuildingBuilder) -> void:
	var walls := builder.walls
	var base := AABB(Vector3(-walls.x / 2.0, 0.0, 0.0), Vector3(walls.x, base_height, walls.z))
	base.position -= Vector3(BASE_FRONT, 0.0, BASE_FRONT)
	base.size += Vector3(BASE_FRONT, 0.0, BASE_FRONT) * 2.0
	builder.add_box(base, Palette.BASE)


## The corners of one closed shape around a balcony, or around several above each
## other: from under the slab at height `slab_height` to the top of the rail at
## height `rail_height`. Both heights are the middle of the part.
static func _balcony_corners(
	middle: float,
	slab_height: float,
	slab: Vector2,
	rail_height: float,
	rail: Vector2,
	front: float
) -> PackedVector3Array:
	var bottom := slab_height - slab.y / 2.0
	return _front_corners(middle, rail.x, bottom, rail_height + rail.y / 2.0, front)


## The corners of a box on the front wall from `bottom` to `top`, `width` wide
## around `middle`, that stands `front` out.
static func _front_corners(
	middle: float, width: float, bottom: float, top: float, front: float
) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for x: float in [middle - width / 2.0, middle + width / 2.0]:
		for y: float in [bottom, top]:
			for z: float in [-front, 0.0]:
				corners.append(Vector3(x, y, z))
	return corners

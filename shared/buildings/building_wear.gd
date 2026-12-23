class_name BuildingWear
extends RefCounted
## Makes the front of a building look lived in: flat patches where the plaster
## fell off, and roller blinds pulled down over some windows.
##
## `BuildingData.wear_seed` is the only source of randomness, so the same settings
## always give the same patches.

const PATCH_FRONT := 0.02
const PATCH_SIZE := Vector2(0.4, 1.4)
const PATCH_CORNERS := Vector2i(5, 7)
## The nearest a patch corner comes to the middle, as a share of the farthest.
const PATCH_ROUGHNESS := 0.65
const SPOTS_TO_TRY := 20
const BLIND_CHANCE := 0.4
const BLIND_COVERS := Vector2(0.3, 1.0)
const BLIND_FRONT := 0.14


## Adds the blinds and patches to `builder`. Call it last, so patches keep clear
## of every other part.
static func add_to(builder: BuildingBuilder) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = builder.data.wear_seed
	_add_blinds(builder, random)
	_add_patches(builder, random)


static func _add_blinds(builder: BuildingBuilder, random: RandomNumberGenerator) -> void:
	for glass in builder.front_windows:
		if random.randf() >= builder.data.wear * BLIND_CHANCE:
			continue
		var height := glass.size.y * random.randf_range(BLIND_COVERS.x, BLIND_COVERS.y)
		var centre := Vector2(glass.get_center().x, glass.end.y - height / 2.0)
		builder.add_panel(centre, Vector2(glass.size.x, height), BLIND_FRONT, Palette.BLIND)


static func _add_patches(builder: BuildingBuilder, random: RandomNumberGenerator) -> void:
	var shape := builder.shape
	var count := roundi(builder.data.wear * shape.most_patches)
	# The part of the wall above the base and below the roof.
	var height := builder.walls.y - shape.patch_top_gap - shape.base_height
	var wall := Rect2(-builder.walls.x / 2.0, shape.base_height, builder.walls.x, height)
	for index in count:
		var size := random.randf_range(PATCH_SIZE.x, PATCH_SIZE.y)
		var spot := _find_spot(builder, random, wall, size)
		if spot.has_area():
			builder.front_parts.append(spot)
			_add_patch(builder, random, spot, shape.patch_color)


## A free square on the wall, or an empty one when every try hit another part.
static func _find_spot(
	builder: BuildingBuilder, random: RandomNumberGenerator, wall: Rect2, size: float
) -> Rect2:
	for attempt in SPOTS_TO_TRY:
		var corner := Vector2(
			random.randf_range(wall.position.x, wall.end.x - size),
			random.randf_range(wall.position.y, wall.end.y - size)
		)
		var spot := Rect2(corner, Vector2(size, size))
		var is_free := builder.front_parts.all(
			func(part: Rect2) -> bool: return not part.intersects(spot)
		)
		if is_free:
			return spot
	return Rect2()


## An uneven patch that reaches all four sides of `spot`, so it is as big as asked.
static func _add_patch(
	builder: BuildingBuilder, random: RandomNumberGenerator, spot: Rect2, color: Color
) -> void:
	var corner_count := random.randi_range(PATCH_CORNERS.x, PATCH_CORNERS.y)
	var outline := PackedVector2Array()
	for index in corner_count:
		var angle := TAU * (index + random.randf_range(-0.25, 0.25)) / corner_count
		outline.append(Vector2.from_angle(angle) * random.randf_range(PATCH_ROUGHNESS, 1.0))
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for corner in outline:
		bounds = bounds.expand(corner)
	var stretch := spot.size / bounds.size
	var points := PackedVector3Array()
	for corner in outline:
		var point := spot.position + (corner - bounds.position) * stretch
		points.append(Vector3(point.x, point.y, -PATCH_FRONT))
	# Triangles from the middle, because an uneven outline can bend inward.
	var centre := spot.position - bounds.position * stretch
	var middle := Vector3(centre.x, centre.y, -PATCH_FRONT)
	for index in corner_count:
		var next := points[(index + 1) % corner_count]
		builder.add_face([middle, points[index], next], Vector3.FORWARD, color)

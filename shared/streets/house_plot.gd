class_name HousePlot
extends RefCounted
## One place in a `HouseRow`, worked out on the plan: where the building stands,
## which way it faces and where its drive runs.

const DRIVE_WIDTH := 2.5
## The middle of the drive, as x in the building's own space. It lines up with the
## gap in a `GardenFence` turned to face the street.
const DRIVE_ASIDE := (
	(GardenFence.DRIVE_PANEL + 0.5) * GardenFence.POST_SPACING - GardenFence.FIRST_POST_Z
)
## From the middle of the street to the fence, and to the middle of a parked car.
const FENCE_FROM_STREET := 5.4
const CAR_FROM_STREET := 7.3

## The id of the building.
var building: StringName
## The middle of its front.
var front: Vector2
## Turn in degrees. At 0 the front faces north.
var yaw: float
## The middle of the street in front of the building.
var street_middle: Vector2
## A name in `Palette.FENCES`, or empty for no fence and no drive.
var fence: StringName
## Whether the fence needs a closing post, as the last one of its row.
var closes_fence: bool
## The id of the car on the drive, or empty.
var car: StringName


## Every place of every house row in `plan`. Rows with an unknown street are left
## out, `PlanChecks` names those.
static func all_of(plan: StreetPlan) -> Array[HousePlot]:
	var plots: Array[HousePlot] = []
	for row in plan.house_rows:
		var street := plan.find_street(row.street)
		if street == null:
			continue
		var line := street.line()
		for index in row.buildings.size():
			plots.append(_plot(row, line, index))
	return plots


## The drive from the middle of the street to the front of the building.
func drive() -> PackedVector2Array:
	var near := to_plan(Vector2(DRIVE_ASIDE - DRIVE_WIDTH / 2.0, -setback()))
	var far := to_plan(Vector2(DRIVE_ASIDE + DRIVE_WIDTH / 2.0, 0.0))
	var width := Vector2(DRIVE_WIDTH, 0.0).rotated(-deg_to_rad(yaw))
	return PackedVector2Array([near, near + width, far, far - width])


## A place on the fence, `z` metres along it as in `GardenFence`.
func on_fence(z: float) -> Vector2:
	return to_plan(Vector2(-z, FENCE_FROM_STREET - setback()))


## From `point` to the middle line of the fence.
func distance_to_fence(point: Vector2) -> float:
	var first := on_fence(GardenFence.post_z(0))
	var last := on_fence(GardenFence.post_z(GardenFence.POST_COUNT))
	return Geometry2D.get_closest_point_to_segment(point, first, last).distance_to(point)


## The corners of the fence on the ground, as thick as its posts.
func fence_outline() -> PackedVector2Array:
	var half := GardenFence.POST_SIZE.x / 2.0
	var first := on_fence(GardenFence.post_z(0) + half)
	var last := on_fence(GardenFence.post_z(GardenFence.POST_COUNT) - half)
	var aside := first.direction_to(last).orthogonal() * half
	return PackedVector2Array([first - aside, last - aside, last + aside, first + aside])


## The middle of a car on the drive.
func car_place() -> Vector2:
	return to_plan(Vector2(DRIVE_ASIDE, CAR_FROM_STREET - setback()))


## From the middle of the street to the front.
func setback() -> float:
	return street_middle.distance_to(front)


## A place given in the building's own space, x along the front and z behind it.
func to_plan(local: Vector2) -> Vector2:
	return front + local.rotated(-deg_to_rad(yaw))


static func _plot(row: HouseRow, line: StreetLine, index: int) -> HousePlot:
	var distance := row.first_m + index * row.spacing_m
	var is_right := row.side == HouseRow.StreetSide.RIGHT
	var offset := row.setback_m if is_right else -row.setback_m
	var plot := HousePlot.new()
	plot.building = row.buildings[index]
	plot.street_middle = line.point_at(distance)
	plot.front = line.beside(distance, offset)
	var facing := plot.front.direction_to(plot.street_middle)
	plot.yaw = rad_to_deg(atan2(-facing.x, -facing.y))
	plot.fence = row.fence
	# Fences run to the left of the street's direction, seen from the houses.
	plot.closes_fence = index == (row.buildings.size() - 1 if is_right else 0)
	plot.car = row.cars.get(index, &"")
	return plot

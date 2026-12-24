class_name PlanLayout
extends RefCounted
## Works out where everything on the ground of a `StreetPlan` stands: buildings,
## fences, cars, lamps, signs and trees, each at the right height and turned the
## right way.
## The plan and the ids in it must be valid, see `PlanChecks`.

## A lamp keeps at least this much room to any road.
const LAMP_TO_ROAD := 1.0

## The houses along the streets.
var plots: Array[HousePlot]
## The level ground under every building, those in rows first.
var pads: Array[FlatPad] = []
## The height of the ground, with the pads in it.
var height: GroundHeight
## The flat shapes of the ground.
var regions: PlanRegions

var _plan: StreetPlan


## `buildings` holds the settings of every building the plan names, by id.
func _init(plan: StreetPlan, buildings: Dictionary[StringName, BuildingData]) -> void:
	_plan = plan
	plots = HousePlot.all_of(plan)
	for plot in plots:
		var footprint := BuildingBuilder.footprint(buildings[plot.building])
		pads.append(FlatPad.new(footprint, plot.front, plot.yaw))
	for placed in plan.buildings:
		var footprint := BuildingBuilder.footprint(buildings[placed.building])
		pads.append(FlatPad.new(footprint, placed.position, placed.yaw))
	height = GroundHeight.new(plan.ground, pads)
	regions = PlanRegions.new(plan)


## Every building, in the order of `pads`.
func buildings() -> Array[Placement]:
	var found: Array[Placement] = []
	for plot in plots:
		found.append(Placement.new(plot.building, _upright(plot.front, plot.yaw)))
	for placed in _plan.buildings:
		found.append(Placement.new(placed.building, _upright(placed.position, placed.yaw)))
	return found


## The fence of every house that has one, with the ground under its posts.
func fences() -> Array[Placement]:
	var found: Array[Placement] = []
	for plot in plots:
		if plot.fence == &"":
			continue
		var place := _upright(plot.on_fence(0.0), plot.yaw - 90.0)
		var posts := PackedFloat32Array()
		for index in GardenFence.POST_COUNT + 1:
			var post := plot.on_fence(GardenFence.post_z(index))
			posts.append(snappedf(height.height_at(post.x, post.y) - place.origin.y, 0.001))
		(
			found
			. append(
				(
					Placement
					. new(
						&"",
						place,
						{
							&"panel_color": plot.fence,
							&"end_post": plot.closes_fence,
							&"post_heights": posts,
						}
					)
				)
			)
		)
	return found


## Every parked car, those on drives first.
func cars() -> Array[Placement]:
	var found: Array[Placement] = []
	for plot in plots:
		if plot.car != &"":
			# Nose to the house.
			found.append(Placement.new(plot.car, _on_wheels(plot.car_place(), plot.yaw + 180.0)))
	for placed in _plan.cars:
		found.append(Placement.new(placed.car, _on_wheels(placed.position, placed.yaw)))
	return found


## The lamps along every street that has some, turned to it. There is none on a
## road or a drive.
func lamps() -> Array[Placement]:
	var found: Array[Placement] = []
	for street in _plan.streets:
		if street.lamp_spacing_m <= 0.0:
			continue
		var line := street.line()
		var distance := street.lamp_spacing_m / 2.0
		while distance < line.length:
			var point := line.beside(distance, street.lamp_offset_m)
			var facing := point.direction_to(line.point_at(distance))
			distance += street.lamp_spacing_m
			if regions.layers[PlanRegions.Layer.ROAD].distance_to(point) < LAMP_TO_ROAD:
				continue
			if not regions.layers[PlanRegions.Layer.DRIVE].has_point(point):
				var yaw := rad_to_deg(atan2(-facing.x, -facing.y))
				found.append(Placement.new(&"", _on_surface(point, yaw)))
	return found


## Every street sign, with the name of its street.
func signs() -> Array[Placement]:
	var found: Array[Placement] = []
	for placed in _plan.signs:
		var text := _plan.find_street(placed.street).display_name
		var place := _on_surface(placed.position, placed.yaw)
		found.append(Placement.new(&"", place, {&"street_name": text}))
	return found


## Every tree of every group.
func trees() -> Array[Placement]:
	return TreePlanter.new(_plan, self).plant()


## The place of something upright on the finished surface, so on a pavement it
## stands on top of it.
func _on_surface(point: Vector2, yaw: float) -> Transform3D:
	return _upright(point, yaw).translated(Vector3.UP * regions.rise_at(point))


## The place of something upright on the ground.
func _upright(point: Vector2, yaw: float) -> Transform3D:
	var origin := Vector3(point.x, height.height_at(point.x, point.y), point.y)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), origin)


## The place of a car, tilted like the ground under it.
func _on_wheels(point: Vector2, yaw: float) -> Transform3D:
	var place := _on_surface(point, yaw)
	var up := height.up_at(point, ParkedCar.WHEEL_REACH)
	var side := up.cross(place.basis.z).normalized()
	place.basis = Basis(side, up, side.cross(up))
	return place

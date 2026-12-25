extends "res://tests/test_case.gd"
## Places to play in: mounds, river, parking lot, park and parked cars (spec 0005
## AC-7, AC-8, AC-11), and the lamps, signs and trees around them.

const WalkStage := preload("res://tests/support/walk_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const ROAD := PlanRegions.Layer.ROAD
const LOT_ENTRY := Vector2(66, -43)
const LOT_END := Vector2(118, -43)
const PARK := Rect2(-140, -110, 120, 50)


## A hero runs up each mound and down the other side.
func test_mounds() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var heroes: Dictionary[Player, GroundMound] = {}
	var highest: Dictionary[Player, float] = {}
	for mound in DistrictStage.plan().ground.mounds:
		var start := mound.centre + Vector2(0.0, mound.radius_m + 2.0)
		var hero := stage.add_hero(DistrictStage.on_ground(stage, start) + Vector3.UP * 0.05)
		heroes[hero] = mound
		highest[hero] = hero.position.y
	stage.hold([&"move_forward"])
	for step in 720:
		await stage.steps(1)
		for hero in heroes:
			highest[hero] = maxf(highest[hero], hero.position.y)
	for hero in heroes:
		var mound := heroes[hero]
		var top := DistrictStage.on_ground(stage, mound.centre).y
		expect_near(highest[hero], top, 0.15, "gets on top at %s" % mound.centre)
		expect_true(hero.position.z < mound.centre.y - mound.radius_m, "and down again")
	stage.close()
	return true


## A hero wades through the Wilga to the far side and climbs back out.
func test_river() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var bank := Vector2(-135, -60)
	var river := StreetLine.new(DistrictStage.plan().ground.river)
	var middle := river.nearest(bank).x
	var hero := stage.add_hero(DistrictStage.on_ground(stage, bank) + Vector3.UP * 0.05, PI / 2.0)
	stage.hold([&"move_forward"])
	var lowest := INF
	for step in 840:
		await stage.steps(1)
		lowest = minf(lowest, hero.position.y)
	expect_true(lowest < -4.2, "walks on the bed under the water: %.2f" % lowest)
	expect_true(hero.position.x < middle - 2.0, "gets across: %s" % hero.position)
	WalkStage.turn_view(hero, -PI / 2.0)
	await stage.steps(840)
	expect_true(hero.position.x > bank.x, "climbs back out: %s" % hero.position)
	expect_true(hero.position.y > -2.6, "and stands on the bank")
	stage.close()
	return true


## No kerb on the way into the parking lot, and room and trees in the park.
func test_lot_and_park() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var line := StreetLine.new(PackedVector2Array([LOT_ENTRY, LOT_END]))
	var before := DistrictStage.on_ground(stage, LOT_ENTRY).y
	var biggest := 0.0
	for step in floori(line.length / 0.1):
		var height := DistrictStage.on_ground(stage, line.point_at(step * 0.1)).y
		biggest = maxf(biggest, absf(height - before))
		before = height
	expect_true(biggest < 0.03, "biggest step into the lot: %.3f" % biggest)
	var trees := 0
	for tree in stage.get_node("StarterBlocks/District/Trees").get_children() as Array[Node]:
		var place := (tree as Node3D).position
		if PARK.has_point(Vector2(place.x, place.z)):
			trees += 1
	expect_true(trees >= 40, "trees in the park: %d" % trees)
	stage.close()
	return true


## 12 cars off the road. A hero can stand on each and is stopped by its side.
func test_parked_cars() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var regions := PlanRegions.new(DistrictStage.plan())
	var fleet := DistrictStage.add_fleet(stage.get_node("StarterBlocks") as StarterBlocks)
	# Until they stand still.
	await stage.steps(240)
	var on_top: Dictionary[Player, Car] = {}
	var beside: Dictionary[Player, Car] = {}
	var cars := fleet.get_cars()
	expect_eq(cars.size(), 12, "parked cars")
	for car in cars:
		expect_true(car.sleeping, "%s sleeps" % car.name)
		var middle := Vector2(car.position.x, car.position.z)
		expect_true(not regions.streets.has_point(middle), "%s is off the road" % car.name)
		expect_eq(car.collision_layer, PhysicsLayers.VEHICLES, "layer of %s" % car.name)
		on_top[stage.add_hero(car.position + car.basis.y * 1.7)] = car
		# Behind the car, running at it.
		var start := car.position + car.basis.z * 3.6 + Vector3.UP * 0.3
		beside[stage.add_hero(start, car.rotation.y)] = car
	await stage.steps(60)
	for hero in on_top:
		var car := on_top[hero]
		expect_true(hero.is_on_floor(), "stands on %s" % car.name)
		expect_near(hero.position.y - car.position.y, 1.32, 0.12, "roof of %s" % car.name)
		hero.set_control(false)
	stage.hold([&"move_forward"])
	await stage.steps(90)
	for hero in beside:
		var car := beside[hero]
		var ahead := (hero.position - car.position).dot(car.basis.z)
		expect_near(ahead, 2.6, 0.2, "the back of %s stops the hero" % car.name)
	stage.close()
	return true


## Lamps and signs stand beside the road, signs have a name, and the trees are the
## same every time.
func test_props() -> bool:
	var plan := DistrictStage.plan()
	var layout := PlanLayout.new(plan, DistrictStage.buildings())
	var blocks := DistrictStage.blocks()
	var lamps := blocks.get_node("District/Lamps").get_children()
	expect_true(lamps.size() > 40, "lamps: %d" % lamps.size())
	for group: Array[Node] in [lamps, blocks.get_node("District/Signs").get_children()]:
		for node in group:
			var place := (node as Node3D).position
			var layer := layout.regions.layer_at(Vector2(place.x, place.z))
			var is_clear := layer not in [ROAD, PlanRegions.Layer.DRIVE]
			expect_true(is_clear, "%s stands beside the road" % node.name)
	var names: Array[String] = []
	for node in blocks.get_node("District/Signs").get_children():
		names.append((node as StreetSign).street_name)
	expect_eq(names.size(), 8, "signs")
	for street in plan.streets:
		if not street.display_name.is_empty():
			expect_true(street.display_name in names, "a sign for %s" % street.display_name)
	var trees := blocks.get_node("District/Trees").get_children()
	var again := layout.trees()
	expect_eq(trees.size(), again.size(), "as many trees again")
	for index in trees.size():
		var tree := trees[index] as Node3D
		expect_true(
			tree.position.distance_to(again[index].place.origin) < 0.01, "tree %d again" % index
		)
	blocks.free()
	return true

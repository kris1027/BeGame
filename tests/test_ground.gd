extends "res://tests/test_case.gd"
## The height of the ground, the flat shapes on it and the finished mesh (spec 0005
## AC-2, AC-5, AC-6).

const DistrictStage := preload("res://tests/support/district_stage.gd")
## The middle of Zakopiańska, as in the spec.
const FAST_ROAD_AT_JOIN := Vector2(126.612, 62.0)


## Uphill to Zakopiańska, down to the river and over the mounds.
func test_heights() -> bool:
	var height := GroundHeight.new(DistrictStage.plan().ground)
	expect_near(height.height_at(-8.0, -60.0), 0.0, 0.001, "beside Do Wilgi")
	expect_near(height.height_at(170.0, -140.0), 5.0, 0.001, "at Zakopiańska")
	expect_near(height.height_at(-155.0, -55.0), -4.5, 0.02, "the river bed")
	expect_near(height.height_at(-250.0, -200.0), -2.5, 0.001, "the far bank")
	var flat := GroundData.new()
	flat.profiles = DistrictStage.plan().ground.profiles
	var without_mounds := GroundHeight.new(flat)
	for mound in DistrictStage.plan().ground.mounds:
		var top := height.height_at(mound.centre.x, mound.centre.y)
		var below := without_mounds.height_at(mound.centre.x, mound.centre.y)
		expect_near(top - below, mound.height_m, 0.3, "mound of %s m" % mound.height_m)
	return true


## Level under a building, and no jump anywhere around it, not even between two.
func test_pads() -> bool:
	var plan := DistrictStage.plan()
	var pads: Array[FlatPad] = [
		FlatPad.new(Vector2(10, 10), Vector2(40, -60), 0.0),
		FlatPad.new(Vector2(10, 10), Vector2(55, -60), 30.0),
	]
	var height := GroundHeight.new(plan.ground, pads)
	for pad in pads:
		for corner in pad.outline(-0.01):
			expect_eq(height.height_at(corner.x, corner.y), pad.height, "level at %s" % corner)
	expect_true(pads[0].height != pads[1].height, "each at its own height")
	var biggest_step := 0.0
	for line in 40:
		var z := -72.0 + line * 0.7
		for index in 400:
			var x := 25.0 + index * 0.1
			biggest_step = maxf(
				biggest_step, absf(height.height_at(x + 0.1, z) - height.height_at(x, z))
			)
	expect_true(biggest_step < 0.08, "biggest step in 10 cm: %.3f" % biggest_step)
	return true


## A pad turns the way a building with the same yaw does.
func test_pad_turns_like_a_building() -> bool:
	var pad := FlatPad.new(Vector2(20, 6), Vector2(3, 4), 35.0)
	var building := Transform3D(Basis(Vector3.UP, deg_to_rad(35.0)), Vector3(3, 0, 4))
	var back := building * Vector3(9.9, 0.0, 5.9)
	expect_eq(pad.distance_to(Vector2(back.x, back.z)), 0.0, "the back corner is inside")
	var in_front := building * Vector3(0.0, 0.0, -2.5)
	expect_near(pad.distance_to(Vector2(in_front.x, in_front.z)), 2.0, 0.01, "2 m in front")
	return true


## Corners are round where streets meet, and the strip between the lanes stays
## grass, but is open at both joins.
func test_layers() -> bool:
	var regions := PlanRegions.new(DistrictStage.plan())
	var places: Dictionary[Vector2, PlanRegions.Layer] = {
		Vector2(0, 0): PlanRegions.Layer.ROAD,
		Vector2(2.95, 0): PlanRegions.Layer.ROAD,
		Vector2(3.1, 0): PlanRegions.Layer.KERB,
		Vector2(4, 0): PlanRegions.Layer.PAVEMENT,
		Vector2(5.1, 0): PlanRegions.Layer.GRASS,
		Vector2(75, -43): PlanRegions.Layer.ROAD,
		Vector2(100, -43): PlanRegions.Layer.ROAD,
		# Between two streets that meet at a right angle.
		Vector2(63.0, 37.5): PlanRegions.Layer.PAVEMENT,
		Vector2(66.9, 38.5): PlanRegions.Layer.ROAD,
		FAST_ROAD_AT_JOIN: PlanRegions.Layer.ROAD,
		Vector2(207, -190): PlanRegions.Layer.ROAD,
	}
	for place in places:
		expect_eq(regions.layer_at(place), places[place], "layer at %s" % place)
	for z: float in [-170.0, -100.0, -30.0, 40.0, 90.0]:
		var middle := Vector2(207.0 - 0.319 * (z + 190.0), z)
		expect_eq(regions.layer_at(middle), PlanRegions.Layer.GRASS_STRIP, "strip at %s" % z)
		var tracks := middle - Vector2(16.5, 0.0)
		expect_eq(regions.layer_at(tracks), PlanRegions.Layer.TRAM_BED, "tram bed at %s" % z)
	return true


## The built ground has no hole anywhere, and lies where the heights say.
func test_built_ground_is_whole() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var body := DistrictStage.ground()
	tree.root.add_child(body)
	await tree.physics_frame
	await tree.physics_frame
	expect_eq(body.collision_layer, PhysicsLayers.WORLD, "ground layer")
	var size := DistrictStage.plan().ground.size.grow(-0.1)
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var missed := 0
	for index in 5000:
		var point := size.position + size.size * Vector2(random.randf(), random.randf())
		if not DistrictStage.on_ground(body, point).is_finite():
			missed += 1
	expect_eq(missed, 0, "rays that fall through")
	body.free()
	expect_true(
		FileAccess.get_file_as_bytes(DistrictStage.GROUND_PATH).size() < 5 * 1024 * 1024,
		"the mesh file stays under 5 MB"
	)
	return true

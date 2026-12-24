extends "res://tests/test_case.gd"
## What stands in the built district, and that it stands right (spec 0005 AC-2,
## AC-6, AC-10, AC-11).

const DistrictStage := preload("res://tests/support/district_stage.gd")
const LOOP: Array[StringName] = [&"do_wilgi", &"cegielniana", &"ciesielska", &"zakopianska_south"]
const MAX_SLOPE := 0.07

var _ground: GroundBody


## 49 buildings of 11 kinds, 30 of them with a fence.
func test_counts() -> bool:
	var blocks := DistrictStage.blocks()
	var kinds: Dictionary[String, bool] = {}
	var buildings := blocks.get_node("District/Buildings").get_children()
	for building in buildings:
		kinds[building.scene_file_path] = true
	expect_eq(buildings.size(), 49, "buildings")
	expect_eq(kinds.size(), 11, "kinds of building")
	expect_eq(blocks.get_node("District/Fences").get_child_count(), 30, "fences")
	blocks.free()
	for row in DistrictStage.plan().house_rows:
		for index in range(1, row.buildings.size()):
			expect_true(row.buildings[index] != row.buildings[index - 1], "neighbours differ")
	return true


## Every building stands level: the ground is at its foot at every corner.
func test_buildings_stand_on_the_ground() -> bool:
	await _open_ground()
	var layout := PlanLayout.new(DistrictStage.plan(), DistrictStage.buildings())
	var placed := layout.buildings()
	for index in placed.size():
		var biggest := 0.0
		for corner in layout.pads[index].outline(-FlatPad.MARGIN + 0.05):
			var ground := DistrictStage.on_ground(_ground, corner)
			biggest = maxf(biggest, absf(ground.y - placed[index].place.origin.y))
		expect_true(
			biggest <= 0.05, "%s %d: ground %.3f m off" % [placed[index].id, index, biggest]
		)
	for fence in layout.fences():
		var heights: PackedFloat32Array = fence.properties[&"post_heights"]
		for index in heights.size():
			var post := fence.place * Vector3(0.0, heights[index], GardenFence.post_z(index))
			var ground := DistrictStage.on_ground(_ground, Vector2(post.x, post.z))
			expect_near(post.y, ground.y, 0.06, "a post at %s" % post)
	_ground.free()
	return true


## 5 m up to Zakopiańska, and no street of the loop is too steep.
func test_loop_is_gentle() -> bool:
	await _open_ground()
	var plan := DistrictStage.plan()
	var low := DistrictStage.on_ground(_ground, Vector2(0, -60)).y
	var high := DistrictStage.on_ground(_ground, Vector2(160, -60)).y
	expect_near(high - low, 5.0, 0.3, "Zakopiańska above Do Wilgi")
	for id in LOOP:
		var line := plan.find_street(id).line()
		var steepest := 0.0
		for metre in range(0, floori(line.length) - 2, 2):
			var from := line.point_at(metre)
			if Geometry2D.is_point_in_polygon(from, plan.edge):
				var here := DistrictStage.on_ground(_ground, from)
				var next := DistrictStage.on_ground(_ground, line.point_at(metre + 2))
				steepest = maxf(steepest, absf(next.y - here.y) / 2.0)
		expect_true(steepest <= MAX_SLOPE, "%s: steepest %.1f%%" % [id, steepest * 100.0])
	_ground.free()
	return true


## The built ground alone, ready for rays.
func _open_ground() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_ground = DistrictStage.ground()
	tree.root.add_child(_ground)
	for step in 2:
		await tree.physics_frame

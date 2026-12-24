extends "res://tests/test_case.gd"
## Nobody leaves the district (spec 0005 AC-9).

const WalkStage := preload("res://tests/support/walk_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const SEDAN := preload("res://shared/props/parked_sedan.tscn")
## Heroes start this far from the edge, and this far from each other.
const FROM_EDGE := 4.0
const EVERY := 10.0
const RUN_STEPS := 240
const JUMP_EVERY := 30
## Half the hidden wall is inside the edge, and so is the whole hero.
const TOLERANCE := 0.05


## Heroes sprint and jump at every side of the edge, straight and along it, and
## off the roof of a car next to it.
func test_nobody_gets_out() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var edge := DistrictStage.plan().edge
	var heroes: Dictionary[Player, String] = {}
	for index in edge.size():
		var line := StreetLine.new(
			PackedVector2Array([edge[index], edge[(index + 1) % edge.size()]])
		)
		var out := -StreetLine.right_of(line.direction_at(0.0))
		if Geometry2D.is_point_in_polygon(line.point_at(line.length / 2.0) + out, edge):
			out = -out
		var yaw := atan2(-out.x, -out.y)
		for step in maxi(1, floori(line.length / EVERY)):
			var point := line.point_at((step + 0.5) * EVERY) - out * FROM_EDGE
			if not Geometry2D.is_point_in_polygon(point, edge):
				continue
			var place := DistrictStage.on_ground(stage, point) + Vector3.UP * 0.05
			heroes[stage.add_hero(place, yaw)] = "side %d from %s" % [index, point]
		var beside := line.point_at(line.length / 2.0) - out * 1.5
		var car := SEDAN.instantiate() as Node3D
		car.position = DistrictStage.on_ground(stage, beside)
		car.rotation.y = yaw + PI / 2.0
		stage.add_child(car)
		var roof := car.position + Vector3.UP * 1.5
		heroes[stage.add_hero(roof, yaw)] = "a car roof at side %d" % index
	expect_true(heroes.size() > 80, "enough heroes try: %d" % heroes.size())
	await stage.steps(10)
	for along: Array in [[], [&"move_right"], [&"move_left"]]:
		await _sprint_and_jump(stage, along)
		for hero in heroes:
			var place := Vector2(hero.position.x, hero.position.z)
			var is_inside := Geometry2D.is_point_in_polygon(place, edge)
			expect_true(is_inside, "%s got out to %s, keys %s" % [heroes[hero], place, along])
			expect_true(hero.position.y > -6.0, "%s fell to %s" % [heroes[hero], hero.position])
	stage.close()
	return true


## Every kind of edge is there, in the colors and number of pieces from the plan.
func test_edge_pieces() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var pieces: Dictionary[String, int] = {}
	for node in stage.find_children("*", "MeshCopies", true, false):
		var copies := node as MeshCopies
		var kind := copies.name.rstrip("0123456789")
		pieces[kind] = pieces.get(kind, 0) + copies.multimesh.instance_count
		expect_eq(
			copies.get_node("Body").get_child_count(), copies.places.size(), "%s boxes" % kind
		)
		var is_thin := copies.solid_layer == PhysicsLayers.THIN_PROPS
		expect_eq(is_thin, kind == "Poles", "only poles are thin: %s" % kind)
	expect_eq(pieces["Garages"], 46 + 71, "garages")
	expect_eq(pieces["NoiseWall"], 104, "noise wall panels")
	expect_eq(pieces["PanelFence"], 23, "concrete fence panels")
	expect_eq(pieces["Roadworks"], 6 + 19 + 18, "roadworks boards")
	expect_eq(pieces["Pipe"], 1, "pipe")
	expect_true(pieces["Poles"] >= 15, "tram poles: %d" % pieces["Poles"])
	stage.close()
	return true


func _sprint_and_jump(stage: WalkStage, along: Array) -> void:
	var run: Array[StringName] = [&"move_forward", &"sprint"]
	run.append_array(along)
	var jump := run.duplicate()
	jump.append(&"jump")
	for step in RUN_STEPS / JUMP_EVERY:
		stage.hold(jump)
		await stage.steps(JUMP_EVERY / 2)
		stage.hold(run)
		await stage.steps(JUMP_EVERY / 2)

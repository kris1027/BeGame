extends "res://tests/test_case.gd"
## Where a lost car may stand, and what ground is hard (spec 0006 AC-7, AC-15).

const DistrictStage := preload("res://tests/support/district_stage.gd")


## Places are near, along the street, inside the map, and the ground is known.
func test_road_finder() -> bool:
	var plan := DistrictStage.plan()
	var roads := RoadFinder.new(plan)
	var spots := roads.spots_near(Vector3(3.0, 5.0, -30.0), PI)
	expect_eq(spots.size(), 8, "eight places")
	expect_near(spots[0].origin.x, 0.0, 0.1, "on Do Wilgi")
	expect_near(spots[0].origin.z, -30.0, 2.1, "the nearest first")
	expect_true((-spots[0].basis.z).z > 0.99, "facing the wanted way along it")
	for point: Vector3 in [Vector3(-400, 0, 400), Vector3(400, 0, -500)]:
		for spot in roads.spots_near(point, 0.0):
			var place := Vector2(spot.origin.x, spot.origin.z)
			expect_true(Geometry2D.is_point_in_polygon(place, plan.edge), "%s inside" % place)
	var hard: Dictionary[Vector3, bool] = {
		Vector3(0, 0, -30): true,
		Vector3(4.5, 9, -30): true,
		Vector3(100, 0, -43): true,
		Vector3(-60, 0, -80): false,
		Vector3(7, 0, -30): false,
	}
	for point in hard:
		expect_eq(roads.is_hard(point), hard[point], "hard at %s" % point)
	return true

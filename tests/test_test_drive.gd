extends "res://tests/test_case.gd"
## The drives that measure the speed of the game (spec 0006 AC-20).

const MainStage := preload("res://tests/support/main_stage.gd")


## The drives that measure the speed of the game really drive, and slide (AC-20).
func test_measured_drives() -> bool:
	for route: String in TestDrive.routes:
		var game := await MainStage.open()
		var drive := TestDrive.new()
		game.main.add_child(drive)
		expect_true(drive.start(route, game.fleet, game.swap), route)
		var car := game.fleet.get_cars()[0]
		var from := car.position
		var most_slide := 0.0
		for step in 450:
			await game.steps(1)
			var velocity := car.linear_velocity
			if velocity.length() > 5.0:
				most_slide = maxf(most_slide, absf(car.global_basis.x.dot(velocity.normalized())))
		expect_true(car.position.distance_to(from) > 30.0, "%s covers ground" % route)
		var is_right := most_slide > 0.5 if TestDrive.routes[route].has_slides else most_slide < 0.1
		expect_true(is_right, "%s slides as planned: %.2f" % [route, most_slide])
		game.close()
	return true

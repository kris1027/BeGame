extends "res://tests/test_case.gd"
## The name of the street you are on (spec 0005 AC-12).

const DistrictStage := preload("res://tests/support/district_stage.gd")


## The nearest named street within 25 m of its road.
func test_street_at() -> bool:
	var places: Dictionary[Vector2, String] = {
		Vector2(0, 8): "ul. Do Wilgi",
		Vector2(-7, -160): "ul. Cegielniana",
		Vector2(100, -200): "ul. Ciesielska",
		Vector2(35, -102): "ul. Deotymy",
		Vector2(68, -40): "ul. Hoffmanowej",
		# The entry of the parking lot has no name of its own.
		Vector2(84, -43): "ul. Hoffmanowej",
		Vector2(155, -20): "ul. Zakopiańska",
		Vector2(-27.9, 0): "ul. Do Wilgi",
		Vector2(-28.1, 0): "",
		Vector2(-100, -80): "",
	}
	for place in places:
		var street := StreetFinder.new(DistrictStage.plan()).street_at(place)
		expect_eq("" if street == null else street.display_name, places[place], "%s" % place)
	return true


## Walking around a corner changes the name once, not back and forth.
func test_no_flicker_at_a_corner() -> bool:
	var finder := StreetFinder.new(DistrictStage.plan())
	var names: Array[String] = []
	# Down Deotymy, then in small circles where it meets Hoffmanowej.
	for step in 40:
		_note(finder, Vector2(30.0 + step * 0.85, -102.5), names)
	for step in 60:
		_note(finder, Vector2(63.0, -103.5) + Vector2.from_angle(step * 0.5) * 1.5, names)
	expect_true(names.size() <= 2, "at most one change: %s" % [names])
	for step in 30:
		_note(finder, Vector2(64.0, -104.0 + step), names)
	expect_eq(names, ["ul. Deotymy", "ul. Hoffmanowej"] as Array[String], "the names on the way")
	return true


## The district tells the place of a moving target, at once and when it changes.
func test_follow() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var blocks := DistrictStage.blocks()
	tree.root.add_child(blocks)
	var places: Array[String] = []
	blocks.place_changed.connect(func(place: String) -> void: places.append(place))
	blocks.follow(null)
	expect_eq(places.size(), 0, "nobody to follow tells nothing")
	var target := Node3D.new()
	tree.root.add_child(target)
	target.position = Vector3(0, 0, 8)
	blocks.follow(target)
	expect_eq(places, ["Łagiewniki, ul. Do Wilgi"] as Array[String], "told at once")
	target.position = Vector3(-100, 0, -80)
	await tree.create_timer(0.6).timeout
	target.position = Vector3(-7, 0, -160)
	await tree.create_timer(0.6).timeout
	var expected: Array[String] = [
		"Łagiewniki, ul. Do Wilgi", "Łagiewniki", "Łagiewniki, ul. Cegielniana"
	]
	expect_eq(places, expected, "each place once")
	target.free()
	await tree.create_timer(0.3).timeout
	expect_eq(places, expected, "a gone target tells nothing")
	blocks.free()
	return true


func _note(finder: StreetFinder, point: Vector2, names: Array[String]) -> void:
	var name := finder.street_at(point).display_name
	if names.is_empty() or names[-1] != name:
		names.append(name)

extends "res://tests/test_case.gd"
## The two feel files and their rules (spec 0004 AC-14).

const MOVE_PATH := "res://features/player/hero_move.tres"
const CAMERA_PATH := "res://features/follow_camera/follow_camera.tres"


## The shipped files break no rule.
func test_shipped_files_validate() -> bool:
	expect_eq(_move().validate(), PackedStringArray(), "hero_move.tres")
	expect_eq(_camera().validate(), PackedStringArray(), "follow_camera.tres")
	return true


## Each broken number of the hero gives one problem that names it.
func test_broken_move_numbers() -> bool:
	for field in _number_fields(_move()):
		for bad: float in [0.0, -1.0, NAN, INF]:
			_expect_problem(_move(), field, bad)
	_expect_problem(_move(), "run_speed", 1.6)
	_expect_problem(_move(), "sprint_speed", 5.0)
	_expect_problem(_move(), "late_jump_time", 0.51)
	_expect_problem(_move(), "early_jump_time", 0.51)
	return true


## Each broken number of the camera gives one problem that names it.
func test_broken_camera_numbers() -> bool:
	for field in _number_fields(_camera()):
		for bad: float in [NAN, INF]:
			_expect_problem(_camera(), field, bad)
	var above_zero: Array[String] = [
		"distance",
		"pivot_height",
		"height_rate",
		"return_rate",
		"hide_distance",
		"mouse_degrees_per_pixel",
		"view_angle_rate",
	]
	for field in above_zero:
		_expect_problem(_camera(), field, 0.0)
		_expect_problem(_camera(), field, -1.0)
	_expect_problem(_camera(), "hide_distance", 3.6)
	for field: String in ["drift_delay", "drift_speed"]:
		_expect_problem(_camera(), field, -0.1)
	_expect_problem(_camera(), "min_pitch", -90.0)
	_expect_problem(_camera(), "min_pitch", 30.0)
	_expect_problem(_camera(), "max_pitch", 90.0)
	_expect_problem(_camera(), "start_pitch", -61.0)
	_expect_problem(_camera(), "start_pitch", 31.0)
	_expect_problem(_camera(), "view_angle", 29.0)
	_expect_problem(_camera(), "sprint_view_angle", 64.0)
	_expect_problem(_camera(), "sprint_view_angle", 111.0)
	return true


## Drift may be off and the camera may stand on either side.
func test_allowed_camera_numbers() -> bool:
	var allowed: Dictionary[String, float] = {
		"drift_delay": 0.0, "drift_speed": 0.0, "side_offset": -0.35
	}
	for field in allowed:
		var data := _camera()
		data.set(field, allowed[field])
		expect_eq(data.validate(), PackedStringArray(), "%s %s" % [field, allowed[field]])
	return true


## A number left out of a file is noticed, whichever one it is.
func test_empty_files_are_refused() -> bool:
	for pair: Array in [[HeroMoveData.new(), _move()], [FollowCameraData.new(), _camera()]]:
		for field in _number_fields(pair[0]):
			var data: Resource = pair[1].duplicate()
			data.set(field, pair[0].get(field))
			# A pitch of 0 is a fine value, so only its order can be wrong.
			if not field in ["max_pitch", "start_pitch"]:
				var problems: PackedStringArray = data.call("validate")
				expect_true(not problems.is_empty(), "a missing %s is refused" % field)
	return true


func _expect_problem(data: Resource, field: String, value: float) -> void:
	data.set(field, value)
	var problems: PackedStringArray = data.call("validate")
	expect_true(not problems.is_empty(), "%s %s is refused" % [field, value])
	var named := Array(problems).any(func(problem: String) -> bool: return field in problem)
	expect_true(named, "%s %s is named" % [field, value])


func _number_fields(data: Resource) -> PackedStringArray:
	var fields := PackedStringArray()
	for property in data.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["type"] == TYPE_FLOAT:
			fields.append(property["name"])
	return fields


func _move() -> HeroMoveData:
	return load(MOVE_PATH).duplicate() as HeroMoveData


func _camera() -> FollowCameraData:
	return load(CAMERA_PATH).duplicate() as FollowCameraData

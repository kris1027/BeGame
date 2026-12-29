extends "res://tests/test_case.gd"
## The rules of the car files: what is new in `VehicleData`, the shared feel and the
## shared sounds (spec 0006 AC-19).

const Shipped := preload("res://tests/support/shipped_data.gd")
const FEEL_PATH := "res://shared/cars/car_feel.tres"
const SOUNDS_PATH := "res://shared/cars/car_sounds.tres"
## Shared numbers that may be 0.
const MAY_BE_ZERO: Array[String] = [
	"tip_resistance",
	"steer_spare",
	"spin_from",
	"break_most_loss",
	"break_damage",
	"coast_brake",
	"air_level",
	"air_turn_damping",
	"air_tilt",
	"water_drag",
	"crash_damage",
]


func test_shipped_files_validate() -> bool:
	expect_eq(_feel().validate(), PackedStringArray(), "car_feel.tres")
	expect_eq(_sounds().validate(), PackedStringArray(), "car_sounds.tres")
	return true


## Every new number of a car has limits, and one left out is refused.
func test_vehicle_rules() -> bool:
	var fresh := VehicleData.new()
	var broken: Dictionary[String, Array] = {
		"handbrake_grip": [-0.1, 1.0, NAN],
		"max_steer": [9.0, 61.0, NAN],
		"slide_help": [-0.1, 1.1, NAN],
		"handbrake_spin": [-0.1, 20.1, NAN],
		"body_lean": [-0.1, 10.1, NAN],
		"engine_pitch_low": [-1.0, 1.6, NAN],
		"engine_pitch_high": [-1.0, 0.7, INF],
	}
	for field in broken:
		for bad: float in broken[field] + [fresh.get(field)]:
			_expect_problem(_sedan(), field, bad)
	for field: String in ["handbrake_grip", "slide_help", "handbrake_spin", "body_lean"]:
		var car := _sedan()
		car.set(field, 0.0)
		expect_eq(car.validate(), PackedStringArray(), "%s may be 0" % field)
	var silent := _sedan()
	silent.engine_sound = null
	expect_eq(silent.validate(), PackedStringArray(), "an engine may be silent")
	return true


## A scene that is not a car is refused.
func test_scene_must_be_a_car() -> bool:
	var car := _sedan()
	car.scene = load("res://shared/models/sedan.tscn") as PackedScene
	expect_eq(car.validate().size(), 1, "one problem")
	expect_true("Car" in car.validate()[0], "that says why: %s" % car.validate())
	return true


## The street plan, the bumper and the recovery all count on this size.
func test_no_car_is_bigger_than_parked_car_says() -> bool:
	for id: String in ["sedan", "sports"]:
		var vehicle := load(Shipped.VEHICLES_DIR + id + ".tres") as VehicleData
		var car := vehicle.scene.instantiate() as Car
		var box := (car.get_node("Lower") as CollisionShape3D).shape as BoxShape3D
		expect_true(box.size.x <= ParkedCar.SIZE.x, "%s is not too wide" % id)
		expect_true(box.size.z <= ParkedCar.SIZE.y, "%s is not too long" % id)
		car.free()
	return true


## Every broken or missing shared number gives one problem that names it.
func test_feel_rules() -> bool:
	var fresh := CarFeelData.new()
	for field in _number_fields(fresh):
		var broken: Array[float] = [-1.0, NAN, INF, fresh.get(field)]
		if not field in MAY_BE_ZERO:
			broken.append(0.0)
		for bad in broken:
			_expect_problem(_feel(), field, bad)
	for field: String in ["tip_resistance", "grip_firmness", "reverse_share", "break_most_loss"]:
		_expect_problem(_feel(), field, 1.1)
	_expect_problem(_feel(), "landing_from", _feel().crash_from - 0.1)
	var same := _feel()
	same.landing_from = same.crash_from
	expect_eq(same.validate(), PackedStringArray(), "landings may hurt like crashes")
	return true


## Engine, tyres and wind go on for as long as they are needed. Hits play once.
func test_shipped_sounds_loop() -> bool:
	var sounds := _sounds()
	var loops: Array[AudioStream] = [sounds.tyre_loop, sounds.wind_loop]
	for id: StringName in [&"sedan", &"sports"]:
		loops.append((load("res://shared/data/vehicles/%s.tres" % id) as VehicleData).engine_sound)
	for stream in loops:
		expect_true(stream is AudioStreamOggVorbis and stream.get(&"loop"), "a loop goes on")
	for stream: AudioStream in [
		sounds.light_hit, sounds.heavy_hit, sounds.wood_break, sounds.metal_hit
	]:
		expect_true(stream is AudioStreamOggVorbis and not stream.get(&"loop"), "a hit ends")
	return true


## The same for the sounds, but an empty sound is fine.
func test_sound_rules() -> bool:
	var fresh := CarSoundData.new()
	for field in _number_fields(fresh):
		for bad: float in [NAN, INF]:
			_expect_problem(_sounds(), field, bad)
		if field.ends_with("_db"):
			_expect_problem(_sounds(), field, 13.0)
		else:
			_expect_problem(_sounds(), field, -1.0)
	_expect_problem(_sounds(), "wind_full", 10.0)
	_expect_problem(_sounds(), "hit_full", 1.0)
	var silent := _sounds()
	for field: String in [
		"tyre_loop", "wind_loop", "light_hit", "heavy_hit", "wood_break", "metal_hit"
	]:
		silent.set(field, null)
	expect_eq(silent.validate(), PackedStringArray(), "every sound may be empty")
	return true


## All problems of a file are named at once.
func test_all_problems_at_once() -> bool:
	var fields := _number_fields(CarFeelData.new())
	expect_eq(CarFeelData.new().validate().size(), fields.size(), "an empty feel file")
	var car := VehicleData.new()
	expect_true(car.validate().size() >= 13, "an empty car file: %s" % car.validate())
	return true


func _expect_problem(data: Resource, field: String, value: float) -> void:
	data.set(field, value)
	var problems: PackedStringArray = data.call(&"validate")
	expect_eq(problems.size(), 1, "problems for %s %s: %s" % [field, value, problems])
	expect_true(field in "".join(problems), "%s %s is named" % [field, value])


func _number_fields(data: Resource) -> PackedStringArray:
	var fields := PackedStringArray()
	for property in data.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["type"] == TYPE_FLOAT:
			fields.append(property["name"])
	return fields


func _sedan() -> VehicleData:
	return load(Shipped.VEHICLES_DIR + "sedan.tres").duplicate() as VehicleData


func _feel() -> CarFeelData:
	return load(FEEL_PATH).duplicate() as CarFeelData


func _sounds() -> CarSoundData:
	return load(SOUNDS_PATH).duplicate() as CarSoundData

extends "res://tests/test_case.gd"
## Locks the plain data form of progress and the rules for reading it back
## (spec 0002 AC-10 to AC-13). Data read back is untrusted, so every refusal
## must leave the current progress exactly as it was.

const Shipped := preload("res://tests/support/shipped_data.gd")
const HANDGUN := WeaponData.Slot.HANDGUN
const AUTOMATIC := WeaponData.Slot.AUTOMATIC


## to_dict() -> JSON text -> from_dict() gives back the same progress.
func test_json_round_trip() -> bool:
	var data := Shipped.game_data()
	var source := _busy_progress(data)
	var text := JSON.stringify(source.to_dict())
	var copy := Shipped.started_progress(data)
	expect_eq(copy.from_dict(JSON.parse_string(text)), "", "from_dict accepts its own output")
	expect_eq(copy.get_money(), 1500, "money")
	expect_eq(copy.get_weapons().get_weapon_id(HANDGUN), &"pistol", "pistol")
	expect_eq(copy.get_weapons().get_ammo(HANDGUN), 34, "pistol ammo")
	expect_eq(copy.get_weapons().get_weapon_id(AUTOMATIC), &"smg", "smg")
	expect_eq(copy.get_weapons().get_ammo(AUTOMATIC), 90, "smg ammo")
	expect_eq(copy.get_weapons().get_weapon_id(WeaponData.Slot.MELEE), &"fists", "fists")
	var missions: Array[StringName] = [&"intro_ride", &"bank_job"]
	expect_eq(copy.get_completed_missions(), missions, "missions in order")
	var stats := copy.get_stats()
	expect_eq(stats.get_cars_stolen(), 7, "cars stolen")
	expect_near(stats.get_distance_driven_m(), 5230.5, 0.001, "distance")
	expect_eq(stats.get_times_busted(), 1, "busted")
	expect_eq(stats.get_times_wasted(), 2, "wasted")
	return true


## The dictionary matches the documented version 1 shape, with only JSON safe values.
func test_to_dict_shape() -> bool:
	var dict := _busy_progress(Shipped.game_data()).to_dict()
	expect_eq(dict["version"], ProgressCodec.DATA_VERSION, "version")
	expect_eq(dict["money"], 1500, "money")
	var weapons: Array = dict["weapons"]
	expect_eq(weapons.size(), 3, "three filled slots")
	expect_eq(weapons[1], {"id": "pistol", "ammo": 34}, "pistol entry, in slot order")
	expect_true(weapons[1]["id"] is String, "ids are plain text")
	expect_true(dict["completed_missions"][0] is String, "mission ids are plain text")
	expect_eq(dict["stats"]["cars_stolen"], 7, "stats inside")
	return true


## A successful load emits the full refresh, not mission signals.
func test_load_refreshes_listeners() -> bool:
	var data := Shipped.game_data()
	var saved := _busy_progress(data).to_dict()
	var target := Shipped.started_progress(data)
	var log := Shipped.record_signals(target)
	target.from_dict(saved)
	expect_eq(log.size(), 7, "money plus weapon and ammo for each of 3 slots")
	expect_eq(log[0], ["money", 1500], "money first")
	for entry in log:
		expect_true(entry[0] != "mission", "no mission_completed for loaded missions")
	return true


## Every kind of bad data is refused with a message, and nothing changes.
func test_refuses_bad_data() -> bool:
	var data := Shipped.game_data()
	var cases := {
		"not a dictionary": "hello",
		"version 2": _with(["version"], 2),
		"version 1.5": _with(["version"], 1.5),
		"version 0": _with(["version"], 0),
		"money as text": _with(["money"], "1500"),
		"money 1e30": _with(["money"], 1e30),
		"negative money": _with(["money"], -1),
		"money NaN": _with(["money"], NAN),
		"weapons not a list": _with(["weapons"], {}),
		"weapon entry not a dictionary": _with(["weapons"], ["pistol"]),
		"weapon id not text": _with(["weapons"], [{"id": 5, "ammo": 1}]),
		"negative ammo": _with(["weapons"], [{"id": "pistol", "ammo": -3}]),
		"duplicate mission": _with(["completed_missions"], ["a", "a"]),
		"empty mission id": _with(["completed_missions"], [""]),
		"mission id not text": _with(["completed_missions"], [3]),
		"stats not a dictionary": _with(["stats"], []),
		"negative counter": _with(["stats", "times_busted"], -1),
		"distance as text": _with(["stats", "distance_driven_m"], "far"),
		"negative distance": _with(["stats", "distance_driven_m"], -1.0),
	}
	var missing_key := _valid_dict()
	missing_key.erase("stats")
	cases["missing stats"] = missing_key
	var missing_stat := _valid_dict()
	(missing_stat["stats"] as Dictionary).erase("cars_stolen")
	cases["missing stats.cars_stolen"] = missing_stat
	for label: String in cases:
		var progress := _busy_progress(data)
		var before := progress.to_dict()
		var log := Shipped.record_signals(progress)
		var problem := progress.from_dict(cases[label])
		expect_true(not problem.is_empty(), "%s refused" % label)
		expect_eq(progress.to_dict(), before, "%s leaves progress untouched" % label)
		expect_eq(log.size(), 0, "%s emits nothing" % label)
	var not_set_up := PlayerProgress.new()
	expect_true(not not_set_up.from_dict(_valid_dict()).is_empty(), "refused before setup()")
	return true


## Extra keys are ignored, and whole floats (as JSON gives back) are accepted.
func test_accepts_extra_keys_and_json_floats() -> bool:
	var dict := _valid_dict()
	dict["future_field"] = true
	dict["money"] = 250.0
	var progress := Shipped.started_progress()
	expect_eq(progress.from_dict(dict), "", "accepted")
	expect_eq(progress.get_money(), 250, "money read from a whole float")
	return true


## Weapons no longer in the game, and second weapons in a slot, are dropped;
## money and ammo over their caps are clamped.
func test_drops_and_clamps() -> bool:
	var dict := _valid_dict()
	dict["money"] = 5_000_000_000
	dict["weapons"] = [
		{"id": "removed_gun", "ammo": 10},
		{"id": "pistol", "ammo": 9999},
		{"id": "pistol", "ammo": 5},
		{"id": "smg", "ammo": 12},
	]
	var progress := Shipped.started_progress()
	expect_eq(progress.from_dict(dict), "", "accepted with drops")
	expect_eq(progress.get_money(), PlayerProgress.MONEY_CAP, "money clamped to the cap")
	expect_eq(progress.get_weapons().get_weapon_id(HANDGUN), &"pistol", "pistol kept")
	expect_eq(progress.get_weapons().get_ammo(HANDGUN), 120, "ammo clamped to max_ammo")
	expect_eq(progress.get_weapons().get_ammo(AUTOMATIC), 12, "smg kept")
	expect_eq(
		progress.get_weapons().get_weapon_id(WeaponData.Slot.MELEE), &"", "no fists in this data"
	)
	return true


func _busy_progress(data: GameData) -> PlayerProgress:
	var progress := Shipped.started_progress(data)
	progress.add_money(1500)
	progress.get_weapons().give_weapon(&"pistol", 34)
	progress.get_weapons().give_weapon(&"smg", 90)
	progress.complete_mission(&"intro_ride")
	progress.complete_mission(&"bank_job")
	var stats := progress.get_stats()
	for i in 7:
		stats.add_car_stolen()
	stats.add_distance_driven(5230.5)
	stats.add_busted()
	stats.add_wasted()
	stats.add_wasted()
	return progress


func _valid_dict() -> Dictionary:
	return {
		"version": 1,
		"money": 100,
		"weapons": [{"id": "pistol", "ammo": 12}],
		"completed_missions": ["intro_ride"],
		"stats":
		{"cars_stolen": 1, "distance_driven_m": 10.0, "times_busted": 0, "times_wasted": 0},
	}


## A valid dictionary with one value, found by `keys`, replaced.
func _with(keys: Array, value: Variant) -> Dictionary:
	var dict := _valid_dict()
	var holder: Dictionary = dict
	for i in keys.size() - 1:
		holder = holder[keys[i]]
	holder[keys[-1]] = value
	return dict

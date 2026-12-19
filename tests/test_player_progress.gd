extends "res://tests/test_case.gd"
## Locks the rules `PlayerProgress` and `ProgressStats` keep (spec 0002 AC-5 to
## AC-10). Some checks hit `push_error` paths on purpose; the runner counts
## failed checks, not error lines.

const Shipped := preload("res://tests/support/shipped_data.gd")
const HANDGUN := WeaponData.Slot.HANDGUN
const AUTOMATIC := WeaponData.Slot.AUTOMATIC
const MELEE := WeaponData.Slot.MELEE


## A new game from the shipped file: $0, only fists, no missions, zero stats.
func test_new_game_from_shipped_file() -> bool:
	var progress := Shipped.started_progress()
	expect_eq(progress.get_money(), 0, "money")
	expect_eq(progress.get_weapons().get_weapon_id(MELEE), &"fists", "melee slot holds fists")
	expect_eq(progress.get_weapons().get_ammo(MELEE), 0, "fists hold no ammo")
	expect_eq(progress.get_weapons().get_weapon_id(HANDGUN), &"", "handgun slot empty")
	expect_eq(progress.get_weapons().get_weapon_id(AUTOMATIC), &"", "automatic slot empty")
	expect_eq(progress.get_completed_missions(), [] as Array[StringName], "no missions")
	_expect_zero_stats(progress.get_stats())
	return true


## start_new_game() resets what came before, keeps the same stats object, and
## emits the full refresh in order.
func test_new_game_resets_and_refreshes() -> bool:
	var progress := Shipped.started_progress()
	var stats := progress.get_stats()
	progress.add_money(500)
	progress.get_weapons().give_weapon(&"pistol", 30)
	progress.complete_mission(&"intro")
	stats.add_car_stolen()
	var log := Shipped.record_signals(progress)
	expect_true(progress.start_new_game(Shipped.new_game()), "start_new_game succeeds")
	expect_eq(progress.get_money(), 0, "money reset")
	expect_eq(progress.get_weapons().get_weapon_id(HANDGUN), &"", "pistol gone")
	expect_true(not progress.has_completed(&"intro"), "missions reset")
	expect_true(progress.get_stats() == stats, "same stats object")
	_expect_zero_stats(stats)
	var refresh: Array[Array] = [
		["money", 0],
		["weapon", MELEE, &"fists"],
		["ammo", MELEE, 0],
		["weapon", HANDGUN, &""],
		["ammo", HANDGUN, 0],
		["weapon", AUTOMATIC, &""],
		["ammo", AUTOMATIC, 0],
	]
	expect_eq(log, refresh, "full refresh in slot order")
	return true


## A bad NewGameData changes nothing.
func test_bad_new_game_changes_nothing() -> bool:
	var progress := Shipped.started_progress()
	progress.add_money(100)
	var log := Shipped.record_signals(progress)
	var bad := NewGameData.new()
	bad.start_money = -5
	expect_true(not progress.start_new_game(bad), "invalid new game refused")
	expect_true(not progress.start_new_game(null), "null refused")
	var unknown := (load(Shipped.WEAPONS_DIR + "pistol.tres") as WeaponData).duplicate()
	unknown.id = &"not_in_catalog"
	var stranger := NewGameData.new()
	stranger.start_weapons = [unknown]
	expect_true(not progress.start_new_game(stranger), "a weapon not in GameData refused")
	expect_eq(progress.get_money(), 100, "money untouched")
	expect_eq(log.size(), 0, "nothing emitted")
	var not_set_up := PlayerProgress.new()
	expect_true(not not_set_up.start_new_game(Shipped.new_game()), "refused before setup()")
	return true


## add, spend and penalty rules, with one signal per real change.
func test_money() -> bool:
	var progress := Shipped.started_progress()
	var log := Shipped.record_signals(progress)
	progress.add_money(1500)
	expect_true(not progress.spend_money(2000), "cannot spend more than held")
	expect_true(progress.spend_money(500), "can spend what is held")
	expect_eq(progress.take_penalty(5000), 1000, "penalty takes what there is")
	expect_eq(progress.get_money(), 0, "penalty stops at 0")
	expect_eq(progress.take_penalty(10), 0, "nothing to take at 0")
	expect_eq(log, [["money", 1500], ["money", 1000], ["money", 0]] as Array[Array], "signals")
	return true


## Money stops at the cap without overflowing, and 0 or less is refused.
func test_money_cap_and_refusals() -> bool:
	var progress := Shipped.started_progress()
	progress.add_money(PlayerProgress.MONEY_CAP - 10)
	var log := Shipped.record_signals(progress)
	progress.add_money(9_223_372_036_854_775_807)
	expect_eq(progress.get_money(), PlayerProgress.MONEY_CAP, "stops at the cap")
	progress.add_money(1)
	expect_eq(log.size(), 1, "no signal once at the cap")
	progress.add_money(0)
	progress.add_money(-5)
	expect_true(not progress.spend_money(0), "spend 0 refused")
	expect_eq(progress.take_penalty(-1), 0, "penalty below 0 refused")
	expect_eq(progress.get_money(), PlayerProgress.MONEY_CAP, "refusals change nothing")
	expect_eq(log.size(), 1, "refusals emit nothing")
	return true


## One weapon per slot, ammo caps, and replacement.
func test_weapon_slots() -> bool:
	var progress := Shipped.started_progress()
	var log := Shipped.record_signals(progress)
	expect_true(progress.get_weapons().give_weapon(&"pistol", 12), "pistol given")
	expect_eq(log, [["weapon", HANDGUN, &"pistol"], ["ammo", HANDGUN, 12]] as Array[Array], "new")
	log.clear()
	expect_true(progress.get_weapons().give_weapon(&"pistol", 500), "more pistol ammo")
	expect_eq(progress.get_weapons().get_ammo(HANDGUN), 120, "ammo capped at max_ammo")
	expect_eq(log, [["ammo", HANDGUN, 120]] as Array[Array], "only ammo_changed for more ammo")
	log.clear()
	expect_true(not progress.get_weapons().give_weapon(&"pistol", 5), "nothing changes at the cap")
	expect_eq(log.size(), 0, "nothing emitted at the cap")
	expect_true(progress.get_weapons().give_weapon(&"smg", 1000), "smg given")
	expect_eq(progress.get_weapons().get_ammo(AUTOMATIC), 300, "smg ammo capped")
	expect_eq(
		progress.get_weapons().get_weapon_id(HANDGUN), &"pistol", "smg leaves the pistol alone"
	)
	expect_true(not progress.get_weapons().give_weapon(&"fists", 50), "fists again change nothing")
	expect_eq(progress.get_weapons().get_ammo(MELEE), 0, "fists still hold 0 ammo")
	expect_true(not progress.get_weapons().give_weapon(&"nope", 1), "unknown weapon refused")
	expect_true(not progress.get_weapons().give_weapon(&"pistol", -1), "negative ammo refused")
	return true


## A different weapon of the same slot replaces the old one with its own ammo.
func test_replacing_a_weapon() -> bool:
	var data := Shipped.game_data()
	var revolver := (data.get_weapon(&"pistol")).duplicate() as WeaponData
	revolver.id = &"revolver"
	revolver.max_ammo = 36
	expect_eq(data.add_weapon(revolver), "", "revolver added")
	var progress := Shipped.started_progress(data)
	progress.get_weapons().give_weapon(&"pistol", 100)
	var log := Shipped.record_signals(progress)
	expect_true(progress.get_weapons().give_weapon(&"revolver", 50), "revolver replaces the pistol")
	expect_eq(progress.get_weapons().get_weapon_id(HANDGUN), &"revolver", "slot holds the revolver")
	expect_eq(progress.get_weapons().get_ammo(HANDGUN), 36, "ammo is the given amount, capped")
	expect_eq(
		log, [["weapon", HANDGUN, &"revolver"], ["ammo", HANDGUN, 36]] as Array[Array], "signals"
	)
	return true


## use_ammo() never goes below 0.
func test_use_ammo() -> bool:
	var progress := Shipped.started_progress()
	progress.get_weapons().give_weapon(&"pistol", 10)
	var log := Shipped.record_signals(progress)
	expect_true(progress.get_weapons().use_ammo(HANDGUN, 4), "4 rounds used")
	expect_eq(progress.get_weapons().get_ammo(HANDGUN), 6, "6 left")
	expect_true(not progress.get_weapons().use_ammo(HANDGUN, 7), "too few rounds")
	expect_true(not progress.get_weapons().use_ammo(AUTOMATIC, 1), "empty slot")
	expect_true(not progress.get_weapons().use_ammo(MELEE, 1), "fists use no ammo")
	expect_true(not progress.get_weapons().use_ammo(HANDGUN, 0), "0 rounds refused")
	expect_eq(progress.get_weapons().get_ammo(HANDGUN), 6, "refusals change nothing")
	expect_eq(log, [["ammo", HANDGUN, 6]] as Array[Array], "one signal for the one real change")
	return true


## clear_weapons() empties every filled slot in slot order.
func test_clear_weapons() -> bool:
	var progress := Shipped.started_progress()
	progress.get_weapons().give_weapon(&"smg", 30)
	var log := Shipped.record_signals(progress)
	progress.get_weapons().clear_weapons()
	var expected: Array[Array] = [
		["weapon", MELEE, &""],
		["ammo", MELEE, 0],
		["weapon", AUTOMATIC, &""],
		["ammo", AUTOMATIC, 0],
	]
	expect_eq(log, expected, "filled slots emptied in slot order")
	expect_eq(progress.get_weapons().get_weapon_id(MELEE), &"", "no fists")
	return true


## A mission is recorded once; repeats and empty ids change nothing.
func test_missions() -> bool:
	var progress := Shipped.started_progress()
	var log := Shipped.record_signals(progress)
	progress.complete_mission(&"intro_ride")
	progress.complete_mission(&"intro_ride")
	progress.complete_mission(&"")
	expect_true(progress.has_completed(&"intro_ride"), "recorded")
	expect_eq(progress.get_completed_missions(), [&"intro_ride"] as Array[StringName], "once")
	expect_eq(log, [["mission", &"intro_ride"]] as Array[Array], "one signal")
	progress.get_completed_missions().clear()
	expect_true(progress.has_completed(&"intro_ride"), "the returned list is a copy")
	return true


## Stats only go up; bad distances are refused; no signals.
func test_stats() -> bool:
	var progress := Shipped.started_progress()
	var log := Shipped.record_signals(progress)
	var stats := progress.get_stats()
	stats.add_car_stolen()
	stats.add_car_stolen()
	stats.add_busted()
	stats.add_wasted()
	stats.add_busted(3)
	stats.add_distance_driven(120.5)
	for bad: float in [0.0, -3.0, NAN, INF]:
		stats.add_distance_driven(bad)
	for bad_count: int in [0, -2]:
		stats.add_car_stolen(bad_count)
		stats.add_busted(bad_count)
		stats.add_wasted(bad_count)
	expect_eq(stats.get_cars_stolen(), 2, "cars stolen, a count of 0 or less refused")
	expect_eq(stats.get_times_busted(), 4, "busted, counts add up")
	expect_eq(stats.get_times_wasted(), 1, "wasted")
	expect_eq(stats.get_distance_driven_m(), 120.5, "bad distances refused")
	expect_eq(log.size(), 0, "stats emit no signal")
	return true


func _expect_zero_stats(stats: ProgressStats) -> void:
	expect_eq(stats.get_cars_stolen(), 0, "cars stolen 0")
	expect_eq(stats.get_distance_driven_m(), 0.0, "distance 0")
	expect_eq(stats.get_times_busted(), 0, "busted 0")
	expect_eq(stats.get_times_wasted(), 0, "wasted 0")

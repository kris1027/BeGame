class_name ProgressCodec
extends RefCounted
## Turns a `PlayerProgress` into plain, JSON safe data and back. Static functions
## only, no state.
##
## Data read back is untrusted (it comes from the player's folder), so
## `decode_into()` checks every type and range before using any of it, and
## refuses on the first problem.

## The format version `encode()` writes and the newest `decode_into()` reads.
const DATA_VERSION := 1
## The keys every progress dictionary must have.
const TOP_KEYS: Array[String] = ["version", "money", "weapons", "completed_missions", "stats"]
## The whole number keys inside `stats`.
const COUNTER_KEYS: Array[String] = ["cars_stolen", "times_busted", "times_wasted"]
## The distance key inside `stats`.
const DISTANCE_KEY := "distance_driven_m"
## The biggest whole number a float holds exactly (2^53). Bigger floats are
## refused rather than converted, so `1e30` can never wrap around.
const MAX_WHOLE := 9_007_199_254_740_992.0


## The version `DATA_VERSION` dictionary for `progress`, built from its public getters.
static func encode(progress: PlayerProgress) -> Dictionary:
	var weapons: Array[Dictionary] = []
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		var weapon_id := progress.get_weapon_id(slot)
		if weapon_id != &"":
			weapons.append({"id": String(weapon_id), "ammo": progress.get_ammo(slot)})
	var missions: Array[String] = []
	for mission_id in progress.get_completed_missions():
		missions.append(String(mission_id))
	var stats := progress.get_stats()
	return {
		"version": DATA_VERSION,
		"money": progress.get_money(),
		"weapons": weapons,
		"completed_missions": missions,
		"stats":
		{
			"cars_stolen": stats.get_cars_stolen(),
			DISTANCE_KEY: stats.get_distance_driven_m(),
			"times_busted": stats.get_times_busted(),
			"times_wasted": stats.get_times_wasted(),
		},
	}


## Checks `data`, then fills `target` (a fresh `PlayerProgress` already set up
## with `game_data`) through its public functions. Returns an empty string on
## success, else the first problem found, with `target` left unfilled.
static func decode_into(data: Variant, game_data: GameData, target: PlayerProgress) -> String:
	var problem := _check(data, game_data, target)
	if problem.is_empty():
		_fill(data, game_data, target)
	return problem


static func _check(data: Variant, game_data: GameData, target: PlayerProgress) -> String:
	if game_data == null or target == null:
		return "no GameData: call setup() before from_dict()"
	if not data is Dictionary:
		return "progress data is not a dictionary"
	var problem := _check_keys(data)
	if problem.is_empty():
		problem = _check_numbers(data)
	if problem.is_empty():
		problem = _check_weapons(data["weapons"])
	if problem.is_empty():
		problem = _check_missions(data["completed_missions"])
	return problem


static func _check_keys(data: Dictionary) -> String:
	for key in TOP_KEYS:
		if not data.has(key):
			return 'missing key "%s"' % key
	if not data["stats"] is Dictionary:
		return "stats is not a dictionary"
	var stats: Dictionary = data["stats"]
	for key: String in COUNTER_KEYS + [DISTANCE_KEY]:
		if not stats.has(key):
			return 'missing key "stats.%s"' % key
	return ""


static func _check_numbers(data: Dictionary) -> String:
	var version := whole_number(data["version"])
	if version < 1 or version > DATA_VERSION:
		return "version must be a whole number from 1 to %d" % DATA_VERSION
	if whole_number(data["money"]) < 0:
		return "money must be a whole number, 0 or more"
	var stats: Dictionary = data["stats"]
	for key in COUNTER_KEYS:
		if whole_number(stats[key]) < 0:
			return "stats.%s must be a whole number, 0 or more" % key
	var distance: Variant = stats[DISTANCE_KEY]
	if not (distance is int or distance is float) or not is_finite(distance) or distance < 0:
		return "stats.%s must be a finite number, 0 or more" % DISTANCE_KEY
	return ""


static func _check_weapons(weapons: Variant) -> String:
	if not weapons is Array:
		return "weapons is not a list"
	for entry: Variant in weapons:
		if not entry is Dictionary:
			return "a weapons entry is not a dictionary"
		var weapon: Dictionary = entry
		if not weapon.get("id") is String:
			return "a weapons entry has no text id"
		if whole_number(weapon.get("ammo")) < 0:
			return 'weapon "%s" ammo must be a whole number, 0 or more' % weapon["id"]
	return ""


static func _check_missions(missions: Variant) -> String:
	if not missions is Array:
		return "completed_missions is not a list"
	var seen := {}
	for mission_id: Variant in missions:
		if not mission_id is String or (mission_id as String).is_empty():
			return "completed_missions holds an empty or non text id"
		if seen.has(mission_id):
			return 'completed_missions lists "%s" twice' % mission_id
		seen[mission_id] = true
	return ""


## Fills `target` from already checked data. Drops weapons no longer in
## `GameData` and weapons whose slot an earlier entry took, each with a warning.
## Money and ammo above their caps are clamped by the normal public rules.
static func _fill(data: Dictionary, game_data: GameData, target: PlayerProgress) -> void:
	var money := whole_number(data["money"])
	if money > 0:
		target.add_money(mini(money, PlayerProgress.MONEY_CAP))
	for weapon: Dictionary in data["weapons"]:
		var weapon_id := StringName(weapon["id"] as String)
		if not game_data.has_weapon(weapon_id):
			push_warning('Progress load: weapon "%s" is no longer in the game, dropped' % weapon_id)
			continue
		var slot := game_data.get_weapon(weapon_id).slot
		if target.get_weapon_id(slot) != &"":
			push_warning(
				'Progress load: weapon "%s" uses a slot already filled, dropped' % weapon_id
			)
			continue
		target.give_weapon(weapon_id, whole_number(weapon["ammo"]))
	for mission_id: String in data["completed_missions"]:
		target.complete_mission(StringName(mission_id))
	var stats: Dictionary = data["stats"]
	target.get_stats().restore(
		whole_number(stats["cars_stolen"]),
		float(stats[DISTANCE_KEY]),
		whole_number(stats["times_busted"]),
		whole_number(stats["times_wasted"])
	)


## `value` as a whole number 0 or more, or -1 when it is not one. JSON gives every
## number back as a float, so a finite float holding a whole number up to
## `MAX_WHOLE` is accepted too.
static func whole_number(value: Variant) -> int:
	if value is int:
		return value if value >= 0 else -1
	if value is float and is_finite(value) and value >= 0.0 and value <= MAX_WHOLE:
		var number: float = value
		if number == floorf(number):
			return int(number)
	return -1

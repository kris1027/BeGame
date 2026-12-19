class_name ProgressCodec
extends RefCounted
## Turns a `PlayerProgress` into plain, JSON safe data and back. Static functions
## only, no state.
##
## Data read back is untrusted (it comes from the player's folder), so
## `decode_into()` checks every type and range before using any of it, and
## refuses on the first problem, in the order spec 0002 lists.

## The format version `encode()` writes and the newest `decode_into()` reads.
const DATA_VERSION := 1
## The keys every progress dictionary must have.
const TOP_KEYS: Array[String] = ["version", "money", "weapons", "completed_missions", "stats"]
## The stats keys, one per stat.
const CARS_STOLEN_KEY := "cars_stolen"
const DISTANCE_KEY := "distance_driven_m"
const TIMES_BUSTED_KEY := "times_busted"
const TIMES_WASTED_KEY := "times_wasted"
## The whole number keys inside `stats`.
const COUNTER_KEYS: Array[String] = [CARS_STOLEN_KEY, TIMES_BUSTED_KEY, TIMES_WASTED_KEY]
## The biggest whole number a float holds exactly (2^53). Bigger floats are
## refused rather than converted, so `1e30` can never wrap around.
const MAX_WHOLE := 9_007_199_254_740_992.0


## The version `DATA_VERSION` dictionary for `progress`, built from its public getters.
static func encode(progress: PlayerProgress) -> Dictionary:
	var weapons: Array[Dictionary] = []
	var owned := progress.get_weapons()
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		var weapon_id := owned.get_weapon_id(slot)
		if weapon_id != &"":
			weapons.append({"id": String(weapon_id), "ammo": owned.get_ammo(slot)})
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
			CARS_STOLEN_KEY: stats.get_cars_stolen(),
			DISTANCE_KEY: stats.get_distance_driven_m(),
			TIMES_BUSTED_KEY: stats.get_times_busted(),
			TIMES_WASTED_KEY: stats.get_times_wasted(),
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


## Whole number types first, then the version range, then no negatives.
static func _check_numbers(data: Dictionary) -> String:
	var stats: Dictionary = data["stats"]
	var fields := {"version": data["version"], "money": data["money"]}
	for key in COUNTER_KEYS:
		fields["stats." + key] = stats[key]
	for field: String in fields:
		if not _is_whole(fields[field]):
			return "%s must be a whole number" % field
	var version := _to_whole(data["version"])
	if version < 1 or version > DATA_VERSION:
		return "version must be from 1 to %d" % DATA_VERSION
	for field: String in fields:
		if _to_whole(fields[field]) < 0:
			return "%s must be 0 or more" % field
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
		if not _is_whole(weapon.get("ammo")) or _to_whole(weapon["ammo"]) < 0:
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
	var money := _to_whole(data["money"])
	if money > 0:
		target.add_money(mini(money, PlayerProgress.MONEY_CAP))
	var owned := target.get_weapons()
	for weapon: Dictionary in data["weapons"]:
		var weapon_id := StringName(weapon["id"] as String)
		if not game_data.has_weapon(weapon_id):
			push_warning('Progress load: weapon "%s" is no longer in the game, dropped' % weapon_id)
			continue
		var slot := game_data.get_weapon(weapon_id).slot
		if owned.get_weapon_id(slot) != &"":
			push_warning(
				'Progress load: weapon "%s" uses a slot already filled, dropped' % weapon_id
			)
			continue
		owned.give_weapon(weapon_id, _to_whole(weapon["ammo"]))
	for mission_id: String in data["completed_missions"]:
		target.complete_mission(StringName(mission_id))
	_fill_stats(data["stats"], target.get_stats())


## Adds the checked stats to `stats`, which is fresh (all 0), through its public
## `add_*` functions, so stats still only ever go up.
static func _fill_stats(saved: Dictionary, stats: ProgressStats) -> void:
	var adders := {
		CARS_STOLEN_KEY: stats.add_car_stolen,
		TIMES_BUSTED_KEY: stats.add_busted,
		TIMES_WASTED_KEY: stats.add_wasted,
	}
	for key: String in adders:
		var count := _to_whole(saved[key])
		if count > 0:
			(adders[key] as Callable).call(count)
	var distance := float(saved[DISTANCE_KEY])
	if distance > 0.0:
		stats.add_distance_driven(distance)


## True when `value` is an `int`, or a finite `float` holding a whole number no
## bigger than `MAX_WHOLE` either way. JSON gives every number back as a float.
static func _is_whole(value: Variant) -> bool:
	if value is int:
		return true
	if value is float and is_finite(value) and absf(value) <= MAX_WHOLE:
		var number: float = value
		return number == floorf(number)
	return false


## `value` as an `int`. Only call it after `_is_whole(value)` said yes.
static func _to_whole(value: Variant) -> int:
	return int(value)

class_name PlayerProgress
extends RefCounted
## Everything the player earns and keeps: money, owned weapons with their ammo
## (`get_weapons()`), finished missions and stats (`get_stats()`). `main`
## creates one and hands it down through `setup()`; save and load later only
## write `to_dict()` and read `from_dict()`.
##
## Health, wanted level, the selected weapon and the loaded magazine are not
## kept here: they belong to the scene that owns them.

## Money changed. Carries the new amount.
signal money_changed(money: int)
## A mission was just finished for the first time.
signal mission_completed(mission_id: StringName)

## Most money the player can hold.
const MONEY_CAP := 999_999_999

var _game_data: GameData
var _money := 0
var _weapons := ProgressWeapons.new()
var _completed_missions: Array[StringName] = []
var _stats := ProgressStats.new()


## Gives this object the catalog it reads weapon numbers from. Call once, first.
func setup(game_data: GameData) -> void:
	if game_data == null:
		push_error("PlayerProgress.setup: game_data is null")
		return
	_game_data = game_data
	_weapons.setup(game_data)


## Resets everything, then applies `new_game`. All or nothing: on any problem it
## logs with `push_error`, changes nothing and returns `false`. On success every
## listener gets a full refresh (money, then each slot's weapon and ammo).
func start_new_game(new_game: NewGameData) -> bool:
	if new_game == null:
		push_error("PlayerProgress.start_new_game: new_game is null")
		return false
	var problem := _replace_with(
		func(fresh: PlayerProgress) -> String: return new_game.fill_into(fresh, _game_data)
	)
	if not problem.is_empty():
		push_error("PlayerProgress.start_new_game: %s" % problem)
	return problem.is_empty()


## Money held, from 0 to `MONEY_CAP`.
func get_money() -> int:
	return _money


## Adds money, stopping at `MONEY_CAP`. Refuses 0 or less with `push_error`.
func add_money(amount: int) -> void:
	if not _is_above_zero(amount, "add_money"):
		return
	var added := mini(amount, MONEY_CAP - _money)
	if added == 0:
		return
	_money += added
	money_changed.emit(_money)


## Spends money. Returns `false` and changes nothing when the player has too
## little. Refuses 0 or less with `push_error`.
func spend_money(amount: int) -> bool:
	if not _is_above_zero(amount, "spend_money"):
		return false
	if amount > _money:
		return false
	_money -= amount
	money_changed.emit(_money)
	return true


## Takes up to `amount`, stopping at 0, and returns what was taken. Refuses 0 or
## less with `push_error`.
func take_penalty(amount: int) -> int:
	if not _is_above_zero(amount, "take_penalty"):
		return 0
	var taken := mini(amount, _money)
	if taken == 0:
		return 0
	_money -= taken
	money_changed.emit(_money)
	return taken


## The live weapons object. It stays the same object for the life of this progress.
func get_weapons() -> ProgressWeapons:
	return _weapons


## Records a finished mission once. Finishing it again changes nothing.
## Refuses an empty id with `push_error`.
func complete_mission(mission_id: StringName) -> void:
	if mission_id == &"":
		push_error("PlayerProgress.complete_mission: mission_id is empty")
		return
	if _completed_missions.has(mission_id):
		return
	_completed_missions.append(mission_id)
	mission_completed.emit(mission_id)


## True when this mission was finished.
func has_completed(mission_id: StringName) -> bool:
	return _completed_missions.has(mission_id)


## A copy of the finished mission ids, in the order they were finished.
func get_completed_missions() -> Array[StringName]:
	return _completed_missions.duplicate()


## The live stats object. It stays the same object for the life of this progress.
func get_stats() -> ProgressStats:
	return _stats


## This progress as plain, JSON safe data (format version `ProgressCodec.DATA_VERSION`).
func to_dict() -> Dictionary:
	return ProgressCodec.encode(self)


## Replaces this progress with `data`, which is untrusted (read from a file).
## Returns an empty string on success, else the problem (also logged with
## `push_error`), leaving progress untouched. On success every listener gets a
## full refresh.
func from_dict(data: Variant) -> String:
	var problem := _replace_with(
		func(fresh: PlayerProgress) -> String:
			return ProgressCodec.decode_into(data, _game_data, fresh)
	)
	if not problem.is_empty():
		push_error("PlayerProgress.from_dict: %s" % problem)
	return problem


## Builds a fresh progress with the same `GameData`, lets `fill` fill it through
## the public rules, and only when `fill` returns no problem copies it into this
## one. Returns the problem, or an empty string.
func _replace_with(fill: Callable) -> String:
	if _game_data == null:
		return "call setup() first"
	var fresh := PlayerProgress.new()
	fresh.setup(_game_data)
	var problem: String = fill.call(fresh)
	if problem.is_empty():
		_apply_from(fresh)
	return problem


## Copies everything from a filled `other` through its getters, emitting the
## full refresh: `money_changed`, then each slot's weapon and ammo.
func _apply_from(other: PlayerProgress) -> void:
	_money = other.get_money()
	_completed_missions = other.get_completed_missions()
	_stats.copy_from(other.get_stats())
	money_changed.emit(_money)
	_weapons.copy_from(other.get_weapons())


## True when `amount` is above 0, else logs which function got the bad amount.
func _is_above_zero(amount: int, function_name: String) -> bool:
	if amount <= 0:
		push_error("PlayerProgress.%s: amount must be above 0, got %d" % [function_name, amount])
	return amount > 0

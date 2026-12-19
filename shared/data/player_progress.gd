class_name PlayerProgress
extends RefCounted
## Everything the player earns and keeps: money, one weapon per slot with its
## ammo, finished missions and stats. `main` creates one and hands it down
## through `setup()`; save and load later only write `to_dict()` and read
## `from_dict()`.
##
## Stores weapon ids only. To read a weapon's numbers, ask `GameData`. Health,
## wanted level, the selected weapon and the loaded magazine are not kept here:
## they belong to the scene that owns them.

## Money changed. Carries the new amount.
signal money_changed(money: int)
## A weapon slot changed. `weapon_id` is `&""` when the slot is now empty.
signal weapon_changed(slot: WeaponData.Slot, weapon_id: StringName)
## The ammo carried for a slot changed. Carries the new amount.
signal ammo_changed(slot: WeaponData.Slot, ammo: int)
## A mission was just finished for the first time.
signal mission_completed(mission_id: StringName)

## Most money the player can hold.
const MONEY_CAP := 999_999_999

var _game_data: GameData
var _money := 0
var _slots: Dictionary[int, OwnedWeapon] = {}
var _completed_missions: Array[StringName] = []
var _stats := ProgressStats.new()


## Gives this object the catalog it reads weapon numbers from. Call once, first.
func setup(game_data: GameData) -> void:
	if game_data == null:
		push_error("PlayerProgress.setup: game_data is null")
		return
	_game_data = game_data


## Resets everything, then applies `new_game`. All or nothing: on any problem it
## logs with `push_error`, changes nothing and returns `false`. On success every
## listener gets a full refresh (money, then each slot's weapon and ammo).
func start_new_game(new_game: NewGameData) -> bool:
	if _game_data == null:
		push_error("PlayerProgress.start_new_game: call setup() first")
		return false
	if new_game == null:
		push_error("PlayerProgress.start_new_game: new_game is null")
		return false
	var problems := new_game.validate()
	if not problems.is_empty():
		push_error("PlayerProgress.start_new_game: %s" % "; ".join(problems))
		return false
	var fresh := _make_fresh()
	if new_game.start_money > 0:
		fresh.add_money(new_game.start_money)
	for weapon in new_game.start_weapons:
		if not _game_data.has_weapon(weapon.id):
			push_error('PlayerProgress.start_new_game: weapon "%s" is not in GameData' % weapon.id)
			return false
		fresh.give_weapon(weapon.id, weapon.magazine_size)
	_apply_from(fresh)
	return true


## Money held, from 0 to `MONEY_CAP`.
func get_money() -> int:
	return _money


## Adds money, stopping at `MONEY_CAP`. Refuses 0 or less with `push_error`.
func add_money(amount: int) -> void:
	if amount <= 0:
		push_error("PlayerProgress.add_money: amount must be above 0, got %d" % amount)
		return
	var added := mini(amount, MONEY_CAP - _money)
	if added == 0:
		return
	_money += added
	money_changed.emit(_money)


## Spends money. Returns `false` and changes nothing when the player has too
## little. Refuses 0 or less with `push_error`.
func spend_money(amount: int) -> bool:
	if amount <= 0:
		push_error("PlayerProgress.spend_money: amount must be above 0, got %d" % amount)
		return false
	if amount > _money:
		return false
	_money -= amount
	money_changed.emit(_money)
	return true


## Takes up to `amount`, stopping at 0, and returns what was taken. Refuses 0 or
## less with `push_error`.
func take_penalty(amount: int) -> int:
	if amount <= 0:
		push_error("PlayerProgress.take_penalty: amount must be above 0, got %d" % amount)
		return 0
	var taken := mini(amount, _money)
	if taken == 0:
		return 0
	_money -= taken
	money_changed.emit(_money)
	return taken


## Gives a weapon with `ammo` rounds and returns `true` when anything changed.
## The same weapon already in its slot gains ammo up to its `max_ammo`. A
## different weapon of that slot is replaced, holding `ammo` (capped). Weapons
## that use no ammo always hold 0.
func give_weapon(weapon_id: StringName, ammo: int) -> bool:
	if ammo < 0:
		push_error("PlayerProgress.give_weapon: ammo must be 0 or more, got %d" % ammo)
		return false
	if _game_data == null or not _game_data.has_weapon(weapon_id):
		push_error('PlayerProgress.give_weapon: weapon "%s" is not in GameData' % weapon_id)
		return false
	var data := _game_data.get_weapon(weapon_id)
	var gained := mini(ammo, data.max_ammo)
	var owned: OwnedWeapon = _slots.get(data.slot)
	if owned != null and owned.id == weapon_id:
		var new_ammo := mini(owned.ammo + gained, data.max_ammo)
		if new_ammo == owned.ammo:
			return false
		owned.ammo = new_ammo
		ammo_changed.emit(data.slot, new_ammo)
		return true
	_slots[data.slot] = OwnedWeapon.new(weapon_id, gained)
	weapon_changed.emit(data.slot, weapon_id)
	ammo_changed.emit(data.slot, gained)
	return true


## Spends `rounds` from a slot. Returns `false` with no error when the slot is
## empty, its weapon uses no ammo, or there are too few rounds. Refuses 0 or
## less with `push_error`.
func use_ammo(slot: WeaponData.Slot, rounds: int) -> bool:
	if rounds <= 0:
		push_error("PlayerProgress.use_ammo: rounds must be above 0, got %d" % rounds)
		return false
	var owned: OwnedWeapon = _slots.get(slot)
	if owned == null or owned.ammo < rounds:
		return false
	if not _game_data.get_weapon(owned.id).uses_ammo():
		return false
	owned.ammo -= rounds
	ammo_changed.emit(slot, owned.ammo)
	return true


## The weapon id in a slot, or `&""` when it is empty.
func get_weapon_id(slot: WeaponData.Slot) -> StringName:
	var owned: OwnedWeapon = _slots.get(slot)
	return owned.id if owned != null else &""


## The ammo carried for a slot, or 0 when it is empty.
func get_ammo(slot: WeaponData.Slot) -> int:
	var owned: OwnedWeapon = _slots.get(slot)
	return owned.ammo if owned != null else 0


## Empties every slot, in slot order, emitting `weapon_changed(slot, &"")` then
## `ammo_changed(slot, 0)` for each slot that held a weapon.
func clear_weapons() -> void:
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		if _slots.erase(slot):
			weapon_changed.emit(slot, &"")
			ammo_changed.emit(slot, 0)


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
## Returns an empty string on success, else the problem, leaving progress
## untouched. On success every listener gets a full refresh.
func from_dict(data: Variant) -> String:
	if _game_data == null:
		return "PlayerProgress has no GameData: call setup() before from_dict()"
	var fresh := _make_fresh()
	var problem := ProgressCodec.decode_into(data, _game_data, fresh)
	if not problem.is_empty():
		return problem
	_apply_from(fresh)
	return ""


func _make_fresh() -> PlayerProgress:
	var fresh := PlayerProgress.new()
	fresh.setup(_game_data)
	return fresh


## Copies everything from a filled `other` (built with the normal public rules),
## then emits the full refresh.
func _apply_from(other: PlayerProgress) -> void:
	_money = other._money
	_slots = other._slots.duplicate()
	_completed_missions = other._completed_missions.duplicate()
	_stats.copy_from(other._stats)
	money_changed.emit(_money)
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		weapon_changed.emit(slot, get_weapon_id(slot))
		ammo_changed.emit(slot, get_ammo(slot))


## One filled slot: which weapon, and how many rounds the player carries for it.
class OwnedWeapon:
	extends RefCounted

	## The weapon's id in `GameData`.
	var id: StringName
	## Rounds carried, from 0 to the weapon's `max_ammo`.
	var ammo: int

	func _init(weapon_id: StringName, rounds: int) -> void:
		id = weapon_id
		ammo = rounds

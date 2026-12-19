class_name ProgressWeapons
extends RefCounted
## The weapons the player owns: at most one per slot, each with the ammo carried
## for it. `PlayerProgress` owns exactly one, for its whole life; features reach
## it with `progress.get_weapons()`.
##
## Stores weapon ids only. Slot, ammo cap and whether a weapon uses ammo come
## from `GameData`.

## A weapon slot changed. `weapon_id` is `&""` when the slot is now empty.
signal weapon_changed(slot: WeaponData.Slot, weapon_id: StringName)
## The ammo carried for a slot changed. Carries the new amount.
signal ammo_changed(slot: WeaponData.Slot, ammo: int)

var _game_data: GameData
var _slots: Dictionary[WeaponData.Slot, OwnedWeapon] = {}


## Gives this object the catalog it reads weapon numbers from. Call once, first.
func setup(game_data: GameData) -> void:
	if game_data == null:
		push_error("ProgressWeapons.setup: game_data is null")
		return
	_game_data = game_data


## Gives a weapon with `ammo` rounds and returns `true` when anything changed.
## The same weapon already in its slot gains ammo up to its `max_ammo`. A
## different weapon of that slot is replaced, holding `ammo` (capped). Weapons
## that use no ammo always hold 0.
func give_weapon(weapon_id: StringName, ammo: int) -> bool:
	if ammo < 0:
		push_error("ProgressWeapons.give_weapon: ammo must be 0 or more, got %d" % ammo)
		return false
	if _game_data == null or not _game_data.has_weapon(weapon_id):
		push_error('ProgressWeapons.give_weapon: weapon "%s" is not in GameData' % weapon_id)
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
		push_error("ProgressWeapons.use_ammo: rounds must be above 0, got %d" % rounds)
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


## Copies every slot from `other`, then emits the full refresh: for every slot
## in slot order, `weapon_changed` then `ammo_changed` (empty slots report
## `&""` and 0). Only `PlayerProgress` calls this, when a new game or a load
## is applied; features never do.
func copy_from(other: ProgressWeapons) -> void:
	if other == null:
		push_error("ProgressWeapons.copy_from: other is null")
		return
	_slots.clear()
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		if other.get_weapon_id(slot) != &"":
			_slots[slot] = OwnedWeapon.new(other.get_weapon_id(slot), other.get_ammo(slot))
	for slot: WeaponData.Slot in WeaponData.Slot.values():
		weapon_changed.emit(slot, get_weapon_id(slot))
		ammo_changed.emit(slot, get_ammo(slot))

class_name OwnedWeapon
extends RefCounted
## One filled weapon slot in `PlayerProgress`: which weapon, and how many rounds
## the player carries for it. Kept as one object so weapon and ammo can never
## disagree. Only `PlayerProgress` creates and changes these.

## The weapon's id in `GameData`.
var id: StringName
## Rounds carried, from 0 to the weapon's `max_ammo`.
var ammo: int


func _init(weapon_id: StringName, rounds: int) -> void:
	id = weapon_id
	ammo = rounds

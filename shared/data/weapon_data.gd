class_name WeaponData
extends Resource
## Describes one kind of weapon: its slot, numbers and scenes. One `.tres` file
## per weapon in `shared/data/weapons/`; `GameData` finds them on start.
##
## Read only while the game runs. The rounds in the current magazine live on the
## player node, and the ammo the player carries lives in `PlayerProgress`.
##
## Numbers default to 0, so a field left out of a file fails `validate()` instead
## of quietly taking a guess.

## Which slot a weapon takes. The player holds at most one weapon per slot.
## Add new slots at the end, so saved numbers keep their meaning.
enum Slot { MELEE, HANDGUN, AUTOMATIC }

## Most spread a weapon may have, in degrees.
const MAX_SPREAD_DEGREES := 45.0

## The name saves and pickups use. Unique among weapons.
@export var id: StringName = &""
## The name shown to the player.
@export var display_name: String = ""
## The slot this weapon takes.
@export var slot: Slot = Slot.MELEE
## Health points taken per hit.
@export_range(0.1, 1000.0, 0.1, "or_greater", "suffix:hp") var damage: float = 0.0
## Attack or fire rate.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:/s") var shots_per_second: float = 0.0
## True fires while the button is held.
@export var automatic: bool = false
## Rounds per magazine. 0 means the weapon uses no ammo (melee only).
@export_range(0, 200, 1, "or_greater", "suffix:rounds") var magazine_size: int = 0
## Most rounds carried, magazine included. 0 when `magazine_size` is 0.
@export_range(0, 2000, 1, "or_greater", "suffix:rounds") var max_ammo: int = 0
## Time to reload a magazine.
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:s") var reload_seconds: float = 0.0
## Longest hit distance.
@export_range(0.1, 500.0, 0.1, "or_greater", "suffix:m") var range_m: float = 0.0
## Random aim cone.
@export_range(0.0, 45.0, 0.1, "suffix:°") var spread_degrees: float = 0.0
## The scene lying on the ground. Required when the weapon uses ammo.
@export var pickup_scene: PackedScene
## The scene in the player's hand. Required when the weapon uses ammo.
@export var held_scene: PackedScene


## True when the weapon uses ammo (its `magazine_size` is above 0).
func uses_ammo() -> bool:
	return magazine_size > 0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, id)
	DataRules.check_not_empty(problems, display_name, "display_name")
	# A hand edited file can hold any number here, so check it is a real slot.
	if not Slot.values().has(slot):
		problems.append("slot %d is not a known slot" % slot)
	DataRules.check_positive(problems, damage, "damage")
	DataRules.check_positive(problems, shots_per_second, "shots_per_second")
	DataRules.check_between(problems, reload_seconds, 0.0, INF, "reload_seconds")
	DataRules.check_positive(problems, range_m, "range_m")
	DataRules.check_between(problems, spread_degrees, 0.0, MAX_SPREAD_DEGREES, "spread_degrees")
	_check_ammo(problems)
	if uses_ammo():
		DataRules.check_scene(problems, pickup_scene, "pickup_scene")
		DataRules.check_scene(problems, held_scene, "held_scene")
	return problems


func _check_ammo(problems: PackedStringArray) -> void:
	if slot == Slot.MELEE and magazine_size != 0:
		problems.append("magazine_size must be 0 for a MELEE weapon, got %d" % magazine_size)
	elif slot != Slot.MELEE and magazine_size <= 0:
		problems.append("magazine_size must be above 0 for this slot, got %d" % magazine_size)
	if magazine_size <= 0 and max_ammo != 0:
		problems.append("max_ammo must be 0 when the weapon uses no ammo, got %d" % max_ammo)
	elif magazine_size > 0 and max_ammo < magazine_size:
		problems.append(
			"max_ammo must be at least magazine_size (%d), got %d" % [magazine_size, max_ammo]
		)

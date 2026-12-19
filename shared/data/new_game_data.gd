class_name NewGameData
extends Resource
## What a new game starts with. The shipped one is `shared/data/new_game.tres`.
##
## Each start weapon begins with one full magazine (`magazine_size` rounds).

## Money at the start, from 0 to `PlayerProgress.MONEY_CAP`.
@export_range(0, 999_999_999, 1, "suffix:$") var start_money: int = 0
## Weapons at the start. No empty entries and at most one per slot.
@export var start_weapons: Array[WeaponData] = []


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if start_money < 0 or start_money > PlayerProgress.MONEY_CAP:
		problems.append(
			"start_money must be from 0 to %d, got %d" % [PlayerProgress.MONEY_CAP, start_money]
		)
	var slots_taken: Dictionary[int, StringName] = {}
	for i in start_weapons.size():
		var weapon := start_weapons[i]
		if weapon == null:
			problems.append("start_weapons[%d] is empty" % i)
			continue
		for problem in weapon.validate():
			problems.append("start_weapons[%d] (%s): %s" % [i, weapon.id, problem])
		if slots_taken.has(weapon.slot):
			problems.append(
				(
					"start_weapons[%d] (%s) uses the same slot as %s"
					% [i, weapon.id, slots_taken[weapon.slot]]
				)
			)
		else:
			slots_taken[weapon.slot] = weapon.id
	return problems

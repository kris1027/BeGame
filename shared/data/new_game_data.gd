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


## Checks these settings, then fills `target` (a fresh `PlayerProgress` already
## set up with `game_data`) through its public functions. Returns an empty
## string on success, else the problem, with `target` possibly half filled (the
## caller throws it away). Logs nothing; the caller reports the problem.
func fill_into(target: PlayerProgress, game_data: GameData) -> String:
	var problems := validate()
	if not problems.is_empty():
		return "; ".join(problems)
	if start_money > 0:
		target.add_money(start_money)
	for weapon in start_weapons:
		if not game_data.has_weapon(weapon.id):
			return 'weapon "%s" is not in GameData' % weapon.id
		target.get_weapons().give_weapon(weapon.id, weapon.magazine_size)
	return ""

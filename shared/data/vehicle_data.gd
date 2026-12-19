class_name VehicleData
extends Resource
## Describes one kind of car: its scene and its numbers. One `.tres` file per car
## in `shared/data/vehicles/`; `GameData` finds them on start.
##
## Read only while the game runs. Anything that changes per car (current damage,
## speed) lives on the car's node, never here.
##
## Numbers default to 0, so a field left out of a file fails `validate()` instead
## of quietly taking a guess.

## The name saves, missions and spawning use. Unique among vehicles.
@export var id: StringName = &""
## The name shown to the player.
@export var display_name: String = ""
## The car scene to spawn.
@export var scene: PackedScene
## Health points when undamaged.
@export_range(1.0, 10000.0, 1.0, "or_greater", "suffix:hp") var max_health: float = 0.0
## Weight.
@export_range(1.0, 10000.0, 1.0, "or_greater", "suffix:kg") var mass_kg: float = 0.0
## Top speed. The HUD shows it in km/h (times 3.6).
@export_range(0.1, 150.0, 0.1, "or_greater", "suffix:m/s") var top_speed: float = 0.0
## How fast the car reaches its top speed.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s²") var acceleration: float = 0.0
## Sideways grip multiplier. 1.0 is normal.
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:x") var grip: float = 0.0
## Rear grip while the handbrake is held. Lower slides more. Must stay below `grip`.
@export_range(0.0, 5.0, 0.05, "or_greater", "suffix:x") var handbrake_grip: float = 0.0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, id)
	DataRules.check_not_empty(problems, display_name, "display_name")
	DataRules.check_scene(problems, scene, "scene")
	DataRules.check_positive(problems, max_health, "max_health")
	DataRules.check_positive(problems, mass_kg, "mass_kg")
	DataRules.check_positive(problems, top_speed, "top_speed")
	DataRules.check_positive(problems, acceleration, "acceleration")
	DataRules.check_positive(problems, grip, "grip")
	if not is_finite(handbrake_grip) or handbrake_grip < 0.0 or handbrake_grip >= grip:
		problems.append(
			"handbrake_grip must be 0 or more and below grip (%s), got %s" % [grip, handbrake_grip]
		)
	return problems

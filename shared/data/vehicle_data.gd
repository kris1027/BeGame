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
## The car to drive. Its root must be a `Car`.
@export var scene: PackedScene
## Health points when undamaged.
@export_range(1.0, 10000.0, 1.0, "or_greater", "suffix:hp") var max_health: float = 0.0
## Weight.
@export_range(1.0, 10000.0, 1.0, "or_greater", "suffix:kg") var mass_kg: float = 0.0
## Top speed on a flat road. Times 3.6 gives km/h.
@export_range(0.1, 150.0, 0.1, "or_greater", "suffix:m/s") var top_speed: float = 0.0
## How fast the car reaches its top speed.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s²") var acceleration: float = 0.0
## Sideways grip multiplier. 1.0 is normal.
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:x") var grip: float = 0.0
## Rear grip while the handbrake is held. Lower slides more. Must stay below `grip`.
@export_range(0.0, 5.0, 0.05, "or_greater", "suffix:x") var handbrake_grip: float = 0.0
## Furthest the front wheels turn.
@export_range(10.0, 60.0, 1.0, "suffix:°") var max_steer: float = 0.0
## How much of a slide the front wheels steer against by themselves. 0 is no help.
@export_range(0.0, 1.0, 0.05) var slide_help: float = -1.0
## Turning push per kilogram while the handbrake is held.
@export_range(0.0, 20.0, 0.5, "suffix:N·m") var handbrake_spin: float = -1.0
## How far the body leans in a hard bend. It changes only the look.
@export_range(0.0, 10.0, 0.5, "suffix:°") var body_lean: float = -1.0
## The running engine, as a loop. The only field that may be empty, then it is silent.
@export var engine_sound: AudioStream
## Pitch of the engine sound at the bottom of a gear.
@export_range(0.1, 4.0, 0.05, "or_greater", "suffix:x") var engine_pitch_low: float = 0.0
## Pitch at the top of a gear.
@export_range(0.1, 4.0, 0.05, "or_greater", "suffix:x") var engine_pitch_high: float = 0.0


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, id)
	DataRules.check_not_empty(problems, display_name, "display_name")
	_check_scene(problems)
	DataRules.check_positive(problems, max_health, "max_health")
	DataRules.check_positive(problems, mass_kg, "mass_kg")
	DataRules.check_positive(problems, top_speed, "top_speed")
	DataRules.check_positive(problems, acceleration, "acceleration")
	DataRules.check_positive(problems, grip, "grip")
	if not is_finite(handbrake_grip) or handbrake_grip < 0.0 or handbrake_grip >= grip:
		problems.append(
			"handbrake_grip must be 0 or more and below grip (%s), got %s" % [grip, handbrake_grip]
		)
	DataRules.check_between(problems, max_steer, 10.0, 60.0, "max_steer")
	DataRules.check_between(problems, slide_help, 0.0, 1.0, "slide_help")
	DataRules.check_between(problems, handbrake_spin, 0.0, 20.0, "handbrake_spin")
	DataRules.check_between(problems, body_lean, 0.0, 10.0, "body_lean")
	_check_pitches(problems)
	return problems


func _check_scene(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_scene(problems, scene, "scene")
	if problems.size() > count:
		return
	var root := scene.instantiate()
	if not root is Car:
		problems.append("scene must have a Car as its root, got %s" % root.get_class())
	root.free()


## One problem at most: broken numbers are not compared as well.
func _check_pitches(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_positive(problems, engine_pitch_low, "engine_pitch_low")
	DataRules.check_positive(problems, engine_pitch_high, "engine_pitch_high")
	if problems.size() == count and engine_pitch_high <= engine_pitch_low:
		problems.append(
			(
				"engine_pitch_high must be above engine_pitch_low (%s), got %s"
				% [engine_pitch_low, engine_pitch_high]
			)
		)

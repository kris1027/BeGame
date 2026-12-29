class_name CarFeelData
extends Resource
## Every number behind how driving feels that all cars share. What makes one car
## differ from another is in its `VehicleData`. Read from `car_feel.tres`, so you
## tune the feel there and never in code.
##
## Numbers default to 0, so one left out of the file fails `validate()`. Where 0 is
## a good value the default is `NAN` instead.

@export_group("Springs")
## How fast the car bounces on its springs. Higher is harder.
@export_range(0.5, 5.0, 0.1, "or_greater", "suffix:/s") var spring_rate: float = 0.0
## How fast a bounce dies out. 1 stops it at once.
@export_range(0.05, 2.0, 0.05, "or_greater") var spring_damping: float = 0.0

@export_group("Grip")
## Side grip of a car with `grip` 1.0.
@export_range(1.0, 50.0, 0.5, "or_greater", "suffix:m/s²") var normal_grip: float = 0.0
## Share of the sideways speed the tyres remove per step. Lower feels softer.
@export_range(0.01, 1.0, 0.01) var grip_firmness: float = 0.0
## How well a car stays flat in a bend. 1 never tips over.
@export_range(0.0, 1.0, 0.05) var tip_resistance: float = NAN
## How fast the front wheels turn.
@export_range(10.0, 720.0, 5.0, "or_greater", "suffix:°/s") var steer_rate: float = 0.0
## Full steering at speed asks for this share of what the tyres can give.
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:x") var steer_grip_share: float = 0.0
## The front wheels may always turn this much further than that.
@export_range(0.0, 45.0, 0.5, "suffix:°") var steer_spare: float = NAN

@export_group("Handbrake push")
## The handbrake helps the car turn above this speed.
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m/s") var spin_from: float = NAN
## It stops helping when the car turns this fast.
@export_range(0.1, 20.0, 0.1, "or_greater", "suffix:rad/s") var spin_up_to: float = 0.0

@export_group("Brakes")
## Slowing down with the brake key.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s²") var brake: float = 0.0
## Slowing down of the back wheels with the handbrake.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s²") var handbrake_brake: float = 0.0
## Slowing down with no key held.
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m/s²") var coast_brake: float = NAN
## Slowing down with nobody inside.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s²") var parked_brake: float = 0.0
## Fastest in reverse.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s") var reverse_speed: float = 0.0
## Share of the car's acceleration it has in reverse.
@export_range(0.05, 1.0, 0.05) var reverse_share: float = 0.0

@export_group("Air and water")
## How strongly a car levels itself in the air, per kilogram.
@export_range(0.0, 50.0, 0.5, "or_greater") var air_level: float = NAN
## How fast a tumble in the air slows down, per kilogram.
@export_range(0.0, 20.0, 0.1, "or_greater") var air_turn_damping: float = NAN
## How strongly the keys tilt a car in the air, per kilogram.
@export_range(0.0, 50.0, 0.5, "or_greater") var air_tilt: float = NAN
## Share of the speed that water takes per second.
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:/s") var water_drag: float = NAN

@export_group("Crashes")
## The smallest change of speed in a crash that hurts the car.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s") var crash_from: float = 0.0
## The smallest landing on the wheels that hurts it. Not below `crash_from`.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s") var landing_from: float = 0.0
## Health lost for every m/s above the smallest one that hurts.
@export_range(0.0, 500.0, 1.0, "or_greater", "suffix:hp") var crash_damage: float = NAN
## The slowest speed at which fences and lamps break.
@export_range(0.1, 50.0, 0.1, "or_greater", "suffix:m/s") var break_speed: float = 0.0
## All that breaks in one step together costs at most this share of the speed.
@export_range(0.0, 1.0, 0.05) var break_most_loss: float = NAN
## Health lost for every part that breaks.
@export_range(0.0, 500.0, 1.0, "or_greater", "suffix:hp") var break_damage: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in [
		"spring_rate",
		"spring_damping",
		"normal_grip",
		"steer_rate",
		"steer_grip_share",
		"spin_up_to",
		"brake",
		"handbrake_brake",
		"parked_brake",
		"reverse_speed",
		"break_speed",
		"crash_from",
		"landing_from",
	]:
		DataRules.check_positive(problems, get(field), field)
	DataRules.check_order(problems, crash_from, landing_from, "crash_from", "landing_from", true)
	DataRules.check_between(problems, grip_firmness, 0.01, 1.0, "grip_firmness")
	DataRules.check_between(problems, tip_resistance, 0.0, 1.0, "tip_resistance")
	DataRules.check_between(problems, reverse_share, 0.05, 1.0, "reverse_share")
	DataRules.check_between(problems, steer_spare, 0.0, 45.0, "steer_spare")
	DataRules.check_between(problems, break_most_loss, 0.0, 1.0, "break_most_loss")
	for field: String in [
		"spin_from",
		"coast_brake",
		"air_level",
		"air_turn_damping",
		"air_tilt",
		"water_drag",
		"crash_damage",
		"break_damage",
	]:
		DataRules.check_not_negative(problems, get(field), field)
	return problems

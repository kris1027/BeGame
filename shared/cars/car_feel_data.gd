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


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in [
		"spring_rate",
		"spring_damping",
		"normal_grip",
		"steer_rate",
		"brake",
		"handbrake_brake",
		"parked_brake",
		"reverse_speed",
		"break_speed",
	]:
		DataRules.check_positive(problems, get(field), field)
	_check_crash_limits(problems)
	DataRules.check_between(problems, grip_firmness, 0.01, 1.0, "grip_firmness")
	DataRules.check_between(problems, tip_resistance, 0.0, 1.0, "tip_resistance")
	DataRules.check_between(problems, reverse_share, 0.05, 1.0, "reverse_share")
	for field: String in [
		"coast_brake", "air_level", "air_turn_damping", "air_tilt", "water_drag", "crash_damage"
	]:
		DataRules.check_not_negative(problems, get(field), field)
	return problems


## Broken numbers are not compared as well, so each gives one problem.
func _check_crash_limits(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_positive(problems, crash_from, "crash_from")
	DataRules.check_positive(problems, landing_from, "landing_from")
	if problems.size() == count and landing_from < crash_from:
		problems.append(
			"landing_from must not be below crash_from (%s), got %s" % [crash_from, landing_from]
		)

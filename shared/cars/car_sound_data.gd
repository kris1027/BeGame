class_name CarSoundData
extends Resource
## The sounds all cars share and how loud they are. The engine sound itself is in
## each car's `VehicleData`. Read from `car_sounds.tres`.
##
## A sound may be empty, then it is silent. A number may not: it defaults to `NAN`,
## so one left out of the file fails `validate()`.

const LOUDNESS := Vector2(-80.0, 12.0)

@export_group("Sounds")
## Sliding tyres, as a loop.
@export var tyre_loop: AudioStream
## Wind at speed, as a loop.
@export var wind_loop: AudioStream
## A small knock.
@export var light_hit: AudioStream
## A real crash.
@export var heavy_hit: AudioStream
## A fence panel that breaks.
@export var wood_break: AudioStream
## A lamp that is knocked over.
@export var metal_hit: AudioStream

@export_group("Engine")
## Loudness without gas.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var engine_coast_db: float = NAN
## Loudness with gas.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var engine_gas_db: float = NAN
## How long the engine takes to go quiet after you get out.
@export_range(0.01, 5.0, 0.05, "or_greater", "suffix:s") var engine_fade: float = NAN

@export_group("Tyres and wind")
## Loudness of sliding tyres.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var tyre_db: float = NAN
## Slower than this there is no wind.
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:m/s") var wind_from: float = NAN
## From here the wind is at its loudest.
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:m/s") var wind_full: float = NAN
## Loudness of the wind then.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var wind_db: float = NAN

@export_group("Hits")
## The weakest crash you hear, as a change of speed.
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m/s") var hit_from: float = NAN
## From here a crash is at its loudest.
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m/s") var hit_full: float = NAN
## Loudness of the weakest crash.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var hit_quiet_db: float = NAN
## Loudness of the strongest.
@export_range(-80.0, 12.0, 0.5, "suffix:dB") var hit_loud_db: float = NAN
## From here the heavy hit plays instead of the light one.
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m/s") var heavy_from: float = NAN


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in [
		"engine_coast_db", "engine_gas_db", "tyre_db", "wind_db", "hit_quiet_db", "hit_loud_db"
	]:
		DataRules.check_between(problems, get(field), LOUDNESS.x, LOUDNESS.y, field)
	DataRules.check_positive(problems, engine_fade, "engine_fade")
	DataRules.check_not_negative(problems, heavy_from, "heavy_from")
	_check_range(problems, "wind_from", "wind_full")
	_check_range(problems, "hit_from", "hit_full")
	return problems


## One problem at most: broken numbers are not compared as well.
func _check_range(problems: PackedStringArray, low: String, high: String) -> void:
	var count := problems.size()
	DataRules.check_not_negative(problems, get(low), low)
	DataRules.check_positive(problems, get(high), high)
	if problems.size() == count and get(high) <= get(low):
		problems.append("%s must be above %s (%s), got %s" % [high, low, get(low), get(high)])

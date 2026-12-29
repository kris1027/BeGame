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

@export_group("All")
## How fast the loops get louder or quieter.
@export_range(1.0, 1000.0, 1.0, "or_greater", "suffix:dB/s") var fade_rate: float = NAN
## How near a car must be to be heard at full loudness.
@export_range(0.1, 100.0, 0.1, "or_greater", "suffix:m") var full_within: float = NAN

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
	for field: String in ["fade_rate", "full_within", "engine_fade"]:
		DataRules.check_positive(problems, get(field), field)
	for field: String in ["heavy_from", "wind_from", "hit_from"]:
		DataRules.check_not_negative(problems, get(field), field)
	for field: String in ["wind_full", "hit_full"]:
		DataRules.check_positive(problems, get(field), field)
	DataRules.check_order(problems, wind_from, wind_full, "wind_from", "wind_full")
	DataRules.check_order(problems, hit_from, hit_full, "hit_from", "hit_full")
	return problems

class_name CarWorld
extends RefCounted
## What all cars in one place share: how they feel and sound, where the streets are
## and how high the water stands. Whoever makes cars hands the same one to each.

## How all cars feel.
var feel: CarFeelData
## The sounds all cars share.
var sounds: CarSoundData
## Where the streets are. `null` when there are none, then all ground is hard.
var roads: RoadFinder
## The top of the water. `-INF` for no water.
var water_level: float


func _init(
	car_feel: CarFeelData, car_sounds: CarSoundData, road_finder: RoadFinder, water: float
) -> void:
	feel = car_feel
	sounds = car_sounds
	roads = road_finder
	water_level = water


## Returns one plain message per broken rule in the shared files, or an empty array
## when all is well. Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_file(problems, feel, "car feel")
	DataRules.check_file(problems, sounds, "car sounds")
	return problems

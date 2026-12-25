class_name ParkedCar
extends RefCounted
## What the plan of a district needs to know about parked cars: their size, and
## which ones there are. The cars themselves are made by `CarFleet`.

const DATA_PATH := "res://shared/data/vehicles/%s.tres"
## Width and length of the biggest one.
const SIZE := Vector2(1.95, 4.75)
## From the middle to the wheels, along the car.
const WHEEL_REACH := 1.4


## Whether there is a car called `id`.
static func exists(id: StringName) -> bool:
	return ResourceLoader.exists(DATA_PATH % id)

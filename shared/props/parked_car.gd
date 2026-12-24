class_name ParkedCar
extends RefCounted
## What is the same for every parked car. Each one is a scene called
## `parked_<id>.tscn` in this folder. Feature 7 replaces them with cars to drive.

const SCENE_PATH := "res://shared/props/parked_%s.tscn"
## Width and length of the biggest one.
const SIZE := Vector2(1.95, 4.75)
## From the middle to the wheels, along the car.
const WHEEL_REACH := 1.4


## Whether there is a parked car called `id`.
static func exists(id: StringName) -> bool:
	return ResourceLoader.exists(SCENE_PATH % id)

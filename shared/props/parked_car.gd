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


## The outline on the ground of a car at `position`, turned by `yaw` degrees.
static func outline(position: Vector2, yaw: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(position + (corner * SIZE / 2.0).rotated(-deg_to_rad(yaw)))
	return corners

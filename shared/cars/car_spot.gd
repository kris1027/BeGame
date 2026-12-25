class_name CarSpot
extends RefCounted
## A car that should stand somewhere: which one, and where.

## The metadata that holds the id of the car on a marker in a built district.
const ID_NAME := &"car_id"

## The id of the car, as in its `VehicleData`.
var car: StringName
## Where it stands in the world. The nose points to -Z.
var place: Transform3D


func _init(car_id: StringName, car_place: Transform3D) -> void:
	car = car_id
	place = car_place

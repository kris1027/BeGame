class_name Placement
extends RefCounted
## One finished thing to put into a district: which one, where, and what to set
## on it.

## The id of a building or a car, empty for things there is only one kind of.
var id: StringName
## Its place in the world.
var place: Transform3D
## Values for its exported properties.
var properties: Dictionary[StringName, Variant]


func _init(
	thing: StringName, where: Transform3D, values: Dictionary[StringName, Variant] = {}
) -> void:
	id = thing
	place = where
	properties = values

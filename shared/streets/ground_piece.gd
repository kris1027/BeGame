class_name GroundPiece
extends RefCounted
## One flat piece of ground on one layer. Its corners are whole millimetres, so
## equal corners of neighbours are really equal.

const MM := 1000.0

## What it is made of.
var layer: PlanRegions.Layer
## Its outline as (x, z) in millimetres.
var corners: Array[Vector2i] = []


func _init(piece_layer: PlanRegions.Layer, outline: PackedVector2Array) -> void:
	layer = piece_layer
	for point in outline:
		corners.append(Vector2i((point * MM).round()))


## A corner in metres.
static func to_metres(corner: Vector2i) -> Vector2:
	return Vector2(corner) / MM

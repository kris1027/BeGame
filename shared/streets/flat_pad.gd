class_name FlatPad
extends RefCounted
## The rectangle of level ground under one building, a little bigger than its
## walls. `GroundHeight` fills in the height.

## How far the level ground reaches past the walls.
const MARGIN := 0.5

## The height of the level ground.
var height := 0.0
## The middle of the building's front as (x, z).
var front: Vector2

var _middle: Vector2
var _half_size: Vector2
## From the building's own turn to the plan.
var _turn: float


## The pad of a building with walls `footprint` wide and deep, with the middle of
## its front at `position`, turned by `yaw` degrees.
func _init(footprint: Vector2, position: Vector2, yaw: float) -> void:
	front = position
	# Seen from above with z down, a turn goes the other way round.
	_turn = -deg_to_rad(yaw)
	_middle = position + Vector2(0.0, footprint.y / 2.0).rotated(_turn)
	_half_size = footprint / 2.0 + Vector2.ONE * MARGIN


## From `point` to the edge of the pad, 0 inside it.
func distance_to(point: Vector2) -> float:
	var local := (point - _middle).rotated(-_turn).abs() - _half_size
	return local.max(Vector2.ZERO).length()


## The corners of the pad grown by `extra`. With `-MARGIN` these are the walls.
func outline(extra: float = 0.0) -> PackedVector2Array:
	var half := _half_size + Vector2.ONE * extra
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(_middle + (corner * half).rotated(_turn))
	return corners

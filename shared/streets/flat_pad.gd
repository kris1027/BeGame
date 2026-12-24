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
## The building's turn in degrees.
var _yaw: float


## The pad of a building with walls `footprint` wide and deep, with the middle of
## its front at `position`, turned by `yaw` degrees.
func _init(footprint: Vector2, position: Vector2, yaw: float) -> void:
	front = position
	_yaw = yaw
	_middle = position + Vector2(0.0, footprint.y / 2.0).rotated(-deg_to_rad(yaw))
	_half_size = footprint / 2.0 + Vector2.ONE * MARGIN


## From `point` to the edge of the pad, 0 inside it.
func distance_to(point: Vector2) -> float:
	var local := (point - _middle).rotated(deg_to_rad(_yaw)).abs() - _half_size
	return local.max(Vector2.ZERO).length()


## The corners of the pad grown by `extra`. With `-MARGIN` these are the walls.
func outline(extra: float = 0.0) -> PackedVector2Array:
	return FlatRegion.rectangle(_middle, _half_size + Vector2.ONE * extra, _yaw)

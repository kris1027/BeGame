class_name CameraBlocker
extends RefCounted
## Finds how far the camera may go before something solid is in the way, by
## sweeping a small ball through the physics world.

## Bigger than the camera's near plane, so a corner never pokes through a wall.
const BALL_RADIUS := 0.2
## What stops the camera. Lamps and people do not.
const MASK := PhysicsLayers.WORLD | PhysicsLayers.VEHICLES | PhysicsLayers.CAMERA_ONLY

var _query := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	var ball := SphereShape3D.new()
	ball.radius = BALL_RADIUS
	_query.shape = ball
	_query.collision_mask = MASK


## Metres from `from` toward `to` that are free. `exclude` is the body to ignore.
func allowed_length(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: RID
) -> float:
	_query.transform = Transform3D(Basis.IDENTITY, from)
	_query.motion = to - from
	_query.exclude = [exclude]
	var fractions := space.cast_motion(_query)
	var safe_fraction := fractions[0] if not fractions.is_empty() else 1.0
	return from.distance_to(to) * safe_fraction

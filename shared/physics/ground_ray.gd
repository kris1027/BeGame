class_name GroundRay
extends RefCounted
## Finds the solid ground at a place with a ray straight down.

## A ray between these two heights finds the ground anywhere on the map.
const HIGHEST := 60.0
const LOWEST := -20.0


## The height of the ground at `point`, looked for from `top` down to `bottom`. Only
## x and z of `point` count. `-INF` when there is none. Call it in a physics step.
static func height_at(
	world: World3D, point: Vector3, top: float = HIGHEST, bottom: float = LOWEST
) -> float:
	var hit := world.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(point.x, top, point.z), Vector3(point.x, bottom, point.z), PhysicsLayers.WORLD
		)
	)
	return -INF if hit.is_empty() else (hit["position"] as Vector3).y

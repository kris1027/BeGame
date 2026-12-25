extends RefCounted
## What the district tests share: the shipped plan, its parts and the routes from
## spec 0005. Not a test file itself.

const Shipped := preload("res://tests/support/shipped_data.gd")
const FLEET_PATH := "res://features/driving/car_fleet.tscn"
const PLAN_PATH := "res://features/starter_blocks/plan.tres"
const BUILT_FOLDER := "res://features/starter_blocks/built"
const BLOCKS_PATH := "res://features/starter_blocks/starter_blocks.tscn"
const GROUND_PATH := BUILT_FOLDER + "/ground_mesh.res"


## The plan of the shipped district.
static func plan() -> StreetPlan:
	return load(PLAN_PATH) as StreetPlan


## The settings of every building there is, by id.
static func buildings() -> Dictionary[StringName, BuildingData]:
	var found: Dictionary[StringName, BuildingData] = {}
	for file in DirAccess.get_files_at("res://shared/buildings/data"):
		var data := load("res://shared/buildings/data".path_join(file)) as BuildingData
		found[data.id] = data
	return found


## The whole district, as the game shows it.
static func blocks() -> StarterBlocks:
	return (load(BLOCKS_PATH) as PackedScene).instantiate() as StarterBlocks


## The cars of `blocks`, as the game makes them. Both must be in the tree first.
static func add_fleet(blocks: StarterBlocks) -> CarFleet:
	var fleet := (load(FLEET_PATH) as PackedScene).instantiate() as CarFleet
	blocks.get_parent().add_child(fleet)
	fleet.setup(
		Shipped.game_data(),
		blocks.get_car_spots(),
		blocks.get_road_finder(),
		blocks.get_water_level()
	)
	return fleet


## The built ground alone, with nothing standing on it.
static func ground() -> GroundBody:
	var body := GroundBody.new()
	body.mesh = load(GROUND_PATH) as ArrayMesh
	return body


## The place on the solid ground at `point`, measured with a ray from above.
## `Vector3.INF` when there is no ground.
static func on_ground(node: Node3D, point: Vector2) -> Vector3:
	var hit := node.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(point.x, 60.0, point.y), Vector3(point.x, -20.0, point.y), PhysicsLayers.WORLD
		)
	)
	return hit.get("position", Vector3.INF)

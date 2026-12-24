extends RefCounted
## Puts a whole district together from a valid `StreetPlan`: the ground first, then
## everything that stands on it.

const BUILDING_PATH := "res://shared/buildings/built/%s.tscn"
const FENCE_PATH := "res://shared/props/garden_fence.tscn"

## The ground, made by `build()`.
var ground_mesh: ArrayMesh
## The tram wires, made by `build()`.
var wires_mesh := ArrayMesh.new()

var _plan: StreetPlan
var _layout: PlanLayout


## `buildings` holds the settings of every building the plan names, by id.
func _init(plan: StreetPlan, buildings: Dictionary[StringName, BuildingData]) -> void:
	_plan = plan
	_layout = PlanLayout.new(plan, buildings)


## The finished scene. The caller owns it.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "District"
	ground_mesh = GroundBuilder.build(_plan, _layout.height, _layout.regions)
	_add_ground(root)
	_add_all(root, "Buildings", _layout.buildings(), BUILDING_PATH)
	_add_all(root, "Fences", _layout.fences(), FENCE_PATH)
	_add_all(root, "Cars", _layout.cars(), ParkedCar.SCENE_PATH)
	_add_start(root)
	_own(root, root)
	return root


func _add_ground(root: Node3D) -> void:
	var body := GroundBody.new()
	body.name = "Ground"
	body.mesh = ground_mesh
	root.add_child(body)
	var drawn := MeshInstance3D.new()
	drawn.name = "Drawn"
	drawn.mesh = ground_mesh
	body.add_child(drawn)


## Puts one scene per placement under a node called `group`. `path` may have a
## place for the id.
func _add_all(root: Node3D, group: String, things: Array[Placement], path: String) -> void:
	var parent := Node3D.new()
	parent.name = group
	root.add_child(parent)
	for thing in things:
		var scene := load(path % thing.id if "%s" in path else path) as PackedScene
		var node := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		node.name = "%s%d" % [node.name, parent.get_child_count() + 1]
		node.transform = thing.place
		for property in thing.properties:
			node.set(property, thing.properties[property])
		parent.add_child(node)


func _add_start(root: Node3D) -> void:
	var start := Marker3D.new()
	start.name = "Start"
	var place := _plan.start
	start.position = Vector3(place.x, _layout.height.height_at(place.x, place.y) + 0.02, place.y)
	start.rotation_degrees.y = _plan.start_yaw
	root.add_child(start)


## A node is only saved when the root owns it. What is inside a finished scene
## stays its own.
func _own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty():
			_own(child, root)

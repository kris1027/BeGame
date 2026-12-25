extends RefCounted
## Puts a whole district together from a valid `StreetPlan`: the ground first, then
## everything that stands on it.

const BUILDING_PATH := "res://shared/buildings/built/%s.tscn"
const FENCE_PATH := "res://shared/props/garden_fence.tscn"
const LAMP_PATH := "res://shared/models/street_lamp.tscn"
const SIGN_PATH := "res://shared/props/street_sign.tscn"
const TREE_PATH := "res://shared/models/tree.tscn"
const DistrictTram := preload("res://tools/district_tram.gd")
const DistrictEdge := preload("res://tools/district_edge.gd")
const DistrictRiver := preload("res://tools/district_river.gd")

## The ground, made by `build()`.
var ground_mesh: ArrayMesh
## The tram wires, made by `build()`.
var wires_mesh: ArrayMesh
## What went wrong in `build()`. The scene must not be used unless this is empty.
var problems := PackedStringArray()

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
	_add_cars(root)
	_add_all(root, "Lamps", _layout.lamps(), LAMP_PATH)
	_add_all(root, "Signs", _layout.signs(), SIGN_PATH)
	_add_all(root, "Trees", _layout.trees(), TREE_PATH)
	root.add_child(DistrictRiver.build(_plan))
	var tram := DistrictTram.new(_plan, _layout)
	wires_mesh = tram.wires_mesh
	root.add_child(tram.build())
	root.add_child(DistrictEdge.new(_plan, _layout.height).build())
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
			# `set()` says nothing about a name that is not there.
			if property in node:
				node.set(property, thing.properties[property])
			else:
				problems.append("%s has no property %s" % [node.name, property])
		parent.add_child(node)


## Only the places of the cars, because the game makes the cars themselves.
func _add_cars(root: Node3D) -> void:
	var parent := Node3D.new()
	parent.name = "Cars"
	root.add_child(parent)
	for thing in _layout.cars():
		var spot := Marker3D.new()
		spot.name = "%s%d" % [String(thing.id).to_pascal_case(), parent.get_child_count() + 1]
		spot.transform = thing.place
		spot.set_meta(CarSpot.ID_NAME, thing.id)
		parent.add_child(spot)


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

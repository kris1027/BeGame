extends RefCounted
## Puts a whole district together from a valid `StreetPlan`: the ground first, then
## everything that stands on it.

## The ground, made by `build()`.
var ground_mesh: ArrayMesh
## The tram wires, made by `build()`.
var wires_mesh := ArrayMesh.new()

var _plan: StreetPlan
var _height: GroundHeight
var _regions: PlanRegions


func _init(plan: StreetPlan) -> void:
	_plan = plan
	_height = GroundHeight.new(plan.ground)
	_regions = PlanRegions.new(plan)


## The finished scene. The caller owns it.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "District"
	ground_mesh = GroundBuilder.build(_plan, _height, _regions)
	_add_ground(root)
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


func _add_start(root: Node3D) -> void:
	var start := Marker3D.new()
	start.name = "Start"
	var place := _plan.start
	start.position = Vector3(place.x, _height.height_at(place.x, place.y) + 0.02, place.y)
	start.rotation_degrees.y = _plan.start_yaw
	root.add_child(start)


## A node is only saved when the root owns it. What is inside a finished scene
## stays its own.
func _own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty():
			_own(child, root)

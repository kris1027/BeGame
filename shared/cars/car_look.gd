class_name CarLook
extends RefCounted
## What you see of a car's movement: wheels that roll, steer and follow the ground, a
## body that leans, and brake lights. It never changes how the car drives.

const FRONT_LEFT := "*FrontLeftWheel*"
const FRONT_RIGHT := "*FrontRightWheel*"
const BACK := "*BackWheels*"
const TAIL_LIGHTS := "TailLights"
const GLOW_ENERGY := 1.0
## Lamps are this much darker than in the model, so you see them light up.
const LAMP_DARKER := 0.5
## The body leans around a point at this height.
const LEAN_HEIGHT := 0.4
## How fast a lean follows, and how much of it there is forward and back.
const LEAN_RATE := 8.0
const NOD_SHARE := 0.5
## How far a wheel may move up into the car and hang down, so it stays in its arch.
const MOST_UP := 0.12
const MOST_DOWN := 0.08

var _car: Car
## The middle of each front wheel, then of the pair at the back.
var _hubs: Array[Node3D] = []
var _hub_heights: PackedFloat32Array = []
var _body: Node3D
var _light: StandardMaterial3D
var _rolled := 0.0
var _last_velocity := Vector3.ZERO
var _lean := Vector2.ZERO


## Takes the wheels and the body out of the model of `car`, which must be in the tree.
func _init(car: Car) -> void:
	_car = car
	var model := car.get_node("Model")
	for pattern: String in [FRONT_LEFT, FRONT_RIGHT, BACK]:
		var found := model.find_children(pattern, "MeshInstance3D", true, false)
		if found.is_empty():
			push_error("CarLook: the model of %s has no %s" % [car.name, pattern])
			continue
		var mesh := found[0] as MeshInstance3D
		var middle := (_place(mesh) * mesh.get_aabb()).get_center()
		_hubs.append(_move_under_hub(mesh, middle, "Hub%d" % (_hubs.size() + 1)))
		_hub_heights.append(middle.y)
	var bodies := model.find_children("*", "MeshInstance3D", true, false)
	if bodies.is_empty():
		push_error("CarLook: the model of %s has no body" % car.name)
		return
	var painted := bodies[0] as MeshInstance3D
	_body = _move_under_hub(painted, Vector3.UP * LEAN_HEIGHT, "Body")
	_find_light(painted)


## Moves everything to where the car is now.
func step(delta: float) -> void:
	_turn_wheels(delta)
	_lean_body(delta)
	if _light != null:
		var is_lit := _car.is_driven() and (_car.is_braking() or _car.handbrake)
		_light.emission_energy_multiplier = GLOW_ENERGY if is_lit else 0.0


func _turn_wheels(delta: float) -> void:
	var step_angle := _car.forward_speed() / CarSprings.WHEEL_RADIUS * delta
	_rolled = wrapf(_rolled + step_angle, 0.0, TAU)
	var wheels := _car.get_wheels()
	for index in _hubs.size():
		var is_front := index < CarSprings.FRONT
		var drop := wheels[index].drop
		if not is_front:
			drop = (wheels[-1].drop + wheels[-2].drop) / 2.0
		var hub := _hubs[index]
		hub.position.y = _hub_heights[index] - clampf(drop, -MOST_UP, MOST_DOWN)
		if is_front:
			hub.basis = Basis(Vector3.UP, _car.get_steer_angle()) * Basis(Vector3.RIGHT, -_rolled)
		elif not _car.handbrake:
			hub.basis = hub.basis.rotated(Vector3.RIGHT, -step_angle).orthonormalized()


## To the outside of a bend, down in front while braking.
func _lean_body(delta: float) -> void:
	if _body == null:
		return
	var push := (_car.linear_velocity - _last_velocity) / delta / _car.feel.normal_grip
	_last_velocity = _car.linear_velocity
	var goal := Vector2(-push.dot(_car.global_basis.z) * NOD_SHARE, push.dot(_car.global_basis.x))
	goal = goal.clampf(-1.0, 1.0) * deg_to_rad(_car.data.body_lean)
	_lean = _lean.lerp(goal, 1.0 - exp(-LEAN_RATE * delta))
	_body.rotation = Vector3(_lean.x, 0.0, _lean.y)


## Puts `mesh` under a new node of the car at `middle`, without moving it.
func _move_under_hub(mesh: MeshInstance3D, middle: Vector3, hub_name: String) -> Node3D:
	var hub := Node3D.new()
	hub.name = hub_name
	hub.position = middle
	var place := _place(mesh)
	_car.add_child(hub)
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	hub.add_child(mesh)
	mesh.transform = hub.transform.affine_inverse() * place
	return hub


## Every car lights up alone, so it needs a material of its own.
func _find_light(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null and material.resource_name == TAIL_LIGHTS:
			_light = material.duplicate() as StandardMaterial3D
			_light.albedo_color = _light.albedo_color.darkened(LAMP_DARKER)
			_light.emission = Palette.TAIL_GLOW
			# Always on, only its strength changes: turning it on would freeze the game
			# for a moment while the graphics card gets ready.
			_light.emission_enabled = true
			_light.emission_energy_multiplier = 0.0
			mesh.set_surface_override_material(surface, _light)
			return
	push_error("CarLook: %s has no %s" % [_car.name, TAIL_LIGHTS])


## Where `mesh` stands, seen from the car.
func _place(mesh: Node3D) -> Transform3D:
	return _car.global_transform.affine_inverse() * mesh.global_transform

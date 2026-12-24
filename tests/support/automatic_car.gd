extends VehicleBody3D
## A plain car with real physics that drives itself along a line. It proves the
## streets are good for driving before the game has cars to drive.

const AutomaticCar := preload("res://tests/support/automatic_car.gd")
const BODY_SIZE := Vector3(1.95, 0.75, 4.75)
const MASS_KG := 1200.0
const WHEEL_RADIUS := 0.35
## From the middle of the car to each wheel. The front of the car is +Z here, the
## way Godot's vehicles drive.
const WHEEL_ASIDE := 0.8
const WHEEL_ALONG := 1.4
const STRAIGHT_SPEED := 14.0
const BEND_SPEED := 6.0
## Slows down this far before a bend that turns more than `BEND_ANGLE` in 3 m.
const LOOK_AHEAD := 22.0
const BEND_ANGLE := 0.05
const MAX_STEERING := 0.6
const ENGINE_FORCE := 4000.0
const BRAKE := 40.0

## How far along the line the car is.
var progress := 0.0
## The most the car was ever away from its line.
var biggest_miss := 0.0
## What the body hit after the first second, with the place.
var hits: Array[String] = []
## The highest speed reached.
var top_speed := 0.0

var _line: StreetLine
var _steps := 0


## A car at the start of `line`, `height` metres up, ready to go.
static func on_line(line: StreetLine, height: float) -> AutomaticCar:
	var car := AutomaticCar.new()
	car._line = line
	var direction := line.direction_at(0.0)
	car.position = Vector3(line.points[0].x, height, line.points[0].y)
	car.rotation.y = atan2(direction.x, direction.y)
	return car


func _init() -> void:
	mass = MASS_KG
	collision_layer = PhysicsLayers.VEHICLES
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.VEHICLES | PhysicsLayers.THIN_PROPS
	contact_monitor = true
	max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.3, 0.0)
	var box := BoxShape3D.new()
	box.size = BODY_SIZE
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.6
	add_child(shape)
	for x: float in [-WHEEL_ASIDE, WHEEL_ASIDE]:
		for z: float in [-WHEEL_ALONG, WHEEL_ALONG]:
			_add_wheel(Vector3(x, 0.5, z))


func _physics_process(_delta: float) -> void:
	_steps += 1
	var place := Vector2(position.x, position.z)
	while (
		progress < _line.length
		and (
			place.distance_to(_line.point_at(progress + 0.1))
			<= place.distance_to(_line.point_at(progress))
		)
	):
		progress += 0.1
	biggest_miss = maxf(biggest_miss, _line.distance_to(place))
	top_speed = maxf(top_speed, linear_velocity.length())
	if _steps > Engine.physics_ticks_per_second:
		for body in get_colliding_bodies():
			hits.append("%s at %s" % [body.get_path(), place])
	_steer(place)
	_change_speed()


## Whether the car reached the end of its line.
func is_done() -> bool:
	return progress >= _line.length - 1.0


func _steer(place: Vector2) -> void:
	var ahead := 3.5 + linear_velocity.length() * 0.35
	var target := _line.point_at(progress + ahead) - place
	var forward := Vector2(global_basis.z.x, global_basis.z.z)
	# Positive steering turns left, which is the other way round seen from above.
	var angle := -forward.angle_to(target)
	var bend := 2.0 * WHEEL_ALONG * 2.0 * sin(angle) / target.length()
	steering = clampf(atan(bend), -MAX_STEERING, MAX_STEERING)


func _change_speed() -> void:
	var wanted := BEND_SPEED if _is_bend_ahead() else STRAIGHT_SPEED
	var speed := linear_velocity.dot(global_basis.z)
	engine_force = clampf((wanted - speed) * 2000.0, 0.0, ENGINE_FORCE)
	brake = BRAKE if speed > wanted + 0.5 else 0.0


func _is_bend_ahead() -> bool:
	for step in ceili(LOOK_AHEAD / 3.0):
		var from := progress - 3.0 + step * 3.0
		var turn := _line.direction_at(from).angle_to(_line.direction_at(from + 3.0))
		if absf(turn) > BEND_ANGLE:
			return true
	return false


func _add_wheel(place: Vector3) -> void:
	var wheel := VehicleWheel3D.new()
	wheel.position = place
	wheel.wheel_radius = WHEEL_RADIUS
	wheel.wheel_rest_length = 0.2
	wheel.suspension_travel = 0.2
	wheel.suspension_stiffness = 40.0
	wheel.damping_compression = 1.9
	wheel.damping_relaxation = 2.8
	wheel.suspension_max_force = MASS_KG * 20.0
	wheel.wheel_friction_slip = 3.0
	wheel.wheel_roll_influence = 0.1
	wheel.use_as_steering = place.z > 0.0
	wheel.use_as_traction = place.z < 0.0
	add_child(wheel)

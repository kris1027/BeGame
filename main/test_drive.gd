class_name TestDrive
extends Node
## Drives the first car by itself on a fixed route, so `FrameMeter` can measure the
## same drive every time.

## On a route with handbrake turns one starts every so often, left and right in turn.
const TURN_EVERY := 3.0
const TURN_TIME := 0.75
## The car starts this far above the ground.
const LIFT := 0.05


## Where a drive starts and how it goes.
class Route:
	extends RefCounted
	## Seen from above: x and z.
	var start: Vector2
	## Which way the car faces there, in degrees.
	var yaw: float
	## Whether it has handbrake turns.
	var has_slides: bool

	func _init(from: Vector2, facing: float, slides: bool) -> void:
		start = from
		yaw = facing
		has_slides = slides


## All routes by name.
static var routes: Dictionary[String, Route] = {
	"zakopianska": Route.new(Vector2(111.7, 130.0), -17.7, false),
	"wilgi": Route.new(Vector2(1.5, 20.0), 0.0, true),
}

var _swap: CarSwap
var _car: Car
var _slides := false
var _time := 0.0


func _ready() -> void:
	set_physics_process(_car != null)


## Puts the first car of `fleet` at the start of the route `route_name` and the hero in it. Call it
## in a physics step, when the ground is solid. Returns `false` and logs when it cannot.
func start(route_name: String, fleet: CarFleet, swap: CarSwap) -> bool:
	if not routes.has(route_name):
		push_error("TestDrive: no route '%s', only %s" % [route_name, ", ".join(routes.keys())])
		return false
	if fleet.get_cars().is_empty():
		push_error("TestDrive: there is no car to drive")
		return false
	var car := fleet.get_cars()[0]
	var route := routes[route_name]
	var start_at := Vector3(route.start.x, 0.0, route.start.y)
	start_at.y = GroundRay.height_at(car.get_world_3d(), start_at)
	if start_at.y == -INF:
		push_error("TestDrive: no ground at the start of %s" % route_name)
		return false
	var turn := Basis(Vector3.UP, deg_to_rad(route.yaw))
	swap.take(car)
	car.place_at(Transform3D(turn, start_at + Vector3.UP * LIFT))
	_swap = swap
	_car = car
	_slides = route.has_slides
	set_physics_process(true)
	return true


func _physics_process(delta: float) -> void:
	# Again every step: a click into the window would give the keys back.
	_swap.set_control(false)
	_time += delta
	var turns := floori(_time / TURN_EVERY)
	var is_turning := _slides and turns > 0 and fmod(_time, TURN_EVERY) < TURN_TIME
	var side := 1.0 if turns % 2 == 1 else -1.0
	_car.set_controls(1.0, side if is_turning else 0.0, is_turning)

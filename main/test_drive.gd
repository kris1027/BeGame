class_name TestDrive
extends Node
## Drives the first car by itself on a fixed route, so `FrameMeter` can measure the
## same drive every time.

## Every route starts at x, z and a yaw in degrees.
const STARTS: Dictionary[String, Vector3] = {
	"zakopianska": Vector3(111.7, 130.0, -17.7),
	"wilgi": Vector3(1.5, 20.0, 0.0),
}
## The route with handbrake turns: one starts every so often, left and right in turn.
const SLIDING := "wilgi"
const TURN_EVERY := 3.0
const TURN_TIME := 0.75
## A ray from here to there finds the ground.
const HIGHEST := 60.0
const LOWEST := -20.0
## The car starts this far above it.
const LIFT := 0.05

var _swap: CarSwap
var _car: Car
var _slides := false
var _time := 0.0


func _ready() -> void:
	set_physics_process(_car != null)


## Puts the first car of `fleet` at the start of `route` and the hero in it. Call it
## in a physics step, when the ground is solid. Returns `false` and logs when it cannot.
func start(route: String, fleet: CarFleet, swap: CarSwap) -> bool:
	if not STARTS.has(route):
		push_error("TestDrive: no route '%s', only %s" % [route, ", ".join(STARTS.keys())])
		return false
	if fleet.get_cars().is_empty():
		push_error("TestDrive: there is no car to drive")
		return false
	var car := fleet.get_cars()[0]
	var place := STARTS[route]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(place.x, HIGHEST, place.y),
			Vector3(place.x, LOWEST, place.y),
			PhysicsLayers.WORLD
		)
	)
	if hit.is_empty():
		push_error("TestDrive: no ground at the start of %s" % route)
		return false
	var ground: Vector3 = hit["position"]
	var turn := Basis(Vector3.UP, deg_to_rad(place.z))
	swap.take(car)
	car.place_at(Transform3D(turn, ground + Vector3.UP * LIFT))
	_swap = swap
	_car = car
	_slides = route == SLIDING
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

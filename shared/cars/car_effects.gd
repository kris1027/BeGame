class_name CarEffects
extends RefCounted
## Smoke, dust, sparks and skid marks of a car. Every source is made when it is first
## needed, because most cars only stand around.

## A back wheel that moves sideways faster than this slides, and so does a held one
## above this speed.
const SLIDE_SPEED := 3.0
const DUST_SPEED := 8.0
const ASK_GROUND_EVERY := 0.1
## A mark is told in pieces of at least this length.
const MARK_LENGTH := 0.25
const LIGHT_SMOKE_BELOW := 0.5
const DARK_SMOKE_BELOW := 0.25
const ENGINE_PLACE := Vector3(0.0, 0.95, -1.7)

var _car: Car
var _roads: RoadFinder
var _is_hard := true
var _since_asked := INF
var _is_sliding := false
var _tyre_smoke: Array[Puffs] = [null, null]
var _dust: Array[Puffs] = [null, null]
var _sparks: Puffs
var _damage_smoke: Puffs
var _damage_color := Color.TRANSPARENT
## Where the last piece of each mark ended. `Vector3.INF` when there is none.
var _marks: Array[Vector3] = [Vector3.INF, Vector3.INF]


## `roads` may be `null`, then all ground is hard.
func _init(car: Car, roads: RoadFinder) -> void:
	_car = car
	_roads = roads


## One of each source, for the graphics card to get ready while the game loads. Without
## it the game freezes for a moment at the first slide and the first crash.
static func make_samples() -> Array[Puffs]:
	return [
		_wheel_puffs(Palette.SMOKE_LIGHT),
		_wheel_puffs(Palette.DUST),
		_engine_puffs(Palette.SMOKE_DARK),
		Puffs.sparks(Palette.SPARK),
	]


## Whether a back wheel slides over the ground now.
func is_sliding() -> bool:
	return _is_sliding


## Shows what the back wheels do.
func step(delta: float) -> void:
	_ask_ground(delta)
	_is_sliding = false
	var speed := _car.linear_velocity.length()
	for side in 2:
		var wheel := _car.springs.wheels[CarSprings.FRONT + side]
		var is_wheel_sliding := wheel.is_down and _does_slide(wheel, speed)
		_is_sliding = _is_sliding or is_wheel_sliding
		var has_dust := wheel.is_down and not _is_hard and speed > DUST_SPEED
		_show(_tyre_smoke, side, is_wheel_sliding and _is_hard, wheel, Palette.SMOKE_LIGHT)
		_show(_dust, side, has_dust, wheel, Palette.DUST)
		_mark(side, wheel, is_wheel_sliding and _is_hard)


## Turns everything off that comes from moving. Smoke from damage goes on.
func rest() -> void:
	_is_sliding = false
	_marks.fill(Vector3.INF)
	for source: Puffs in _tyre_smoke + _dust:
		if source != null:
			source.emitting = false


## Throws sparks at `place`.
func spark(place: Vector3) -> void:
	if _sparks == null:
		_sparks = Puffs.sparks(Palette.SPARK)
		_sparks.top_level = true
		_car.add_child(_sparks)
	_sparks.global_position = place
	_sparks.reset_physics_interpolation()
	_sparks.restart()


## Smoke from the engine: none, light below half the health, dark below a quarter.
func show_damage(share: float) -> void:
	if share >= LIGHT_SMOKE_BELOW:
		return
	var color := Palette.SMOKE_DARK if share < DARK_SMOKE_BELOW else Palette.SMOKE_LIGHT
	if _damage_smoke != null and _damage_color == color:
		return
	if _damage_smoke != null:
		_damage_smoke.queue_free()
	_damage_smoke = _engine_puffs(color)
	_damage_color = color
	_damage_smoke.position = ENGINE_PLACE
	_car.add_child(_damage_smoke)
	_damage_smoke.emitting = true


func _ask_ground(delta: float) -> void:
	_since_asked += delta
	if _roads != null and _since_asked >= ASK_GROUND_EVERY:
		_since_asked = 0.0
		_is_hard = _roads.is_hard(_car.global_position)


func _does_slide(wheel: CarSprings.Wheel, speed: float) -> bool:
	if _car.handbrake and speed > SLIDE_SPEED:
		return true
	return absf(_car.velocity_at(wheel.point).dot(_car.global_basis.x)) > SLIDE_SPEED


func _show(
	sources: Array[Puffs], side: int, is_on: bool, wheel: CarSprings.Wheel, color: Color
) -> void:
	if is_on and sources[side] == null:
		sources[side] = _wheel_puffs(color)
		sources[side].position = wheel.foot + Vector3.UP * 0.1
		_car.add_child(sources[side])
	if sources[side] != null and sources[side].emitting != is_on:
		sources[side].emitting = is_on


func _mark(side: int, wheel: CarSprings.Wheel, is_on: bool) -> void:
	if not is_on:
		_marks[side] = Vector3.INF
	elif not _marks[side].is_finite():
		_marks[side] = wheel.point
	elif _marks[side].distance_to(wheel.point) >= MARK_LENGTH:
		_car.skidded.emit(_marks[side], wheel.point, wheel.normal)
		_marks[side] = wheel.point


static func _wheel_puffs(color: Color) -> Puffs:
	return Puffs.smoke(color, 0.55, 0.9, 1.0)


static func _engine_puffs(color: Color) -> Puffs:
	return Puffs.smoke(color, 0.6, 1.6, 1.6)

class_name CarDamage
extends RefCounted
## Feels crashes and keeps the health of a car. Health changes only smoke, never how
## the car drives.

## The weakest crash that is told, as a change of speed (m/s), and how often. A harder
## one is told at once, because a hard landing often starts with a light touch.
const TELL_FROM := 1.0
const TELL_EVERY := 0.15
## Landing after a recovery is no crash.
const CALM_TIME := 0.5
## A push is a landing on the wheels when it points up at least this much, on a car
## whose own up does too (tilted up to 60°).
const LANDING_PUSH_UP := 0.7
const LANDING_CAR_UP := 0.5

## From the car's `max_health` down to 0.
var health := 0.0

var _car: Car
var _calm_time := 0.0
var _since_told := INF
## How hard the last told crash was.
var _told_strength := 0.0


func _init(car: Car) -> void:
	_car = car
	health = car.data.max_health


## Ignores crashes for a moment, after the car was put somewhere.
func calm() -> void:
	_calm_time = CALM_TIME


## Lets time pass.
func step(delta: float) -> void:
	_calm_time -= delta
	_since_told += delta


## Takes `amount` off the health, down to 0.
func hurt(amount: float) -> void:
	var left := maxf(health - amount, 0.0)
	if left != health:
		health = left
		_car.health_changed.emit(health)


## Adds up what everything touching the car did to it in the last step.
func read_contacts(state: PhysicsDirectBodyState3D) -> void:
	if _calm_time > 0.0:
		return
	var push := Vector3.ZERO
	var strongest := 0.0
	var place := Vector3.ZERO
	for index in state.get_contact_count():
		var impulse := state.get_contact_impulse(index)
		push += impulse
		if impulse.length() >= strongest:
			strongest = impulse.length()
			place = state.get_contact_collider_position(index)
	var strength := push.length() / _car.mass
	if strength < TELL_FROM:
		return
	var is_landing := _is_landing(push, state.transform.basis)
	var hurts_from := _car.feel.landing_from if is_landing else _car.feel.crash_from
	_car.hurt(maxf(strength - hurts_from, 0.0) * _car.feel.crash_damage)
	if _since_told >= TELL_EVERY or strength > _told_strength:
		_since_told = 0.0
		_told_strength = strength
		_car.crashed.emit(strength, place)


## Whether `push` is the ground catching a car that is more or less upright. Against
## a wall it points sideways, and on the roof or the side the car is not upright.
func _is_landing(push: Vector3, car_basis: Basis) -> bool:
	return push.normalized().y >= LANDING_PUSH_UP and car_basis.y.y >= LANDING_CAR_UP

class_name CarFeedback
extends RefCounted
## What you see and hear of a car. It runs the look, the effects and the sound
## together, and never changes how the car drives.

var _car: Car
var _look: CarLook
var _effects: CarEffects
var _sound: CarSound


func _init(car: Car, world: CarWorld) -> void:
	_car = car
	_look = CarLook.new(car)
	_effects = CarEffects.new(car, world.roads)
	_sound = CarSound.new(car, world.sounds)
	car.crashed.connect(_on_crashed)
	car.sleeping_state_changed.connect(_on_sleeping_changed)


## Follows what the car does now.
func step(delta: float) -> void:
	_look.step(delta)
	_effects.step(delta)
	_sound.step(delta, _effects.is_sliding())


## The car broke `part`.
func break_part(part: BreakablePart) -> void:
	_sound.break_part(part)


## Shows how much health is left, from 0 to 1.
func show_damage(share: float) -> void:
	_effects.show_damage(share)


func _on_crashed(strength: float, place: Vector3) -> void:
	_sound.hit(strength, place)
	if strength >= _car.feel.crash_from:
		_effects.spark(place)


func _on_sleeping_changed() -> void:
	if _car.sleeping:
		_effects.rest()
		_sound.rest()

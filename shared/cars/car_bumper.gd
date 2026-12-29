class_name CarBumper
extends RefCounted
## Knocks over what a fast car is about to touch. It looks a moment ahead, because
## after a hit the car would have been stopped already.

## It reaches a little further than the shape of the biggest car.
const BOX := Vector3(ParkedCar.SIZE.x + 0.05, 0.6, ParkedCar.SIZE.y + 0.05)
const BOX_MIDDLE := 0.75
const LOOK_AHEAD := 1.0 / 60.0
const MOST_PARTS := 8
## A hit goes on until the car has moved this far without breaking anything more. At
## an angle it breaks one panel after the other, and that is still one hit.
const HIT_REACH := ParkedCar.SIZE.y

var _car: Car
var _query := PhysicsShapeQueryParameters3D.new()
## How far the car moved since it last broke something.
var _since_broken := INF
## How much speed this hit may still cost.
var _loss_left := 0.0


func _init(car: Car) -> void:
	_car = car
	var box := BoxShape3D.new()
	box.size = BOX
	_query.shape = box
	_query.collision_mask = PhysicsLayers.BREAKABLE


## Breaks what is just ahead and slows the car. Returns the parts it broke.
func step(delta: float) -> Array[BreakablePart]:
	var parts: Array[BreakablePart] = []
	var velocity := _car.linear_velocity
	var speed := velocity.length()
	_since_broken += speed * delta
	var is_new_hit := _since_broken > HIT_REACH
	# A car slowed down by the first panel still gets through the next one.
	var slowest := _car.feel.break_speed
	if not is_new_hit:
		slowest *= 1.0 - _car.feel.break_most_loss
	if speed < slowest:
		return parts
	var toughness := 0.0
	for part in _find_ahead(velocity):
		part.knock(velocity)
		toughness += part.toughness
		parts.append(part)
	if parts.is_empty():
		return parts
	if is_new_hit:
		_loss_left = speed * _car.feel.break_most_loss
	_since_broken = 0.0
	var loss := minf(toughness / _car.mass, _loss_left)
	_loss_left -= loss
	_car.linear_velocity = velocity * (1.0 - loss / speed)
	_car.hurt(_car.feel.break_damage * parts.size())
	return parts


func _find_ahead(velocity: Vector3) -> Array[BreakablePart]:
	var found: Array[BreakablePart] = []
	_query.transform = _car.global_transform.translated_local(Vector3.UP * BOX_MIDDLE)
	_query.transform.origin += velocity * LOOK_AHEAD
	for hit in _car.get_world_3d().direct_space_state.intersect_shape(_query, MOST_PARTS):
		var part := hit["collider"] as BreakablePart
		if part != null and not part.is_broken():
			found.append(part)
	return found

class_name CarBumper
extends RefCounted
## Knocks over what a fast car is about to touch. It looks a moment ahead, because
## after a hit the car would have been stopped already.

## It reaches a little further than the shape of the biggest car.
const BOX := Vector3(ParkedCar.SIZE.x + 0.05, 0.6, ParkedCar.SIZE.y + 0.05)
const BOX_MIDDLE := 0.75
const LOOK_AHEAD := 1.0 / 60.0
const MOST_PARTS := 8

var _car: Car
var _query := PhysicsShapeQueryParameters3D.new()


func _init(car: Car) -> void:
	_car = car
	var box := BoxShape3D.new()
	box.size = BOX
	_query.shape = box
	_query.collision_mask = PhysicsLayers.BREAKABLE


## Breaks what is just ahead and slows the car. Returns the parts it broke.
func step() -> Array[BreakablePart]:
	var parts: Array[BreakablePart] = []
	var velocity := _car.linear_velocity
	if velocity.length() < _car.feel.break_speed:
		return parts
	_query.transform = _car.global_transform.translated_local(Vector3.UP * BOX_MIDDLE)
	_query.transform.origin += velocity * LOOK_AHEAD
	var toughness := 0.0
	for hit in _car.get_world_3d().direct_space_state.intersect_shape(_query, MOST_PARTS):
		var part := hit["collider"] as BreakablePart
		if part == null or part.is_broken():
			continue
		part.knock(velocity)
		toughness += part.toughness
		parts.append(part)
	if not parts.is_empty():
		var loss := toughness / _car.mass / velocity.length()
		_car.linear_velocity = velocity * (1.0 - minf(loss, _car.feel.break_most_loss))
		_car.hurt(_car.feel.break_damage * parts.size())
	return parts

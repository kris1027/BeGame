class_name LoosePiece
extends RigidBody3D
## What flies off when something breaks. It falls on the ground, is in nobody's way
## and is gone after a while.

const LIFETIME := 20.0
## When there are more, the oldest goes.
const MOST_PIECES := 40
const MASS_KG := 25.0
const SPEED_UP := 2.0
## How fast it tumbles, in radians per second.
const SPIN := 3.0

static var _all: Array[LoosePiece] = []


## Makes a piece that looks like `look` (which it takes over) with the shape `solid`,
## and throws it from `place`. It belongs to `parent` and flies on without it.
static func throw(
	parent: Node3D, look: Node3D, solid: Shape3D, place: Transform3D, velocity: Vector3
) -> LoosePiece:
	var piece := LoosePiece.new()
	piece.mass = MASS_KG
	piece.collision_layer = 0
	piece.collision_mask = PhysicsLayers.WORLD
	piece.top_level = true
	var shape := CollisionShape3D.new()
	shape.shape = solid
	piece.add_child(shape)
	piece.add_child(look)
	parent.add_child(piece)
	piece.global_transform = place.orthonormalized()
	piece.reset_physics_interpolation()
	piece.linear_velocity = velocity + Vector3.UP * SPEED_UP
	# Head over heels, away from the car.
	piece.angular_velocity = Vector3.UP.cross(velocity).normalized() * SPIN
	return piece


## How many there are now.
static func count() -> int:
	return _all.size()


func _enter_tree() -> void:
	_all.append(self)
	if _all.size() > MOST_PIECES:
		var oldest: LoosePiece = _all.pop_front()
		oldest.queue_free()
	get_tree().create_timer(LIFETIME, false, true).timeout.connect(queue_free)


func _exit_tree() -> void:
	_all.erase(self)

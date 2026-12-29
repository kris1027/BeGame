class_name Puffs
extends CPUParticles3D
## One source of small low poly balls: smoke, dust or sparks of a car. They stay
## behind in the world. The processor moves them, not the graphics card: that one
## would freeze the game for a moment whenever a new source starts.

const MOST_BALLS := 24
## Room around the source where balls are still drawn.
const ROOM := AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)

static var _balls: Dictionary[Color, SphereMesh] = {}


## Smoke or dust that rises and grows, then shrinks away.
static func smoke(color: Color, size: float, seconds: float, rise: float) -> Puffs:
	var puffs := Puffs.new()
	puffs._fill(color, seconds)
	puffs.direction = Vector3.UP
	puffs.spread = 35.0
	puffs.initial_velocity_min = rise * 0.5
	puffs.initial_velocity_max = rise
	puffs.gravity = Vector3.UP * rise * 0.5
	puffs.damping_min = 0.5
	puffs.damping_max = 1.0
	puffs.scale_amount_min = size * 0.6
	puffs.scale_amount_max = size
	puffs.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	return puffs


## One burst of sparks.
static func sparks(color: Color) -> Puffs:
	var puffs := Puffs.new()
	puffs._fill(color, 0.5)
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	((puffs.mesh as SphereMesh).material as StandardMaterial3D).shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)
	puffs.direction = Vector3.UP
	puffs.spread = 80.0
	puffs.initial_velocity_min = 2.0
	puffs.initial_velocity_max = 7.0
	puffs.gravity = Vector3.DOWN * 9.8
	puffs.scale_amount_min = 0.04
	puffs.scale_amount_max = 0.09
	puffs.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	return puffs


func _fill(color: Color, seconds: float) -> void:
	amount = MOST_BALLS
	lifetime = seconds
	emitting = false
	local_coords = false
	visibility_aabb = ROOM
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _ball(color)


## Balls of one color share a mesh.
static func _ball(color: Color) -> SphereMesh:
	if not _balls.has(color):
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 6
		ball.rings = 3
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		ball.material = material
		_balls[color] = ball
	return _balls[color]


static func _curve(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	for point in points:
		curve.add_point(point)
	return curve

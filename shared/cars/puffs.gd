class_name Puffs
extends GPUParticles3D
## One source of small low poly balls: smoke, dust or sparks of a car. They stay
## behind in the world.

const MOST_BALLS := 24
## Room around the source where balls are still drawn.
const ROOM := AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)

static var _balls: Dictionary[Color, SphereMesh] = {}


## Smoke or dust that rises and grows, then shrinks away.
static func smoke(color: Color, size: float, seconds: float, rise: float) -> Puffs:
	var puffs := Puffs.new()
	puffs._fill(color, seconds)
	var way := puffs.process_material as ParticleProcessMaterial
	way.direction = Vector3.UP
	way.spread = 35.0
	way.initial_velocity_min = rise * 0.5
	way.initial_velocity_max = rise
	way.gravity = Vector3.UP * rise * 0.5
	way.damping_min = 0.5
	way.damping_max = 1.0
	way.scale_min = size * 0.6
	way.scale_max = size
	way.scale_curve = _curve([Vector2(0.0, 0.3), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	return puffs


## One burst of sparks.
static func sparks(color: Color) -> Puffs:
	var puffs := Puffs.new()
	puffs._fill(color, 0.5)
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	((puffs.draw_pass_1 as SphereMesh).material as StandardMaterial3D).shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)
	var way := puffs.process_material as ParticleProcessMaterial
	way.direction = Vector3.UP
	way.spread = 80.0
	way.initial_velocity_min = 2.0
	way.initial_velocity_max = 7.0
	way.gravity = Vector3.DOWN * 9.8
	way.scale_min = 0.04
	way.scale_max = 0.09
	way.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	return puffs


func _fill(color: Color, seconds: float) -> void:
	amount = MOST_BALLS
	lifetime = seconds
	emitting = false
	local_coords = false
	visibility_aabb = ROOM
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw_pass_1 = _ball(color)
	process_material = ParticleProcessMaterial.new()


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


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var curve := Curve.new()
	for point in points:
		curve.add_point(point)
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture

class_name SkidMarks
extends MultiMeshInstance3D
## The dark marks of all sliding tyres: flat strips that fade out. The newest takes
## the place of the oldest.

const MOST_STRIPS := 600
const WIDTH := 0.2
## So far above the ground, or the two would flicker.
const LIFT := 0.02
const FADE_TIME := 20.0
## Strips are anywhere on the map, so never leave them out as a group.
const EVERYWHERE := AABB(Vector3(-1000.0, -100.0, -1000.0), Vector3(2000.0, 200.0, 2000.0))

var _next := 0
var _now := 0.0
var _material: ShaderMaterial


func _ready() -> void:
	_material = material_override as ShaderMaterial
	_material.set_shader_parameter(&"color", Palette.SKID_MARK)
	_material.set_shader_parameter(&"fade_time", FADE_TIME)
	var strips := MultiMesh.new()
	strips.transform_format = MultiMesh.TRANSFORM_3D
	strips.use_custom_data = true
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	strips.mesh = strip
	strips.instance_count = MOST_STRIPS
	strips.custom_aabb = EVERYWHERE
	for index in MOST_STRIPS:
		strips.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ZERO)))
	multimesh = strips


## Adds a strip between two places on the ground. `up` is where the ground faces.
func add_strip(from: Vector3, to: Vector3, up: Vector3) -> void:
	var along := to - from
	var side := up.cross(along).normalized()
	if side.is_zero_approx():
		return
	var turn := Basis(side * WIDTH, up, along)
	var place := Transform3D(turn, (from + to) / 2.0 + up * LIFT)
	multimesh.set_instance_transform(_next, place)
	# The birth time, for the shader.
	multimesh.set_instance_custom_data(_next, Color(_now, 0.0, 0.0, 0.0))
	multimesh.reset_instance_physics_interpolation(_next)
	_next = (_next + 1) % MOST_STRIPS


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter(&"now", _now)

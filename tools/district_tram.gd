extends RefCounted
## The poles and wires above the tram tracks. They follow the tram bed of the plan.

const DistrictShapes := preload("res://tools/district_shapes.gd")
const POLE_EVERY := 30.0
const POLE_SIZE := Vector3(0.24, 7.0, 0.24)
const POLE_TO_ROAD := 1.0
const ARM_SIZE := Vector3(4.0, 0.12, 0.12)
const ARM_HEIGHT := 6.2
const WIRE_HEIGHT := 5.7
const WIRE_SIZE := 0.05

## The wires of the whole line.
var wires_mesh: ArrayMesh

var _lines: Array[StreetLine] = []
var _layout: PlanLayout


func _init(plan: StreetPlan, layout: PlanLayout) -> void:
	_layout = layout
	for area in plan.areas:
		if area.kind == GroundArea.Kind.TRAM_BED:
			_lines.append(GroundPaint.middle_of(area))
	wires_mesh = _build_wires()


## The finished node. The caller owns it.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Tram"
	var poles := MeshCopies.new()
	poles.name = "Poles"
	poles.mesh = _pole()
	poles.places = _pole_places()
	poles.solid = AABB(Vector3(-0.5, 0.0, -0.5) * POLE_SIZE, POLE_SIZE)
	poles.solid_layer = PhysicsLayers.THIN_PROPS
	root.add_child(poles)
	var wires := MeshInstance3D.new()
	wires.name = "Wires"
	wires.mesh = wires_mesh
	wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wires)
	return root


## A pole between the tracks, with an arm that holds a wire over each.
func _pole() -> ArrayMesh:
	var shapes := DistrictShapes.new()
	shapes.add_block(Vector3.ZERO, POLE_SIZE, Palette.METAL)
	shapes.add_block(Vector3.UP * (ARM_HEIGHT - ARM_SIZE.y / 2.0), ARM_SIZE, Palette.METAL)
	for aside: float in [-GroundPaint.TRACK_ASIDE, GroundPaint.TRACK_ASIDE]:
		var drop := Vector3(WIRE_SIZE, ARM_HEIGHT - WIRE_HEIGHT, WIRE_SIZE)
		shapes.add_block(Vector3(aside, WIRE_HEIGHT, 0.0), drop, Palette.BASE)
	return shapes.finish()


func _pole_places() -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for line in _lines:
		for index in floori(line.length / POLE_EVERY) + 1:
			var point := line.point_at(index * POLE_EVERY)
			var road := _layout.regions.layers[PlanRegions.Layer.ROAD]
			if road.distance_to(point) >= POLE_TO_ROAD:
				var way := line.direction_at(index * POLE_EVERY)
				var turn := Basis(Vector3.UP, atan2(way.x, way.y))
				places.append(Transform3D(turn, _above(point, 0.0)))
	return places


## Straight from pole to pole, like real wires.
func _build_wires() -> ArrayMesh:
	var shapes := DistrictShapes.new()
	for line in _lines:
		for aside: float in [-GroundPaint.TRACK_ASIDE, GroundPaint.TRACK_ASIDE]:
			var count := ceili(line.length / POLE_EVERY)
			for index in count:
				var from := _above(line.beside(index * POLE_EVERY, aside), WIRE_HEIGHT)
				var end := minf((index + 1) * POLE_EVERY, line.length)
				var to := _above(line.beside(end, aside), WIRE_HEIGHT)
				var turn := Basis.looking_at(to - from)
				var size := Vector3(WIRE_SIZE, WIRE_SIZE, from.distance_to(to))
				shapes.add_box(Transform3D(turn, (from + to) / 2.0), size, Palette.BASE)
	return shapes.finish()


func _above(point: Vector2, metres: float) -> Vector3:
	return Vector3(point.x, _layout.height.height_at(point.x, point.y) + metres, point.y)

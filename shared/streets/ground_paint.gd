class_name GroundPaint
extends RefCounted
## Everything painted or laid flat on the ground: lane dashes and tram rails.
## Thin strips that follow the slope a little above it.

const DASH := Vector2(0.12, 4.0)
const DASH_EVERY := 12.0
const DASH_RISE := 0.02
const RAIL_WIDTH := 0.1
const RAIL_RISE := 0.03
## From the middle of the tram bed to each track, and from there to each rail.
const TRACK_ASIDE := 1.67
const RAIL_ASIDE := 0.72
## A strip bends with the ground at least this often.
const PIECE_M := 4.0

var _height: GroundHeight
var _surface := GroundSurface.new()


## Adds the paint of `plan` to `mesh` as one more surface.
static func add_to(
	mesh: ArrayMesh, plan: StreetPlan, height: GroundHeight, material: Material
) -> void:
	var paint := GroundPaint.new()
	paint._height = height
	for street in plan.streets:
		if street.centre_dashes:
			paint._add_dashes(street.line())
	for area in plan.areas:
		if area.kind == GroundArea.Kind.TRAM_BED:
			paint._add_rails(middle_of(area))
	if not paint._surface.is_empty():
		paint._surface.commit(mesh, material)


## The line along the middle of a strip with four corners, from the middle of its
## first side to the middle of the opposite one.
static func middle_of(area: GroundArea) -> StreetLine:
	var corners := area.points
	return StreetLine.new(
		PackedVector2Array([(corners[0] + corners[1]) / 2.0, (corners[2] + corners[3]) / 2.0])
	)


func _add_dashes(line: StreetLine) -> void:
	var from := 0.0
	while from + DASH.y <= line.length:
		_add_strip(line, from, from + DASH.y, 0.0, DASH.x, DASH_RISE, Palette.TRIM)
		from += DASH_EVERY


func _add_rails(line: StreetLine) -> void:
	for track: float in [-TRACK_ASIDE, TRACK_ASIDE]:
		for rail: float in [-RAIL_ASIDE, RAIL_ASIDE]:
			_add_strip(line, 0.0, line.length, track + rail, RAIL_WIDTH, RAIL_RISE, Palette.METAL)


func _add_strip(
	line: StreetLine, from: float, to: float, aside: float, width: float, rise: float, color: Color
) -> void:
	var count := ceili((to - from) / PIECE_M)
	var before := PackedVector3Array()
	for index in count + 1:
		var distance := lerpf(from, to, float(index) / count)
		var ends := PackedVector3Array()
		for half: float in [-width / 2.0, width / 2.0]:
			var place := line.beside(distance, aside + half)
			ends.append(Vector3(place.x, _height.height_at(place.x, place.y) + rise, place.y))
		if index > 0:
			_surface.add_quad(
				PackedVector3Array([before[0], ends[0], ends[1], before[1]]), Vector3.UP, color
			)
		before = ends

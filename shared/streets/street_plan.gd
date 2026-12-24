class_name StreetPlan
extends Resource
## Everything that makes a district: streets, ground, buildings, trees, cars and
## signs. `tools/make_district.sh` turns it into a finished scene.
##
## Places are metres as (x, z), north is -Z and east is +X. A row or a sign names
## its street by id. `validate()` checks each part on its own, `PlanChecks` checks
## how they stand to each other.

const CORNER_RADIUS := Vector2(0.0, 15.0)

## The name in front of the street on the HUD.
@export var district_name: String = ""
## Every street. Pieces that touch are joined.
@export var streets: Array[StreetData] = []
## Rounds the kerbs where streets meet.
@export var corner_radius_m: float = -1.0
## The shape of the ground.
@export var ground: GroundData
## Parking lots, tram beds, grass strips and extra pavements.
@export var areas: Array[GroundArea] = []
## Buildings along the streets.
@export var house_rows: Array[HouseRow] = []
## Buildings that stand on their own.
@export var buildings: Array[PlacedBuilding] = []
## Parked cars that are not on a drive.
@export var cars: Array[PlacedCar] = []
## Street signs.
@export var signs: Array[PlacedSign] = []
## Trees.
@export var trees: Array[TreeGroup] = []
## Where the hero starts, as (x, z).
@export var start: Vector2 = Vector2.INF
## Where the hero looks at the start, in degrees. 0 is north.
@export var start_yaw: float = NAN
## The border nobody can cross, as a closed shape.
@export var edge: PackedVector2Array
## What stands along the edge, so the map ends at something real.
@export var edge_rows: Array[EdgeRow] = []


## The street called `id`, or `null`.
func find_street(id: StringName) -> StreetData:
	for street in streets:
		if street != null and street.id == id:
			return street
	return null


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_not_empty(problems, district_name, "district_name")
	if streets.is_empty():
		problems.append("streets must not be empty")
	problems.append_array(validate_frame())
	var parts: Dictionary[String, Array] = {
		"streets": streets,
		"areas": areas,
		"house_rows": house_rows,
		"buildings": buildings,
		"cars": cars,
		"signs": signs,
		"trees": trees,
		"edge_rows": edge_rows,
	}
	for field in parts:
		_check_parts(problems, parts[field], field)
	return problems


## The problems of `validate()` that make it impossible to measure anything: in the
## ground, the edge, the start, the corner radius or the ids of the streets. Has no
## side effects.
func validate_frame() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_between(
		problems, corner_radius_m, CORNER_RADIUS.x, CORNER_RADIUS.y, "corner_radius_m"
	)
	if ground == null:
		problems.append("ground is missing")
	else:
		DataRules.add_part(problems, ground.validate(), "ground")
	_check_street_ids(problems)
	_check_start(problems)
	return problems


func _check_parts(problems: PackedStringArray, parts: Array, field: String) -> void:
	for index in parts.size():
		var part: Resource = parts[index]
		var label := "%s[%d]" % [field, index]
		if part == null:
			problems.append("%s is empty" % label)
		else:
			DataRules.add_part(problems, part.call(&"validate"), label)


func _check_street_ids(problems: PackedStringArray) -> void:
	var seen: Dictionary[StringName, bool] = {}
	for street in streets:
		if street == null:
			continue
		if seen.has(street.id):
			problems.append('streets has the id "%s" twice' % street.id)
		seen[street.id] = true


func _check_start(problems: PackedStringArray) -> void:
	var count := problems.size()
	DataRules.check_points(problems, PackedVector2Array([start]), 1, "start")
	DataRules.check_number(problems, start_yaw, "start_yaw")
	DataRules.check_points(problems, edge, 3, "edge")
	if problems.size() == count and not Geometry2D.is_point_in_polygon(start, edge):
		problems.append("start %s must be inside edge" % start)

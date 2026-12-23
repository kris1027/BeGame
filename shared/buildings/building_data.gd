class_name BuildingData
extends Resource
## Describes one building in a few settings. One `.tres` file per building in
## `shared/buildings/data/`; `tools/make_buildings.sh` turns each into a finished
## scene in `shared/buildings/built/`.
##
## Read only by that tool and the tests. Sizes default to 0 and the wear fields
## to -1, so a number left out of a file fails `validate()`.

## The shape to build.
enum Kind {
	HOUSE,  ## Family house with a pitched roof.
	BLOCK,  ## Block of flats with a flat roof.
}

const HOUSE_WIDTH := Vector2(8.0, 14.0)
const HOUSE_FLOORS := Vector2i(1, 2)
const BLOCK_WIDTH := Vector2(20.0, 60.0)
const BLOCK_FLOORS := Vector2i(3, 12)

## Unique name, the same as the file name.
@export var id: StringName = &""
## The shape to build.
@export var kind: Kind = Kind.HOUSE
## Length of the front wall. House 8 to 14, block 20 to 60.
@export var width_m: float = 0.0
## Floors, the ground floor included. House 1 to 2, block 3 to 12.
@export var floors: int = 0
## A name in `Palette.WALLS`.
@export var wall: StringName = &""
## A name in `Palette.ROOFS`. Houses only.
@export var roof: StringName = &""
## True when the pointed end faces the street. Houses only.
@export var gable_to_street: bool = false
## A name in `Palette.ACCENTS`. Blocks only.
@export var accent: StringName = &""
## How worn the front looks, 0 (new) to 1.
@export var wear: float = -1.0
## Picks where the wear goes. The same number always gives the same patches.
@export var wear_seed: int = -1


## Returns one plain message per broken rule, or an empty array when all is well.
## Has no side effects.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	DataRules.check_id(problems, id)
	_check_color(problems, wall, Palette.WALLS, "wall")
	match kind:
		Kind.HOUSE:
			_check_size(problems, HOUSE_WIDTH, HOUSE_FLOORS)
			_check_color(problems, roof, Palette.ROOFS, "roof")
			_check_unused(problems, accent, "accent", "house")
		Kind.BLOCK:
			_check_size(problems, BLOCK_WIDTH, BLOCK_FLOORS)
			_check_color(problems, accent, Palette.ACCENTS, "accent")
			_check_unused(problems, roof, "roof", "block")
			if gable_to_street:
				problems.append("gable_to_street must be off for a block")
		_:
			problems.append("kind must be HOUSE or BLOCK, got %d" % kind)
	DataRules.check_between(problems, wear, 0.0, 1.0, "wear")
	if wear_seed < 0:
		problems.append("wear_seed must be 0 or more, got %d" % wear_seed)
	return problems


func _check_size(problems: PackedStringArray, width: Vector2, floor_range: Vector2i) -> void:
	DataRules.check_between(problems, width_m, width.x, width.y, "width_m")
	if floors < floor_range.x or floors > floor_range.y:
		problems.append(
			"floors must be from %d to %d, got %d" % [floor_range.x, floor_range.y, floors]
		)


func _check_color(
	problems: PackedStringArray,
	color: StringName,
	group: Dictionary[StringName, Color],
	field: String
) -> void:
	if not group.has(color):
		problems.append('%s "%s" must be one of %s' % [field, color, ", ".join(group.keys())])


func _check_unused(
	problems: PackedStringArray, value: StringName, field: String, shape: String
) -> void:
	if value != &"":
		problems.append("%s must be empty for a %s" % [field, shape])

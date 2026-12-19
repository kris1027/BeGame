class_name DataRules
extends RefCounted
## Small checks shared by every definition resource's `validate()`.
##
## Each check appends one plain message to `problems` when the value breaks the
## rule, and does nothing otherwise. None of them log anything.

## Ids are lower case letters, digits and underscores, never empty.
const ID_PATTERN := "^[a-z0-9_]+$"

static var _id_regex := RegEx.create_from_string(ID_PATTERN)


## Adds a problem when `id` is empty or does not match `ID_PATTERN`.
static func check_id(problems: PackedStringArray, id: StringName) -> void:
	if _id_regex.search(String(id)) == null:
		problems.append('id "%s" must match %s' % [id, ID_PATTERN])


## Adds a problem when `text` is empty.
static func check_not_empty(problems: PackedStringArray, text: String, field: String) -> void:
	if text.strip_edges().is_empty():
		problems.append("%s must not be empty" % field)


## Adds a problem unless `value` is finite and above 0.
static func check_positive(problems: PackedStringArray, value: float, field: String) -> void:
	if not is_finite(value) or value <= 0.0:
		problems.append("%s must be above 0, got %s" % [field, value])


## Adds a problem unless `value` is finite and between `low` and `high`, both included.
static func check_between(
	problems: PackedStringArray, value: float, low: float, high: float, field: String
) -> void:
	if not is_finite(value) or value < low or value > high:
		problems.append("%s must be from %s to %s, got %s" % [field, low, high, value])


## Adds a problem unless `scene` is set and can be instantiated.
static func check_scene(problems: PackedStringArray, scene: PackedScene, field: String) -> void:
	if scene == null:
		problems.append("%s is missing" % field)
	elif not scene.can_instantiate():
		problems.append("%s cannot be instantiated" % field)

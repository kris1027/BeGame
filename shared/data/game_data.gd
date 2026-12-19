class_name GameData
extends RefCounted
## The catalog of every car and weapon definition. `main` creates one, fills it
## with `load_folders()` and hands it to the features that need it.
##
## Adding a car or weapon is one step: put its `.tres` file in the folder. No list
## of files is kept anywhere; the folders are scanned on start.

var _vehicles: Dictionary[StringName, VehicleData] = {}
var _weapons: Dictionary[StringName, WeaponData] = {}


## Clears the catalog, then loads every `.tres` and `.res` file directly in the two
## folders (not subfolders), in file name order. Returns one problem line per bad
## file, each naming the file, and logs each with `push_error`. Broken files are
## left out; every other file still loads. A missing folder, or one that yields
## no valid item, is also a problem. Returns an empty array when all is well.
func load_folders(vehicles_dir: String, weapons_dir: String) -> PackedStringArray:
	_vehicles.clear()
	_weapons.clear()
	var problems := PackedStringArray()
	problems.append_array(_load_folder(vehicles_dir, "vehicle", _insert_vehicle))
	problems.append_array(_load_folder(weapons_dir, "weapon", _insert_weapon))
	for problem in problems:
		push_error(problem)
	return problems


## Adds one car definition. Returns an empty string when added, else the problem
## (invalid data or an id already used), also logged with `push_error`.
func add_vehicle(data: VehicleData) -> String:
	return _logged("add_vehicle", _insert_vehicle(data))


## Adds one weapon definition. Returns an empty string when added, else the
## problem (invalid data or an id already used), also logged with `push_error`.
func add_weapon(data: WeaponData) -> String:
	return _logged("add_weapon", _insert_weapon(data))


## True when a car with this id is in the catalog. Never logs an error.
func has_vehicle(id: StringName) -> bool:
	return _vehicles.has(id)


## True when a weapon with this id is in the catalog. Never logs an error.
func has_weapon(id: StringName) -> bool:
	return _weapons.has(id)


## Returns the car with this id, or `null` (with `push_error`) when there is none.
func get_vehicle(id: StringName) -> VehicleData:
	return _lookup(_vehicles, id, "vehicle") as VehicleData


## Returns the weapon with this id, or `null` (with `push_error`) when there is none.
func get_weapon(id: StringName) -> WeaponData:
	return _lookup(_weapons, id, "weapon") as WeaponData


## Every car, in a new array sorted by id.
func all_vehicles() -> Array[VehicleData]:
	var out: Array[VehicleData] = []
	out.assign(_sorted_by_id(_vehicles))
	return out


## Every weapon, in a new array sorted by id.
func all_weapons() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	out.assign(_sorted_by_id(_weapons))
	return out


## Loads every definition file in `dir` through `insert` (which returns a
## problem or an empty string) and returns one problem line per bad file.
func _load_folder(dir: String, kind: String, insert: Callable) -> PackedStringArray:
	var problems := PackedStringArray()
	var added := 0
	for path in _definition_files(dir):
		var problem: String = insert.call(load(path))
		if problem.is_empty():
			added += 1
		else:
			problems.append("%s: %s" % [path, problem])
	if added == 0:
		problems.append("%s: no valid %s files found (missing or empty folder?)" % [dir, kind])
	return problems


## The `.tres` and `.res` files directly in `dir`, sorted by name. Uses
## `ResourceLoader.list_directory()`, which lists the original names in exported
## builds too (a plain `DirAccess` listing shows `.remap` files there).
func _definition_files(dir: String) -> PackedStringArray:
	var names := ResourceLoader.list_directory(dir)
	names.sort()
	var out := PackedStringArray()
	for file_name in names:
		if file_name.ends_with("/"):
			continue
		if file_name.get_extension() in ["tres", "res"]:
			out.append(dir.path_join(file_name))
	return out


## Adds `resource` when it is a valid `VehicleData` with a new id. Logs nothing.
func _insert_vehicle(resource: Resource) -> String:
	var data := resource as VehicleData
	if data == null:
		return "not a VehicleData"
	return _insert(_vehicles, data, data.id, data.validate())


## Adds `resource` when it is a valid `WeaponData` with a new id. Logs nothing.
func _insert_weapon(resource: Resource) -> String:
	var data := resource as WeaponData
	if data == null:
		return "not a WeaponData"
	return _insert(_weapons, data, data.id, data.validate())


func _insert(
	catalog: Dictionary, item: Resource, id: StringName, problems: PackedStringArray
) -> String:
	if not problems.is_empty():
		return "; ".join(problems)
	if catalog.has(id):
		return 'id "%s" is already used by an earlier file' % id
	catalog[id] = item
	return ""


func _logged(function_name: String, problem: String) -> String:
	if not problem.is_empty():
		push_error("GameData.%s: %s" % [function_name, problem])
	return problem


func _lookup(catalog: Dictionary, id: StringName, kind: String) -> Resource:
	if not catalog.has(id):
		push_error('GameData: no %s with id "%s"' % [kind, id])
		return null
	return catalog[id]


## The catalog's items in a new array, sorted by `String(id)`.
func _sorted_by_id(catalog: Dictionary) -> Array:
	var ids: Array[String] = []
	for id: StringName in catalog:
		ids.append(String(id))
	ids.sort()
	var out := []
	for id in ids:
		out.append(catalog[StringName(id)])
	return out

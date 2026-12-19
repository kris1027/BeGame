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
	problems.append_array(_load_folder(vehicles_dir, true))
	problems.append_array(_load_folder(weapons_dir, false))
	for problem in problems:
		push_error(problem)
	return problems


## Adds one car definition. Returns an empty string when added, else the problem
## (invalid data or an id already used). Logs nothing.
func add_vehicle(data: VehicleData) -> String:
	if data == null:
		return "not a VehicleData"
	var problem := _validation_problem(data.validate(), data.id, _vehicles.has(data.id))
	if problem.is_empty():
		_vehicles[data.id] = data
	return problem


## Adds one weapon definition. Returns an empty string when added, else the
## problem (invalid data or an id already used). Logs nothing.
func add_weapon(data: WeaponData) -> String:
	if data == null:
		return "not a WeaponData"
	var problem := _validation_problem(data.validate(), data.id, _weapons.has(data.id))
	if problem.is_empty():
		_weapons[data.id] = data
	return problem


## True when a car with this id is in the catalog. Never logs an error.
func has_vehicle(id: StringName) -> bool:
	return _vehicles.has(id)


## True when a weapon with this id is in the catalog. Never logs an error.
func has_weapon(id: StringName) -> bool:
	return _weapons.has(id)


## Returns the car with this id, or `null` (with `push_error`) when there is none.
func get_vehicle(id: StringName) -> VehicleData:
	if not _vehicles.has(id):
		push_error('GameData: no vehicle with id "%s"' % id)
		return null
	return _vehicles[id]


## Returns the weapon with this id, or `null` (with `push_error`) when there is none.
func get_weapon(id: StringName) -> WeaponData:
	if not _weapons.has(id):
		push_error('GameData: no weapon with id "%s"' % id)
		return null
	return _weapons[id]


## Every car, in a new array sorted by id.
func all_vehicles() -> Array[VehicleData]:
	var out: Array[VehicleData] = []
	out.assign(_vehicles.values())
	out.sort_custom(
		func(a: VehicleData, b: VehicleData) -> bool: return String(a.id) < String(b.id)
	)
	return out


## Every weapon, in a new array sorted by id.
func all_weapons() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	out.assign(_weapons.values())
	out.sort_custom(func(a: WeaponData, b: WeaponData) -> bool: return String(a.id) < String(b.id))
	return out


func _load_folder(dir: String, vehicles: bool) -> PackedStringArray:
	var kind := "vehicle" if vehicles else "weapon"
	var problems := PackedStringArray()
	var added := 0
	for path in _definition_files(dir):
		var resource := load(path)
		var problem := ""
		if vehicles:
			problem = add_vehicle(resource as VehicleData)
		else:
			problem = add_weapon(resource as WeaponData)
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


func _validation_problem(problems: PackedStringArray, id: StringName, taken: bool) -> String:
	if not problems.is_empty():
		return "; ".join(problems)
	if taken:
		return 'id "%s" is already used by an earlier file' % id
	return ""

extends "res://tests/test_case.gd"
## Locks the rules each definition's `validate()` enforces (spec 0002 AC-2,
## AC-3), and that every shipped file passes them.

const Shipped := preload("res://tests/support/shipped_data.gd")


## Every shipped car and weapon validates and its scenes instantiate.
func test_shipped_definitions_are_valid() -> bool:
	for path: String in ["sedan", "sports"]:
		var car := load(Shipped.VEHICLES_DIR + path + ".tres") as VehicleData
		expect_true(car != null, "%s loads as VehicleData" % path)
		expect_eq(car.validate(), PackedStringArray(), "%s validates" % path)
		_expect_instantiates(car.scene, "%s scene" % path)
	for path: String in ["fists", "pistol", "smg"]:
		var weapon := load(Shipped.WEAPONS_DIR + path + ".tres") as WeaponData
		expect_true(weapon != null, "%s loads as WeaponData" % path)
		expect_eq(weapon.validate(), PackedStringArray(), "%s validates" % path)
		if weapon.uses_ammo():
			_expect_instantiates(weapon.pickup_scene, "%s pickup scene" % path)
			_expect_instantiates(weapon.held_scene, "%s held scene" % path)
	expect_eq(Shipped.new_game().validate(), PackedStringArray(), "new_game.tres validates")
	return true


## Bad ids are refused.
func test_vehicle_id_rules() -> bool:
	for bad_id: StringName in [&"", &"Sedan", &"has space", &"dash-car"]:
		var car := _sedan()
		car.id = bad_id
		expect_eq(car.validate().size(), 1, 'id "%s" refused' % bad_id)
	return true


## Each number must be finite and above 0, and handbrake grip below grip.
func test_vehicle_number_rules() -> bool:
	for field: String in ["max_health", "mass_kg", "top_speed", "acceleration", "grip"]:
		for bad: float in [0.0, -1.0, NAN, INF]:
			var car := _sedan()
			car.set(field, bad)
			expect_true(not car.validate().is_empty(), "%s = %s refused" % [field, bad])
	for bad: float in [-0.1, 1.0, 2.0, NAN]:
		var car := _sedan()
		car.handbrake_grip = bad
		expect_eq(car.validate().size(), 1, "handbrake_grip = %s refused (grip 1.0)" % bad)
	var no_scene := _sedan()
	no_scene.scene = null
	expect_eq(no_scene.validate().size(), 1, "missing scene refused")
	var no_name := _sedan()
	no_name.display_name = "  "
	expect_eq(no_name.validate().size(), 1, "blank display_name refused")
	return true


## Slot, ammo, range and scene rules.
func test_weapon_rules() -> bool:
	var unknown_slot := _pistol()
	unknown_slot.slot = 99 as WeaponData.Slot
	expect_true(not unknown_slot.validate().is_empty(), "slot 99 refused")
	var melee_with_mag := _pistol()
	melee_with_mag.slot = WeaponData.Slot.MELEE
	expect_eq(melee_with_mag.validate().size(), 1, "MELEE with a magazine refused")
	var gun_without_mag := _pistol()
	gun_without_mag.magazine_size = 0
	expect_true(not gun_without_mag.validate().is_empty(), "HANDGUN with no magazine refused")
	var small_max := _pistol()
	small_max.max_ammo = 11
	expect_eq(small_max.validate().size(), 1, "max_ammo below magazine_size refused")
	var fists := load(Shipped.WEAPONS_DIR + "fists.tres").duplicate() as WeaponData
	fists.max_ammo = 5
	expect_eq(fists.validate().size(), 1, "max_ammo on a weapon with no ammo refused")
	for field: String in ["damage", "shots_per_second", "range_m"]:
		var weapon := _pistol()
		weapon.set(field, 0.0)
		expect_eq(weapon.validate().size(), 1, "%s = 0 refused" % field)
	var wide := _pistol()
	wide.spread_degrees = 46.0
	expect_eq(wide.validate().size(), 1, "spread above 45 refused")
	var slow_reload := _pistol()
	slow_reload.reload_seconds = -1.0
	expect_eq(slow_reload.validate().size(), 1, "negative reload refused")
	var no_scenes := _pistol()
	no_scenes.pickup_scene = null
	no_scenes.held_scene = null
	expect_eq(no_scenes.validate().size(), 2, "a gun with no scenes refused twice")
	return true


## New game money range, empty entries and one weapon per slot.
func test_new_game_rules() -> bool:
	var pistol := _pistol()
	var other_handgun := _pistol()
	other_handgun.id = &"revolver"
	var setup := NewGameData.new()
	setup.start_weapons = [pistol]
	expect_eq(setup.validate(), PackedStringArray(), "one pistol is fine")
	setup.start_money = -1
	expect_eq(setup.validate().size(), 1, "negative money refused")
	setup.start_money = PlayerProgress.MONEY_CAP + 1
	expect_eq(setup.validate().size(), 1, "money over the cap refused")
	setup.start_money = 0
	setup.start_weapons = [pistol, other_handgun]
	expect_eq(setup.validate().size(), 1, "two weapons in one slot refused")
	setup.start_weapons = [null]
	expect_eq(setup.validate().size(), 1, "an empty entry refused")
	var broken := _pistol()
	broken.damage = -1.0
	setup.start_weapons = [broken]
	expect_eq(setup.validate().size(), 1, "an invalid weapon refused")
	return true


func _sedan() -> VehicleData:
	return load(Shipped.VEHICLES_DIR + "sedan.tres").duplicate() as VehicleData


func _pistol() -> WeaponData:
	return load(Shipped.WEAPONS_DIR + "pistol.tres").duplicate() as WeaponData


func _expect_instantiates(scene: PackedScene, label: String) -> void:
	expect_true(scene != null and scene.can_instantiate(), "%s can instantiate" % label)
	if scene == null:
		return
	var node := scene.instantiate()
	expect_true(node is Node3D, "%s root is a Node3D" % label)
	node.free()

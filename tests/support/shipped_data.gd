extends RefCounted
## Helpers the data tests share: the shipped catalog, a started progress, and
## a signal recorder. Not a test file itself (its name does not start with `test_`).

const Main := preload("res://main/main.gd")
## The shipped paths, read from `main` so they live in one place.
const VEHICLES_DIR := Main.VEHICLES_DIR
const WEAPONS_DIR := Main.WEAPONS_DIR
const NEW_GAME_PATH := Main.NEW_GAME_PATH
const FIXTURE_VEHICLES_DIR := "res://tests/fixtures/data/vehicles/"
const FIXTURE_WEAPONS_DIR := "res://tests/fixtures/data/weapons/"


## A catalog filled from the shipped folders.
static func game_data() -> GameData:
	var data := GameData.new()
	data.load_folders(VEHICLES_DIR, WEAPONS_DIR)
	return data


## The shipped new game settings.
static func new_game() -> NewGameData:
	return load(NEW_GAME_PATH) as NewGameData


## A progress set up with `data` (the shipped catalog when null) and started
## from the shipped `new_game.tres`.
static func started_progress(data: GameData = null) -> PlayerProgress:
	var progress := PlayerProgress.new()
	progress.setup(data if data != null else game_data())
	progress.start_new_game(new_game())
	return progress


## Connects to every `PlayerProgress` signal and returns the list each emission
## is appended to, as `[signal_name, arg...]` arrays.
static func record_signals(progress: PlayerProgress) -> Array[Array]:
	var log: Array[Array] = []
	progress.money_changed.connect(func(money: int) -> void: log.append(["money", money]))
	progress.get_weapons().weapon_changed.connect(
		func(slot: WeaponData.Slot, id: StringName) -> void: log.append(["weapon", slot, id])
	)
	progress.get_weapons().ammo_changed.connect(
		func(slot: WeaponData.Slot, ammo: int) -> void: log.append(["ammo", slot, ammo])
	)
	progress.mission_completed.connect(func(id: StringName) -> void: log.append(["mission", id]))
	return log

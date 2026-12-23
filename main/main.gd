extends Node3D
## The first scene the game opens. It creates the game's data (the `GameData`
## catalog and the player's `PlayerProgress`), starts a new game, and holds the
## sample street.
##
## Features that need the data get `game_data` and `progress` from here through
## their own `setup()` call. No autoload holds them.
##
## This is the only file allowed to name a `res://debug` path. Debug helpers are
## loaded with load() (not preload()) and only in debug builds, so release
## builds never depend on the debug folder.

const DEBUG_SCENES: Array[String] = [
	"res://debug/fps_overlay.tscn",
	"res://debug/fly_camera.tscn",
]
## Every car definition file lives directly in this folder.
const VEHICLES_DIR := "res://shared/data/vehicles/"
## Every weapon definition file lives directly in this folder.
const WEAPONS_DIR := "res://shared/data/weapons/"
## What a new game starts with.
const NEW_GAME_PATH := "res://shared/data/new_game.tres"

## The catalog of every car and weapon. Handed to features through `setup()`.
var game_data: GameData
## The player's money, weapons, missions and stats. Handed to features through `setup()`.
var progress: PlayerProgress

@onready var _hud: Hud = $Hud
@onready var _sample_street: SampleStreet = $SampleStreet


func _ready() -> void:
	_create_game_data()
	_hud.setup(progress)
	_sample_street.fill_hud(_hud)
	if FrameMeter.ARGUMENT in OS.get_cmdline_user_args():
		add_child(FrameMeter.new())
	if OS.is_debug_build():
		_add_debug_helpers()


func _create_game_data() -> void:
	game_data = GameData.new()
	# load_folders() logs each problem itself, and leaves broken files out.
	game_data.load_folders(VEHICLES_DIR, WEAPONS_DIR)
	print(
		(
			"GameData: %d vehicles, %d weapons"
			% [game_data.all_vehicles().size(), game_data.all_weapons().size()]
		)
	)
	var new_game := load(NEW_GAME_PATH) as NewGameData
	if new_game == null:
		push_error("Main: %s did not load as NewGameData, no game started" % NEW_GAME_PATH)
		return
	var fresh := PlayerProgress.new()
	fresh.setup(game_data)
	# start_new_game() logs its own problem; only a started progress is handed out.
	if fresh.start_new_game(new_game):
		progress = fresh


func _add_debug_helpers() -> void:
	for path in DEBUG_SCENES:
		# Builds leave debug/ out, so a debug run of exported data has no helpers.
		if not ResourceLoader.exists(path):
			print("%s is not in this build, skipping it" % path)
			continue
		add_child((load(path) as PackedScene).instantiate())

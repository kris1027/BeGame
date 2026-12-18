extends Node3D
## The first scene the game opens. For now it only holds an empty test world.
##
## This is the only file allowed to name a `res://debug` path. Debug helpers are
## loaded with load() (not preload()) and only in debug builds, so release
## builds never depend on the debug folder.

const FPS_OVERLAY_PATH := "res://debug/fps_overlay.tscn"


func _ready() -> void:
	if OS.is_debug_build():
		_add_debug_helpers()


func _add_debug_helpers() -> void:
	# Builds leave debug/ out, so a debug run of exported data has no overlay.
	if not ResourceLoader.exists(FPS_OVERLAY_PATH):
		print("Debug overlay not in this build, skipping it")
		return
	var overlay_scene := load(FPS_OVERLAY_PATH) as PackedScene
	add_child(overlay_scene.instantiate())

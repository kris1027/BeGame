extends "res://tests/test_case.gd"
## Locks the engine settings spec 0001 decided, so a stray editor change
## (another physics engine, a lower tick rate) fails the tests instead of
## quietly changing how driving and fights feel.


## Jolt runs physics at 120 ticks per second with interpolation on.
func test_physics_settings() -> bool:
	expect_eq(
		ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics", "physics engine"
	)
	expect_eq(Engine.physics_ticks_per_second, 120, "physics ticks per second")
	expect_true(
		ProjectSettings.get_setting("physics/common/physics_interpolation"),
		"physics interpolation on"
	)
	return true


## Untyped declarations are errors, as AGENTS.md requires.
func test_untyped_declarations_are_errors() -> bool:
	expect_eq(
		ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration"),
		2,
		"untyped_declaration warning level (2 = error)"
	)
	return true


## The main scene is set and loads.
func test_main_scene_loads() -> bool:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	expect_eq(path, "res://main/main.tscn", "main scene path")
	expect_true(load(path) is PackedScene, "main scene loads as a PackedScene")
	return true

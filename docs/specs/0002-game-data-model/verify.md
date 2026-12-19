# Verify: Game data model · spec 0002 · updated 2026-12-19
_Steps derived from spec 0002 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## Commands
- [x] `gdformat --check . && gdlint .` → no problems
- [x] `godot --headless --path . --import` then `godot --headless --path . --script res://tests/test_runner.gd` → last line `Results: N passed, 0 failed` (the `ERROR:` lines above it come from tests that refuse bad input on purpose) → AC-2 to AC-13
- [x] `tools/check.sh` → `All checks passed.`, and `.godot/tool-logs/run_headless.log` holds `GameData: 2 vehicles, 3 weapons` → AC-14
- [x] `tools/build.sh` → `Builds ready`, and `.godot/tool-logs/run_export_macos.log` and `run_export_windows.log` each hold `GameData: 2 vehicles, 3 weapons` with no error lines (proves the folder scan works inside a `.pck`) → AC-14

## In the real game
- [x] Copy `shared/data/vehicles/sedan.tres` to `zz_copy.tres`, change its `id` to `sedan_copy`, run `godot --path .` → console prints `GameData: 3 vehicles, 3 weapons`. Delete the copy (and its `.uid` if the editor made one) → back to 2 → AC-1
- [x] Same with a copy of `weapons/pistol.tres` given a new id → `4 weapons`, then delete it → AC-1
- [x] Copy `sedan.tres` again but keep `id = &"sedan"` (named `zz_dup.tres`) → the run prints one `ERROR:` naming `zz_dup.tres` and `already used`, and still `2 vehicles`; delete it → AC-3
- [x] Edit a copy so `top_speed = -5.0` → one `ERROR:` naming the file and `top_speed`, the game still starts; delete it → AC-3
- [x] Open `shared/data/vehicles/sedan.tres` in the editor inspector → speed shows `m/s`, mass `kg`, and the car and gun placeholder scenes open as plain boxes facing -Z → AC-2

## Value sourcing
- [x] Folder paths: rename `shared/data/weapons/` temporarily (or point `WEAPONS_DIR` elsewhere) → an `ERROR:` saying no valid weapon files were found; restore it → `VEHICLES_DIR` / `WEAPONS_DIR`
- [x] Start money: set `start_money = 500` in `new_game.tres`, run a debug check (e.g. a print of `progress.get_money()` in `main`) → 500; set it back to 0 → `NewGameData` from `NEW_GAME_PATH`
- [x] Starting ammo: add `pistol.tres` to `start_weapons` → `get_weapons().get_ammo(HANDGUN)` is 12 (its `magazine_size`); revert → derived from `magazine_size`
- [x] Weapon slot and cap on load: covered by `test_drops_and_clamps` (ammo 9999 → 120, slot from `GameData`) → `GameData` lookup by id
- [x] Format version: covered by `test_refuses_bad_data` (version 2 and 1.5 refused) → `ProgressCodec.DATA_VERSION`
- [x] Money cap: covered by `test_money_cap_and_refusals` → `PlayerProgress.MONEY_CAP`

## Acceptance-criteria coverage
- AC-1: the add a file steps, plus `test_adding_a_file_adds_a_vehicle`
- AC-2: `test_shipped_definitions_are_valid`, plus the inspector step
- AC-3: `test_broken_files_are_reported_and_left_out`, `test_missing_folder_is_a_problem`, `test_add_reports_problems`, plus the duplicate and negative speed steps
- AC-4: `test_unknown_ids`
- AC-5: `test_new_game_from_shipped_file`, `test_new_game_resets_and_refreshes`, `test_bad_new_game_changes_nothing`
- AC-6: `test_money`, `test_money_cap_and_refusals`
- AC-7: `test_weapon_slots`, `test_replacing_a_weapon`, `test_use_ammo`
- AC-8: `test_missions`
- AC-9: `test_stats`
- AC-10: the signal checks in every `test_player_progress.gd` test, plus `test_load_refreshes_listeners`
- AC-11: `test_json_round_trip`, `test_to_dict_shape`
- AC-12: `test_refuses_bad_data`
- AC-13: `test_drops_and_clamps`, `test_accepts_extra_keys_and_json_floats`
- AC-14: the `tools/check.sh` and `tools/build.sh` steps

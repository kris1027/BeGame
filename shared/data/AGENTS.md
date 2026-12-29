# shared/data

The game's data model: car and weapon definitions, the `GameData` catalog and the player's `PlayerProgress`. Design and rules: [spec 0002](../../docs/specs/0002-game-data-model/index.md).

## Adding content

- A new car or weapon is one `.tres` file dropped directly in `vehicles/` or `weapons/`. No code or list changes; `GameData.load_folders()` scans both folders on start. Keep only definition files there; drivable car scenes live in `shared/cars/`, their models in `shared/models/`, gun placeholders in `placeholders/`.
- Every definition class has `validate() -> PackedStringArray`. Shared checks live in `DataRules`; write a rule once there or in the class's `validate()`.
- Folder and `new_game.tres` paths live only in `main/main.gd`. Tests read them from there (`tests/support/shipped_data.gd`).

## Progress

- Features get `game_data` and `progress` through their own `setup()` from `main`, never a global.
- `PlayerProgress` holds money and missions, and owns one `ProgressWeapons` (`get_weapons()`) and one `ProgressStats` (`get_stats()`). Listen to weapon signals on `get_weapons()`.
- Stats only go up: features call only the `add_*` functions, which refuse a count of zero or less. A load fills a fresh object through those same functions. `copy_from()` is for `PlayerProgress` only, when it applies a new game or a load.
- New game and load are all or nothing: build a fresh `PlayerProgress`, fill it through the public rules, copy it over only on success. Keep that path when adding fields.
- Data read back by `ProgressCodec.decode_into()` is untrusted. Add a check for any new field, in the spec's order, and bump `DATA_VERSION` for a breaking change.

## Tests

`tests/test_vehicle_weapon_data.gd`, `test_game_data.gd`, `test_player_progress.gd`, `test_progress_codec.gd`; fixtures in `tests/fixtures/data/`.

_Drafted by /sync from the introducing change, worth a quick human pass._

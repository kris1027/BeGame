# 0002. Game data model: definitions as resource files, progress in one object

**Date**: 2026-12-19
**Status**: Accepted

## Summary

Cars and weapons are described in small data files (Godot `.tres` resources) inside `shared/data/`, and the game finds them on its own when it starts, so adding a car means adding one file and no code. Everything the player earns (money, weapons and ammo, finished missions, stats) lives in one `PlayerProgress` object that `main` creates and hands to the features that need it (weapons and stats sit in two small objects it owns, reached with `get_weapons()` and `get_stats()`). That object can turn itself into plain data and back, so the later save feature only has to write that data to a file. This feature builds the shared types, two sample cars, three sample weapons, the progress object and their tests.

## Requirements

**User stories**:
- As the game's builder, I want to add a new car or weapon by adding one data file, so that new content never needs a code change.
- As the game's builder, I want a broken data file to be reported clearly and left out, so that one typo never crashes a play session but also never slips into a build.
- As the player, I want my money, weapons, finished missions and stats tracked in one place, so that save and load can keep them later.
- As a feature (HUD, guns, missions, wasted and busted), I want to be told when progress changes, so that I never have to poll it.

**Acceptance criteria**:
- **AC-1**: Adding a car is one step: put a valid `VehicleData` `.tres` with an unused `id` in `shared/data/vehicles/`. On the next start, `GameData.all_vehicles()` includes it and `GameData.get_vehicle(id)` returns it, with no code changed. The same holds for a `WeaponData` file in `shared/data/weapons/`.
- **AC-2**: Two sample cars (`sedan`, `sports`) and three sample weapons (`fists`, `pistol`, `smg`) ship. Every shipped file passes validation, and each car's and weapon's scenes instantiate without errors.
- **AC-3**: A broken definition file (a field outside its allowed range, a missing or unusable scene, a file that is not the expected type, or an `id` already used by an earlier file of the same kind) is left out of `GameData`. `load_folders()` returns one problem line naming the file and the problem, and logs it with `push_error` (the engine may log its own extra line for a file that fails to load). Every other file still loads. A unit test fails if loading the shipped folders returns any problem.
- **AC-4**: Asking `GameData` for an unknown id calls `push_error` with that id and returns `null`. `has_vehicle(id)` and `has_weapon(id)` answer without any error.
- **AC-5**: `PlayerProgress.start_new_game(new_game)` resets money, weapons, completed missions and stats, then applies the given `NewGameData`. With the shipped `shared/data/new_game.tres`, a new game has $0 and only fists, completed missions are empty and all stats are 0.
- **AC-6**: Money is a whole number from 0 to 999,999,999. `add_money()` stops at the cap. `spend_money()` returns `false` and changes nothing when the player has too little. `take_penalty()` takes what it can, stops at 0 and returns the amount taken. An amount of 0 or less passed to any of the three is refused with `push_error` and changes nothing.
- **AC-7**: The player holds at most one weapon per slot. `get_weapons().give_weapon(id, ammo)` returns `true` when anything changed. Giving the weapon already in that slot adds ammo, capped at its `max_ammo` (returns `false` when already at the cap). Giving a different weapon of the same slot replaces it, and its ammo becomes the given amount, capped. Weapons that use no ammo (`magazine_size` 0, like fists) always hold 0 ammo. `use_ammo()` never goes below 0 and returns `false` when there is not enough or the slot is empty.
- **AC-8**: `complete_mission(id)` records an id once. Completing it again changes nothing and emits nothing.
- **AC-9**: Stats (`cars_stolen`, `distance_driven_m`, `times_busted`, `times_wasted`) only go up. The three counters go up by exactly `count` per call (1 when left out), and a `count` of 0 or less is refused with `push_error`. `add_distance_driven()` refuses a value of 0 or less, NaN or infinity with `push_error` and changes nothing. Stat changes emit no signal.
- **AC-10**: Every real change to money, a weapon slot, ammo or completed missions emits its typed signal exactly once (money and missions on `PlayerProgress`, slots and ammo on `get_weapons()`), carrying the new value. A call that changes nothing emits nothing. A new or replacing weapon always emits `weapon_changed` then `ammo_changed`, even when the ammo number did not change (fists into an empty slot emit `ammo_changed(slot, 0)`). The one exception: `start_new_game()` and a successful `from_dict()` emit a full refresh (money, then each slot's weapon and ammo in slot order), so listeners redraw everything.
- **AC-11**: `to_dict()`, then `JSON.stringify()`, `JSON.parse_string()` and `from_dict()` into a fresh `PlayerProgress` gives back equal money, weapons, ammo, completed missions and stats (distance within 0.001 m).
- **AC-12**: `from_dict()` refuses data that is not a dictionary, has a missing or wrong typed field, a `version` that is not a whole number from 1 to 1, a negative number, a duplicate or empty mission id, or is called before `setup()`. It returns a message naming the problem, logs it with `push_error`, and leaves the current progress untouched.
- **AC-13**: `from_dict()` drops a weapon whose id is no longer in `GameData`, and a weapon whose slot is already taken by an earlier entry, each with a `push_warning` naming the id, and loads the rest. Money and ammo above their caps are clamped to the cap.
- **AC-14**: `main` creates a `GameData` and a `PlayerProgress` at start, starts a new game, and prints `GameData: N vehicles, M weapons`. Running the main scene and the exported builds logs no errors, and both counts are above 0 (an empty folder is reported as a problem, which catches a build that left the data out).

## Decision

**Chosen option**: Option 1: Resource files found by folder scan, with one plain progress object

Describe cars and weapons as typed custom resources in `shared/data/`, find them by scanning their folders once at start into a `GameData` catalog, and keep all player progress in one `PlayerProgress` object (not a resource) that converts to and from a plain dictionary, both created by `main` and passed down through `setup()`.

**Implementation skills**: `godot-resources` (`gamedev-skills/awesome-gamedev-agent-skills`, `.claude/skills/godot-resources/`) · `godot-gdscript` (`gamedev-skills/awesome-gamedev-agent-skills`, `.claude/skills/godot-gdscript/`) · `godot-signals-groups` (`gamedev-skills/awesome-gamedev-agent-skills`, `.claude/skills/godot-signals-groups/`) · `godot-nodes-scenes` (`gamedev-skills/awesome-gamedev-agent-skills`, `.claude/skills/godot-nodes-scenes/`) · `godot-gdscript-headless-testing` (`gamedev-skills/awesome-gamedev-agent-skills`, `.claude/skills/godot-gdscript-headless-testing/`)

## Feature design

### Files

```
shared/data/
  vehicle_data.gd          class_name VehicleData extends Resource
  weapon_data.gd           class_name WeaponData extends Resource (holds enum Slot)
  new_game_data.gd         class_name NewGameData extends Resource
  game_data.gd             class_name GameData extends RefCounted (the catalog)
  player_progress.gd       class_name PlayerProgress extends RefCounted (money, missions, owns the two below)
  progress_weapons.gd      class_name ProgressWeapons extends RefCounted (one weapon per slot, with ammo)
  owned_weapon.gd          class_name OwnedWeapon extends RefCounted (one filled slot: id and ammo)
  progress_stats.gd        class_name ProgressStats extends RefCounted (the four stats)
  data_rules.gd            class_name DataRules extends RefCounted (static checks every validate() shares)
  progress_codec.gd        class_name ProgressCodec extends RefCounted (static to and from dictionary)
  new_game.tres
  vehicles/sedan.tres
  vehicles/sports.tres
  weapons/fists.tres
  weapons/pistol.tres
  weapons/smg.tres
  placeholders/            simple box scenes until feature 4 picks real models
    sedan.tscn  sports.tscn  pistol_pickup.tscn  pistol_held.tscn  smg_pickup.tscn  smg_held.tscn
tests/
  test_vehicle_weapon_data.gd
  test_game_data.gd
  test_player_progress.gd
  test_progress_codec.gd
  support/shipped_data.gd  helpers the data tests share (shipped catalog, started progress, signal recorder); reads the paths from main/main.gd
  fixtures/data/           small valid .tres files with bad values, for the loader tests
```

`PlayerProgress` is split four ways (`PlayerProgress`, `ProgressWeapons`, `ProgressStats`, `ProgressCodec`) because gdlint caps a class at 20 public methods (`max-public-methods` in `gdlintrc`) and `AGENTS.md` aims for under 200 lines per class.

The definition folders hold only definition files. The scan reads every `.tres` and `.res` directly in `vehicles/` and `weapons/` (not subfolders), and the scenes live in `placeholders/` so they are never mistaken for data. Test fixtures are well formed files with bad values (a negative speed, a duplicate id, a weapon in the vehicles folder), never unparseable files, so the import and `tools/check.sh` stay clean.

### Data model sketch

**Definitions** (read only at runtime, made in the editor or by hand as text):

| `VehicleData` field | Type | Rule | Meaning |
|---|---|---|---|
| `id` | `StringName` | required, matches `^[a-z0-9_]+$`, unique among vehicles | the name saves, missions and spawning use |
| `display_name` | `String` | not empty | shown to the player |
| `scene` | `PackedScene` | not null and `can_instantiate()` | the car scene to spawn |
| `max_health` | `float` | > 0 | health points when undamaged |
| `mass_kg` | `float` | > 0 | weight |
| `top_speed` | `float` | > 0, m/s | the HUD shows km/h (× 3.6) |
| `acceleration` | `float` | > 0, m/s² | how fast it reaches top speed |
| `grip` | `float` | > 0 | sideways grip multiplier, 1.0 is normal |
| `handbrake_grip` | `float` | 0 or more, below `grip` | rear grip while the handbrake is held, lower slides more |

| `WeaponData` field | Type | Rule | Meaning |
|---|---|---|---|
| `id` | `StringName` | required, matches `^[a-z0-9_]+$`, unique among weapons | |
| `display_name` | `String` | not empty | |
| `slot` | `WeaponData.Slot` | one of `MELEE`, `HANDGUN`, `AUTOMATIC` (checked with `Slot.values().has()`, since a hand edited file can hold any number) | which slot it takes; new slots are added to the end of the enum |
| `damage` | `float` | > 0 | health points taken per hit |
| `shots_per_second` | `float` | > 0 | attack or fire rate |
| `automatic` | `bool` | | true fires while the button is held |
| `magazine_size` | `int` | 0 for `MELEE`, above 0 for every other slot | 0 means it uses no ammo |
| `max_ammo` | `int` | 0 when `magazine_size` is 0, else at least `magazine_size` | most rounds carried, magazine included |
| `reload_seconds` | `float` | 0 or more | |
| `range_m` | `float` | > 0 | longest hit distance in metres |
| `spread_degrees` | `float` | 0 to 45 (`WeaponData.MAX_SPREAD_DEGREES`) | random aim cone |
| `pickup_scene` | `PackedScene` | required and `can_instantiate()` when `magazine_size` > 0 | lying on the ground |
| `held_scene` | `PackedScene` | required and `can_instantiate()` when `magazine_size` > 0 | in the hand |

| `NewGameData` field | Type | Rule |
|---|---|---|
| `start_money` | `int` | 0 to 999,999,999 |
| `start_weapons` | `Array[WeaponData]` | no null entries, each passes `validate()`, at most one per slot; each starts with one full magazine (`magazine_size` rounds) |

Every float field must also be finite (not NaN or infinity). Every numeric field uses `@export_range` with a unit suffix (for example `"suffix:m/s"`) so the inspector shows units, but that only guides the inspector; `validate()` is the real guard. Each definition class has `validate() -> PackedStringArray`, which returns one plain message per problem and has no side effects. `WeaponData` also has `uses_ammo() -> bool` (`magazine_size` > 0), the one place that rule is written. `NewGameData` also has `fill_into(target, game_data) -> String`, which validates, then gives a fresh `PlayerProgress` the start money and weapons through its public methods.

**Sample content**:

| id | Values |
|---|---|
| `sedan` | health 1000, 1400 kg, top speed 38 m/s (about 137 km/h), acceleration 6, grip 1.0, handbrake grip 0.4 |
| `sports` | health 700, 1100 kg, top speed 52 m/s (about 187 km/h), acceleration 10, grip 1.2, handbrake grip 0.35 |
| `fists` | MELEE, damage 10, 2.5 per second, single, magazine 0, max ammo 0, reload 0, range 1.5 m, spread 0, no scenes |
| `pistol` | HANDGUN, damage 25, 3 per second, single, magazine 12, max ammo 120, reload 1.2 s, range 40 m, spread 1.5° |
| `smg` | AUTOMATIC, damage 15, 10 per second, automatic, magazine 30, max ammo 300, reload 1.8 s, range 30 m, spread 4° |
| `new_game.tres` | start money 0, start weapons `[fists]` |

Placeholder car scenes are a `Node3D` with one box mesh, about the size of a real car (sedan 1.8 × 1.4 × 4.6 m, sports 1.9 × 1.2 × 4.4 m, front facing -Z) with a flat colour each. Gun placeholders are small boxes. No physics body yet: feature 7 decides the car body.

**Runtime state**:

| Owner | Private field | Type | Rule |
|---|---|---|---|
| `PlayerProgress` | `_game_data` | `GameData` | set once by `setup()` |
| | `_money` | `int` | 0 to `MONEY_CAP` (999,999,999) |
| | `_weapons` | `ProgressWeapons` | the same object for the life of the `PlayerProgress` (filled in place, never replaced) |
| | `_completed_missions` | `Array[StringName]` | no duplicates, no empty ids, in completion order |
| | `_stats` | `ProgressStats` | the same object for the life of the `PlayerProgress` (reset in place, never replaced) |
| `ProgressWeapons` | `_slots` | `Dictionary[WeaponData.Slot, OwnedWeapon]` | one entry per filled slot; `OwnedWeapon` (its own small file) holds `id: StringName` and `ammo: int`, so weapon and ammo can never disagree |
| `ProgressStats` | `_cars_stolen`, `_times_busted`, `_times_wasted` | `int` | only go up |
| | `_distance_driven_m` | `float` | only goes up |

Ammo rules: 0 to that weapon's `max_ammo`, and always 0 for a weapon with `magazine_size` 0. `PlayerProgress` stores weapon ids, never `WeaponData` objects it could change. To read a weapon's numbers, a feature asks `GameData`.

**Deliberately not in progress**, because they belong to the scene that owns them and reset after a load: current health, wanted level, the selected weapon, rounds loaded in the current magazine, a car's current damage.

**Relationships**:
- `VehicleData` 1 → 1 car scene. `WeaponData` 1 → 0 or 1 pickup scene and 0 or 1 held scene.
- `PlayerProgress` 1 → 1 `ProgressWeapons` and 1 → 1 `ProgressStats`.
- `ProgressWeapons` slot N → 1 `WeaponData`, by id.
- `PlayerProgress` completed missions N → mission ids. Mission definitions come from feature 15; until then any non empty id is accepted.
- `NewGameData` N → `WeaponData`, by direct resource reference (fine for data that ships with the game).

**Plain data form** (`to_dict()`, version 1). Only JSON safe values (ids written as `String`), so the save feature can write it with `JSON.stringify()` and read it back:

```
{
  "version": 1,
  "money": 1500,
  "weapons": [ { "id": "fists", "ammo": 0 }, { "id": "pistol", "ammo": 34 } ],
  "completed_missions": [ "intro_ride" ],
  "stats": { "cars_stolen": 7, "distance_driven_m": 5230.5, "times_busted": 1, "times_wasted": 0 }
}
```

`weapons` lists only filled slots, in slot order. The slot is not stored: on load it comes from the weapon's current data.

**Reading rules for `from_dict()`** (`ProgressCodec.decode_into()`), checked in this order, refusing on the first failure:
1. `setup()` was called, and the data is a `Dictionary`.
2. All five top level keys are present (`version`, `money`, `weapons`, `completed_missions`, `stats`), and all four `stats` keys. Extra keys are ignored, so a newer minor addition does not break an older read.
3. Every whole number field (`version`, `money`, the three counters) is an `int`, or a `float` that is finite and holds a whole number. JSON returns every number as a float. A float is range checked before conversion: anything beyond 2^53 (`ProgressCodec.MAX_WHOLE`, the biggest whole number a float holds exactly) is refused, so `1e30` is refused rather than wrapped. Counters have no cap of their own.
4. `version` is from 1 to `DATA_VERSION` (1).
5. No number is negative. `distance_driven_m` is a finite float or int.
6. `weapons` is an array of dictionaries, each with a `String` `id` and a whole number `ammo`, 0 or more (checked here, with its entry, by the rule in step 3). `completed_missions` is an array of non empty `String`s with no duplicates.
7. Only then: a weapon id not in `GameData` is dropped with `push_warning`; a weapon whose slot an earlier entry already took is dropped with `push_warning`; money and ammo above their caps are clamped.

### State transitions

No state machine. A `PlayerProgress` is fresh after `setup()` (all zero, no weapons) and started after `start_new_game()` or a successful `from_dict()`. Features receive it already started.

### API surface (GDScript functions)

**`GameData`** (catalog, created and loaded by `main`):

| Function | Inputs | Output | Key errors |
|---|---|---|---|
| `load_folders(vehicles_dir, weapons_dir)` | `String`, `String` | `PackedStringArray` of problems, empty when all is well | clears the catalog first; reads files in name order so the first file wins a duplicate id and the problem names the later file; each problem is also logged with `push_error("<file>: <problem>")`; a missing folder or one that yields zero valid items is a problem |
| `add_vehicle(data)` / `add_weapon(data)` | `VehicleData` / `WeaponData` | `String`, empty when added, else the problem | invalid data or duplicate id: `push_error`, returns the message, adds nothing. The loader uses the same checks through a private path that does not log, so each bad file is logged once, with its file name |
| `has_vehicle(id)` / `has_weapon(id)` | `StringName` | `bool` | none |
| `get_vehicle(id)` / `get_weapon(id)` | `StringName` | `VehicleData` / `WeaponData` or `null` | unknown id: `push_error`, returns `null` |
| `all_vehicles()` / `all_weapons()` | none | a new typed array each call, sorted by `String(id)` | none |

The folder scan uses `ResourceLoader.list_directory()`, which lists files under their original names in exported builds too (a plain `DirAccess` listing does not). It skips names ending in `/`, keeps `.tres` and `.res`, loads each, and rejects a file that does not load as the expected class. Both export presets use `export_filter="all_resources"`, so files no scene references still ship.

**`PlayerProgress`** (created by `main`, handed down through `setup()`):

| Function or signal | Inputs | Output | Key errors |
|---|---|---|---|
| `signal money_changed(money: int)` | | | |
| `signal mission_completed(mission_id: StringName)` | | | |
| `setup(game_data)` | `GameData` | `void` | null: `push_error`, return |
| `start_new_game(new_game)` | `NewGameData` | `bool` | null, `validate()` problems, or a start weapon id not in `GameData`: `push_error`, `false`, nothing changes |
| `get_money()` | none | `int` | |
| `add_money(amount)` | `int` | `void` | ≤ 0: `push_error`, nothing changes; adds `mini(amount, MONEY_CAP - money)` so it cannot overflow; no signal when already at the cap |
| `spend_money(amount)` | `int` | `bool` | ≤ 0: `push_error`, `false`; too little money: `false`, no error |
| `take_penalty(amount)` | `int` | `int` taken | ≤ 0: `push_error`, `0`; no signal when 0 was taken |
| `get_weapons()` | none | `ProgressWeapons` (the live object) | |
| `complete_mission(id)` | `StringName` | `void` | empty id: `push_error` |
| `has_completed(id)` / `get_completed_missions()` | `StringName` / none | `bool` / a copy of the array | |
| `get_stats()` | none | `ProgressStats` (the live object) | |
| `to_dict()` | none | `Dictionary` | calls `ProgressCodec.encode(self)` |
| `from_dict(data)` | `Variant` (untrusted, read from a file) | `String`, empty on success, else the problem | see the reading rules, AC-12 and AC-13; on any refusal `push_error` and nothing changes |

That is 13 public methods, under the lint cap.

**`ProgressWeapons`** (owned by `PlayerProgress`, reached with `get_weapons()`):

| Function or signal | Inputs | Output | Key errors |
|---|---|---|---|
| `signal weapon_changed(slot: WeaponData.Slot, weapon_id: StringName)` | | | `weapon_id` is `&""` when the slot is empty |
| `signal ammo_changed(slot: WeaponData.Slot, ammo: int)` | | | |
| `setup(game_data)` | `GameData` | `void` | called by `PlayerProgress.setup()`; null: `push_error`, return |
| `give_weapon(weapon_id, ammo)` | `StringName`, `int` | `bool` changed | id not in `GameData` or ammo < 0: `push_error`, `false`. Slot and cap come from `GameData`. A new or replacing weapon emits `weapon_changed` then `ammo_changed`; added ammo emits only `ammo_changed` |
| `use_ammo(slot, rounds)` | `WeaponData.Slot`, `int` | `bool` | rounds ≤ 0: `push_error`, `false`; empty slot, a weapon with no ammo, or too few rounds: `false`, no error |
| `get_weapon_id(slot)` / `get_ammo(slot)` | `WeaponData.Slot` | `StringName` (`&""` when empty) / `int` (0 when empty) | |
| `clear_weapons()` | none | `void` | for each filled slot in slot order: empties it, emits `weapon_changed(slot, &"")` then `ammo_changed(slot, 0)` (feature 14 decides what to give back) |
| `copy_from(other)` | `ProgressWeapons` | `void` | only `PlayerProgress` calls it, when a load or new game is applied; emits the slot part of the full refresh |

**`ProgressStats`**:

| Function | Inputs | Output | Key errors |
|---|---|---|---|
| `add_car_stolen(count = 1)`, `add_busted(count = 1)`, `add_wasted(count = 1)` | `int` | `void` | count ≤ 0: `push_error`, nothing changes |
| `add_distance_driven(metres)` | `float` | `void` | ≤ 0, NaN or infinity: `push_error`, nothing changes |
| `get_cars_stolen()`, `get_times_busted()`, `get_times_wasted()`, `get_distance_driven_m()` | none | `int` / `float` | |
| `copy_from(other)` | `ProgressStats` | `void` | only `PlayerProgress` calls it, when a load or new game is applied |

**`ProgressCodec`** (static functions only, no state):

| Function | Inputs | Output |
|---|---|---|
| `encode(progress)` | `PlayerProgress` | the version 1 `Dictionary`, built only from public getters |
| `decode_into(data, game_data, target)` | `Variant`, `GameData`, a fresh `PlayerProgress` already `setup()` | `String` problem, empty on success; fills `target` through its public methods |

**How `start_new_game()` and `from_dict()` stay all or nothing**: each builds a fresh `PlayerProgress` (set up with the same `GameData`, no listeners), fills it through the normal public methods (so the caps and slot rules are the same code: `NewGameData.fill_into(target, game_data)` for a new game, `ProgressCodec.decode_into()` for a load, and stats are filled with the `add_*` functions so nothing public can lower them), and only on success a private `_apply_from(other)` sets this object's own money and missions from the other object's getters and calls `copy_from()` on its stats and weapons. The full refresh is sent once, in this order: `PlayerProgress` emits `money_changed`, then `ProgressWeapons.copy_from()` emits, for every `Slot` in enum order, `weapon_changed` then `ammo_changed` (empty slots report `&""` and 0). `mission_completed` is not emitted for loaded missions, because that signal means "just finished".

**`main/main.gd`** additions:
- Constants `VEHICLES_DIR := "res://shared/data/vehicles/"`, `WEAPONS_DIR := "res://shared/data/weapons/"`, `NEW_GAME_PATH := "res://shared/data/new_game.tres"`.
- Public members `var game_data: GameData` and `var progress: PlayerProgress`, the objects later features receive through their `setup()`.
- In `_ready()`: create and load `game_data`, print `GameData: %d vehicles, %d weapons`, load `new_game.tres` (if it does not load as `NewGameData`, `push_error` and return), create a `PlayerProgress`, `setup()`, `start_new_game()`, and only when that returns `true` store it in `progress` (so features never get a progress with no game started).

### Value sourcing

| Action | Value produced or displayed | Source |
|---|---|---|
| Find all cars and weapons | the folder paths | `VEHICLES_DIR` and `WEAPONS_DIR` constants in `main` |
| Validate a definition | allowed ranges and id pattern | the rules in the tables above, written once in each class's `validate()` |
| Detect a duplicate id | ids seen so far | `GameData`'s own dictionaries, filled in file name order |
| Order `all_*()` | sort key | `String(id)` |
| Start a new game | start money and weapons | the `NewGameData` passed in; `main` loads it from `NEW_GAME_PATH` |
| Start a new game | starting ammo per weapon | derived: that weapon's `magazine_size` |
| Give a weapon | slot, ammo cap, whether it uses ammo | `GameData.get_weapon(id)`: `slot`, `max_ammo`, `magazine_size` |
| Spend ammo | whether it uses ammo | `GameData.get_weapon(get_weapon_id(slot)).uses_ammo()` (`magazine_size` > 0) |
| Clamp money | the cap | `PlayerProgress.MONEY_CAP` constant (999,999,999) |
| Show speed in km/h (later HUD) | km/h | derived: `top_speed` × 3.6 |
| `to_dict()` | the format version | `ProgressCodec.DATA_VERSION` constant (1) |
| `from_dict()` | each weapon's slot and cap | `GameData` lookup by id (the slot is not stored) |
| `from_dict()` | whether the data is too new | its `version` compared to `DATA_VERSION` |
| Startup report | vehicle and weapon counts | `all_vehicles().size()` and `all_weapons().size()` |

### Key invariants

- A definition resource is never changed while the game runs. Anything that changes per car or per player lives on a node or in `PlayerProgress`.
- Ids are unique within their kind and match `^[a-z0-9_]+$`. A car and a weapon may share an id, but should not.
- Money stays between 0 and `MONEY_CAP`. Ammo stays between 0 and the weapon's `max_ammo`. Stats never go down: nothing a feature calls lowers a stat. A load fills a fresh object through `add_*`, and `copy_from()` (on stats and weapons) is called only by `PlayerProgress` when it applies a new game or a load.
- At most one weapon per slot, and every held weapon id exists in `GameData`.
- `start_new_game()` and `from_dict()` either apply everything or nothing.
- Every refusal at a public function logs exactly one `push_error`. Private helpers (the loader's quiet inserts, `fill_into()`, `decode_into()`) return the problem without logging, and the public caller logs it once.
- Only `main` creates `GameData` and `PlayerProgress`. No autoload holds them, and `Events` does not carry progress changes.

### Security model

Single player and offline, so no accounts or permissions. The one trust boundary is data read back from a player's folder later: it is treated as untrusted, so `from_dict()` checks every type and range before using any of it, and progress is never saved or loaded as a `.tres` (a resource file can carry a script, which would run when loaded). Definition files ship inside the game and are trusted, but still validated so a typo is caught.

### Configuration required

No environment variables or credentials. The only fixed settings are the two folder paths and the `new_game.tres` path, held as constants in `main/main.gd`.

### Critical test scenarios

- Happy path: load the shipped folders with no problems, get `sedan` and `pistol` by id, instantiate and `free()` their scenes, start a new game, earn money, pick up the pistol, finish a mission, add stats, go through `to_dict()` → JSON → `from_dict()` and compare, verifies **AC-1**, **AC-2**, **AC-5**, **AC-11**
- Bad data: loading `tests/fixtures/data/` returns one problem each for the negative top speed, the missing scene, the later duplicate id and the weapon in the vehicles folder, and the good fixture still loads; `add_vehicle()` returns the same problem and logs it once, verifies **AC-3**
- Unknown id: `has_vehicle(&"nope")` is `false`; `get_vehicle(&"nope")` is `null`, verifies **AC-4**
- Money edges: spending more than you have returns `false`; a penalty larger than your money leaves 0; adding past the cap stops at the cap; 0 or less is refused, verifies **AC-6**
- Slots: a second pistol adds ammo up to 120, then returns `false` at the cap; an `smg` does not touch the pistol; a new `HANDGUN` weapon would replace the pistol; fists hold 0 ammo; `use_ammo` with too few rounds returns `false`, verifies **AC-7**
- Signals: count emissions per call; a refused spend, a gift at the cap and a repeated mission emit nothing; `start_new_game` emits the full refresh, verifies **AC-8**, **AC-10**
- Stats: counters go up by 1 by default and by `count` when given; a count of 0 or less, and a distance of 0, negative, NaN or infinity, are refused; nothing public lowers a stat, verifies **AC-9**
- Untrusted data: version 2, version 1.5, money as a string, money of `1e30`, a negative ammo, a missing `stats` key, a duplicate mission and a call before `setup()` are each refused with progress unchanged; a removed weapon id and a second weapon in one slot are dropped and the rest loads; ammo of 9999 is clamped to the cap, verifies **AC-12**, **AC-13**
- Startup: the main scene run in `tools/check.sh` and the exported runs in `tools/build.sh` print both counts above 0 and log no errors, verifies **AC-14**

Tests check behaviour through return values (`validate()`, `add_vehicle()`, `load_folders()`, `has_*()`, `from_dict()`) and state. Many refusals also call `push_error` (AC-3, AC-4, AC-6, AC-9, AC-12); those tests check that nothing changed, and that a problem came back, never its exact wording; the unit test runner counts failures, not error lines, so they still pass. Run `godot --headless --path . --import` before the test runner so the new class names resolve.

## Build plan

Ordered Skateboard style: first the smallest whole thing that proves "a car is just a file" from end to end, then grow it into the progress store.

1. Create `VehicleData` and `WeaponData` (with the `Slot` enum) with typed `@export_range` fields, unit suffixes, `##` doc comments and `validate()`, plus `tests/test_vehicle_weapon_data.gd` for each rule, satisfies **AC-2**, **AC-3**
2. Build the six placeholder scenes and the five sample `.tres` files with the values above, satisfies **AC-2**
3. Create `GameData` (`load_folders()` returning problems, `add_*`, `has_*`, `get_*`, `all_*`), the fixture files in `tests/fixtures/data/`, and `tests/test_game_data.gd`, satisfies **AC-1**, **AC-2**, **AC-3**, **AC-4**
4. Wire `main/main.gd` to create and load `game_data` and print the counts; run `tools/check.sh` and `tools/build.sh` to prove the exported builds find both folders, satisfies **AC-14**
5. Prove AC-1 by hand: copy `sedan.tres` to a third file with a new id, start the game, confirm the vehicle count goes up, then delete the copy, satisfies **AC-1**
6. Create `ProgressStats`, `OwnedWeapon`, `ProgressWeapons`, `NewGameData` (with `fill_into()`), `new_game.tres` and `PlayerProgress` (money, missions, signals, `get_weapons()`, `get_stats()`, `start_new_game()` with its all or nothing apply), plus `tests/test_player_progress.gd`, satisfies **AC-5**, **AC-6**, **AC-7**, **AC-8**, **AC-9**, **AC-10**
7. Create `ProgressCodec` and `PlayerProgress.to_dict()` / `from_dict()` following the reading rules, plus `tests/test_progress_codec.gd` including the JSON round trip, satisfies **AC-10**, **AC-11**, **AC-12**, **AC-13**
8. Wire `main` to create a `PlayerProgress`, call `setup()` and `start_new_game()` from `new_game.tres`, and keep it in `progress` only when that succeeds, satisfies **AC-5**, **AC-14**
9. Run `gdformat --check . && gdlint .`, the import plus unit tests, and `tools/check.sh`, all clean, satisfies **AC-2**, **AC-3**, **AC-14**

## Consequences

**Positive**:
- New cars and guns are pure content work: one file, edited in the inspector with units shown.
- Broken data is caught by tests and `tools/check.sh` before a build, but never crashes a play session.
- Save and load later only needs to write `to_dict()` to `user://` as JSON and read it back.
- Progress can be tested without a scene, since it is a plain object with no node or global behind it.
- Loading and new games reuse the same rule code as normal play, so caps and slot rules cannot drift apart.

**Negative / tradeoffs**:
- Passing `GameData` and `PlayerProgress` down through `setup()` means every feature that needs them must receive them from its parent. That is more wiring than a global, and deep scenes will forward them.
- The folder scan means there is no list saying which cars exist. To turn a car off you move or delete its file.
- Car handling fields are a first guess. Feature 7 will add fields and may rename or drop some, so sample values will be retuned.
- A weapon removed from the game is dropped from old progress with only a warning, so a player could lose a gun after you remove it.
- Four progress classes (plus the small `OwnedWeapon`) instead of one is more files to read, a cost of the lint cap and the 200 line aim. Callers take one extra step for weapons (`progress.get_weapons().give_weapon(...)`), the same step stats already need.
- Placeholder boxes are throwaway work, replaced in feature 4.

**Neutral**:
- `PlayerProgress` is the template for future saved state (owned garages, unlocked districts). Each new saved field goes into the dictionary and may need `DATA_VERSION` 2 with a small upgrade step in `ProgressCodec`.
- People, wanted level and mission definitions follow the same pattern (a `Resource` class with `validate()`, files in a folder, read only at runtime), but their shapes are decided in features 10, 13 and 15.

## Follow-up

- [ ] Feature 7 (arcade driving) extends `VehicleData` with its handling fields and replaces the placeholder car scenes; changes beyond adding fields go back through `/architect`.
- [ ] Feature 12 (guns) uses `WeaponData` and the ammo in `progress.get_weapons()`; the magazine count stays on the player node.
- [ ] Feature 14 (wasted and busted) decides what `get_weapons().clear_weapons()` gives back and what `take_penalty()` charges.
- [ ] Feature 15 (mission system) decides mission data and starts checking ids passed to `complete_mission()`.
- [ ] Save and load (deferred) writes `to_dict()` as JSON under `user://` and never saves progress as a `.tres`.
- [ ] The rule "never change a loaded definition at runtime" belongs in root `AGENTS.md` `## Rules` once built (`/sync` owns that edit).
- [ ] Consider installing the `save-systems` community skill when the save feature starts; `godot-resources` points to it for runtime progress and migration.

## Rationale

Reasoning and options: see [rationale.md](rationale.md).

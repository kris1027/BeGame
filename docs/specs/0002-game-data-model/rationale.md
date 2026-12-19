# 0002. Game data model: rationale

The decision record behind [index.md](index.md). `/develop` builds from `index.md` and can skip this file.

## Context

BeGame is a solo built open world crime game in Godot 4.8. Spec 0001 already settled that game data uses custom resources (`.tres` text files), but left their shape open. Almost every later feature reads this data: driving, traffic and car theft read cars; guns, pickups and the HUD read weapons; missions, wasted and busted, and a later save feature read and change the player's progress. A shape chosen badly now gets copied into each of those features and is expensive to change later.

Two kinds of data are involved and they behave differently. Definitions (what a sedan or a pistol is) are written by you, ship with the game, and never change while it runs. Progress (how much money you have, which guns you carry, which missions you finished) changes every few seconds and must one day survive quitting the game. Godot resources are shared by reference: every load of one path returns the same object, so a script that changes a loaded definition silently changes it for every car using it. Mixing the two kinds of data in one object is the classic way that bug happens.

The project rules in `AGENTS.md` constrain the answer. Dependencies are passed in through `@export` or `setup()`, never fetched from globals, and `Events` is the only service locator allowed. Bad state must `push_error` and return early, and error lines fail `tools/check.sh`. The game writes only under `user://`. Tests run in a homemade headless runner. The exported game converts `.tres` files to binary and stores imported files elsewhere, so any way of finding data files must work in an exported build, not only in the editor.

The scope sets the bar: a new car or weapon must be addable as data without code changes, and all progress must live in one place that save and load can use later. You code but are new to games, and you prefer small steps and ready made parts, so the result must stay easy to read and debug. Save and load itself is deferred until after version one, so this feature must leave room for it without building it.

## Options considered

### Option 1: Resource files found by folder scan, with one plain progress object

Each kind of definition is a typed `Resource` class with `validate()`. A `GameData` catalog scans `shared/data/vehicles/` and `shared/data/weapons/` once at start with `ResourceLoader.list_directory()` and indexes them by an `id` field. Progress is a `PlayerProgress` object (a `RefCounted`, not a resource) with typed methods and signals, and `to_dict()` / `from_dict()` for later saving. `main` creates both and passes them down.

**Pros**:
- Adding content is one file, with no list to keep in sync.
- Definitions and progress are separate types, so the shared reference bug cannot happen by accident.
- Progress converts to plain JSON safe data, which is safe to read back from a player's folder.
- Matches the `AGENTS.md` rules on dependencies and errors as written.

**Cons**:
- No single list shows which content exists or in what order; disabling a car means moving its file.
- Every feature needing the catalog or progress must be handed it by its parent.
- Folder scanning depends on `ResourceLoader.list_directory()` behaving the same in exported builds, which needs a check in the real export.

### Option 2: A hand kept catalog resource, with progress as a resource saved to `.tres`

One `catalog.tres` lists every car and weapon resource. Progress is itself a `Resource` with `@export` fields, so it can be saved with `ResourceSaver` and loaded with `load()`.

**Pros**:
- The catalog file shows all content and its order in one place, and can switch an item off.
- Saving is almost free: one call writes all progress.

**Cons**:
- Adding a car is two steps, and forgetting the second one makes the car silently missing.
- Loading a `.tres` from the player's folder can run a script embedded in it, a real security hole once players share saves.
- Resource based progress invites the shared reference bug (one loaded progress object reused by mistake).

### Option 3: Data tables in JSON or CSV

Cars and weapons live in one or two spreadsheet style files that the game parses at start.

**Pros**:
- All numbers side by side, easy to compare and tune in a spreadsheet.
- Same format for definitions and saved progress.

**Cons**:
- Loses the Godot inspector, its type checks, range limits and drag and drop for scenes; scene paths become plain strings that break when files move.
- Needs a hand written parser and type checks for every field.
- Goes against spec 0001, which chose custom resources.

### Option 4: A `GameState` autoload holding catalog and progress

Same data types as Option 1, but one always loaded `GameState` script holds the catalog and progress, and any script reads it directly.

**Pros**:
- Simplest to use: any script can write `GameState.progress.add_money(100)`.
- No wiring through `setup()`.

**Cons**:
- Breaks the `AGENTS.md` rule against globals other than `Events`, so the rule would have to change.
- Hidden dependencies: any script can change money, so bugs are hard to trace, and tests must reset global state between cases.

## Rationale

Option 1 fits the two forces that matter most here. The scope's "add a car as data" bar is met in its strongest form, one file and nothing else, and the folder scan is safe in exported builds because `ResourceLoader.list_directory()` reports the original file names after export, which a plain folder listing does not. The catalog's one weakness, no single list, matters little for a game with a handful of cars, and an `id` field (rather than the file name) keeps saves and missions working when you rename files. Option 2's catalog would add a step you would forget exactly when it hurts, while the game runs fine without the car.

Keeping progress as a plain object that converts to a dictionary separates "what things are" from "what the player has", which removes Godot's most common data bug (changing a shared definition) by design rather than by discipline. It also avoids Option 2's real security problem: a save file must never be a `.tres`, because loading one can run code. Building `to_dict()` / `from_dict()` now, with version checks and all or nothing loading, is cheap and proves the "save can use it later" promise without building save files, which stay deferred.

Passing both objects down from `main` costs some wiring compared with Option 4, but it is what your `AGENTS.md` asks for, it keeps every change to money traceable to whoever was handed the progress, and it lets the progress rules be tested in isolation. For a new game developer, visible wiring is easier to debug than a global that anything can change. Option 3 throws away the inspector and its type checks, which are the main reason spec 0001 chose Godot resources in the first place.

A cross check on another model found the first draft left about a dozen small behaviours open (signal order, zero amounts, the exact rules for reading old data) and that one progress class would break gdlint's 20 public method cap. Those were settled in `index.md`, and progress was split into `PlayerProgress`, `ProgressStats` and `ProgressCodec`. A later code review found `PlayerProgress` still near 250 lines, so the weapon slots moved into `ProgressWeapons` (reached with `get_weapons()`, like `get_stats()`), and `ProgressStats` lost its public setter so nothing public can lower a stat. New games and loads build a fresh object through the normal methods and copy it over only on success, so the caps and slot rules live in one place.

The smaller calls follow the same logic. Units match the physics (metres per second, kilograms) so no script converts on the way in; only the HUD converts to km/h on the way out. Stats are named typed fields so a typo is a compile error. Weapon slots are a fixed enum because slots change rarely and a dropdown cannot be mistyped. Broken definition files are reported and skipped, so tuning in the editor never stops the game, while the shipped data test and `tools/check.sh` stop a broken file from reaching a build. A removed weapon in old progress is a warning rather than an error, because removing content is a normal change, while a progress version newer than the game is refused, because guessing at an unknown format can corrupt it.

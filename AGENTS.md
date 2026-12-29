# BeGame

A 3D open world crime game for desktop (Mac and Windows). Plans in `docs/scope/`, decisions in `docs/specs/`.

## Stack

- **Engine**: Godot 4.8 standard build (not .NET), stay on 4.8.x; `tools/` scripts refuse anything else (`GODOT_BIN` overrides `godot`)
- **Language**: GDScript, untyped declarations are errors (`:=` inference is fine)
- **Rendering / physics**: Forward+; Jolt at 120 ticks per second with physics interpolation
- **Data / assets**: text scenes (`.tscn`), custom resources (`.tres`), `.glb` models, CC0 assets only (fonts may also use the OFL)
- **Package manager**: none; Godot via Homebrew cask `godot`. Full stack: [spec 0001](docs/specs/0001-godot-stack-architecture/index.md)

## Build approach

Skateboard: ship the smallest thing that is fun to play first, then grow it.

## Commands

```bash
godot --path .        # play the game (godot -e --path . opens the editor)
tools/check.sh        # import, compile every script, file links and sizes, 300 frame headless run
tools/build.sh        # check, then export macOS and Windows into build/
tools/make_buildings.sh  # rebuild shared/buildings/built/ from the settings files
tools/make_district.sh   # rebuild features/starter_blocks/built/ from plan.tres, after any change to it, a building, shared/streets/ or shared/props/
# Added by /develop tooling:
gdformat --check . && gdlint .                                      # format and lint (gdtoolkit)
godot --headless --path . --fixed-fps 120 --script res://tests/test_runner.gd  # unit tests
```

## Specs

Stored in `docs/specs/`. Format: `docs/specs/NNNN-title/index.md` (plus `rationale.md`).

## Rules

- **Layout**: `features/<name>/` holds a feature's scenes, scripts and data; `shared/` only for things two or more features use, or that a spec puts there for a later feature (`shared/streets/` and `shared/props/`, spec 0005; `shared/cars/`, spec 0006); `autoload/` for the few true singletons; nothing outside `debug/` depends on `debug/` (only `main/main.gd` may `load()` a `res://debug` path, in debug builds).
- **SOLID, the Godot way**: one scene and script per thing, one job per class (aim under 200 lines). Compose child scenes rather than inherit more than one level deep. Pass dependencies in through `@export` properties or a typed `setup()` call from the parent, never by reaching for globals.
- **Communication**: call down into nodes you own, send typed signals up. A feature never touches another feature's nodes; cross feature events go through the one `Events` autoload (created by the first feature that needs it). No other service locator.
- **Physics and motion**: 1 unit = 1 metre, +Y up, -Z forward. Gameplay moves in `_physics_process()`; follow cameras move in `_process()` using `get_global_transform_interpolated()`; call `reset_physics_interpolation()` after a teleport or spawn.
- **Physics layers**: named in `project.godot`, explained in `design.md`. Scripts use the `PhysicsLayers` constants, scenes hold the plain numbers. Find the ground under a place with `GroundRay.height_at()` (`shared/physics/`), not a ray of your own.
- **Naming**: official GDScript style. snake_case files, folders, functions, variables and signals; PascalCase `class_name` and node names; CONSTANT_CASE constants; leading `_` for private members.
- **Docs**: every script starts with a `##` doc comment; public functions, signals and `@export` properties get one too.
- **Errors**: bad state means `push_error("<what and why>")` then an early return, never a silent failure. Error lines fail `tools/check.sh`; a known harmless one goes in `tools/allowed_errors.txt` with a reason.
- **Files**: the game writes only under `user://`. A single file stays under 10 MB. Keep `.uid` and `.import` files in git. Each asset pack keeps its licence file, and each file gets an `ASSETS.md` row in the same commit.
- **Design system**: build everything you see to `design.md`; color values live in `shared/look/palette.gd`, text styles in `shared/look/game_theme.tres`.
- **Tests**: game rules (damage, wanted level, missions) get tests in `tests/` run by the home made headless SceneTree runner, which counts failures and exits non zero (no bare `assert()`). Swap to GUT or gdUnit4 once they support 4.8. Behaviour is also proved with `/check verify` in the real game.
- **Commits**: Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`).

## Tooling

Chosen by `/audit`, installed by `/develop tooling`:
- Format and lint: gdtoolkit (`gdformat`, `gdlint`, via pipx), also run inside `tools/check.sh`.
- Pre-commit: a git hook runs `gdformat --check` and `gdlint` on staged `.gd` files. `tools/check.sh` stays a manual step before pushing.
- CI: GitHub Actions on push and PR, Linux runner with Godot 4.8 headless: gdformat check, gdlint, `tools/check.sh`, unit tests.

## Git

- integration: on
- branch prefix: feat/
- commit: per-milestone

## Agent skills

All from `gamedev-skills/awesome-gamedev-agent-skills`, in `.claude/skills/`. Apply to every file:
- [godot-gdscript](.claude/skills/godot-gdscript/): typed GDScript 2.0, annotations, await
- [godot-nodes-scenes](.claude/skills/godot-nodes-scenes/): scene structure, instancing, autoloads, broken paths
- [godot-signals-groups](.claude/skills/godot-signals-groups/): typed signals, event bus, groups
- Load when a feature touches the area: `godot-3d-essentials`, `godot-gdscript-headless-testing`, `godot-export`, `godot-resources`, `godot-physics`, `godot-animation`, `godot-ui-control`, `godot-audio`, `camera-systems`, `game-ai`, `audio-design`

MCP servers: godot (`@coding-solo/godot-mcp`, configured; predates 4.8, so `tools/` scripts stay the source of truth)

## Context files

- [features/player/AGENTS.md](features/player/AGENTS.md): the hero's movement, jumps, animations and feel file
- [features/follow_camera/AGENTS.md](features/follow_camera/AGENTS.md): the camera behind the hero, what blocks it and its feel file
<!-- Nested AGENTS.md files are listed here as they are created -->
- [shared/data/AGENTS.md](shared/data/AGENTS.md): car and weapon definitions, the `GameData` catalog and `PlayerProgress`
- [shared/buildings/AGENTS.md](shared/buildings/AGENTS.md): settings files turned into finished houses and blocks by a tool
- [shared/streets/AGENTS.md](shared/streets/AGENTS.md): the plan file turned into a finished district by a tool
- [shared/cars/AGENTS.md](shared/cars/AGENTS.md): how cars drive, crash, look and sound, with `features/driving/` and `main/car_swap.gd`

_Drafted by /audit from the repo, worth a quick human pass. Edit freely: once a line stops matching this draft, later runs treat it as curated and will flag rather than overwrite it._

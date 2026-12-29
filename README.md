# BeGame

A 3D open world crime game for desktop, built with Godot 4.8 and GDScript.
BeGame is a working title. Plans live in `docs/scope/`, decisions in `docs/specs/`.

## Setup (macOS)

1. Install Godot 4.8: `brew install --cask godot`
   (or set `GODOT_BIN` to your own Godot 4.8.x stable binary).
2. Install the matching export templates once, only needed for builds:
   in the editor, *Editor > Manage Export Templates > Download and Install*.
3. Install the GDScript formatter and linter: `brew install pipx`, then
   `pipx install gdtoolkit==4.8.0`.
4. Turn on the pre-commit hook (format check and lint on staged `.gd` files):
   `tools/install_hooks.sh`.

## Controls

| Key | What it does |
|---|---|
| W, A, S, D | Run, in the direction the camera looks |
| Mouse | Look around |
| Shift, Alt | Sprint, walk |
| Space | Jump |
| F | Get into a car close by, and out again |
| Esc | Free the mouse. Click the window to play on |

In a car:

| Key | What it does |
|---|---|
| W, S | Gas, brake. Hold S to go backwards |
| A, D | Steer |
| Space | Handbrake, to slide around a corner |
| Right mouse button | Look behind |

Keys go by their place on the keyboard, so other layouts work too. In debug runs, **F3**
shows or hides the frame rate and **F4** flies a free camera, F4 again goes back.

To tune how it feels, change the numbers in `features/player/hero_move.tres` and
`features/follow_camera/follow_camera.tres`, then play again. For cars it is
`shared/data/vehicles/` (each car), `shared/cars/car_feel.tres` (all cars),
`shared/cars/car_sounds.tres` (loudness) and `features/driving/drive_camera.tres`.

## Commands

All commands run from the repository root.

| Command | What it does |
|---|---|
| `godot --path .` | Play the game |
| `godot -e --path .` | Open the project in the Godot editor |
| `tools/check.sh` | Run every check without a window (format, lint, compile, links, 300 frame run) |
| `godot --headless --path . --fixed-fps 120 --script res://tests/test_runner.gd` | Run the unit tests in `tests/`. The `--fixed-fps 120` part only makes them faster. Add `-- test_hud.gd` to run only that file |
| `tools/make_buildings.sh` | Rebuild the houses and blocks after a change in `shared/buildings/data/` |
| `tools/make_district.sh` | Rebuild the district after a change in `features/starter_blocks/plan.tres` or in a building |
| `gdformat .` | Format every script in place |
| `tools/build.sh` | Run the checks, then build macOS and Windows into `build/` |

GitHub Actions runs the format check, lint, `tools/check.sh` and the unit tests on every
push and pull request (`.github/workflows/ci.yml`).

## Builds

`tools/build.sh` writes `build/macos/BeGame.zip` and `build/windows/BeGame-windows.zip`.
The Mac app is signed ad hoc, so the first time a friend opens it they need to right click
it and choose *Open* (or allow it in *System Settings > Privacy & Security*).
Windows may warn about an unknown publisher; choose *More info > Run anyway*.

## Measure the speed

Start an exported build like this. It prints the time per frame and quits:

```bash
BeGame.app/Contents/MacOS/BeGame --disable-vsync --resolution 1920x1080 -- --measure
```

Add `--measure-at=x,z,yaw` at the end to measure somewhere else, for example
`--measure-at=141.4,0,162` in the middle of Zakopiańska. To measure while a car drives by
itself, use `--measure-drive=zakopianska` (fast) or `--measure-drive=wilgi` (sliding)
instead of `--measure`.

## Licence

Code: MIT (see `LICENSE`). Third party assets: see `ASSETS.md`.

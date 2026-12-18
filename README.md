# BeGame

A 3D open world crime game for desktop, built with Godot 4.8 and GDScript.
BeGame is a working title. Plans live in `docs/scope/`, decisions in `docs/specs/`.

## Setup (macOS)

1. Install Godot 4.8: `brew install --cask godot`
   (or set `GODOT_BIN` to your own Godot 4.8.x stable binary).
2. Install the matching export templates once, only needed for builds:
   in the editor, *Editor > Manage Export Templates > Download and Install*.

## Commands

All commands run from the repository root.

| Command | What it does |
|---|---|
| `godot --path .` | Play the game |
| `godot -e --path .` | Open the project in the Godot editor |
| `tools/check.sh` | Run every check without a window |
| `tools/build.sh` | Run the checks, then build macOS and Windows into `build/` |

In debug runs, **F3** shows or hides the frame rate display.

## Builds

`tools/build.sh` writes `build/macos/BeGame.zip` and `build/windows/BeGame-windows.zip`.
The Mac app is signed ad hoc, so the first time a friend opens it they need to right click
it and choose *Open* (or allow it in *System Settings > Privacy & Security*).
Windows may warn about an unknown publisher; choose *More info > Run anyway*.

## Licence

Code: MIT (see `LICENSE`). Third party assets: see `ASSETS.md`.

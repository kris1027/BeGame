# 0001. Godot 4.8 as the game stack and architecture

**Date**: 2026-12-17
**Status**: Accepted

## Summary

BeGame will be built with Godot 4.8, a free and open source game engine, using its own language GDScript with strict types (every variable says what kind of value it holds). Godot was chosen because scenes and code are plain text, so an agent can write most of the game while you play and steer. The project lives in a public GitHub repository, uses only public domain assets, and makes its Mac and Windows builds with one local command. The next step is to set up an empty project that opens, passes a quick check and can be exported.

## Decision

**Chosen option**: Option 1: Godot 4.8 with GDScript

Build BeGame as one Godot 4.8 project in strictly typed GDScript, made of small scenes grouped by feature that announce events through signals (messages other parts can listen to). *(basis: your answers on working style and priority; official Godot 4.8 release)*

**Implementation skills**, all from `gamedev-skills/awesome-gamedev-agent-skills`, installed in `.claude/skills/<name>/`:
- Use for the scaffold: `godot-gdscript` · `godot-nodes-scenes` · `godot-signals-groups` · `godot-3d-essentials` · `godot-gdscript-headless-testing` · `godot-export`
- Use when a feature touches the area: `godot-resources` · `godot-physics` · `godot-animation` · `godot-ui-control` · `godot-audio` · `camera-systems` · `game-ai` · `audio-design`

## Rationale

Reasoning and options: see [rationale.md](rationale.md).

## Proposed stack

| Layer | Choice | Reason |
|---|---|---|
| Engine | Godot 4.8, standard build (not the .NET one) | Free, light, text based, and runs natively on your Apple Silicon Mac. |
| Version rule | Stay on 4.8, accept 4.8.x fixes, move to a newer minor version only between game releases | Steady during a feature, but still gets bug fixes. |
| Install | Homebrew cask `godot`, which gives the `godot` command | One command. Homebrew can move ahead, so project scripts check the version and accept your own 4.8 copy through `GODOT_BIN`. |
| Language | GDScript, with untyped declarations treated as errors | No build step, and many mistakes show up before you play. |
| Renderer (drawing mode) | Forward+, with Godot's default graphics driver per system | Godot's own advice for 3D desktop games, and it scales well with many lights. |
| Physics | Jolt, set by name, at 120 steps per second with physics interpolation (smoothing between steps) | Steadier fast cars. Naming it avoids a surprise if the default changes. |
| World building | Text scenes (`.tscn`) first, small scripts for repeated objects | You and the agent can both edit the same city. |
| Game data | Custom resources (`.tres`, Godot's text data files) | Cars and weapons become data. Feature 3 decides the actual shape. |
| Code shape | One scene per thing, folders by feature, signals between features, few autoloads (always loaded shared scripts) | The normal Godot way, and easy to grow. |
| Input | Godot's named input actions, keyboard and mouse first | A controller can be added later without touching game code. |
| Screen text and menus | Godot's built in Control nodes | Nothing extra to install. Feature 4 decides the look. |
| Sound | Godot's built in audio | Enough for engines, sirens and street noise. |
| Models | glTF binary files (`.glb`) | Open format that Godot imports directly and asset makers commonly offer. |
| Asset licence | CC0 only (public domain). Fonts may also use the Open Font License, see [spec 0003](../0003-art-style-ui-foundation/index.md) | The repository is public, so raw files are shared with everyone. |
| Automatic checks | One smoke check script, no test tool yet | Neither common Godot test tool listed final 4.8 support on the date above. |
| Debug helpers | Frame rate display now, cheat keys added by the features that need them | You see early when the city gets too heavy. Left out of shared builds. |
| Builds | One local script on the Mac makes both builds. The Windows PC only runs finished builds. | Same result every time, with nothing to run online and no scripts to support on Windows. |
| Mac signing | Ad hoc signing (free, no Apple account) | Friends approve the app once by hand. Paid signing can be added later. |
| Error records | Godot's local log files only | No tracking and no accounts. Friends can send you the log. |
| Version control | Git, plain files without Git LFS (a large file add on) | Low poly files are small. |
| Hosting | Public GitHub repository `BeGame` ([kris1027/BeGame](https://github.com/kris1027/BeGame)), MIT licence for your code | Backup and sharing. Created on 2026-12-18 with your yes; renamed from `begame` the same day. |

### Project layout

`project.godot` sits at the repository root, so every command works from there.

```
project.godot
export_presets.cfg
main/                the first scene and its script
features/<name>/     one folder per feature: scenes, scripts and its own data
shared/              things used by two or more features
autoload/            the few always loaded scripts
assets/<pack>/       third party models and sounds, with each pack's licence file
debug/               helpers left out of release builds
tools/               check and build scripts
docs/                scope and specs, hidden from Godot with .gdignore
build/               finished builds, never in git
ASSETS.md            every pack: maker, link, licence, date added
LICENSE              MIT, for your own code
README.md            what it is, how to run it
AGENTS.md            project conventions, written by /audit in feature 2
.gitignore           .godot/, build/, .DS_Store, .claude/settings.local.json
.gitattributes       text files keep LF line endings, models and sounds are binary
```

Keep Godot's `.uid` and `.import` files in git. Scenes use them to find scripts and assets.

### Project settings

Names are as they appear in `project.godot`.

| Setting | Value |
|---|---|
| `application/config/name` | `BeGame` |
| `application/run/main_scene` | `res://main/main.tscn` |
| `rendering/renderer/rendering_method` | `forward_plus` |
| `physics/3d/physics_engine` | `Jolt Physics` |
| `physics/common/physics_ticks_per_second` | `120` |
| `physics/common/physics_interpolation` | `true` |
| `physics/common/max_physics_steps_per_frame` | `8`, the default. Below 15 frames per second the game slows down instead of freezing. |
| `debug/gdscript/warnings/untyped_declaration` | `2` (error) |
| `display/window/size/viewport_width` and `viewport_height` | `1920` and `1080`, in a window that can be resized |
| `display/window/vsync/vsync_mode` | On, so frames match the screen. Turn it off only while measuring. |

Feature 4 may change how the screen scales.

### Export presets

Two release presets, kept in git in `export_presets.cfg`.

| | `macOS` | `Windows` |
|---|---|---|
| Processor | Universal (Apple and Intel) | x86_64 |
| Output | `build/macos/BeGame.zip` | `build/windows/BeGame.exe` with its `.pck` data file beside it, then zipped |
| App ID | `io.github.kris1027.begame` | not needed |
| Signing | Built in ad hoc signing, no notarization (Apple's online check) | none |
| Leave out | `debug/*`, `tools/*`, `docs/*` | the same |

Keep the Windows data file separate, not inside the program. Leave `application/modify_resources` off until the game has an icon.

### Rules every feature follows

- **Version**: `config/features` in `project.godot` says 4.8. Scripts in `tools/` use `GODOT_BIN` if it is set, otherwise `godot`. They stop with a clear message unless it is a stable 4.8 or 4.8.x, so previews are refused.
- **Types**: `debug/gdscript/warnings/untyped_declaration` is an error. Inferred types (`:=`) are fine.
- **Scale**: 1 unit is 1 metre, up is +Y, forward is -Z.
- **Movement**: game logic and physics objects move in `_physics_process()`.
- **Camera**: a camera that follows something moves in `_process()` (once for each drawn frame), with its own physics interpolation off. It follows the target's `get_global_transform_interpolated()`.
- **Teleports**: call `reset_physics_interpolation()` after a teleport or spawn, or the object streaks across the screen.
- **Communication**: call down into a scene you own, send signals up. One feature never reaches into another feature's nodes. Events that cross features go through one `Events` autoload, with typed signals only.
- **Autoloads**: only for things that truly exist once. Add one only when a feature needs it. The scaffold ships none, and the first feature with an event for another feature creates `Events`.
- **Debug code**: nothing in the game may depend on `debug/`. Only `main/main.gd` may name a `res://debug` path. It uses `load()`, not `preload()`, and only when `OS.is_debug_build()` is true.
- **Frame rate display**: `debug/fps_overlay.tscn`, in a corner, showing frames per second and object count. F3 shows or hides it.
- **Assets**: check the licence of each pack, not the maker. Keep its licence file and add a line to `ASSETS.md` in the same commit. If it is not CC0, it does not go in.
- **File size**: 10 MB for a single file. The smoke check fails above that, counting only files in git. Compress long music as `.ogg`. GitHub itself blocks files over 100 MB.
- **Writing files**: the game writes only under `user://` (the player's own data folder), never `res://`.

### Commands

| Command | What it must do |
|---|---|
| `godot --path .` | Open the game |
| `tools/check.sh` | Run every check below without a window |
| `tools/build.sh` | Run the check, build both versions, then test the result |

**`tools/check.sh`** does this, in order:
1. Check the Godot version and import the project.
2. Confirm every script compiles, with a script that loads them all. Godot's `--check-only` gives false errors once autoloads exist.
3. Find broken file links, oversized files, and any `res://debug` path outside `main/main.gd`.
4. Run the main scene for 300 frames and read its output.

**`tools/build.sh`** does this, in order:
1. Run `tools/check.sh`.
2. Open the game in a window for 300 frames. The check above draws nothing, so only this step can catch graphics errors.
3. Confirm the export templates (the ready made files Godot needs to make a build) match the editor version exactly. Homebrew does not install them, so explain how if they are missing.
4. Create `build/` with a `.gdignore` file inside, so Godot does not import old builds.
5. Export both presets, then run the exported game data without a window and read its output.

**Pass and fail**: any `ERROR` or `SCRIPT ERROR` line fails. Warnings are shown but pass. A known harmless error goes into `tools/allowed_errors.txt` with a reason. Godot can finish with a success code even after script errors, so read the output and do not trust the exit code alone.

The scripts must work from a fresh clone, so any checker they need is copied into `tools/` and not called from `.claude/skills/`. The file link checker needs `python3`, which your Mac already has.

### Performance budget

60 frames per second means about 16.6 milliseconds for each frame. Measure on your M1 Pro, in an exported build, at 1920 by 1080, with vsync off. If crowds or traffic miss the budget, recommended steps in order:
1. Measure with Godot's profiler (a tool that shows where time goes).
2. Update far away things less often, and draw repeated things together.
3. Drop physics to 60 steps per second.
4. Rewrite only the slow part in a faster language.

### Public repository safety

- Your git email becomes public with every commit. Set a GitHub private email (the `noreply` kind) for this repository before the first commit.
- Keep `.godot/`, `build/`, keys and passwords out of git.
- The installed skills are Apache 2.0 licensed. If `.claude/skills/` is published, add a copy of that licence and name the source.
- Creating the GitHub repository is a separate step that waits for your yes.

### What this spec leaves open

| Decision | Where it is made |
|---|---|
| Shape of vehicles, weapons, people and progress data | Feature 3, Game data model |
| Look, screen scaling and chosen asset packs | Feature 4, Art style & UI foundation |
| How cars move: Godot's ready made vehicle or a custom one | Feature 7, Arcade driving |
| How traffic and people find their way | Feature 9, Street network & traffic |
| Loading the city in parts | Feature 16, Full district |
| Formatting tool and checks before each commit | Feature 2, `/audit` |

## Consequences

**Positive**:
- The whole game can be read, changed, checked and built from the command line.
- No licence fee and no income limit.
- The same project works on your Mac and your Windows PC.

**Negative / tradeoffs**:
- Godot has fewer ready made tools for large cities than Unity or Unreal, so streaming and crowds will need your own work later.
- GDScript is slower than C# or C++ for heavy calculation. Large crowds are the likely place to feel it.
- Godot 4.8 is one week old. You may meet new bugs before 4.8.1 arrives.
- 120 physics steps cost about twice as much physics time as 60.
- CC0 only means fewer packs to choose from. A matching present day crime city set may need mixing from several makers.
- Friends on a Mac must approve the app by hand, and Windows may warn about an unknown publisher.
- Without real tests, broken game rules (not crashes) are found only by playing.

**Neutral**:
- GDScript and Godot's scene system are new to you. The strict types should feel familiar from TypeScript.
- Opening the project in the browser later would mean switching to the Compatibility renderer and testing the look again.

## Follow-up

- [ ] Connect the Godot MCP server you picked, after Godot is installed: `claude mcp add godot -- npx @coding-solo/godot-mcp@0.1.1`, then restart the session. It predates Godot 4.8, so treat it as a helper and keep the `tools/` scripts as the source of truth.
- [ ] `godot-gdscript`, `godot-nodes-scenes` and `godot-signals-groups` apply to every file, so root `AGENTS.md` should name them. The other 11 skills only need a one line pointer there.
- [ ] Add a test tool once GUT or gdUnit4 lists Godot 4.8 as supported. The wanted level and missions would gain the most.
- [ ] Before Release 5, decide whether paid Mac signing is worth 99 dollars a year.
- [ ] Try one Windows build on your PC right after the scaffold, so export problems show up early.

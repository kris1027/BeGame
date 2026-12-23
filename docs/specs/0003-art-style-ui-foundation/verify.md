# Verify: Art style & UI foundation · spec 0003 · updated 2026-12-23
_Steps derived from spec 0003 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## UI / manual
- [x] Read `design.md` beside the spec → colors, scale, street, light, wear, text, HUD, language and asset rules are there with the same values → AC-1
- [x] Run `godot --path .` and hold the view beside `approved-look.jpg` → hero, passer by, sedan, sports car, houses behind fences, the low block, three towers, trees, lamps and the `ul. Do Wilgi` sign in warm light → AC-2
- [x] Look at the top right on a new game → `0 zł` and a health bar at about 72% → AC-8
- [x] Set `start_money` to 1250 in `shared/data/new_game.tres`, run, then undo it → `1 250 zł` (the amount comes from `PlayerProgress`) → AC-8
- [x] Resize the window to 1280 × 720, 1920 × 1080, 2560 × 1080 and 1280 × 800 → text stays in its corners, nothing overlaps → AC-10
- [x] Press F4, fly with WASD, Q, E, Shift and the mouse, press F4 again → starts at the fixed view, returns there, the mouse is free → AC-11
- [x] Open the exported build and press F4 → nothing happens, no frame rate display → AC-11

## Commands
- [x] `tools/make_buildings.sh` twice, then `git status` → every building `unchanged`, no changed file → AC-6
- [x] Change `wear_seed` in `dom_kremowy.tres` and run the unit tests → the up to date test fails. Run the tool → the patches move and the `uid` in `dom_kremowy.tscn` is the same. Undo and run the tool again → AC-5, AC-6
- [x] Add a settings file with a new `id`, run the tool, then delete the file and its built files → a new building with no code change → AC-3
- [x] Set `width_m = 2.0` in one settings file, run the tool, then undo it → names the file and the problem, builds the others, exits 1 → AC-4
- [x] `godot --headless --path . --script res://tests/test_runner.gd` → `0 failed` → AC-3 to AC-10, AC-13
- [x] `tools/build.sh`, unzip the macOS build, then `BeGame.app/Contents/MacOS/BeGame --disable-vsync --resolution 1920x1080 -- --measure` with nothing else running → prints `1920 x 1080` and at most 16.6 ms (4.6 ms and 434 draw commands on 2026-12-23) → AC-12

## Acceptance-criteria coverage
- AC-1 `design.md` read · AC-2 street beside the picture · AC-3 new building, unit tests · AC-4 broken file, unit tests · AC-5 changed seed, unit tests · AC-6 tool twice, changed seed · AC-7 unit tests · AC-8 new game and 1 250 zł · AC-9 unit tests · AC-10 window sizes, unit tests · AC-11 F4 in both builds · AC-12 speed check · AC-13 unit tests

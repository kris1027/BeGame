# Verify: Starter city blocks · spec 0005 · updated 2026-12-24
_Steps derived from spec 0005 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## By hand

Start with `godot --path .` and click the window if the mouse is free.

- [x] Start the game → you stand on Do Wilgi looking north, and `features/sample_street/` is gone → AC-1
- [x] Run the outer loop, then the inner one through Hoffmanowej and Deotymy → round bends, kerbs and pavements everywhere, you never get stuck → AC-2
- [x] Cross kerbs at a walk, run and sprint → no stop and no hop → AC-3
- [x] Look along Zakopiańska → two lanes each way, a grass strip open at both joins, tracks, poles, wires and lamps → AC-5
- [x] Walk from Do Wilgi up to Zakopiańska → a gentle climb, no gap under a house, no buried door → AC-6
- [x] Run over both mounds, into the parking lot from Hoffmanowej, and through the park → no kerb at the lot, room to run between the trees → AC-7
- [x] Wade through the Wilga and climb back out → AC-8
- [x] Try to leave at the river, garages, noise wall, concrete fence and each roadworks → you stay in, and it looks like it belongs there → AC-9
- [x] Look along the rows of houses → no two neighbours are the same → AC-10
- [x] Bump into a car on a drive and one on the lot, then stand on them → solid, off the road → AC-11
- [x] Walk around a few corners → the street name changes once per corner. Only money and the place show → AC-12

## Value sources

Undo each change and run `tools/make_district.sh` again afterwards.

- [x] Change a street's `width_m` in `plan.tres`, then run the tool → road, kerb and pavement follow → street shapes
- [x] Change a mound's `height_m`, then run the tool → the ground follows → heights
- [x] Change `width_m` of one house, run `tools/make_buildings.sh`, then the tool → its level ground follows → building size
- [x] Change a row's `first_m` by 0.2, then run the tool → houses, fences and drives move together → house places and drives
- [x] Change a `tree_seed`, then run the tool → other trees, and the same ones each time you run it → trees
- [x] Change `plan.tres` without running the tool, then run `test_district_tool.gd` → it fails and names the command → fingerprint
- [x] Change `start` and `start_yaw`, then run the tool → the hero starts there → start
- [x] Change `district_name` → the HUD shows it → place text
- [x] Walk 25 m away from every street, such as into the park → only `Łagiewniki` is left → which street
- [x] Walk, then stand still → the name follows the hero, not the camera → hero position
- [x] Compare the routes in `test_district_walk.gd` and `test_district_drive.gd` with Test routes in the spec → test routes
- [x] Move an edge row's `from` by 1 m into the map, then run the tool → it names the row and writes nothing → edge rows

## Commands

- [x] `tools/check.sh` → `All checks passed.` → all
- [x] `godot --headless --path . --fixed-fps 120 --script res://tests/test_runner.gd` → `0 failed`, with the car driving both ways → AC-2 to AC-4, AC-6 to AC-14
- [x] Put a car on a road in `plan.tres`, then run `tools/make_district.sh` → it names the car, writes nothing, exits 1. Undo it → AC-13
- [x] Run `tools/make_district.sh` twice → the second says `unchanged` → AC-14
- [x] `tools/build.sh`, then the exported app with `--disable-vsync --resolution 1920x1080 -- --measure`, and again with `--measure-at=141.4,0,162` → at most 16.6 ms (at most 5.4 with 672 draw commands and 4.6 with 120, in two runs each) → AC-15

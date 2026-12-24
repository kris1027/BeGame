# Verify: Starter city blocks · spec 0005 · updated 2026-12-24
_Steps derived from spec 0005 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## By hand

Start with `godot --path .` and click the window if the mouse is free.

- [ ] Start the game → you stand on Do Wilgi looking north, and `features/sample_street/` is gone → AC-1
- [ ] Run the outer loop, then the inner one through Hoffmanowej and Deotymy → round bends, kerbs and pavements everywhere, you never get stuck → AC-2
- [ ] Cross kerbs at a walk, run and sprint → no stop and no hop → AC-3
- [ ] Look along Zakopiańska → two lanes each way, a grass strip open at both joins, tracks, poles, wires and lamps → AC-5
- [ ] Walk from Do Wilgi up to Zakopiańska → a gentle climb, no gap under a house, no buried door → AC-6
- [ ] Run over both mounds, into the parking lot from Hoffmanowej, and through the park → no kerb at the lot, room to run between the trees → AC-7
- [ ] Wade through the Wilga and climb back out → AC-8
- [ ] Try to leave at the river, garages, noise wall, concrete fence and each roadworks → you stay in, and it looks like it belongs there → AC-9
- [ ] Look along the rows of houses → no two neighbours are the same → AC-10
- [ ] Bump into a car on a drive and one on the lot, then stand on them → solid, off the road → AC-11
- [ ] Walk around a few corners → the street name changes once per corner. Only money and the place show → AC-12

## Value sources

Undo each change and run `tools/make_district.sh` again afterwards.

- [ ] Change a street's `width_m` in `plan.tres`, then run the tool → road, kerb and pavement follow → street shapes
- [ ] Change a mound's `height_m`, then run the tool → the ground follows → heights
- [ ] Change `width_m` of one house, run `tools/make_buildings.sh`, then the tool → its level ground follows → building size
- [ ] Change a row's `first_m` by 0.2, then run the tool → houses, fences and drives move together → house places and drives
- [ ] Change a `tree_seed`, then run the tool → other trees, and the same ones each time you run it → trees
- [ ] Change `plan.tres` without running the tool, then run `test_district_tool.gd` → it fails and names the command → fingerprint
- [ ] Change `start` and `start_yaw`, then run the tool → the hero starts there → start
- [ ] Change `district_name` → the HUD shows it → place text
- [ ] Walk 25 m away from every street, such as into the park → only `Łagiewniki` is left → which street
- [ ] Walk, then stand still → the name follows the hero, not the camera → hero position
- [ ] Compare the routes in `test_district_walk.gd` and `test_district_drive.gd` with Test routes in the spec → test routes

## Commands

- [ ] `tools/check.sh` → `All checks passed.` → all
- [ ] `godot --headless --path . --fixed-fps 120 --script res://tests/test_runner.gd` → `0 failed`, with the car driving both ways → AC-2 to AC-4, AC-6 to AC-14
- [ ] Put a car on a road in `plan.tres`, then run `tools/make_district.sh` → it names the car, writes nothing, exits 1. Undo it → AC-13
- [ ] Run `tools/make_district.sh` twice → the second says `unchanged` → AC-14
- [ ] `tools/build.sh`, then the exported app with `--disable-vsync --resolution 1920x1080 -- --measure`, and again with `--measure-at=141.4,0,162` → at most 16.6 ms (5.9 and 5.7 when built) → AC-15

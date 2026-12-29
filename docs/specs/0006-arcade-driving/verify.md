# Verify: Arcade driving · spec 0006 · updated 2026-12-29
_Steps derived from spec 0006 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## By hand

Start with `godot --path .` and click the window if the mouse is free. Have the sound on.

- [x] Press F far from every car → nothing. Walk to a parked car and press F → you are in, the camera is behind it. F again → you stand to its left → AC-1
- [x] Drive around a few corners → the street name on the HUD follows the car → AC-1
- [x] Take a car from a drive, one from the street and one from the parking lot → all drive. Bump a parked one → it wakes up and gets shoved → AC-2
- [x] Hold W down Zakopiańska in each car, then S until it stops and rolls back → fast, brakes, reverses. The sports car is clearly faster → AC-3
- [x] Take normal corners without Space → no spin → AC-4
- [x] Hold Space for a moment in a corner, then let go → the back swings around and then grips again → AC-5
- [x] Do the same slide in the sedan and in the sports car, and ram one with the other → heavy and calm against light and wild → AC-6
- [x] Get a car onto its side or roof and wait → it stands on its wheels within 4 seconds → AC-7
- [x] Drive into the Wilga and out again → slow, but you get out. Get stuck there with W held → you are back on a street after 4 seconds → AC-8
- [x] Jump the big mound slow and fast, press the keys in the air → the car tilts a little and lands on its wheels → AC-9
- [x] Hit a fence panel and a lamp slowly, then fast → slow stops you, fast knocks them over. A tree always stops you → AC-10
- [ ] Hit a fence at an angle, just fast enough to break it → you get through, slower but not stopped → AC-10
- [x] Break a fence, look at it for 20 seconds, drive over 80 m away, come back → the pieces go, the fence stands again, you never see it happen → AC-11
- [x] Crash into walls again and again → sparks, light and heavy sounds, white smoke, later dark smoke. It drives the same → AC-12
- [x] Jump the big mound again and again → the landings may spark and make a sound, but the car never smokes → AC-12
- [x] Turn, look around with the mouse, let go for a second, hold the right mouse button, reverse → settles behind, swings back, looks behind, does not turn around in reverse. The view widens with speed → AC-13
- [x] Listen while you speed up, slide, go fast and get out → engine rises, tyres squeal, wind blows, engine goes quiet. Judge if you like the sounds and how loud they are → AC-14
- [x] Slide on a road, then drive fast on grass, then brake → dark marks that are gone after 20 seconds, smoke, dust, brighter rear lights, wheels that turn and roll → AC-15
- [x] Roll a car into where the hero stands (get out while it still moves) → pushed aside, not hurt → AC-17

## Commands

- [x] `tools/check.sh` → All checks passed
- [x] `godot --headless --path . --fixed-fps 120 --script res://tests/test_runner.gd` → 0 failed → AC-2 to AC-13, AC-16 to AC-19
- [x] The same with `-- test_district_drive.gd` → the sedan laps the outer loop both ways and touches nothing → AC-18
- [x] `tools/build.sh`, then the exported app with `--disable-vsync --resolution 1920x1080 -- --measure-drive=zakopianska`, and again with `=wilgi` → at most 16.6 ms per frame each (4.5 and 4.7 when it was built), and no freeze in "slowest" → AC-20

## Value sources

Undo each change afterwards.

- [x] Change a car in `cars` of a row in `plan.tres`, run `tools/make_district.sh` → another car stands there → which cars and where
- [x] Change `top_speed` in `sedan.tres` → only the sedan is faster → numbers per car
- [x] Change `brake` to 5 in `car_feel.tres` → both cars take much longer to stop → shared numbers
- [x] Change `engine_gas_db` in `car_sounds.tres`, and empty `tyre_loop` → louder engine, silent tyres, no error → sounds
- [x] Change `normal_grip` in `car_feel.tres` to `-1`, start the game → one error names it, no cars, the hero walks → AC-19
- [x] Drive up and down a slope and stand still on it → the car pulls you down like on a real hill → gravity
- [x] Slide slowly, under 11 km/h → no marks and no smoke → slide
- [x] Drive into the river without gas and wait → nothing happens. Hold W where you cannot get out → back on a street → water level and "trying"
- [x] Roll over next to a house, on a street and far out on grass → the car comes back in place or on the nearest street, facing the way it faced → recovery place and direction
- [x] In a debug run break a fence, press F4 and fly away from it → it stands again when the camera is far, not the car → who looks from where
- [x] Touch a wall gently, then hit it at full speed → quiet knock against a loud crash and more damage → crash strength
- [x] Change `landing_from` to 3 in `car_feel.tres` and jump the big mound a few times → the car wears down and smokes at last. With 8 it never does → landing or not, AC-12
- [x] Change `landing_from` to 2, start the game → one error says it must not be below `crash_from`, no cars → AC-19
- [x] Drive a known distance, then roll over and get put back → only the driven metres are added (`test_car_swap.gd` reads them) → distance, AC-16
- [x] Compare the view standing still and at top speed in both cars → both reach the widest view at their own top speed → widening
- [x] Press Esc while driving → the car coasts to a stop. Click → you can drive again → control
- [x] Make a mark, wait 20 seconds → it fades evenly. A newer mark next to it stays longer → mark age

## Acceptance criteria coverage

By hand: AC-1 to AC-15, AC-17. By commands: AC-2 to AC-13, AC-16 to AC-20. Value sources: AC-16, AC-19.

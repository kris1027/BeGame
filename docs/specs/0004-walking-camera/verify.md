# Verify: Walking & camera · spec 0004 · updated 2026-12-24
_Steps derived from spec 0004 acceptance criteria. `/check verify` runs these; `/test` locks the durable ones._

## UI / manual

Start with `godot --path .` and click the window if the mouse is free.

- [ ] Start the game → you stand on the road facing the far tower, camera behind and slightly right, mouse captured → AC-1, AC-8
- [ ] Press W, A, S, D, then turn the mouse a quarter and press W again → the hero always runs the way the camera looks → AC-1, AC-3
- [ ] Hold S → the hero turns smoothly and runs toward the camera, and the camera does not swing around → AC-3, AC-9
- [ ] Run, let go, sprint with Shift, walk with Alt, hold both → starts and stops feel instant, and Shift wins → AC-2
- [ ] Watch the feet while walking and running → they do not visibly slide. A little sliding while sprinting is fine → AC-7
- [ ] Jump a garden fence from a run, and again from standing against it with W held → you clear both → AC-4
- [ ] Jump just after running off a car, and press Space just before landing → both jumps work, one per press → AC-5
- [ ] Run along and across the kerbs at all speeds → no stop, hop or shake → AC-6
- [ ] Stand with your back to a one floor house and look steeply down, then under a porch and a balcony → you never see inside a wall, roof, porch or balcony. Very close, only the shadow is left → AC-8
- [ ] Turn the camera past a lamp, then a parked car → the lamp does not push the camera, the car does. Both stop the hero, and you can stand on the car → AC-12
- [ ] Hold W and A, and leave the mouse for 2 s → the camera drifts gently behind you. Touch the mouse → it stops at once → AC-9
- [ ] Sprint and stop → the view widens and comes back without a jump → AC-10
- [ ] Hold W and press Esc → the hero stops and the mouse is free. Click → the mouse is captured again, nothing else happens → AC-11
- [ ] Hold W and switch to another window with Cmd Tab → the hero stops, the mouse is free, and coming back needs a click → AC-11
- [ ] Press F4 and fly with W → the hero stays. Esc and clicks do nothing. F4 → back behind the hero, mouse still captured. Repeat with the mouse free at the start → it is free after → AC-16
- [ ] Run past the edge of the grass, 200 m from the middle → back at the start standing still, no streak, and the place is in the log → AC-13
- [ ] Look at walls and trees while running, on a 60 Hz screen and a faster one → no shaking → AC-15

## Value sources

- [ ] Move `PlayerStart` in `sample_street.tscn` and turn it → the hero starts there, facing that way, camera behind → AC-1
- [ ] Set `run_speed = 10` in `hero_move.tres` (with `sprint_speed = 12`) → the hero runs faster, and the clip plays faster up to its limit. Undo it → AC-14
- [ ] Set `run_speed = 1.0` → the log names `hero_move.tres` and `run_speed`, the hero stands at the start, the game runs on. Undo it → AC-14
- [ ] Set `distance = 0.0` in `follow_camera.tres` → the log names the file and `distance`, the hero stays still. Undo it → AC-14
- [ ] Hold W against a wall → the hero stands, because the clip follows the real speed and not the key → AC-7
- [ ] Switch to another keyboard layout, such as French → movement stays on the same four keys → AC-1

## Commands

- [ ] `tools/check.sh` → `All checks passed.` → all
- [ ] `godot --headless --path . --script res://tests/test_runner.gd` → `0 failed` → AC-1 to AC-14, AC-16
- [ ] `tools/build.sh`, then the exported app with `--disable-vsync --resolution 1920x1080 -- --measure` → size 1920 x 1080 and at most 16.6 ms per frame (4.9 and 5.7 when built) → AC-15

## Acceptance criteria coverage

- By tests and by hand: AC-1 to AC-14, AC-16 · by the frame meter and by eye: AC-15
- By eye only: how it feels (AC-2, AC-3), sliding feet (AC-7), no streak (AC-13), smoothness (AC-15)

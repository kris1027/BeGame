# 0004. Walking and camera: a quick hero with a free turning follow camera

**Date**: 2026-12-23
**Status**: In Progress

## Summary

You control the hero on ulica Do Wilgi: they run by default, sprint with Shift, walk with Alt and jump over garden fences with Space. The camera follows 3.6 metres behind, turns with the mouse and moves closer when something solid is in the way. The hero always faces the way they move, not the way the camera looks. All numbers for feel sit in two small data files, so you can tune the game while you play. The one risky part (kerbs, fences and walls) was already tried on the real street, and the numbers below work.

![The camera you picked](approved-camera.jpg)

## Requirements

**User stories**:
- As the player, I want the hero to react at once and run by default, so that moving around is fun on its own.
- As the player, I want to look anywhere with the mouse while I run, so that I can enjoy and read the street.
- As the player, I want to jump garden fences, so that I can take shortcuts and later escape the police.
- As the game's builder, I want every feel number in a data file, so that I can tune it without touching code.

**Acceptance criteria**:
- **AC-1**: Starting the game puts you in control of the hero at (0, 0, 8), camera behind them, mouse captured. W, A, S and D move them relative to the camera.
- **AC-2**: On flat ground the hero reaches 5.0 m/s by default, 7.5 with Shift and 1.6 with Alt, each within 5%. From standing to a run takes at most 0.15 s, and so does stopping from a run. Diagonal movement is not faster. Shift wins when Shift and Alt are both held.
- **AC-3**: The mouse turns only the camera. The hero turns smoothly to face the way they move, so S makes them run toward the camera.
- **AC-4**: The hero jumps 1.4 to 1.55 m high. They clear a garden fence from a run, and also from standing right against it with W held. They hold their speed in the air and can bend the jump a little.
- **AC-5**: A jump still works up to 0.1 s after leaving an edge, and a press up to 0.12 s before landing is remembered. One press gives one jump.
- **AC-6**: The hero goes up and down kerbs at every speed and angle without stopping, hopping or shaking.
- **AC-7**: Standing, walking, running and the leap each show their own animation with a short blend. Feet do not visibly slide at walk and run speed. A small slide is accepted while sprinting.
- **AC-8**: The camera sits behind and slightly right of the hero as in the picture. It never shows the inside of a building (roof, porch and balconies included), fence, tree trunk, parked car or the ground. Tree leaves may be passed through. It moves in at once and eases back out. When it is very close, only the hero's shadow is drawn.
- **AC-9**: After 1.5 s without mouse movement, the camera drifts gently behind a hero who is moving. It never drifts while you move the mouse, while the hero stands still, or while they run toward the camera.
- **AC-10**: The view widens from 65° to 70° while sprinting and returns after, without a jump.
- **AC-11**: Esc frees the mouse and stops input to the hero. A click in the window captures it again and does nothing else. Leaving the window also frees it.
- **AC-12**: Both parked cars and the street lamps are solid, and you can stand on a car. Lamps do not push the camera around.
- **AC-13**: Below y = -20 the hero returns to the start point, standing still, with the camera behind them and no streak on screen. The place is logged with `push_error`.
- **AC-14**: All feel numbers come from `hero_move.tres` and `follow_camera.tres`. A broken file is logged by name and problem, and the hero stays still instead of misbehaving.
- **AC-15**: Movement looks smooth at 60 frames per second and at higher rates. In an exported build on the M1 Pro at 1920 × 1080 with vsync off, the street still averages 16.6 ms per frame or less.
- **AC-16**: In debug builds F4 still gives the flying camera. The hero does not move meanwhile, and F4 again returns to the follow camera with the mouse as it was before.

**Not part of this feature**: crouching, stamina, climbing, fall damage, footsteps (feature 20), aiming (12), a settings menu (19), controller support, a solid passer by (10), stairs (see Follow-up).

## Decision

**Chosen option**: Option 1: Our own small character and camera on Godot's `CharacterBody3D`

Build the hero on `CharacterBody3D` (Godot's body for characters moved by code) and write a small follow camera that looks for walls every drawn frame, each in its own feature folder and joined only by `main`.

**Implementation skills**, all from `gamedev-skills/awesome-gamedev-agent-skills`: `camera-systems` (`.claude/skills/camera-systems/`) · `godot-physics` (`.claude/skills/godot-physics/`) · `godot-animation` (`.claude/skills/godot-animation/`) · `godot-resources` (`.claude/skills/godot-resources/`) · `godot-gdscript` (`.claude/skills/godot-gdscript/`) · `godot-nodes-scenes` (`.claude/skills/godot-nodes-scenes/`) · `godot-signals-groups` (`.claude/skills/godot-signals-groups/`) · `godot-gdscript-headless-testing` (`.claude/skills/godot-gdscript-headless-testing/`)

## Rationale

Reasoning and options: see [rationale.md](rationale.md).

## Feature design

### File layout

```
features/player/player.tscn              Player (CharacterBody3D) > Shape, Hero (shared/models/hero.tscn), HeroAnimation
features/player/player.gd                class Player: input to movement, turning, start point
features/player/jump_timer.gd            class JumpTimer (RefCounted): late and early jump presses
features/player/hero_animation.gd        class HeroAnimation: picks clip and speed, makes the leap clip
features/player/hero_move_data.gd        class HeroMoveData
features/player/hero_move.tres
features/follow_camera/follow_camera.tscn, follow_camera.gd    class FollowCamera (Camera3D): look, drift, place, view angle
features/follow_camera/camera_blocker.gd       class CameraBlocker (RefCounted): how far the camera may go
features/follow_camera/follow_camera_data.gd   class FollowCameraData
features/follow_camera/follow_camera.tres
main/mouse_capture.gd                    class MouseCapture: Esc, click, window focus
```

### Data model sketch

Two resources (Godot data files), no links between them. `validate() -> PackedStringArray` follows the pattern in `shared/data/` and reuses `DataRules` where it fits. Defaults are 0, so a forgotten number fails.

**HeroMoveData** (`hero_move.tres`)

| Field | Value | Rule |
|---|---|---|
| `walk_speed`, `run_speed`, `sprint_speed` | 1.6, 5.0, 7.5 m/s | above 0, each larger than the one before |
| `ground_acceleration` | 40 m/s² | above 0. Used to speed up, slow down and change direction |
| `air_acceleration` | 12 m/s² | above 0. With no key held in the air, speed stays as it is |
| `turn_speed` | 720 °/s | above 0. How fast the model turns |
| `jump_speed`, `gravity` | 8.0 m/s, 22 m/s² | above 0 |
| `late_jump_time`, `early_jump_time` | 0.1 s, 0.12 s | above 0, at most 0.5 |
| `walk_clip_speed`, `run_clip_speed` | 1.3, 3.0 m/s | above 0. Speed at which the clip's feet do not slide |

**FollowCameraData** (`follow_camera.tres`)

| Field | Value | Rule |
|---|---|---|
| `distance` | 3.6 m | above 0 |
| `side_offset` | 0.35 m to the right | any finite number |
| `pivot_height` | 1.7 m above the feet | above 0 |
| `height_rate` | 12 per second | above 0. Smooths kerbs, up and down only |
| `return_rate` | 4 per second | above 0. Easing back out after a wall |
| `hide_distance` | 0.9 m | above 0, less than `distance` |
| `min_pitch`, `max_pitch`, `start_pitch` | -60°, 30°, -10° | from -89 to 89, min below max, start between them. Negative looks down |
| `mouse_degrees_per_pixel` | 0.1 | above 0 |
| `invert_y` | false | |
| `drift_delay`, `drift_speed` | 1.5 s, 40 °/s | 0 or more, `drift_speed` 0 turns drift off |
| `view_angle`, `sprint_view_angle` | 65°, 70° | from 30 to 110, the second not smaller |
| `view_angle_rate` | 6 per second | above 0 |

Because 0 is allowed for the drift fields and any number for `side_offset`, give those three a default of `NAN` and refuse it in `validate()`.

### State transitions

| From | To | When |
|---|---|---|
| Ground | Air, jumping | jump pressed (or remembered) |
| Ground | Air, falling | the floor is gone. A jump still works for `late_jump_time` |
| Air | Ground | `is_on_floor()` after moving. Sends `landed` |
| any | Ground at the start point | y below -20 |

Animation: `Idle_Neutral` below 0.2 m/s, `Walk` below 2.5, `Run` above. The leap shows after jumping at once, and after falling for more than 0.15 s, so kerbs never trigger it.

### Player rules

Runs in `_physics_process()` at 120 steps per second.

- **Body**: capsule with radius 0.35 and height 1.8, centre 0.9 up. `floor_max_angle` 50° and `floor_snap_length` 0.2. **Keep 50°**: at Godot's normal 45° the hero stops dead at every 0.11 m kerb.
- **Direction**: `Input.get_vector()` turned by the camera's yaw (its left and right angle) only. Length is at most 1.
- **Speed**: move the flat part of `velocity` toward the wanted velocity with `move_toward`, then call `move_and_slide()` and keep the velocity it gives back.
- **Sprint in the air**: walk, run or sprint is chosen on the ground and kept until landing.
- **Sprinting** is true when sprint is chosen, a direction is held and the flat speed is above `run_speed`.
- **Turning**: only the `Hero` model node turns, never the body. It faces the wanted direction and keeps its last direction when no key is held.
- **Start**: `setup()` always places the hero, even with a broken data file, and only then refuses to move.
- **No control** (mouse free, or the follow camera is not the current camera): act as if no key is held. Gravity and slowing down continue, and a remembered jump is dropped.
- **Start point**: `place_at()` gives the body only the position, and the model the left and right angle of the given place. It clears velocity and the jump timer, calls `reset_physics_interpolation()` and sends `teleported` with the direction the hero now faces.

### Camera rules

Runs in `_process()`, with its own physics interpolation off. It is not a child of the hero.

1. Read the hero with `get_global_transform_interpolated()`. Follow x and z exactly, and ease only the height with `1 - exp(-height_rate * delta)`.
2. Pivot = that point plus `pivot_height`. First sweep up to it from 0.9 above the feet, and lower the pivot if something is in the way. This keeps the view free when you jump under a porch. Wanted place = pivot + turned (`side_offset`, 0, `distance`).
3. `CameraBlocker` sweeps a ball of radius 0.2 from the pivot to the wanted place with `cast_motion()`. Use the safe fraction, so the ball never touches anything. Do not use `SpringArm3D`.
4. If the allowed length is shorter than now, use it at once. If longer, ease out with `return_rate`, never past the allowed length.
5. Below `hide_distance` send `too_close_changed(true)`. Send `false` again above `hide_distance` + 0.1, so it does not flicker.

- **Mouse**: use `screen_relative` in `_unhandled_input()`, only while look is enabled and this camera is current. Turning left and right has no limit.
- **Drift**: after `drift_delay` without mouse movement, with the hero moving faster than 1 m/s, turn the yaw toward the movement direction at `drift_speed × |sin(angle)|`. No drift when the angle between view and movement is over 120°. The up and down angle never drifts. Because W, A, S and D follow the camera, holding A or D now runs a wide circle. That is normal for this kind of game. Set `drift_speed` to 0 if you dislike it.
- **View angle**: eases to the sprint angle while `set_sprinting(true)`.
- **`snap(facing_yaw)`**: puts the camera behind the hero, looking along `facing_yaw`, at `start_pitch`. It reads the target's `global_position` (not the smoothed one), sets the eased height and the last known position to it, clears the drift timer, and does the wall check at once with no easing. The view angle goes to normal.

### Animation rules

- Use the hero's own `AnimationPlayer` with `play(clip, 0.15)`. Clip names start with `CharacterArmature|`.
- Playing speed is `flat speed / walk_clip_speed` for `Walk` and `/ run_clip_speed` for `Run`, kept from 0.6 to 2.2. Sprinting would need 2.5, so feet slide about 12% there.
- **Leap clip**: the model has no jump. When ready, copy the pose of `Run` at 0.3 s into a new looping `Animation` with one key per track, using `position_track_interpolate`, `rotation_track_interpolate` and `scale_track_interpolate`. Add it in a library called `hero`, and play `hero/leap`. If `Run` is missing, `push_error` and keep standing.
- Give the speed with each `play()` call, and never touch `speed_scale`. Standing and the leap always play at 1.0. To change the speed of a running clip, call `play()` again with the same name.
- Do not pause the `Run` clip instead: a clip cannot blend into itself.

### Collision layers

Name them in `project.godot` under `layer_names/3d_physics`.

| Layer | Name | Who |
|---|---|---|
| 1 | `world` | ground, buildings, fences, tree trunks (all already on layer 1) |
| 2 | `people` | the hero, later everyone on foot |
| 3 | `vehicles` | cars |
| 4 | `thin_props` | lamps: solid for bodies, ignored by the camera |
| 5 | `camera_only` | roofs, porches and balconies: only the camera notices them |

The hero is on layer 2 and collides with 1, 3 and 4 (mask 13). The camera looks at 1, 3 and 5 (mask 21).

**New solid shapes** (`StaticBody3D`):

| Thing | Shapes | Where it lives |
|---|---|---|
| Sedan | box 1.95 × 0.75 × 4.75 at (0, 0.6, 0), box 1.5 × 0.4 × 1.9 at (0, 1.16, 0.35) | `sample_street.tscn`, under the car |
| Sports car | box 1.95 × 0.7 × 4.5 at (0, 0.58, 0), box 1.3 × 0.35 × 1.7 at (0, 1.1, 0.3) | the same |
| Street lamp | cylinder, radius 0.15, height 5.4, centre 2.7 up | `street_lamp.tscn`, like the tree trunk |

**Camera only shapes of buildings**: today a building is solid only around its walls, so a camera looking down would enter the roof. `BuildingBuilder.build_scene()` adds a second `StaticBody3D` called `CameraBody` (layer 5, mask 0) beside `Body`, which stays as it is. Cars and people still pass, as spec 0003 wants. Add `BuildingShape.camera_shapes(building) -> Array[PackedVector3Array]`, one list of corners per shape, each saved as a `ConvexPolygonShape3D`:

| Kind | Shape | Corners from the existing constants |
|---|---|---|
| House | roof | the outer corners of both roof slabs, eaves and ridge top at both ends, so the attic is filled |
| House | porch | the porch panel: `PORCH`, `PORCH_HEIGHT`, `PORCH_FRONT` |
| House, 2 floors | balcony | from the slab's bottom to the rail's top, `RAIL.x` wide, `RAIL_FRONT` out |
| Block | balconies, one shape per stair section | from the lowest slab's bottom to the highest rail's top, `RAIL.x` wide, `RAIL_FRONT` out |

Share the roof's corner math with `_add_roof()`, do not copy it. Run `tools/make_buildings.sh` after. The check that built files match (spec 0003 AC-5, `tools/building_files.gd`) must also compare `CameraBody`. The chimney, roof edge of blocks and front door steps get no shape.

Car shapes stay in the sample street on purpose: feature 7 decides the real car body, and the shared car models must stay plain until then.

### Input actions

In `project.godot`, by key position (`physical_keycode`), so other keyboard layouts work.

| Action | Key |
|---|---|
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D |
| `jump` | Space |
| `sprint` | Shift |
| `walk` | Alt |
| `free_mouse` | Esc |

### API surface

There is no network. These are the public calls and signals.

| Call | Inputs | Output | Errors |
|---|---|---|---|
| `HeroMoveData.validate()`, `FollowCameraData.validate()` | none | `PackedStringArray`, one line per problem | none |
| `Player.setup(view, start)` | `Camera3D`, `Transform3D` | places the hero and turns movement on | returns `false` when `view` is missing or data is broken: `push_error`, stays still |
| `Player.set_control(enabled)` | bool | none | none |
| `Player.place_at(place)` | `Transform3D` | moves the hero, sends `teleported` | not finite: `push_error`, nothing changes |
| `Player.set_shadow_only(enabled)` | bool | draws the hero, or only their shadow | none |
| `Player.landed(speed)` signal | float, downward m/s | for feature 11 (fall damage) and 20 (sound) | |
| `Player.sprinting_changed(sprinting)`, `Player.teleported(facing_yaw)` signals | bool, float in radians | | |
| `FollowCamera.setup(target)` | `CollisionObject3D` | becomes the current camera and starts following | returns `false` when `null` or data is broken: `push_error`, stays still |
| `FollowCamera.set_look(enabled)`, `set_sprinting(sprinting)`, `snap(facing_yaw)` | bool, bool, float in radians | none | none |
| `FollowCamera.too_close_changed(too_close)` signal | bool | | |
| `JumpTimer.press()` | none | remembers a press | none |
| `JumpTimer.step(delta, on_floor)` | float, bool | `true` when the hero must jump now. That clears both time windows | none |
| `JumpTimer.clear()` | none | forgets everything | none |
| `HeroAnimation.update(delta, flat_speed, on_floor, jumped)` | float, float, bool, bool (true only on the step of the jump) | plays the right clip. Called by `Player` after moving | none |
| `CameraBlocker.allowed_length(space, from, to, exclude)` | `PhysicsDirectSpaceState3D`, two `Vector3`, `RID` | float, metres from `from` that are free | none |
| `MouseCapture.start()` | none | captures the mouse and sends the signal | none |
| `MouseCapture.captured_changed(captured)` signal | bool | | |

`Player` and `FollowCamera` hold their data file as an `@export` property. `CameraBlocker` leaves the target out of its sweep by its `RID` (Godot's body id).

**Wiring in `main.gd`**: main owns the street, the player, the camera and `MouseCapture`, and connects them. No feature knows another one, and no `Events` autoload is needed yet.

- Connect the signals below first. Then `camera.setup(player)`, `player.setup(camera, street.get_player_start())` (which sends `teleported`, so the camera snaps into place), and `mouse_capture.start()` last
- `player.sprinting_changed` → `camera.set_sprinting`, `player.teleported` → `camera.snap`
- `camera.too_close_changed` → `player.set_shadow_only`
- `mouse_capture.captured_changed` → `player.set_control` and `camera.set_look`, connected only when both `setup()` calls returned `true`. Otherwise control stays off for good. `Player` and `FollowCamera` start with control and look off

### Changes to existing files

- `sample_street.tscn`: replace the `Hero` actor with a `Marker3D` called `PlayerStart` in the same place. Remove the fixed `Camera`. Add `SampleStreet.get_player_start() -> Transform3D` (global).
- `debug/fly_camera.gd`: on stop, restore the mouse mode it found on start, unless the mouse is free by then (the window lost focus). Read the mouse only while it is captured. While flying, mark Esc and mouse clicks as handled, so `MouseCapture` never sees them. This works because the flying camera is added to `main` last, and Godot gives `_unhandled_input()` to the last node first.
- `shared/buildings/`: the camera only shapes above, in `building_shape.gd`, `house_shape.gd`, `block_shape.gd` and `building_builder.gd`, plus `tools/building_files.gd`, its tests, and the five files in `built/`.
- `design.md`: add the camera and movement numbers that affect level building: jump height, 50° slope limit, 0.11 m kerbs, capsule size, layers.
- `README.md`: add the controls.
- `main/frame_meter.gd` needs no change. It now measures from the follow camera at the start point, which replaces the fixed view of spec 0003.

### Value sourcing

| Action | Value | Source |
|---|---|---|
| Start | where the hero stands and looks | `PlayerStart` marker, through `get_player_start()` |
| Start, falling out | camera direction | `facing_yaw` carried by `teleported`, up and down from `start_pitch` |
| Move | direction | input actions + yaw of the `view` given to `setup()` |
| Move | speed | `HeroMoveData`, picked by `sprint` and `walk` |
| Move | is the follow camera in use | `view.current` |
| Turn | model direction | wanted direction, `turn_speed` |
| Drift | movement direction and speed | change of the target's smoothed position between frames, divided by `delta` |
| Drift | time without mouse | seconds counted in `_process()`, set to 0 by each mouse movement |
| Camera length | nearest solid thing | `cast_motion()` on mask 21 |
| Animation | clip and speed | flat length of the real `velocity` after moving, so pushing against a wall shows standing |
| `landed` | speed | downward velocity just before `move_and_slide()` |
| Falling out | place to log | position before going back |
| Mouse state | captured or not | `MouseCapture`'s own variable, not `Input.mouse_mode`, which a run without a window may not change |

### Key invariants

- The hero's body never turns or scales. Only the model turns.
- `FollowCamera` never changes the hero, and `Player` never moves the camera.
- The camera is the only thing here that runs in `_process()`. All hero movement is in `_physics_process()`.
- Every number in the two tables is read from its file, never written in code.
- Each script stays under 200 lines.

### Failure cases

- **Broken or missing data file**: `push_error` with the file and problem. The hero stands at the start, control stays off, and the game keeps running. With a broken camera file the view is wrong too, because it is the only camera.
- **Fall out of the world**: AC-13. The grass ends 200 m from the middle, so walking off the edge also triggers it.
- **Window loses focus with keys held**: control is off, so the hero stops. Coming back needs a click.
- **Hero pressed into a corner**: the camera may end up inside the hero's space. AC-8 hides the model then.
- **Very slow frame**: below 15 frames per second physics slows down (spec 0001). Camera easing uses `delta`, so it stays stable.

### Security model

A single player offline game. No accounts, no personal data, nothing written to disk.

### Critical test scenarios

Unit tests run without a window. They press actions with `Input.action_press()` and count physics steps, so they do not depend on real time. Put several heroes in one scene, on layers that ignore each other, to keep the run short.

- Happy path: run, sprint and walk each reach their speed in time, diagonal is not faster, stopping is quick, verifies **AC-2**
- Direction: with the camera turned 90°, W moves along the camera's view and the model faces that way, verifies **AC-1**, **AC-3**
- Jump: height, over a real `garden_fence.tscn` from a run and from standing against it, verifies **AC-4**
- Jump timing: a press 0.08 s after the edge works and 0.15 s does not, a press 0.1 s before landing works and 0.2 s does not, verifies **AC-5**
- Kerbs: up at 0°, 30°, 60° and 80°, at all three speeds, never under 95% speed, never leaving the floor. Then down again, verifies **AC-6**
- Animation: right clip per speed, the leap matches `Run` at 0.3 s, verifies **AC-7**
- Camera: next to a house, a fence and a car, for 12 directions and 3 heights, a ball of radius 0.19 at the camera touches nothing on mask 21. Include the steepest look down beside a one floor house, and a jump under a porch. A lamp in between changes nothing, verifies **AC-8**, **AC-12**
- Drift: starts after the delay, stops on mouse movement, never toward a hero running at the camera, verifies **AC-9**
- Failure case: a hero placed at y = -21 is back at the start one step later, verifies **AC-13**. The test runner does not fail on a logged error, so the expected `push_error` is fine
- Broken data: each rule in both tables gives one clear problem, verifies **AC-14**
- Mouse: Esc frees, click captures and is marked as handled, focus loss frees, and input is ignored while free, verifies **AC-11**
- By eye with `/check verify`: feel, sprint view, smoothness, F4 and frame time in the exported build, verifies **AC-7**, **AC-10**, **AC-15**, **AC-16**

## Build plan

Skateboard order: something you can steer after step 3, then each step makes it better.

1. [x] Name the collision layers, add the input actions, give cars and lamps solid shapes, satisfies **AC-12**
2. [x] Add `HeroMoveData`, `FollowCameraData`, both `.tres` files and their tests, satisfies **AC-14**
3. [x] Build `Player` (move, turn, kerbs) and a plain `FollowCamera` (mouse look, follow, snap). Add `PlayerStart`, wire them in `main` with `MouseCapture`, and fix the flying camera, satisfies **AC-1**, **AC-2**, **AC-3**, **AC-6**, **AC-11**, **AC-16**
4. [x] Add the jump with `JumpTimer`, the `landed` signal and the return to the start point, satisfies **AC-4**, **AC-5**, **AC-13**
5. [x] Add `HeroAnimation` with the leap clip, satisfies **AC-7**
6. [x] Add the camera only shapes to the building tool and rebuild the five buildings. Add `CameraBlocker` and hiding the hero up close, satisfies **AC-8**
7. [x] Add drift and the wider sprint view, satisfies **AC-9**, **AC-10**
8. [x] Update `design.md` and `README.md`, run the speed check in the exported build, satisfies **AC-15**

## Consequences

**Positive**:
- After this the game is playable for the first time.
- Driving can reuse the camera with its own data file, and combat can add aiming on top.
- Feel changes take seconds: edit a number, press play.

**Negative / tradeoffs**:
- Steps higher than about 0.12 m stop the hero. Level pieces need ramps until step climbing exists.
- Slopes up to 50° can be walked, a little steeper than looks natural.
- The leap is a still pose, so long falls look stiff.
- Feet slide slightly while sprinting.
- With drift on, holding A or D alone runs a circle and not a straight line.
- Front door steps are still not solid, so the hero walks through them.
- Each building carries a few extra shapes that must stay in step with its look. The built file test guards this.
- Every fence can be jumped, so feature 16 cannot use fences as map borders.

**Neutral**:
- The fixed view from spec 0003 is gone. Release builds now show the follow camera.
- The passer by can still be walked through until feature 10.

## Follow-up

- [ ] On the Windows PC, check that Alt with Space (walk and jump) does not open the window menu. If it does, move walk to Ctrl.
- [ ] Decide in feature 6 whether real stairs and solid front door steps are needed. If so, add step climbing here. Otherwise use ramps with hidden flat collision.
- [ ] Look for a CC0 jump clip that fits this skeleton if the still leap bothers you after playing.
- [ ] Feature 12 needs the hero to face the camera while aiming. Add it as a second movement style then.
- [ ] Feature 19 connects mouse speed and invert to its settings menu, and takes over Esc.

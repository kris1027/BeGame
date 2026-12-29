# 0006. Arcade driving: our own wheels on a physics body, with 12 real cars to take

**Date**: 2026-12-25
**Status**: Accepted

## Summary

The 12 parked cars become real ones you can take with F and drive. They grip in normal corners and slide when you pull the handbrake, the sedan heavy and calm, the sports car light and wild. The car is a normal physics body (so it crashes, tips and pushes things for real) standing on four springs with our own grip rules, because that gives full control over how a slide feels. Garden fences and lamps get knocked over, crashes wear a car down until it smokes, and a car on its roof turns itself back. A rough version was tested on the real streets, and most numbers below come from it.

![A handbrake turn in the rough test](tested-slide.jpg)

_The rough test car on Do Wilgi, with the driving camera. Wheels do not turn, and smoke, marks and breaking fences are missing._

## Requirements

**User stories**:
- As the player, I want to jump in any car and drive like a maniac, so that the game is fun with no goal at all.
- As the player, I want two cars that feel different, so that I care which one I take.
- As the player, I want mistakes to be funny instead of annoying, so that I never restart because of a stuck car.
- As the game's builder, I want all feel numbers in data files, so that tuning never means changing code.

**Acceptance criteria**:
- **AC-1**: F puts the hero in the nearest car within 4 m, and F again puts them back beside it. The camera, the keys and the street name on the HUD follow whichever you control. With no car near, F does nothing.
- **AC-2**: All 12 parked cars can be driven. Untouched they sleep (cost no physics work) within 2 seconds of the start. A hit wakes a car and shoves it.
- **AC-3**: W drives, S brakes and then reverses, A and D steer, Space is the handbrake. On Zakopiańska, from a standstill, the sedan reaches 105 to 115 km/h and the sports car 143 to 158 km/h within 340 m.
- **AC-4**: Without the handbrake a car follows the steering with no spin. At 36 km/h on flat ground with full steering the sedan turns in 6.7 to 8.3 m radius, the sports car in 5.7 to 7.1 m.
- **AC-5**: Full steering plus 0.75 seconds of handbrake at 61 km/h turns the sedan at least 70° and the sports car at least 105° by the moment you let go. One second later both grip again (slide angle under 5°).
- **AC-6**: The two cars differ clearly: the sports car is faster, sharper and turns more on the handbrake, and the sedan leans more and pushes the sports car further than the other way round at the same speed.
- **AC-7**: A driven car that lies on its side or roof, or hangs without wheels on the ground, stands on its wheels again within 4 seconds of coming to rest, in the same place or, when there is no room, on the nearest street.
- **AC-8**: Water slows a car down. Both cars can drive out of the Wilga. One that cannot is put on the nearest street after 4 seconds of trying, and so is a car that fell out of the world.
- **AC-9**: In the air a driven car levels itself, and the keys tilt it a little. It lands on its wheels after jumping the big mound at 43, 65 and 90 km/h.
- **AC-10**: At 15 km/h or more a car knocks over garden fence panels and lamps, and one hit costs at most 40% of its speed, also when it breaks several panels at an angle. Slower than that they stop it. Trees, buildings and the edge of the map always stop it.
- **AC-11**: Broken pieces disappear after 20 seconds. The fence or lamp stands again once you are over 80 m away and not looking at it, never on top of a car or person.
- **AC-12**: Crashes throw sparks, make a sound that fits their strength, and lower the car's health. Landing on the wheels costs health only from 8 m/s, so a normal jump over the big mound is free. Below half health the car smokes white, below a quarter dark. It drives the same at any health, and health never goes below 0.
- **AC-13**: The camera settles behind the car by itself, the mouse looks around, and one second after the mouse stops it swings back. Holding the right mouse button looks behind. The view widens with speed. It does not turn around while you reverse.
- **AC-14**: You hear the engine rise with speed, tyres when they slide, and wind when fast. The engine goes quiet when you get out.
- **AC-15**: Sliding tyres leave dark marks that fade after 20 seconds, and puffs of smoke, both on hard ground only. Fast driving on grass throws dust instead. Rear lights get brighter while braking. Front wheels turn with the steering and all wheels roll.
- **AC-16**: The driven distance is added to the player's stats. Being placed back on a street adds nothing.
- **AC-17**: A car does not harm the hero. A rolling car pushes them aside.
- **AC-18**: The sedan drives the whole outer loop in both directions without falling through, getting stuck, touching anything or knocking anything over.
- **AC-19**: A broken or incomplete car, feel or sound file is refused with one message that names every problem in it, and the game still runs on foot. A missing sound is not a problem, it is silent.
- **AC-20**: In an exported build on the M1 Pro at 1920 × 1080 with vsync off, driving along Zakopiańska and sliding on Do Wilgi each average 16.6 ms per frame or less. Goal, not a pass rule: 8 ms.

## Decision

**Chosen option**: Option 1: Our own wheels on a physics body

Each car is a `RigidBody3D` (a body moved by the physics engine) held up by four rays that act as springs, with our own rules for grip, engine and handbrake, and all numbers in data files.

Smaller choices made here, with the runner up:
- **Cars live in `shared/cars/`**, because driving, feature 8, traffic and police all use them. Runner up: `features/driving/`, which later features may not touch.
- **`VehicleData.scene` becomes the drivable car.** Runner up: a second scene field, which every new car would have to keep in step.
- **The handbrake gets a small push that helps the car turn.** Without it the sedan turned about 50° in 0.75 seconds, with it 77°. Runner up: even less rear grip, which made slides long instead of tight.
- **Things break just before the car touches them.** The car looks a sixtieth of a second ahead. Runner up: breaking after the hit, when the engine has already stopped the car.
- **Driving has its own key actions**, even where the keys are the same as on foot. Runner up: sharing the walking ones, which blocks controller triggers later.
- **Look back is the right mouse button**, close to hand while steering. Runner up: the middle button, missing on a trackpad.
- **The swap lives in `main/`**, the only place that may know the hero, the camera and the cars at once.

**Implementation skills**, all from `gamedev-skills/awesome-gamedev-agent-skills`: `godot-gdscript` (`.claude/skills/godot-gdscript/`) · `godot-nodes-scenes` (`.claude/skills/godot-nodes-scenes/`) · `godot-signals-groups` (`.claude/skills/godot-signals-groups/`) · `godot-physics` (`.claude/skills/godot-physics/`) · `godot-resources` (`.claude/skills/godot-resources/`) · `godot-3d-essentials` (`.claude/skills/godot-3d-essentials/`) · `godot-audio` (`.claude/skills/godot-audio/`) · `audio-design` (`.claude/skills/audio-design/`) · `camera-systems` (`.claude/skills/camera-systems/`) · `godot-gdscript-headless-testing` (`.claude/skills/godot-gdscript-headless-testing/`)

## Rationale

Reasoning, options and test results: see [rationale.md](rationale.md).

## Feature design

A car faces -Z, +X is its right, and its origin is on the ground between the wheels. `v` is its forward speed in m/s. Steering is positive to the left.

### File layout

```
shared/cars/
  car.gd, car.tscn          class Car (RigidBody3D): setup, controls, runs the parts below in order
  sedan.tscn, sports.tscn   inherit car.tscn: the model and the collision boxes
  car_feel_data.gd, car_feel.tres    class CarFeelData: what all cars share
  car_sound_data.gd, car_sounds.tres    class CarSoundData: shared sounds and loudness
  car_world.gd              class CarWorld: what all cars in one place share (feel, sounds, roads, water)
  car_sleep.gd              class CarSleep: a still car with nobody inside falls asleep
  car_springs.gd            class CarSprings: the four rays and spring forces
  car_grip.gd               class CarGrip: side grip, engine, brakes, handbrake
  car_steering.gd           class CarSteering: steering angle, speed limit on it, slide help
  car_damage.gd             class CarDamage: crashes and health
  car_bumper.gd             class CarBumper: finds breakable things just ahead
  car_recovery.gd           class CarRecovery: flipped, stuck in water, fell out
  car_heading.gd            class CarHeading: which way the car faces over the ground
  car_air.gd                class CarAir: levelling in the air, water
  car_feedback.gd           class CarFeedback: runs look, effects and sound together
  car_look.gd               class CarLook: wheels, lean, rear lights
  car_effects.gd            class CarEffects: tyre smoke, dust, sparks, damage smoke
  car_sound.gd              class CarSound: engine, tyres, wind, hits
  puffs.gd                  class Puffs: one source of smoke, dust or sparks
  car_spot.gd               class CarSpot: a car id and a place
  skid_marks.gd, skid_marks.tscn, skid_mark.gdshader    one for all cars
shared/props/
  breakable_part.gd         class BreakablePart (StaticBody3D): one fence panel or one lamp
  loose_piece.gd            class LoosePiece (RigidBody3D): what flies off
shared/streets/road_finder.gd    class RoadFinder: nearest place on a road, hard or soft ground
features/driving/
  car_fleet.gd, car_fleet.tscn    class CarFleet: makes the parked cars, finds the nearest one
  car_driver.gd             class CarDriver: keys to controls, counts the distance
  drive_camera.tres         a FollowCameraData for driving
main/car_swap.gd            class CarSwap: joins hero, camera and cars. Feature 8 replaces it
main/test_drive.gd          class TestDrive: drives a fixed route, to measure the speed of the game
assets/<pack>/              sounds with their licence, rows in ASSETS.md
default_bus_layout.tres     the sound bus `Effects` under `Master`
```

Delete `shared/props/parked_sedan.tscn` and `parked_sports.tscn`. `ParkedCar` keeps only its sizes and `exists(id)`, which now asks for `res://shared/data/vehicles/<id>.tres`.

### Data model

**`VehicleData`** (exists, one file per kind of car). Every field is required, and one left out fails `validate()`.

| Field | Rule | Sedan | Sports |
|---|---|---|---|
| `id`, `display_name` | as today | | |
| `scene` | root must be a `Car` | `shared/cars/sedan.tscn` | `shared/cars/sports.tscn` |
| `max_health` | above 0 | 1000 | 700 |
| `mass_kg` | above 0 | 1400 | 1100 |
| `top_speed` | above 0, m/s | **30.5** (110 km/h) | **41.7** (150 km/h) |
| `acceleration` | above 0, m/s² | 6 | 10 |
| `grip` | above 0 | 1.0 | 1.2 |
| `handbrake_grip` | 0 or more, below `grip`, default -1 so a missing one fails | 0.4 | 0.35 |
| `max_steer` (new) | 10 to 60° | 35 | 35 |
| `slide_help` (new) | 0 to 1, default -1 so a missing one fails. How much of the slide angle the front wheels turn into | 0.5 | 0.35 |
| `handbrake_spin` (new) | 0 to 20, default -1. Turning push per kilogram, in N·m | 4 | 8 |
| `body_lean` (new) | 0 to 10°, default -1. Look only | 5 | 2.5 |
| `engine_sound` (new) | `AudioStream`, loops. The only optional field, empty means silent | added in step 7 | added in step 7 |
| `engine_pitch_low`, `engine_pitch_high` (new) | above 0, high above low | 0.7, 1.6 | 0.9, 2.2 |

The comment on `top_speed` says the HUD shows it. It does not, so change that line.

**`CarFeelData`** (new, one file `car_feel.tres`, with `validate()`, same rule for missing numbers):

| Field | Value | Meaning |
|---|---|---|
| `spring_rate` | 2.2 | bounces per second |
| `spring_damping` | 0.5 | 1 stops a bounce at once |
| `normal_grip` | 15 m/s² | side grip at `grip` 1.0 |
| `grip_firmness` | 0.35 | share of side slip removed per step |
| `tip_resistance` | 0.65 | 1 never tips over in a bend |
| `brake` | 14 m/s² | |
| `handbrake_brake` | 7 m/s² | on the back wheels |
| `coast_brake`, `parked_brake` | 1.5, 6 m/s² | no key held, nobody inside |
| `reverse_speed`, `reverse_share` | 9 m/s, 0.7 | top speed and share of `acceleration` in reverse |
| `steer_rate` | 160° per second | |
| `steer_grip_share`, `steer_spare` | 1.15, 3° | full steering at speed asks for this share of the grip, plus this angle |
| `spin_from`, `spin_up_to` | 3 m/s, 3.2 rad/s | the handbrake push works above this speed, and up to this turning rate |
| `air_level`, `air_turn_damping`, `air_tilt` | 6, 1, 3 | levelling, slowing the tumble, tilt by keys, all per kilogram |
| `water_drag` | 1.2 | share of speed lost per second in water |
| `crash_from`, `crash_damage` | 3 m/s, 25 hp | smallest crash that hurts, health per m/s above it |
| `landing_from` | 8 m/s | smallest landing on the wheels that hurts, health per m/s above it is `crash_damage`. Above 0 and not below `crash_from` |
| `break_speed` | 4 m/s | slowest speed that breaks things |
| `break_most_loss`, `break_damage` | 0.4, 10 hp | most speed lost in one hit by breaking things, health per part |

**`FollowCameraData`** gets one new field, `settles_behind` (bool, `false` on foot, `true` in a car), and `sprint_view_angle` is renamed `rush_view_angle`. The new `drive_camera.tres`:

`distance` 6 · `side_offset` 0 · `pivot_height` 1.6 · `height_rate` 12 · `return_rate` 3 · `hide_distance` 2.2 · `min_pitch` -45 · `max_pitch` 20 · `start_pitch` -10 · `mouse_degrees_per_pixel` 0.1 · `invert_y` false · `drift_delay` 1 · `drift_speed` 220 · `view_angle` 70 · `rush_view_angle` 82 · `view_angle_rate` 4

**`CarSoundData`** (new, one file `car_sounds.tres`, with `validate()`). Sounds may be empty, numbers may not.

| Field | Value | Meaning |
|---|---|---|
| `tyre_loop`, `wind_loop`, `light_hit`, `heavy_hit`, `wood_break`, `metal_hit` | `AudioStream` | empty means silent |
| `fade_rate`, `full_within` | 200 dB/s, 8 m | how fast loops get louder or quieter, how near a car is at full loudness |
| `engine_coast_db`, `engine_gas_db` | -12, -6 | loudness without and with gas |
| `engine_fade` | 0.3 s | fading out when you get out |
| `tyre_db` | -8 | while sliding |
| `wind_from`, `wind_full`, `wind_db` | 10 m/s, 40 m/s, -10 | silent below the first, this loud at the second |
| `hit_from`, `hit_full`, `hit_quiet_db`, `hit_loud_db` | 1 m/s, 12 m/s, -20, 0 | loudness of a crash by its strength |
| `heavy_from` | 8 m/s | from here the heavy hit plays |

**Live, never saved**: `Car` (kind, health, driven or not, controls), `BreakablePart` (standing or broken, time it broke).

**Relationships**: one `VehicleData` to many `Car`. One `CarFeelData` and one `CarSoundData` to all cars. One fence has 5 `BreakablePart`, one lamp has 1. `PlayerProgress` is unchanged and only its distance goes up.

### State changes

- **Car**: asleep → awake (hit, or taken) → driven → awake (left) → asleep (under 0.15 m/s and 0.15 rad/s for 0.5 seconds, with nobody inside). A driven car may never sleep (`can_sleep` off), and taking a car wakes it.
- **Driven car**: driving → recovering (see Recovery) → driving.
- **Breakable part**: standing → broken → standing.

### How a car moves

All of this runs in `Car._physics_process()`, in this order. A sleeping car returns at once, because any force would wake it.

**The body**: `mass` from the data, centre of mass (0, 0.35, 0), own damping replaced by 0 linear and 0.5 angular, `continuous_cd` on, 8 contacts reported, friction 0.25, bounce 0.15. Layer `vehicles`, mask `world`, `vehicles`, `thin_props`. The mask leaves out `people`, so a hero never stops a car. The hero's own mask pushes them out of its way.

| Car | Lower box, middle | Cabin box, middle |
|---|---|---|
| Sedan | 1.95 × 0.7 × 4.75 at (0, 0.68, 0) | 1.5 × 0.4 × 1.9 at (0, 1.2, 0.35) |
| Sports | 1.95 × 0.7 × 4.5 at (0, 0.65, 0) | 1.3 × 0.35 × 1.7 at (0, 1.15, 0.3) |

The lower box starts 0.3 m above the ground, so kerbs pass under it.

1. **Springs.** A ray per wheel at x ±0.80, z -1.37 and 1.43, starting 0.6 m up and going 0.68 m down along the car, against `world` and `vehicles`, without the car itself. Wheel radius 0.3, spring length 0.3. Ignore a surface that leans more than about 72° from the car's up. With `k = mass / 4 × (2π × spring_rate)²` and `c = 2 × spring_damping × √(k × mass / 4)`, the push is `k × squeeze − c × speed along the spring`, from 0 to 4 times the wheel's share of the weight. `squeeze = 0.6 − distance to the hit + g / (2π × spring_rate)²`, kept from 0 to 0.5 m. The last part (about 5 cm) is the sag at rest, so a still car stands with its origin on the ground. The push goes along the car's up, at the place the ray hit.
2. **Steering.** `limit` is `max_steer`, and above 1 m/s the smaller of that and `atan(wheelbase × normal_grip × grip × steer_grip_share / v²) + steer_spare` (wheelbase 2.8 m), so full steering at speed asks for what the tyres can give. `slide = atan2(speed to the car's right, |v|)`. The goal is `input × limit − slide_help × slide`, kept within `± max_steer`. The help counts only above 3 m/s and without the handbrake. Left is positive, so a car that slides to its right steers right. The front wheels move toward the goal at `steer_rate`.
3. **Side grip.** Each wheel on the ground pushes against its own sideways speed: `mass / 4 × sideways speed / step time × grip_firmness`, at most `grip × normal_grip × mass / 4 × load` (load is the spring push compared to the resting one, 0 to 1.5). With the handbrake the back wheels use `handbrake_grip` instead of `grip`.
4. **Engine and brakes**. Each wheel on the ground pushes with `mass / 4 × a` along its own direction, so all four drive. For `a` with gas: `acceleration × (1 − (v / (1.02 × top_speed))⁵)`. S brakes above 0.5 m/s and reverses below it. W brakes while rolling backwards, and with W and S together the brake wins. With neither key `coast_brake` slows the car, with nobody inside `parked_brake`. Both, and the handbrake, fade to 0 with the last 1 m/s so the car does not jerk. The handbrake replaces all of this on the back wheels.
5. **Where forces act.** Grip and engine push where the ray hit, moved along the car's up by `tip_resistance` of the way to the height of the centre of mass. That keeps hard corners from rolling the car.
6. **Handbrake push.** With the handbrake held, 2 or more wheels down, `v` above `spin_from` and turning slower than `spin_up_to`, add a turning force of `steering input × mass × handbrake_spin` around the car's up.
7. **Air.** With no wheel down and somebody inside, add a turning force toward upright (`air_level`), slow the tumble (`air_turn_damping`), and tilt by the keys (`air_tilt`): W nose down, S nose up, A and D roll.
8. **Water.** While the car's origin is below the water level, push back with `water_drag × mass × velocity`.

**Lean** is only for the eye: `CarLook` turns the painted body of the model, never the physics body or the wheels, by `body_lean × sideways acceleration / normal_grip` to the outside, and by half as much forward and back, eased at 8 per second.

**Wheels**: the model has a mesh per front wheel and one for both back wheels, and their own origins are at the middle of the car. `CarLook` moves each out of the model and under a new node of the `Car` at the wheel's middle, keeping its place. They roll by `v / 0.3` and stop turning at the back with the handbrake. Front ones steer, and all follow their spring (the back pair takes the average).

**Rear lights**: the `TailLights` surface gets its own copy of the material per car, half as bright as in the model so you see it light up, and glows while braking or on the handbrake.

### Getting in and out, until feature 8

`CarSwap` listens for `enter_car` while the mouse is captured.
- **In**: `CarFleet.nearest_car()` measures from the hero to the car's outline (the lower box), at most 4 m and 2 m up or down. Then: `player.set_in_car(true)` hides the hero, takes them off all layers and stops their physics. The driver gets the car, the camera follows it with `drive_camera.tres`, and `starter_blocks.follow(car)`.
- **Out**: the car gets no controls and brakes by itself. The hero is placed 1.7 m to the left of the car's middle, measured along the flat direction the car faces, so it also works for a car on its side. A ray from 2 m above the car's middle height down finds the ground on `world`, and they stand 0.02 m above it. With no ground there, use the height of the car's origin. Then `set_in_car(false)`, and camera and street name go back to them.
- No check for walls and no animation. That is feature 8.
- `mouse_capture.captured_changed` now goes to `CarSwap.set_control()`, which gives the keys to the hero or to the driver, never both.
- `CarSwap.setup()` can fail (no progress, a broken data file). Then the hero still gets the keys, and F does nothing.
- In a car, `too_close_changed` hides the car (shadow only) instead of the hero.
- As on foot, the keys do nothing while the flying debug camera is the current one.

New input actions: `enter_car` F · `car_gas` W · `car_brake` S · `car_left` A · `car_right` D · `car_handbrake` Space · `car_look_back` right mouse button.

### Parked cars

The district tool no longer places car scenes. It saves one `Marker3D` per car under `Cars`, tilted as today, with the id in the metadata `car_id`. `StarterBlocks.get_car_spots()` returns them, and `CarFleet` makes the cars from `GameData`, 0.02 m above the spot. Run `tools/make_district.sh` after the change.

### Camera changes

- `follow(target, data, facing_yaw)` swaps the target and the numbers, then snaps. If the old target was hidden for being too close, it sends `too_close_changed(false)` before the swap. `setup()` calls it.
- `set_rush(amount)` replaces `set_sprinting()`: 0 is `view_angle`, 1 is `rush_view_angle`. On foot `main` sends 1 while sprinting. In a car `CarSwap` sends speed divided by top speed, every frame.
- With `settles_behind` on: the tilt returns to `start_pitch` together with the drift, and the camera also turns when the target moves toward it (on foot it does not, above 120°). For angles over 90° use at least half the drift speed, otherwise it would hang at exactly 180°.
- `set_drift(enabled)`: `CarSwap` turns the drift off while the car rolls backwards faster than 0.5 m/s.
- `set_look_back(enabled)` turns the picture by 180° at once and flattens the tilt to `start_pitch`. The stored direction does not change.

### Recovery

`CarRecovery` watches the driven car only.

| Trouble | Noticed when | What happens |
|---|---|---|
| Flipped or hanging | fewer than 2 wheels down, or tilted so far that the y of its up is below 0.3 (wheels at a wall), and slower than 1 m/s for 2 seconds | the body freezes (kinematic), and over 0.6 seconds turns upright, keeps its direction and moves to 0.3 m above the ground under it (a ray on `world`), then it is let go, standing still |
| No room for that | a box 2.1 × 1.5 × 4.9 m, turned like the car, with its middle 1.15 m above the end place, touches `world`, `vehicles` or `thin_props`. The car itself is left out. Also when the ground under its middle is over 0.3 m higher than under its wheels, because it would lie on its belly | placed on the nearest street |
| Stuck in water | in water, gas or brake held, moved under 2 m in 4 seconds | placed on the nearest street |
| Fell out | below y = -20 | `push_error`, placed on the nearest street |

`RoadFinder.spots_near(point, yaw)` gives up to 8 places, nearest first: points every 4 m along the named streets, at least 4 m inside `edge`, facing along the street in the direction closest to `yaw`. For each, recovery measures the ground with a ray from y = 30 on `world`, checks for room with the same box, and puts the car 0.3 m above the ground at the first free one, standing still. If none has room it tries again a second later. After any placement call `reset_physics_interpolation()` and send `placed(facing_yaw)`, so the camera snaps.

`CarDamage` ignores crashes for 0.5 seconds after every recovery and placement.

A car left on its roof stays there until someone gets in.

### Breaking things

A new physics layer 6, `breakable`, is added to `project.godot`, `PhysicsLayers` and `design.md`. Parts keep their old layer, so the hero and the camera notice no difference: fence panels get `world` + `breakable` (33), lamps `thin_props` + `breakable` (40).

- `GardenFence` makes one `BreakablePart` per panel in place of its single body. `street_lamp.tscn` turns its `Post` into one.
- `CarBumper` runs when the car is awake and at `break_speed` or faster. It tests a box 2.0 × 0.6 × 4.8 m, middle 0.75 m up, moved ahead by 1/60 of a second of travel, against `breakable` only. For each part it calls `part.knock(velocity)` and slows the car by the part's `toughness` (fence 2500 N·s, lamp 3500 N·s) divided by mass, together at most `break_most_loss` of its speed in one hit. Each costs `break_damage`. A hit goes on until the car has moved its own length (4.75 m) without breaking anything more. While it goes on, `break_speed` is lower by the same share (2.4 m/s), so the next panel does not stop a car that the first one slowed down.
- `knock()` turns the part's shape off, sends `broken`, and throws a `LoosePiece` with the car's velocity plus 2 m/s up and some spin. The fence hides that panel and the post at its +Z end (scale 0 in the `MultiMesh`), and the piece looks like the panel. A lamp's piece takes the lamp's model.
- Loose pieces are on no layer and touch only `world`, so they never block anyone. They vanish after 20 seconds. At most 40 exist, and the oldest goes first.
- A broken part checks once per second whether it may stand again: broken for 20 seconds, over 80 m from the current camera, its middle outside the camera's view, and nothing from `vehicles` or `people` in its space.

### Crashes and health

`CarDamage` adds up the contact impulses in `_integrate_forces()` and divides by mass, which gives the change of speed in m/s (the strength).
- From 1 m/s: a sound, louder with strength (see `CarSoundData`). At most one per 0.15 seconds, unless a harder one follows: that one is told at once, with its sparks.
- From `crash_from`: sparks at the contact, for landings too.
- Health lost is `(strength − limit) × crash_damage`, never below 0 and down to 0 health. `limit` is `landing_from` for a landing and `crash_from` for everything else.
- A step is a **landing** when both are true: the added up push points mostly up (the y of its direction is at least 0.7), and the car stands more or less upright (`global_basis.y.y` at least 0.5, so tilted up to 60°). These two are constants in `CarDamage`. It holds for any car, driven or not, and on anything it lands on, another car's roof too. The car underneath is pushed down, so it takes a normal crash.
- So a fall on the roof or the side, a wall and a tree hurt from `crash_from`, as before. When a car lands and hits a wall in the same step, the direction of the added up push decides.
- A landing changes only the health. Its sound and sparks follow the strength like any crash.
- Any car can be hurt, parked ones too.
- Smoke comes from the front of the car: `SMOKE_LIGHT` below half, `SMOKE_DARK` below a quarter.

### Effects and sound

- New `Palette` colors: `SMOKE_LIGHT` D9D4CC · `SMOKE_DARK` 3A3734 · `DUST` B79F78 · `SPARK` FFC860 · `SKID_MARK` 2B2826 · `TAIL_GLOW` FF5A3C.
- Puffs and sparks are `CPUParticles3D` (on the graphics card every new source froze the game for a moment) drawing small low poly balls, no pictures. At most 24 per emitter, and tyre, dust and spark emitters are off on sleeping cars. Smoke from damage goes on, also on a parked car.
- **Sliding** means a back wheel on the ground moves sideways faster than 3 m/s, or the handbrake is held above 3 m/s.
- **Skid marks**: one `MultiMesh` of 600 flat strips, 0.2 m wide and up to 0.6 m long, 0.02 m above the surface, tilted with it. The newest replaces the oldest. A strip's birth time is stored with it, and the shader fades it out over 20 seconds, using a clock the script passes in. Only on hard ground.
- **Dust**: on soft ground above 8 m/s. `RoadFinder.is_hard(point)` is true within a street's half width plus its pavement, and inside parking, tram bed and pavement areas. Asked 10 times per second per awake car.
- **Engine**: five made up gears. With `r = speed / top speed × 5`, the pitch goes from low to high inside each gear (gears after the first start at 45% of the way). `CarSoundData` says how loud. Only a driven car has a running engine.
- **Sounds needed**: engine loop (one or two), tyre loop, wind loop, light hit, heavy hit, wood breaking, metal hit. CC0 only, checked file by file, as `.ogg`, each under 2 MB. All play on the bus `Effects`, in 3D, except wind. `tests/test_assets.gd` must also ask for a row per `.ogg` and `.wav`.
- When no good CC0 recording turns up for one of them, leave that sound out, say so, and do not use another licence.

### API surface

There is no network. These are the public calls and signals.

| Call | Inputs | Output | Errors |
|---|---|---|---|
| `Car.setup(data, world)` | `VehicleData`, `CarWorld` (`CarFeelData`, `CarSoundData`, `RoadFinder` or `null`, water level) | `bool` | broken data: `push_error`, `false`, the car stays asleep |
| `Car.set_driven(driven)`, `.set_controls(gas, steer, handbrake)` | bool; float -1 to 1, float -1 to 1, bool | | out of range is clamped |
| `Car.forward_speed()`, `.speed_ratio()`, `.get_health()`, `.is_in_water()` | none | float m/s, 0 to 1, float, bool | none |
| `Car.place_at(place)` | `Transform3D` | stands still there, also in the middle of a turn upright | not finite: `push_error`, nothing changes |
| `Car.set_shadow_only(enabled)` | bool | | |
| `Car.crashed(strength, place)`, `.health_changed(health)`, `.placed(facing_yaw)` signals | | | |
| `CarFleet.setup(game_data, spots, roads, water_level)` | | `bool` | unknown id: logged by `GameData`, that car is left out |
| `CarFleet.nearest_car(point, reach)` | `Vector3`, float | `Car` or `null` | none |
| `CarDriver.setup(progress, view)`, `.take(car)`, `.leave()`, `.set_control(enabled)` | `PlayerProgress`, `Camera3D`; `Car` | | `null`: `push_error` |
| `CarSwap.setup(player, camera, fleet, driver, blocks)`, `.set_control(enabled)`, `.take(car)` | | `bool` from `setup()` | `null`: `push_error`, `false`, F does nothing |
| `Player.set_in_car(enabled)` | bool | | |
| `FollowCamera.follow(target, data, facing_yaw)` | | `bool` | as `setup()` today |
| `FollowCamera.set_rush(amount)`, `.set_drift(enabled)`, `.set_look_back(enabled)` | | | |
| `StarterBlocks.get_car_spots()`, `.get_road_finder()`, `.get_water_level()` | none | `Array[CarSpot]`, `RoadFinder`, float | missing `car_id`: `push_error`, left out |
| `RoadFinder.new(plan)`, `.spots_near(point, yaw)`, `.is_hard(point)` | | `Array[Transform3D]` (height 0), bool | none |
| `BreakablePart.knock(velocity)`, signals `broken(velocity)`, `mended()` | `Vector3` | | already broken: does nothing |

### Value sourcing

| Action | Value | Source |
|---|---|---|
| Make cars | which and where | markers in the built district, from `plan.tres` |
| Drive | every per car number | its `VehicleData` |
| Drive | every shared number | `car_feel.tres`, set on `car_fleet.tscn` and handed to each car |
| Sound | sounds and loudness | the engine from `VehicleData`, all others from `car_sounds.tres`, also set on `car_fleet.tscn` |
| Drive | gravity | `RigidBody3D.get_gravity()` |
| Slide | slide angle | sideways speed against forward speed of the body, 0 below 3 m/s |
| Water | the level | `GroundHeight.WATER_LEVEL` (-4). Move the constant there from `tools/district_river.gd`, because builds leave `tools/` out. No ground inside the edge lies lower except the river bed |
| Water | "trying" | `car_gas` or `car_brake` held, read from the car's controls |
| Recovery | where streets are | `StreetPlan` through `RoadFinder` |
| Recovery | direction | the car's flat -Z. When it points straight up or down, the last flat one |
| Breaking | who looks from where | `get_viewport().get_camera_3d()` |
| Crash | strength | contact impulses ÷ mass |
| Crash | landing or not | direction of the added up contact impulses, and the car's own up |
| Distance | metres | flat speed × step time while driven, added in steps of 10 m, and the rest on leaving when it is above 0 |
| Camera | widening | `Car.speed_ratio()` |
| Swap | control on or off | `mouse_capture.captured_changed` |
| Skid marks | age | seconds counted by `SkidMarks` itself |

### Key invariants

- Nothing moves a car by its position, except `place_at()` and the turn upright, both with the body frozen or reset.
- Definition files are never changed while playing.
- At most one car is driven, and hero and car never listen to the keys at the same time.
- Every feel number is in a `.tres`. Shapes, layers and box sizes may be constants.
- `shared/cars/` knows no feature. It gets roads and water through `setup()`.
- Health stays from 0 to `max_health` and never changes handling.

### Failure cases

- **Broken car file**: `GameData` leaves it out, and its spots stay empty.
- **Broken feel or sound file**: no car is made, F does nothing, walking works.
- **Mouse freed or window left while driving**: controls go to zero, so the car coasts to a stop.
- **Getting in a car on its roof**: allowed, recovery turns it over after 2 seconds.
- **Getting out at speed**: allowed, the hero stands still beside where the car was.
- **Getting out next to a wall**: the hero may end up in it. Known gap until feature 8.

### Security model

A single player game with no accounts, network or personal data. Nothing to protect here.

### How to measure

| Criterion | Where and how |
|---|---|
| AC-3 | Zakopiańska northbound from (111.7, 130), yaw -17.7°, standing still, full gas for 340 m |
| AC-4 | flat floor, start at 10 m/s, gas held so the speed stays within 1 km/h, full steering. Radius is speed ÷ turning rate, averaged from 0.5 to 2 seconds |
| AC-5 | flat floor, start at 17 m/s, no gas, full steering and handbrake for 0.75 seconds. Measure the change of direction, then full gas, no steering, and the slide angle 1 second later |
| AC-9 | the mound at (38, 118), from (38, 150) heading north, full gas. Two seconds after touching down all four wheels are down and the car's up is within 25° of straight up |
| AC-18 | a new `tests/support/car_pilot.gd` follows the line of `automatic_car.gd` through `set_controls()`, at 14 m/s and 6 m/s in bends. Each lap has its own world with the full `CarFleet`. No contacts after the first second and no `broken` signal. The old test car and its test go away |
| AC-20 | `FrameMeter` gets `--measure-drive=zakopianska` (from the AC-3 place, full gas) and `--measure-drive=wilgi` (from (1.5, 20), yaw 0, full gas, every 3 seconds a 0.75 second handbrake turn, left and right in turn). It also prints the slowest frame, to find freezes. It places the first car, calls `CarSwap.take()`, and sends the controls itself |

### Critical test scenarios

Feel tests use a flat floor and fixed steps, count physics steps and not seconds, and set the controls through `set_controls()`.
- Happy path: walk to a car, F, drive 50 m, F, walk again; HUD place, camera target and distance are right, verifies **AC-1**, **AC-3**, **AC-16**
- Both cars: straight line, full turn, handbrake turn, equal speed shove, verifies **AC-3** to **AC-6**
- 12 cars asleep after 2 seconds, on slopes too, one is hit at 54 km/h and moves over 2 m while its neighbour sleeps on, verifies **AC-2**
- On its side, on its roof, on its roof between two walls, hanging on a block, and no health lost by standing up, verifies **AC-7**
- Out of the river at three places with both cars, blocked by a wall in the water, and below -20, verifies **AC-8**
- Three jumps per car over the big mound, verifies **AC-9**
- Fence and lamp at 11, 29, 50 and 90 km/h, a tree at 50, and the hidden edge at 150, verifies **AC-10**
- A part does not come back with a car in its place, while looked at, or at 79 m, verifies **AC-11**
- Wall at 18, 54 and 108 km/h: health falls by the formula, stops at 0, top speed stays the same, verifies **AC-12**
- Landings: both cars jump the big mound at 65, 88 and 105 km/h from (38, 150) and lose nothing. Dropped level from 6 m they lose `(strength − landing_from) × crash_damage`, and dropped on the roof from 7 m `(strength − crash_from) × crash_damage`. Hard landings are still told, verifies **AC-12**
- Camera: swing back, reversing, a 180° turn, look back, verifies **AC-13**
- Hero beside a rolling car is pushed and stays on the floor, verifies **AC-17**
- `car_pilot.gd` drives the real sedan around the loop both ways, verifies **AC-18**
- One broken fixture per new rule in the data files, verifies **AC-19**
- By eye and ear in the game: engine, tyres, wind, smoke, marks, dust, lights, wheels, verifies **AC-14**, **AC-15**

## Build plan

Ordered Skateboard style: after step 2 you can already drive, and every later step makes that more fun. Play after each one.

1. Add the new `VehicleData` fields, `CarFeelData`, the input actions and the sedan as a real car: body, springs, steering, grip, engine, handbrake. Update the car fixtures in `tests/fixtures/data/vehicles/` and `test_game_data.gd` (it expects the old top speed). Prove it with the flat floor tests, satisfies **AC-3**, **AC-4**, **AC-5**, **AC-19**
2. Turn the parked cars into markers and real cars, add `CarFleet`, `CarDriver`, `CarSwap` and the driving camera, and rebuild the district, satisfies **AC-1**, **AC-2**, **AC-13**, **AC-16**, **AC-17**, **AC-18**
3. Add the sports car, then rolling and steering wheels, lean and rear lights. Tune both by playing, satisfies **AC-3**, **AC-5**, **AC-6**, **AC-15**
4. Add `RoadFinder`, water drag, air levelling and recovery, satisfies **AC-7**, **AC-8**, **AC-9**
5. Add the `breakable` layer, fences and lamps that fall over, and their return, satisfies **AC-10**, **AC-11**
6. Add crashes, health, sparks, damage smoke and `CarSoundData` with empty sounds, satisfies **AC-12**, **AC-19**
7. Find the CC0 sounds, add the bus, engine, tyres, wind and hits, satisfies **AC-12**, **AC-14**
8. Add tyre smoke, skid marks and dust, satisfies **AC-15**
9. Update `design.md` (car sizes, layer 6, colors), extend `FrameMeter`, then check speed in the exported build, satisfies **AC-20**
10. Make landings hurt less: add `landing_from` to `CarFeelData` with its rules in `validate()`, set it in `car_feel.tres`, and tell landings apart in `CarDamage`. Keep one problem per missing number, which `test_car_data.gd` counts. `test_hard_landing_is_told` works out strengths from lost health with `crash_from`, so make it read `crashed` instead. Add the landing tests and a step to `verify.md`, satisfies **AC-12**, **AC-19**

## Consequences

**Positive**:
- Every part of the feel is a number you can change while you play test.
- Traffic, police and car theft reuse the same car, and a third car is one data file plus one scene.
- Mistakes cost speed and a fence, never the fun.
- Normal jumps no longer wear the car down, and a really hard landing still costs something.

**Negative / tradeoffs**:
- We own the car physics, about 200 to 300 lines that nobody else maintains. Odd behaviour is ours to find.
- It is a big feature. Breaking things, sound and effects are about half of it.
- Tests prove numbers, not fun. Expect to tune by hand after steps 2 and 3.
- The swap has no safety checks until feature 8.
- A hard landing below 8 m/s throws sparks but costs nothing, so sparks no longer always mean damage.
- 12 real cars cost more than 12 fixed ones once many are awake. Traffic needs a cheaper car for far away.

**Neutral**:
- Top speeds drop from 137 and 187 km/h to 110 and 150.
- These tests change with this feature: `test_district_places.gd` and `test_district_edge.gd` (old parked car scenes), `test_district_drive.gd`, `test_models.gd`, `test_follow_camera.gd` and `test_feel_data.gd` (renamed camera parts), `test_physics_layers.gd`, `test_assets.gd`.
- The project gets its first sounds and its first sound bus.

## Follow-up

- [ ] Feature 8 replaces `main/car_swap.gd`: safe exit place, no exit into walls, and `cars_stolen`.
- [ ] Feature 9 needs cheaper cars for traffic: joined meshes (12 drawing jobs per car today) and simple movement when far away.
- [ ] Features 11 and 12: cars hurting people, and what happens at 0 health.
- [ ] Feature 19: a volume setting for the `Effects` bus.
- [ ] Watch for the warning "Jolt Physics job system exceeded the maximum number of jobs". It showed up now and then in the sped up test runs, without any visible harm. Check whether the real game prints it.

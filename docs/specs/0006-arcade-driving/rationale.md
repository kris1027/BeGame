# 0006. Arcade driving: rationale

The decision record behind [index.md](index.md). `/develop` builds from `index.md` and can skip this file.

## Context

Driving is what players will do the most, and the plan says it plainly: if driving is not fun here, more content will not fix it. So the choice is less about code and more about how much control you keep over the feel.

The streets set hard limits. Do Wilgi is 6 m wide with fences 5.4 m from its middle, and it must not get wider. Only Zakopiańska has room for speed, about 415 m of it inside the map. A car must turn in 7 to 8 m at town speed, slide on purpose rather than by accident, and forgive a driver whose keys are only on or off.

The same car is needed again soon: getting in and out, traffic, thefts and police chases all build on it. Whatever is chosen has to be crashed into, shoved, slept and woken in numbers. You are new to games, so behaviour must be easy to see, test and change through a data file.

## Options considered

### Option 1: Our own wheels on a physics body

A `RigidBody3D` with a ray per wheel. Springs, grip, engine and handbrake are our own short formulas.

**Pros**:
- `grip` and `handbrake_grip` in the data file do exactly what they say.
- Real crashes, tumbling and shoving come from the physics engine.
- Rules like "a little help catching a slide" fit in naturally.

**Cons**:
- 200 to 300 lines of physics that we own and must test.
- Springs and grip can shake or tip when the numbers are bad.

### Option 2: Godot's ready made vehicle

`VehicleBody3D` with four `VehicleWheel3D`, as in the automatic test car.

**Pros**:
- Least code, documented, already drives the loop in a test.
- Springs and wheels that move come for free.

**Cons**:
- One friction number per wheel. Sliding on purpose without spinning takes a lot of fighting.
- Its front is +Z, while all our models face -Z.
- When it misbehaves, the reason is inside the engine.

### Option 3: A sliding ball with a car on top

A ball does the physics, and the car model follows it. Common in kart games.

**Pros**:
- Very smooth, very little code, cannot tip over.

**Cons**:
- Crashes, pushing cars and landing on a roof all have to be faked.
- Two cars of different weight barely differ.

## Rationale

You asked for grip with slides on demand, real crashes, cars that shove each other and two cars that feel different. Option 3 fails on crashes and shoving. Option 2 can do them, but its one friction number is exactly where the wanted feel lives. Option 1 costs more code, and that cost was checked before choosing: a rough car of about 180 lines did speed, turns, handbrake, river, fences and sleeping in one sitting.

Fun is not proven by that. The numbers are a good start, and the build plan puts you behind the wheel after its second step.

### Choices you made

| Question | Your choice |
|---|---|
| Handling | grips, slides on demand, some help catching a slide |
| Way in until feature 8 | F swaps hero and car, within 4 m |
| Cars | all 12 parked ones, about 110 and 150 km/h, heavy and calm against light and wild |
| Crashes | bounce, sound, sparks and wear. Smoke only, no slower car, no explosion |
| Flipped | turns itself back |
| River | drags, back to the street when stuck |
| Air | levels itself, small nudges |
| Breaking | garden fences and lamps, back when you are far away |
| Camera | swings behind, mouse can look, hold to look back |
| Screen | nothing new |
| Effects | tyre smoke, skid marks, dust, brake lights |
| Sound | CC0 recordings |
| Hero | solid, no harm |
| Stats | distance driven |

## Evidence: the rough test

A throwaway copy of the project, Godot 4.8 with Jolt at 120 steps per second, 2026-12-25. Straight lines and river ran on the shipped district, turns and walls on a flat floor.

| Test | Sedan | Sports |
|---|---|---|
| 0 to 100 km/h | 5.3 s, 81 m | 2.8 s, 40 m |
| Speed after 340 m | 112 km/h | 153 km/h |
| Braking from there | 35 m | 52 m |
| Turn radius at 36, 54, 79, 104 km/h | 7.5, 16, 34, 57 m | 6.4, 13, 28, 49 m |
| Handbrake 0.75 s at 43, 61, 90 km/h | 71, 77, 79° | 106, 114, 117° |
| Same without the handbrake push | 45, 51, 52° | 62, 71, 74° |
| Longest time in the air over a mound | 1.9 s | 1.7 s |
| Fence at 29, 50, 90 km/h leaves | 19, 42, 83 km/h | 17, 40, 81 km/h |
| Fence at 11 km/h | stops the car | stops the car |

- **River**: both cars drove out at three places in under 4 seconds, with the drag.
- **Walls**, change of speed in one step for the sedan: 3.6 m/s at 18 km/h, 16.7 at 54, 34.4 at 108. At 60° to the wall 4.4 at 54 and 9.1 at 108.
- **Landings** from the mounds: up to 2.8 m/s, which is why damage starts at 3. The finished cars land harder, see [Landings](#landings-2026-12-29).
- **Shove**: a sports car at 54 km/h moved a sleeping sedan 4.4 m. The next car, 6 m away, slept on.
- **Sleep**: 12 cars on flat ground slept after about half a second of standing still. They need `sleeping = true` from our side, because the spring forces keep a body awake.
- **Cost**: the script of 12 awake cars took about 0.17 ms per physics step on the M1 Pro.
- **Flipping**: dropped on its side the sedan fell back on its wheels. On its roof it stayed, so recovery is needed.

- **Standing up again**: let go 2.6 m up, a car hit the ground hard enough to count as a crash (5.5 m/s). Let go 0.3 m up it landed softly (0.75 m/s) on all four wheels, so that is the rule.
- **Hero in the way**: at 7, 18, 43 and 90 km/h the car pushed the hero ahead of its nose. They stayed on the floor and never ended up inside or under it.
- **Sleep while driven**: a car on its roof did not fall asleep within 6 seconds. Sleep is still forbidden while driving, because recovery would stop working if it did.

**Not tested**: placing on a street, lamps, sleeping on sloped drives, the camera in motion, air tilt by keys, and anything you hear. In the fence test the break was a stand in without loose pieces.

**Sound leads**: a quick search found CC0 engine, tyre and crash candidates on OpenGameArt, among them the SuperTuxKart sound effects and a pack called "some sounds". Neither the files nor their licences were opened. Several popular engine and tyre loops there are CC BY and must not be used.

## Landings (2026-12-29)

The rough test said jumps are free. In the finished game they were not. In 72 jumps over the big mound (both cars, 65 to 105 km/h, four starting lines) nearly every one cost 2 to 130 health, from hits of 3 to 7 m/s. One checked by hand at about 88 km/h had a hit near 16 m/s and cost the sports car 462 of 700. That does not fit "fast, slidey and forgiving".

| Option | Normal jump | A 16 m/s landing | Why (not) |
|---|---|---|---|
| **1. Landings hurt from 8 m/s (chosen)** | free | 200 | Jumps are free as planned, and the heavy crash sound also starts at 8 |
| 2. A quarter of the damage | up to about 30 | about 80 | Many jumps still wear the car down |
| 3. Always free on the wheels | free | free | Simplest, but a huge fall means nothing |
| Today | 2 to 130 | 325 | |

Raising `crash_from` for everything was left out, because walls would get softer too.

The chosen rule was tried in a throwaway script on 30 jumps and 18 drops and crashes:

| Test | Health lost before | With the rule |
|---|---|---|
| Mound at 43 to 105 km/h, both cars, hardest hit 7.6 m/s | 0 to 154 | 0 |
| Level drop from 6 m | 208 | 83 |
| Sedan dropped level from 10 m | 309 | 184 |
| On the roof, on the side, from 7 m | 227 to 238 | the same |
| Wall at 18, 54, 108 km/h | 62 to 791 | the same |

In the jumps the push pointed up with a y of at least 0.79, and the car's own up was at least 0.64. Against a wall the push had a y of -0.07. After a fall on the roof the car's up was -1.0, on the side 0.01. The limits, 0.7 for the push and 0.5 for the car, sit in between.

## After the review (2026-12-29)

- **One hit, not one step**: the limit on what breaking costs counted per physics step. At an angle a car breaks one panel after the other, so the losses added up: 56 to 60% at 30° and 20 to 30 km/h, and at 60° and 16 km/h the second panel stopped it. Now all panels of one hit share the limit.
- **Smoke on hard ground only**: AC-15 first asked for smoke from every slide, and dust on grass on top. The game shows dust instead of smoke on soft ground. This was settled while fixing findings of an earlier review and is written down here afterwards.
- **Distance**: turning a car upright no longer counts as driving.

## Cross check

Another model read the draft on 2026-12-25 and found 11 gaps. All were closed with your approval: an optional engine sound, a soft landing after recovery, no sleep while driven, a speed check that drives, a test pilot for the real car, an exact room check, a home for sounds and loudness (`CarSoundData`), written out formulas, a table on how to measure, a limit on what breaking costs, and the loose ends of the swap.

# 0005. Starter city blocks: rationale

The decision record behind [index.md](index.md). `/develop` builds from `index.md` and can skip this file.

## Context

The hero can walk, but only on a sample street 170 m long that leads nowhere. Driving comes next and will be what players do most, so it needs a place with slow and fast parts, corners, room to slide and a way to go round and round. If the streets are bad, car handling gets tuned against the wrong thing.

Some forces were settled earlier. The setting is the real ulica Do Wilgi, streets keep their true width of 6 m, and Zakopiańska carries the speed. Physics runs 120 times per second, the hero cannot climb a step above about 0.12 m, and any garden fence can be jumped, so fences cannot close the map. Everything is flat color and simple shapes, and one file stays under 10 MB.

You asked for gentle slopes instead of flat ground. That touches everything that stands on the ground, so placing things by hand would mean hundreds of heights to keep right. Traffic, people and police will later need to know where the streets are, not only what they look like.

## Options considered

### Option 1: One plan file and a street tool

A file lists each street's points and width, the ground's height lines and what stands where. A tool works out the shapes and saves a finished scene, as the building tool does.

**Pros**:
- Any angle and any bend, so the real slanted plan survives.
- Slopes, kerbs, fences and houses always agree, because they ask the same height code.
- The street lines are ready for traffic.

**Cons**:
- The most code of the three, and you own it.
- No dragging things around in the editor.

### Option 2: Ready pieces on a grid

Straight, corner and crossing tiles snapped together with Godot's `GridMap`.

**Pros**:
- Quick to understand and quick to change by hand.
- Many games are built this way, and free road pieces exist.

**Cons**:
- Right angles only, while Zakopiańska crosses at about 18 degrees.
- Sloped ground needs a sloped copy of every piece.

### Option 3: Boxes placed by hand

Continue the way the sample street was made.

**Pros**:
- No new tool, and everything is visible in the editor.

**Cons**:
- Bends and slanted junctions come out rough, with overlaps that flicker.
- On a slope each of about 300 objects needs its own height, again after every change.

## Rationale

The slanted plan and the slopes decide it. Both rule out the grid, and the slopes make hand placing a constant chore. The street tool also fits what the project already does: a small settings file in, a finished scene out, a test that keeps both in step. The cost is real, so a rough version was built and tested before choosing. It came to about 400 lines and did the hard part, which lowers the risk a lot.

The street plan follows from the map. Do Wilgi, Cegielniana, Ciesielska and Zakopiańska nearly close a loop on their own, and only two short joins over the tram had to be invented. One quiet block alone has no room for speed. The river side with a bridge is closer to feature 16.

You chose no credit line for the street layout. It is recorded as a follow up, because the question comes back if the game is ever published.

### Choices you made

| Question | Your answer | Also offered |
|---|---|---|
| Street plan | The real loop, opened up | One quiet block, loop plus river side |
| Zakopiańska | Road and tram | Road only, or with a stop and shops |
| Open space | Meadow, parking lot and park, all three | any of them |
| Map edge | Things that belong there | Hidden wall only, send the player back |
| Building streets | A street tool | Pieces on a grid, boxes by hand |
| Ramps | Dirt mounds in the meadow | Roadworks plank ramp, tow truck |
| Ground | Gentle slopes (over the recommended flat ground) | Flat |
| Slope strength | 5 m, like in real life | 10 m |
| River | Shallow, you can wade | Back to the start, a fence |
| Buildings | About 6 more | Only the 5, 12 or more |
| Stairs | None yet | Solid steps with a hidden ramp, real climbing |
| Parked cars | About 12, off the road | Along the streets, only two |
| Grass strip | Open at both junctions | No gaps |
| Loop check | Automatic test car | A simple car to drive, leave it to feature 7 |
| Map source | Own plan, no credit line (over the recommended credit) | With credit, import the real data |
| North edge | A row of garages | Concrete fence, hedges |
| HUD | Only real things | Without street names, keep the samples |
| Start | On Do Wilgi, as today | Parking lot, meadow |
| Fences | On the street side | All around, hardly any |
| Data model | One plan file for everything | Streets and ground only |
| Plan checks | Refuse and explain | Only warn |

## Evidence

### What is really there

Read on 2026-12-24 from OpenStreetMap (streets, tram, river, floors) and a public height model with 25 m steps. The game uses our own rounded numbers.

- Do Wilgi runs south from Cegielniana, bends east and ends just before the tram tracks on the west side of Zakopiańska. Ciesielska ends the same way. Footpaths go on across.
- Zakopiańska has two lanes each way there, 60 to 70 km/h, and two tram tracks beside it.
- Do Wilgi lies at about 212 m, Zakopiańska at about 218 m, the river at about 208 m.
- The Wilga passes about 230 m west of Do Wilgi. The plan brings it to about 160 m.
- Blocks of 3 to 8 floors and towers of 12 floors stand around the loop, with family houses along Do Wilgi and Hoffmanowej.

### Tests with a rough version, Godot 4.8 on the M1 Pro

| Test | Result |
|---|---|
| Building the ground (680 × 750 m, 4 m squares) | 81,774 triangles in about 4.4 s without a window |
| Ground mesh file | 1.5 MB. Making the collision at load took 32 ms |
| Steepest street, measured on three streets of the loop | 5.6% |
| The real hero over generated kerbs, 10 spots, 12 directions, 3 speeds | with fences and trees removed, all 360 runs kept at least 95% speed and never left the floor. With them, 6 runs bumped into something |
| Test car clockwise, up to 13.8 m/s | whole loop in 8,808 steps, at most 1.36 m off its line, 3 s of computing |
| Test car counterclockwise | whole loop in 9,291 steps, at most 1.45 m off its line |
| Frame time at 1920 × 1080, vsync off, not an exported build | 4.8 ms at the start, 4.5 on Zakopiańska, 4.8 on Ciesielska. 398 to 571 draw commands |
| Existing test suite | 1,998 checks pass in 23 s, or in 3 s with `--fixed-fps 120` |

**What the tests caught**
- Rounding all corners by 5 m filled the grass strip of Zakopiańska with road, hence `rounds_corners`.
- Houses placed by position and angle ended up facing the wrong way and standing on the road, hence house rows.
- A garden fence reached into Ciesielska and stopped the test car, hence the plan checks.
- A 42 m block across the slope would have had a height difference of almost 2 m along its front, hence flat pads and turning it.

**Not tested**: the exact final plan. Some blocks moved after the test, and the new buildings, garages, edge, signs, sloped fences and trees by group are new. A separate script confirmed the distances between the final buildings, fences, streets and the river. After that the river end moved 12 m west, away from everything, so its dip does not reach the tram.

### Cross check

A second model read the draft on 2026-12-24 and found 14 gaps. You accepted a fix for each, now in `index.md`: no flat parking lot (its entry became a 28% ramp), the missing 12th car, ground cut exactly along the pads, exact spans for every edge piece with a concrete panel fence in the south east, the rounding and collision steps, no rewriting of unchanged files, the curve of the bends, fences and cars on drives, tram poles off the roads, exact test routes, a fuller fingerprint, and edge pieces the camera cannot enter. Its own check of counts and distances passed.

# 0005. Starter city blocks: the real loop around Do Wilgi, built from one plan file

**Date**: 2026-12-24
**Status**: Accepted

## Summary

The first playable district is the real loop of Do Wilgi, Cegielniana, Ciesielska and Zakopiańska, about 860 m around, with Deotymy and Hoffmanowej cutting through the middle. One plan file lists the streets, ground, houses, trees and cars, and a tool turns it into the finished district, the same way your building tool makes houses. The ground climbs 5 m from Do Wilgi to Zakopiańska like in real life, and the edge of the map is made of things that belong there: the Wilga river, a noise wall, garages and roadworks. An automatic test car drives the whole loop both ways, so you know the streets work before driving exists.

![A rough test of the district](tested-district.jpg)

_A rough version made with the method and most of the numbers below. Garages, roadworks, street signs, the hidden edge and the new buildings are missing from it, and a few blocks have moved since._

## Requirements

**User stories**:
- As the player, I want quiet streets and one fast road in a single loop, so that running and later driving never feels the same all the way round.
- As the player, I want open space with mounds, a park and a parking lot, so that I can mess around without a goal.
- As the player, I want the map to end at things that make sense, so that the world does not feel broken.
- As the game's builder, I want one plan file for the district, so that moving a street or a house never means fixing twenty other things.

**Acceptance criteria**:
- **AC-1**: The game opens in the new district, with the hero on Do Wilgi looking north. The sample street is gone from the project.
- **AC-2**: The streets in the plan table exist with their widths, rounded bends, kerbs and pavements. The hero can walk the outer loop and the inner loop without falling through or getting stuck.
- **AC-3**: The hero crosses the generated kerbs in 12 directions at walk, run and sprint speed, never under 95% speed and never leaving the floor, when nothing stands in the way.
- **AC-4**: A car sized test body with real physics drives the outer loop in both directions. It reaches the end, stays within 2 m of its line, and touches nothing with its body after the first second.
- **AC-5**: Zakopiańska has two lanes each way, a raised grass strip, two tram tracks with poles and wires on its west side, and lamps. The strip is open where Do Wilgi and Ciesielska join.
- **AC-6**: The ground is 5 m higher at Zakopiańska than at Do Wilgi, and no part of the loop is steeper than 7%. Buildings stand level, with no gap under them and no buried door.
- **AC-7**: The meadow has two dirt mounds the hero can run over. The parking lot can be reached from Hoffmanowej without crossing a kerb. The park has trees and room to run.
- **AC-8**: The hero can wade across the bed of the Wilga and climb back out on the near bank.
- **AC-9**: Nobody can leave the district on foot, by jumping, or from the roof of a parked car. The edges look like the river, the noise wall, the garages and roadworks barriers, with city behind them.
- **AC-10**: 11 buildings ship (the 5 we have and 6 new ones), and 61 stand in the district. No two neighbours in a row of houses are the same.
- **AC-11**: 12 parked cars stand off the road and are solid.
- **AC-12**: The HUD shows money and the name of the street you are on, and the name changes as you walk. Health, mission goal and subtitle stay hidden.
- **AC-13**: The tool refuses a broken plan. It names each problem, writes nothing and exits non zero. This covers bad values, and a building, fence or car that stands on a street or too close to something else.
- **AC-14**: Running the tool again on an unchanged plan changes no file. A test fails when the built district is older than its plan, the buildings or the tool.
- **AC-15**: In an exported build on the M1 Pro at 1920 × 1080 with vsync off, the start point and the middle of Zakopiańska each average 16.6 ms per frame or less. Goals, not a pass rule: 8 ms and under 700 draw commands (separate drawing jobs).

## Decision

**Chosen option**: Option 1: One plan file and a street tool

Describe the district in one `StreetPlan` file, and let a tool work out the road shapes flat on paper, lift them onto the ground height, and save one finished scene.

Smaller choices made here, with the runner up:
- **Buildings make the ground flat under them**, so no building needs a tall foundation. Runner up: longer foundations, which leave doors floating or buried on a slope.
- **Houses are listed in rows along a street**, not one by one. A row knows its street, so a house always faces it. Runner up: a position and an angle per house, which went wrong in the first test.
- **The hidden edge uses the layer `thin_props`**, which is solid but ignored by the camera. Runner up: `world`, which would pull the camera in at every edge.
- **The built files are checked by a fingerprint** (a short code worked out from the source files). Runner up: comparing every corner, which can differ slightly between Mac and Linux.

**Implementation skills**, all from `gamedev-skills/awesome-gamedev-agent-skills`: `godot-gdscript` (`.claude/skills/godot-gdscript/`) · `godot-nodes-scenes` (`.claude/skills/godot-nodes-scenes/`) · `godot-signals-groups` (`.claude/skills/godot-signals-groups/`) · `godot-resources` (`.claude/skills/godot-resources/`) · `godot-physics` (`.claude/skills/godot-physics/`) · `godot-3d-essentials` (`.claude/skills/godot-3d-essentials/`) · `godot-gdscript-headless-testing` (`.claude/skills/godot-gdscript-headless-testing/`)

## Rationale

Reasoning, options and test results: see [rationale.md](rationale.md).

## Feature design

All positions are metres as (x, z). North is -Z, east is +X. Do Wilgi runs along x = 0, as in the sample street. `ZX(z) = 207 - 0.319 × (z + 190)` gives the middle of Zakopiańska at any z.

### File layout

```
shared/streets/                     types and shape code, used by the district, the tool, the tests, later traffic
  street_plan.gd                    class StreetPlan: the whole plan, validate()
  street_data.gd                    class StreetData: one street, its smoothed line
  ground_data.gd, ground_profile.gd, ground_mound.gd    classes GroundData, GroundProfile, GroundMound
  ground_area.gd                    class GroundArea: parking lot, tram bed, grass strip, pavement
  house_row.gd, placed_building.gd, placed_car.gd, placed_sign.gd, tree_group.gd, edge_row.gd    one class each
  placed_thing.gd                   class PlacedThing: position and yaw, shared by the three placed_ types
  ground_height.gd                  class GroundHeight: height at any point
  flat_region.gd                    class FlatRegion: joining, growing, rounding and cutting flat shapes
  ground_builder.gd                 class GroundBuilder: the ground mesh
  plan_layout.gd                    class PlanLayout: where every building, fence, tree, lamp and car goes
  plan_parts.gd                     class PlanParts: broken values and unknown names, and the plan without them
  plan_checks.gd                    class PlanChecks: nothing on a street, nothing overlapping
  street_finder.gd                  class StreetFinder: which street a point is on
shared/props/                       garden_fence (moved), street_sign, parked_sedan, parked_sports
features/starter_blocks/
  starter_blocks.tscn, starter_blocks.gd    WorldLook, the built district, the street name signal
  plan.tres                         the plan
  built/district.tscn, ground_mesh.res, wires_mesh.res     made by the tool, never edited by hand
shared/look/ground.tres             matte material that takes its color from the mesh
tools/make_district.sh, make_district.gd, district_files.gd, district_builder.gd
tests/support/automatic_car.gd      the automatic car
```

Delete `features/sample_street/` once nothing uses it. Each script stays under 200 lines, so split further when one grows.

### Data model

All types are `Resource`. Each has `validate() -> PackedStringArray`, following `shared/data/` and reusing `DataRules`. Number fields default to a value that fails, so a forgotten one is noticed.

**StreetPlan** (one `plan.tres`)

| Field | Type | Rule |
|---|---|---|
| `streets` | Array[StreetData] | at least 1, ids unique |
| `corner_radius_m` | float | 0 to 15. Rounds kerbs where streets meet |
| `ground` | GroundData | required |
| `areas`, `house_rows`, `buildings`, `cars`, `signs`, `trees`, `edge_rows` | typed arrays | may be empty |
| `start`, `start_yaw` | Vector2, float degrees | inside `edge` |
| `edge` | PackedVector2Array | closed shape, at least 3 points |
| `district_name` | String | required |

**StreetData**

| Field | Type | Rule |
|---|---|---|
| `id` | StringName | required, `snake_case` |
| `display_name` | String | empty means the HUD never names it |
| `points` | PackedVector2Array | 2 or more, middle of the street |
| `width_m` | float | 3 to 15 |
| `bend_radius_m` | float | 0 to 60. How far before and after a corner the bend starts, cut to half of each neighbouring piece when it does not fit. The bend is a quadratic curve (it leaves along one street and arrives along the other, with the corner point as its pull) in 8 equal steps |
| `pavement_m` | float | 0 to 5, on both sides |
| `rounds_corners` | bool | whether it joins in the corner rounding |
| `centre_dashes` | bool | paints a dashed line |
| `lamp_spacing_m`, `lamp_offset_m` | float | 0 means no lamps. Offset is from the middle, positive is to the right of the point order |

**GroundData**: `profiles` (Array[GroundProfile], 2 or more, north to south, all with the same number of points), `river` (PackedVector2Array), `mounds` (Array[GroundMound]), `size` (Rect2 of the whole ground). **GroundProfile**: `z`, `points` as (x, height). **GroundMound**: `centre`, `radius_m`, `height_m`.

**GroundArea**: `kind` (`PARKING`, `TRAM_BED`, `GRASS_STRIP`, `PAVEMENT`), `points`.

**HouseRow**: `street` (id), `side` (`LEFT` or `RIGHT` of the point order), `first_m` (distance along the street to the middle of the first plot), `spacing_m`, `setback_m` (street middle to house front), `buildings` (building ids in order), `fence` (a `Palette.FENCES` name, empty for no fence and no drive), `cars` (Dictionary[int, StringName]: place in the row to car id, parked on the drive).

**PlacedBuilding**: `building`, `position` (middle of the front), `yaw` (at 0 the front faces -Z). **PlacedCar**: `car`, `position`, `yaw`. **PlacedSign**: `street`, `position`, `yaw`. **TreeGroup**: `area` (Rect2), `count`, `tree_seed`. **EdgeRow**: `kind` (`GARAGES`, `NOISE_WALL`, `PANEL_FENCE`, `ROADWORKS`), `from`, `to`, with the map on the right.

One plan has many of each. Building ids must exist in `shared/buildings/data/`. Car ids are `sedan` and `sports`, and stand for `shared/props/parked_<id>.tscn`.

**No state changes and no saved progress** in this feature.

### The plan

**Streets.** `corner_radius_m` is 5.

| `id` | Name | Points | Width | Bend | Pavement | Lamps: spacing, offset |
|---|---|---|---|---|---|---|
| `do_wilgi` | ul. Do Wilgi | (0, -100) (0, 40) (72, 42) (121.6, 62) | 6 | 30 | 2 | 25, -4.7 |
| `cegielniana` | ul. Cegielniana | (0, -100) (-13, -214) (-14, -300) | 6 | 8 | 2 | 25, 4.7 |
| `ciesielska` | ul. Ciesielska | (-13, -214) (191, -190) (202, -190) | 6 | 8 | 2 | 25, 4.7 |
| `deotymy` | ul. Deotymy | (0, -100) (64, -104) | 6 | 0 | 2 | 25, 4.7 |
| `hoffmanowej` | ul. Hoffmanowej | (71, -204) (64, -104) (72, 42) | 6 | 8 | 2 | 25, -4.7 |
| `parking_entry` | | (66, -43) (84, -43) | 6 | 0 | 0 | none |
| `zakopianska_south` | ul. Zakopiańska | (`ZX` - 5) from z = -330 to 240 | 7.3 | 0 | 0 | 32, -4.76 |
| `zakopianska_north` | ul. Zakopiańska | (`ZX` + 5) from z = 240 to -330 | 7.3 | 0 | 0 | none |
| `crossing_do_wilgi` | | (121.6, 62) (131.6, 62) | 9 | 0 | 0 | none |
| `crossing_ciesielska` | | (202, -190) (212, -190) | 9 | 0 | 0 | none |

`rounds_corners` is off for `zakopianska_north` and both crossings. Otherwise the 5 m rounding fills the 2.7 m grass strip with road (it did in the test). Only the two Zakopiańska streets have `centre_dashes`.

**Areas**, each a strip or box: parking lot (82, -56) to (122, -31) · tram bed 7.5 m wide around `ZX` - 16.5 · grass strip 2.7 m wide around `ZX` · pavement 2.6 m wide around `ZX` + 10.2. The strips run from z = -330 to 240.

**Ground.** Profiles at z = -420 and z = 330, each with points (-400, -2.5), (-140, -2.5), (-8, 0), (`ZX` - 21, 5), (420, 5). River: (-170, -420) (-170, -250) (-160, -100) (-150, -10) (-110, 40) (-60, 70) (-46, 100) (-20, 140) (20, 160) (40, 167). Mounds: (5, 92) radius 9 height 1.6, and (38, 118) radius 12 height 2.6. Size: x from -280 to 400, z from -420 to 330.

**House rows**

| Street, side | First, spacing, setback | Buildings in order | Fence | Cars |
|---|---|---|---|---|
| `do_wilgi`, left | 16.3, 17, 11 | kremowy, piaskowy, szalwiowy, parterowy, bezowy, slomkowy | `wood` | 1 sedan, 4 sports |
| `hoffmanowej`, right | 16.6, 17, 11 | slomkowy, bezowy, kremowy, parterowy, piaskowy | `green` | 2 sedan |
| `hoffmanowej`, right | 121, 17, 11 | szalwiowy, parterowy, kremowy, bezowy, slomkowy, piaskowy, kremowy | `grey` | 3 sedan |
| `cegielniana`, right | 18, 17, 11 | parterowy, szalwiowy, piaskowy, slomkowy, kremowy | `wood` | 0 sports |
| `ciesielska`, left | 84, 17, 11 | piaskowy, kremowy, bezowy, szalwiowy, parterowy, slomkowy, piaskowy | `green` | 1 sports, 5 sedan |
| `ciesielska`, right | 123, 46, 14 | `blok_zielony`, `blok_niski` | none | |

House names are short for `dom_<name>`. Places in a row count from 0.

**Free standing buildings** as x, z, yaw: `blok_niski` (80, -90, 90), (130, -92, 90), (-112, -26, -90), (42, 208, -90) · `blok_zielony` (108, -100, 90), (-18, -20, -90), (203, -286, -90) · `blok_dlugi` (-75, -42, 180), (70, 88, 90), (277, -300, 90), (116, 192, 90) · `wiezowiec` (45, -275, 180), (-60, -258, 180), (-110, -290, 180), (300, -60, 90), (-230, -60, -90), (262, -356, 180), (312, -378, 180), (5, 288, 0), (108, 290, 0), (-200, -330, 180) · `wiezowiec_niebieski` (105, -268, 180), (-105, -200, 180), (310, 40, 90), (320, -220, 90), (-220, 60, -90), (56, 268, 0), (212, -374, 180), (-140, -352, 180). The ten with z over 180, or with x over 200 and z under -280, stand behind the Zakopiańska roadworks. The two at (-200, -330) and (-140, -352) close the view along the river.

**New buildings** (`BuildingData`)

| `id` | Kind | Width | Floors | Wall | Roof or accent | Gable to street | Wear, seed |
|---|---|---|---|---|---|---|---|
| `dom_szalwiowy` | house | 10 | 2 | `sage` | `brown` | no | 0.3, 6 |
| `dom_slomkowy` | house | 12 | 1 | `straw` | `tile` | no | 0.35, 7 |
| `dom_bezowy` | house | 9 | 2 | `sandstone` | `old_tile` | yes | 0.3, 8 |
| `blok_zielony` | block | 42 | 5 | `panel_white` | `green` | | 0.3, 9 |
| `blok_dlugi` | block | 60 | 4 | `panel_cream` | `blue` | | 0.35, 10 |
| `wiezowiec_niebieski` | block | 30 | 11 | `panel_cream` | `blue` | | 0.25, 11 |

**Parking lot cars**: x = 87, 93, 99, 105, 111 at z = -52.5, yaw 0, taking turns sports and sedan from the west. With the 7 on drives that makes 12.

**Trees** (area, count, seed): park x -140 to -20, z -110 to -60, 45, 1 · south gardens x 24 to 42, z -88 to 24, 14, 2 · north gardens x 22 to 44, z -190 to -112, 10, 3 · north west x -145 to -30, z -235 to -120, 40, 4 · river side x -95 to -8, z 8 to 60, 25, 5 · far bank x -215 to -182, z -240 to -20, 30, 6.

**Signs**, the text facing the street they stand on: Do Wilgi (4.8, 4.5) yaw 0 and (76, 49.5) yaw 0 · Cegielniana (5, -108) yaw 180 · Ciesielska (-6, -219) yaw 90 and (183, -196) yaw -90 · Deotymy (8, -105.2) yaw 90 · Hoffmanowej (69.5, -96) yaw 0 · Zakopiańska (`ZX` - 9.5 at z = 52) yaw 0. The tool sets their height.

**Start**: (0, 8), yaw 0. **District name**: `Łagiewniki`.

**Edge**: (-175, -246) (-165, -99.6) (-154.7, -8.3) (-113.3, 43.7) (-63.4, 73.6) (-50.3, 102.5) (-23.4, 143.7) (18, 164.6) (38.3, 171.7) (78, 150) (112.8, 150) (239.2, -246).

### Ground height

`GroundHeight.height_at(x, z)` is the only source of height. In this order:
1. **Profiles**: between two profiles, blend each point's x and height by z, then find the two points around x. Between them blend by `0.5 t + 0.5 smoothstep(t)`, which softens the start and end of a slope.
2. **River**: within 45 m of its middle line, pull anything higher down to -2.5 (full at 10 m). Within 9 m, dig down 2 m more (full at 3.5 m).
3. **Mounds**: add `height × smoothstep(radius, 1.5, distance)`.
4. **Flat pads**: under each building (its walls plus 0.5 m) the height is the one from steps 1 to 3 at the middle of the front. Outside the pad it blends back over 5 m with the weight `w = smoothstep(5, 0, distance to the pad)`. Where several blends meet, their heights are averaged with the weights `w / (1 - w)`, and the result is mixed in by the largest `w`. That way there is never a jump. The parking lot gets no pad and follows the slope, because a flat lot would make its entry a 28% ramp.

The mesh reads heights at the corners of a 4 m grid and at every cut. Pad outlines are cuts too, so the ground is exactly flat under a building. Water is a flat strip 10 m wide at y = -4, about 0.5 m above the bed. It has no collision and does not slow the hero.

### Building the ground

1. **Lines to shapes**: smooth each street's bends, then widen it with `Geometry2D.offset_polyline()`.
2. **Join**: merge streets into regions (outer lines plus holes). For the ones with `rounds_corners`, grow by `corner_radius_m` and shrink again, which rounds the inner corners. Do this line by line: an outer line grows and then shrinks. A hole (a block between streets) is handled as a solid shape, so it shrinks and then grows. A hole may split or disappear.
3. **Layers**, highest first. Each one is cut out of everything below it, so nothing overlaps or flickers:

| Layer | Shape | Height above ground | Color |
|---|---|---|---|
| Road | all streets, and the parking lot joined in so its entry has no kerb | 0 | `ROAD` |
| Tram bed | area | 0 | `CONCRETE` |
| Kerb | road without the lot, grown by 0.2 | 0.11 | `KERB` |
| Pavement | streets grown by `pavement_m`, and pavement areas | 0.11 | `PAVEMENT` |
| Grass strip | area | 0.11 | `GRASS` |
| Garden drive | 2.5 m wide, from the pavement to the house front | 0.02 | `PAVEMENT` |
| Grass | all that is left | 0 | `GRASS` |

4. **Cut into 4 m squares**: for each square, `Geometry2D.intersect_polygons()` with the outer lines, then `clip_polygons()` with each hole. If a square ends up with a hole inside it, cut the square in half and try again, because Godot cannot split a shape with a hole into triangles. Split the pieces into triangles, and lift each corner to `height_at()` plus its layer's height. Add upright faces along every edge between two heights, facing the lower side.
5. **Paint** on top: lane dashes 0.12 × 4 m every 12 m at 0.02, and rails 0.1 m wide at 0.03. Tracks sit at `ZX` - 18.25 and - 14.75 with rails 0.72 m to each side. Paint is not part of the collision.

Result: one mesh with two surfaces, colored per corner: ground first, paint second. When the scene loads, it makes its own collision, a `ConcavePolygonShape3D` (a shape made of triangles) from the triangles of the ground surface only. `create_trimesh_shape()` would take the paint too, so do not use it. The body is on the layer `world`.

### Everything on the ground

- **Fences**: `garden_fence.tscn` moves to `shared/props/` and gains `post_heights` (7 numbers, set by the tool). Posts and panels step with the slope, and collision gets one box per panel. It no longer draws the drive, because the ground does. It stands 5.4 m from the street's middle, turned to the house's yaw - 90. The drive runs along the middle of its gap (local z = 1.43).
- **Lamps**: every `lamp_spacing_m` along a street, starting at half of it, turned to the street. Skipped on or within 1 m of a road surface, and on a garden drive.
- **Trees**: random points from the seed. A point is dropped when it is within 2 m of a road, pavement, tram bed, lot, building or fence, 10 m of the river's middle, 14 m of a mound's middle, or 5 m of another tree. After 20 tries per tree the group stops, which is not an error. Size 0.8 to 1.3 and leaf color also come from the seed.
- **Cars**: tilted to match the ground. On a drive, the car's middle is 7.3 m from the street's middle on the drive's middle line, nose to the house. It stands in the gate and stays clear of the door steps. `parked_sedan.tscn` and `parked_sports.tscn` take over the collision boxes from the sample street. Feature 7 replaces them.
- **Tram line**: poles 7 m high at `ZX` - 16.5, every 30 m from z = -330 to 240, skipped on or within 1 m of a road. Each has a 4 m arm across both tracks at 6.2 m. Two wires run the whole length above the tracks, 5.7 m above the ground. No collision on wires. Poles are on `thin_props`. No tram runs yet.
- **Repeated parts** (garages, noise wall, barriers, poles) are one `MultiMesh` (many copies drawn together) per kind and color.
- **Not in the district**: the passer by from the sample street. People come back with feature 10.

### The edge of the map

| Piece | From, to | Size and look |
|---|---|---|
| Wilga, west and south | along `edge` from (-175, -246) to (38.3, 171.7) | ends in a dark concrete culvert mouth (a pipe under the road) at (40, 167), 4 m wide and 2 m high |
| Concrete panel fence, south east | (38.3, 171.7) to (78, 150) | 2.5 m high, ribbed panels 2 m wide in `CONCRETE`, posts in `BASE` |
| Roadworks, Zakopiańska south | (78, 150) to (112.8, 150) | boards 2 m wide and 1 m high, `ROADWORKS_RED` and `TRIM` in turn |
| Noise wall, east | (112.8, 150) to (239.2, -246), along `ZX` + 14.3 | 4 m high, 4 m panels in `FENCES` green and `LEAVES` dark |
| Roadworks, Zakopiańska north | (203, -246) to (239.2, -246) | same boards |
| Garages, north | x -8 to 203 and x -158 to -20, fronts at z = -246 | each 3 m wide, 6 m deep, 2.6 m high, the last one cut to fit. Walls `CONCRETE`, doors in the three `FENCES` colors |
| Roadworks, Cegielniana | x -20 to -8 at z = -246 | same boards |

Each row is an `EdgeRow` in the plan, so its place is changed there. The river has none. From x = -175 to -158 the north side is the river bank itself, with trees behind it. Garages, noise wall, panel fence, boards and culvert get simple boxes on the layer `world`, so they stop the hero and the camera. Each piece steps down with the ground.

A hidden wall follows `edge`: one box per side, 0.5 m thick, from y = -8 to 25, on the layer `thin_props`. Streets, ground and towers go on behind it.

New `Palette` colors: `WATER` 4F6B66 and `ROADWORKS_RED` C8402F.

### API surface

There is no network. These are the public calls and signals.

| Call | Inputs | Output | Errors |
|---|---|---|---|
| `StreetPlan.validate()` and the same on every type | none | `PackedStringArray`, one line per problem | none |
| `PlanChecks.find_problems(plan, buildings)` | `StreetPlan`, Dictionary of id to `BuildingData` | `PackedStringArray` | none |
| `GroundHeight.new(ground, pads)`, `.height_at(x, z)` | ground data, flat pads | float | none |
| `GroundBuilder.build(plan, height, regions)` | plan, heights, flat shapes | `ArrayMesh` | none |
| `StreetFinder.new(plan)`, `.street_at(point)` | `Vector2` | `StreetData`, or `null` when none is near | none |
| `StarterBlocks.get_player_start()` | none | `Transform3D` | none |
| `StarterBlocks.follow(target)` | `Node3D` | starts reporting the place, sends the first one at once | `null`: `push_error`, reports nothing |
| `StarterBlocks.place_changed(place)` signal | String such as `Łagiewniki, ul. Do Wilgi` | | |
| `Hud.show_place(place)`, `Hud.hide_place()` | String | shows or hides the place line | more than 2 lines: `push_error`, as today |
| `tools/make_district.sh` | `--force`, optional | rebuilds `built/` | prints every problem, exits 1, writes nothing |

**HUD changes**: `show_mission(goal)` loses its place, and `hide_mission()` hides only the goal. The health bar starts hidden and appears with the first `set_health()`. `fill_hud()` and its sample values are deleted.

**Wiring in `main.gd`**: connect `starter_blocks.place_changed` to `hud.show_place`, then call `player.setup(camera, starter_blocks.get_player_start())` as today, then `starter_blocks.follow(player)`. Neither feature knows the other.

### Plan checks

Besides each type's own rules, `PlanChecks` refuses the plan when:
- a row, sign, building or car names something that does not exist, or a row runs past the end of its street
- a building's walls are under 5.5 m from a road, pavement or tram bed (a pad needs that room to blend), under 3.5 m from another building, or under 12 m from the river's middle
- a fence is under 0.15 m from a road or pavement
- a car, sign or the start point stands on a road. Cars may stand on the lot, and the start point is allowed on a street
- a neighbour in a row has the same building
- a street's slope is over 7%, measured every 2 m along its middle inside `edge`

- an edge row does not lie along one side of `edge` (0.5 m of play), or has the map on its left

A broken part is named and left out, and all others are still measured, so one run names every problem. Nothing can be measured while the ground, `edge`, the start, `corner_radius_m` or the street ids are broken. The plan above passes all of this. Behind the edge the same rules apply.

### Value sourcing

| Action | Value | Source |
|---|---|---|
| Build | street shapes, widths, names | `StreetData` |
| Build | any height | `GroundHeight.height_at()`, nothing else |
| Build | building size for pads and checks | `BuildingData.width_m`, and the depth of its kind from `HouseShape` and `BlockShape` (10 and 12) |
| Build | where a house stands and faces | its row: street line, `first_m + index × spacing_m`, `side`, `setback_m` |
| Build | drive position | the gap in the fence (`DRIVE_PANEL`) |
| Build | tree places, sizes, colors | generator seeded with the group's `tree_seed` |
| Build | fingerprint | SHA-256 of `plan.tres`, every script in `shared/streets/` and `shared/buildings/`, everything in `shared/props/`, the `make_district` and `district_*` tools, `palette.gd` and the files in `shared/buildings/data/`, without `.uid` files, in path order. Saved as metadata `source_hash` on the root of `district.tscn` |
| Start | place and direction | `start`, `start_yaw`, height plus 0.02 |
| HUD place | text | `district_name + ", " + display_name`. Only `district_name` when no street is near |
| HUD place | which street | nearest named street by distance to its road edge, at most 25 m away. It changes only when the new one is 3 m nearer than the current one, and is checked 4 times per second |
| HUD place | hero position | the `target` given to `follow()` |
| Tests | routes and spots | the list under Test routes |

### Key invariants

- `built/` is only written by the tool. The plan is the truth. When the saved fingerprint matches and all three files exist, the tool says so and writes nothing, because saving a scene again would give it new random ids. `--force` builds anyway.
- The game loads the finished scene and never runs the builder. Only the collision is made at load.
- No two ground layers overlap, and all neighbours share the same corner heights, so there are no gaps to fall through.
- The same plan always gives the same district. No randomness without a seed.
- `built/ground_mesh.res` stays under 5 MB (1.5 MB in the test).

### Failure cases

- **Broken plan**: every problem is printed, nothing is written, exit 1. The old district stays.
- **Built files missing or old**: the fingerprint test names the command to run.
- **Falling out of the world**: the hero returns to the start, as in spec 0004.
- **Two copies of the test suite at once** clash over a shared test file. Do not run them side by side unless each runs different files.

### Security model

A single player offline game. No accounts, no personal data, nothing written to disk while playing.

### Critical test scenarios

Run the suite with `--fixed-fps 120`: 3 s instead of 23 s today, with the same result. Add the flag to CI, `AGENTS.md` and `README.md`. Tests must still pass without it.

- Happy path: the test car drives the outer loop clockwise and counterclockwise, verifies **AC-4**, **AC-5**. Use a `VehicleBody3D` of 1200 kg with a 1.95 × 0.75 × 4.75 box and four wheels. Aim for 14 m/s on straights and 6 m/s in bends. A lap takes about 9,000 physics steps, 3 s of computing
- Walking: heroes cross kerbs at 11 spots in 12 directions at 3 speeds, on the ground alone without fences or trees, verifies **AC-3**. One hero follows each loop, verifies **AC-2**
- Heights: 5 m difference, 7% limit, no building corner more than 0.05 m off the finished ground. Measure with rays against the built mesh, not with `height_at()`, verifies **AC-6**
- River and mounds: a hero walks in and out of the river and over both mounds, verifies **AC-7**, **AC-8**
- Edge: heroes sprint and jump at every side of `edge` and from a car roof, and none gets out, verifies **AC-9**
- Counts, solid cars, no equal neighbours, verifies **AC-10**, **AC-11**
- HUD: the place follows a moving target and does not flicker at a corner. Health, goal and subtitle start hidden, verifies **AC-12**
- Failure case: one small broken plan per rule in `tests/fixtures/streets/`, each giving one clear problem and no files, verifies **AC-13**
- Fingerprint matches, and a second run changes nothing, verifies **AC-14**
- By eye with `/check verify`: the look of the edges, signs, start view, and frame time in the exported build at both places, verifies **AC-1**, **AC-5**, **AC-9**, **AC-15**

**Test routes**
- Car clockwise: (0, 0) (0, -100) (-13, -214) (191, -190) (202, -190) (121.6, 62) (72, 42) (0, 40) (0, -25). Counterclockwise: (0, -25) (0, 40) (72, 42) (131.6, 62) (212, -190) (191, -190) (-13, -214) (0, -100) (0, -25). It keeps 1.5 m right of these lines, and right on them east of x = 121, so along Zakopiańska and the last metres of Ciesielska before it. Corners are quadratic curves starting 9 m before and ending 9 m after, 30 m at (0, 40) like the street itself.
- Walking, outer loop: `do_wilgi`, `cegielniana`, `ciesielska`, `zakopianska_south`, along their middles. Inner loop: `do_wilgi`, `hoffmanowej`, `deotymy`.
- Kerb spots: (0, -60) (0, -25) (68, -40) (100, -200.5) (-7, -160) (30, -102) (6, 31), the junctions (1, -101) (71, 42) (-12.5, -213), and the tram crossing (108, 56.5). Stop each run 4.7 m from its spot.
- Rounding: one junction corner is checked for a curve, and the grass strip is checked to be grass between the crossings.
- Camera: with the hero's back to a garage, the noise wall and the panel fence, the camera stays outside.
- Frame time: the start, and Zakopiańska with `--measure-at=141.4,0,162`.

Existing tests that load the sample street move over: colors and sign text in `test_look.gd`, the camera near a house in `test_follow_camera.gd`, parked cars in `test_player_move.gd`, and the fence path in `test_player_jump.gd`. Keep the rules they check.

`main/frame_meter.gd` gains an optional `--measure-at=x,z,yaw` argument that places the hero there first. Without it, it measures at the start.

## Build plan

Skateboard order: after step 4 you can walk the new streets, and each later step makes the place better.

1. [x] Add the plan types with `validate()`, `GroundHeight` and their tests, satisfies **AC-6**, **AC-13**
2. [x] Add `FlatRegion` and `GroundBuilder`: road, kerb, pavement, areas, grass and paint, satisfies **AC-2**, **AC-5**
3. [x] Add `tools/make_district.sh` with the fingerprint, and `plan.tres` with streets, areas and ground, satisfies **AC-13**, **AC-14**
4. [x] Add `StarterBlocks`, show it from `main` in place of the sample street, and test kerbs and both walking loops, satisfies **AC-1**, **AC-2**, **AC-3**
5. [x] Add the test car and drive the loop both ways, satisfies **AC-4**
6. [x] Make the 6 new buildings. Add `PlanLayout`, house rows, pads, fences that follow the slope, drives and `PlanChecks`, satisfies **AC-6**, **AC-10**, **AC-13**
7. [x] Add the river water, mounds, trees, lamps, signs and parked cars, satisfies **AC-7**, **AC-8**, **AC-11**
8. [x] Add the tram line, noise wall, garages, roadworks, culvert and the hidden wall, satisfies **AC-5**, **AC-9**
9. [x] Add `StreetFinder`, `follow()` and the HUD changes, satisfies **AC-12**
10. [x] Move the old tests, delete `features/sample_street/`, and run the car and kerb tests again on the full district, satisfies **AC-1**, **AC-3**, **AC-4**
11. [x] Update `design.md` (Zakopiańska sizes, slopes, edges, new colors), `README.md` and `AGENTS.md` commands. Measure the exported build at both places, satisfies **AC-15**

## Consequences

**Positive**:
- Moving a street or a house is one changed number and one command. Slopes, kerbs and fences follow.
- Feature 9 can read the same street lines for traffic, and feature 16 can grow the plan instead of starting over.
- Mistakes in the plan are caught by the tool, not by a player stuck in a fence.
- The streets are proven for cars before feature 7, so handling can be tuned without doubting the road.

**Negative / tradeoffs**:
- The street tool is a good amount of code that you own, more than the building tool.
- You cannot drag a house in the Godot editor. You change the plan and run the tool.
- Every change to the plan rewrites a mesh of about 1.5 MB in git.
- The two joins to Zakopiańska are made up. In real life both streets stop before the tram.
- Shops, the tram stop and a running tram are not here yet, so Zakopiańska is a little bare.
- Parked cars cannot be used, and the tram never comes. Players may try both.

**Neutral**:
- The west side of Do Wilgi now has a block and the park, like in real life, in place of the sample houses.
- Front door steps stay without collision, and the hero still cannot climb steps higher than about 0.12 m.
- `shared/props/` is a new folder.

## Follow-up

- [ ] Before any public release, look again at crediting OpenStreetMap. The plan is our own rounded version, but its street layout was read from there, and you chose no credit line for now. The deferred feature Public release already has licence checks.
- [ ] Feature 7 replaces the parked car props and can reuse the loop from the test car.
- [ ] Feature 9 reads the streets in `StreetPlan`. It will need lanes and turning rules on top.
- [ ] Feature 16: shops with Polish signs on Zakopiańska, a tram stop with a shelter, a running tram, the river side toward Trasa Łagiewnicka, and loading in parts.
- [ ] Spec 0004 asked whether real stairs are needed. Answer: not in this feature.

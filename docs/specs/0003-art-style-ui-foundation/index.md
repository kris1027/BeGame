# 0003. Art style and UI foundation: golden afternoon on ulica Do Wilgi with bare outlined text

**Date**: 2026-12-23
**Status**: Accepted

## Summary

BeGame takes place in the real Kraków, squeezed to be fun to drive, and starts on ulica Do Wilgi and the area around it in Łagiewniki: family houses with gardens, blocks of flats, colorful towers and the Wilga river, in warm late afternoon light. People, cars, trees and lamps come from free CC0 (public domain) models by one maker, Quaternius. No free pack has Polish houses and blocks, so a small tool builds them from short settings files. Text on screen is plain cream lettering with a dark outline, and signs in the world are Polish while missions and menus are English. This feature delivers a written style guide (`design.md`), a sample street you can fly around, and a sample HUD (the text shown while you play).

![The look you approved](approved-look.jpg)

_A rough test with the models, sizes, positions and sun from this spec. The final trees come from a pack, and the buildings are also a little worn._

## Requirements

**User stories**:
- As the player, I want the first view to feel like ulica Do Wilgi, so that the game has its own place and not a generic city.
- As the game's builder, I want one written set of colors, sizes, light and text rules, so that every later feature looks like the same game.
- As the game's builder, I want to add a house or a block by writing one small file, so that the city can grow without modelling by hand.
- As a friend playing the game, I want text I can read over any wall, in English, so that I can follow the missions.

**Acceptance criteria**:
- **AC-1**: `design.md` at the repository root covers world colors, model scale, street sizes, lighting, wear, screen text, the HUD layout, language and asset rules, with the values in this spec.
- **AC-2**: Starting the game opens the sample street: the hero, one passer by, a sedan, a sports car, family houses behind garden fences, the low block, the towers behind, trees, street lamps and a street name sign, in the light set below.
- **AC-3**: One `BuildingData` file plus one run of `tools/make_buildings.sh` gives a finished building scene, either a family house or a block with 3 to 12 floors. The mesh has at most 2 surfaces (parts drawn separately) and a simple collision box. No code changes.
- **AC-4**: The tool refuses a broken building file: it names the file and the problem, writes nothing for that building, still builds the others, and exits non zero.
- **AC-5**: Five buildings ship: `dom_kremowy`, `dom_piaskowy`, `dom_parterowy`, `blok_niski` and `wiezowiec`. A test fails if a built one (mesh, collision box or file ids) does not match its settings file, or if either one exists without the other.
- **AC-6**: Running the tool twice on unchanged files changes no file at all, and rebuilding a changed building keeps its file ids, so nothing that uses it breaks.
- **AC-7**: Models use metres, stand on the ground and face -Z. The sedan is 4.7 to 5.0 m long, the sports car 4.4 to 4.7 m, and the hero 1.8 to 1.95 m tall. `GameData` still loads both cars with no problems, now with the real models.
- **AC-8**: The HUD shows the real money from `PlayerProgress` as złoty with grouped thousands (`1 250 zł`) and updates when it changes. It also shows a health bar, mission goal, place name and subtitle, each in its place in the layout below.
- **AC-9**: All game text uses the project theme and Roboto Condensed. No HUD text is under 24 pixels at 1920 × 1080, and the font has every Polish letter.
- **AC-10**: At 1280 × 720, 1920 × 1080, 2560 × 1080 and 1280 × 800 the HUD stays in its corners, no HUD element overlaps another, and the longest allowed subtitle (2 lines) stays on screen.
- **AC-11**: In debug builds F4 switches a free flying camera on and off. Release builds do not contain it and show the fixed view.
- **AC-12**: In an exported build on the M1 Pro at 1920 × 1080 with vsync off, the street averages 16.6 ms per frame or less (60 frames per second) from the fixed view. Goals, not a pass rule: 8 ms and under 600 draw commands (separate drawing jobs).
- **AC-13**: Every `.glb` and `.ttf` under `assets/` has a row in `ASSETS.md` with its page link and licence, and its folder holds the licence text. Models are CC0. Only fonts may use the Open Font License (OFL). A test fails when a file has no row.

## Decision

**Chosen option**: Option 1: Quaternius models plus our own building tool

Use CC0 Quaternius models for people, cars, trees and lamps, build Polish houses and blocks with a tool that turns settings files into joined models, and style all screen text from one Godot theme. *(basis: your answers; spec 0001 asset rules; tests run on the real files on 2026-12-23)*

**Implementation skills**, all from `gamedev-skills/awesome-gamedev-agent-skills`: `godot-3d-essentials` (`.claude/skills/godot-3d-essentials/`) · `godot-ui-control` (`.claude/skills/godot-ui-control/`) · `godot-resources` (`.claude/skills/godot-resources/`) · `godot-gdscript` (`.claude/skills/godot-gdscript/`) · `godot-nodes-scenes` (`.claude/skills/godot-nodes-scenes/`) · `godot-signals-groups` (`.claude/skills/godot-signals-groups/`) · `godot-gdscript-headless-testing` (`.claude/skills/godot-gdscript-headless-testing/`) · `camera-systems` (`.claude/skills/camera-systems/`)

## Rationale

Reasoning and options: see [rationale.md](rationale.md).

## Feature design

### File layout

```
design.md                          the style guide
assets/quaternius/                 .glb models and LICENSE.txt (CC0 text)
assets/fonts/roboto_condensed/     RobotoCondensed.ttf and OFL.txt
shared/look/palette.gd             class Palette: every named color
shared/look/world_look.tscn        sky, light, haze and sun, reused by every outdoor scene
shared/look/building_wall.tres, building_glass.tres
shared/look/game_theme.tres        fonts, sizes, text colors
shared/buildings/building_data.gd      class BuildingData
shared/buildings/building_builder.gd   class BuildingBuilder: settings in, mesh out. Joins the boxes and picks the shape
shared/buildings/building_shape.gd     class BuildingShape: what every kind of building must describe
shared/buildings/building_surface.gd   class BuildingSurface: collects faces into one mesh surface
shared/buildings/house_shape.gd, block_shape.gd, building_wear.gd    one job each, all under 200 lines
shared/buildings/data/<id>.tres        one settings file per building
shared/buildings/built/<id>.tscn, <id>_mesh.res    made by the tool, never edited by hand
shared/models/                     hero, passer_by, sedan, sports, street_lamp, tree (.tscn)
features/sample_street/            sample_street.tscn, sample_street.gd, garden_fence.tscn, garden_fence.gd
features/hud/                      hud.tscn, hud.gd, money_text.gd
main/frame_meter.gd                speed check, only with --measure
debug/fly_camera.tscn, fly_camera.gd
tools/make_buildings.sh, make_buildings.gd, building_files.gd, flat_look_import.gd
```

### Data model sketch

**BuildingData** (`Resource`, one `.tres` per building, read only by the tool and the tests)

| Field | Type | Rule |
|---|---|---|
| `id` | StringName | required, `snake_case`. The tool also checks that it equals the file name, which makes it unique |
| `kind` | enum `HOUSE`, `BLOCK` | which shape to build |
| `width_m` | float | house 8.0 to 14.0, block 20.0 to 60.0 |
| `floors` | int | house 1 to 2, block 3 to 12, ground floor included |
| `wall` | StringName | a name in `Palette.WALLS` |
| `roof` | StringName | a name in `Palette.ROOFS`, required for a house, empty for a block |
| `gable_to_street` | bool | house only: the pointed end faces the street |
| `accent` | StringName | a name in `Palette.ACCENTS`, required for a block, empty for a house |
| `wear` | float | 0.0 to 1.0, default -1 |
| `wear_seed` | int | 0 or more, default -1. The same number always gives the same patches |

`validate() -> PackedStringArray` follows the pattern in `shared/data/` and reuses `DataRules` where it fits. Sizes default to 0 and the wear fields to -1, so a forgotten number fails.

**Built building**: `Node3D` root at the middle of the front wall on the ground, front facing -Z. Children: `Walls` (`MeshInstance3D`) and `Body` (`StaticBody3D` with one `BoxShape3D` over the walls).

**The five shipped buildings**

| `id` | Kind | Width | Floors | Wall | Roof or accent | Gable to street | Wear, seed |
|---|---|---|---|---|---|---|---|
| `dom_kremowy` | house | 10.0 | 2 | `cream` | `tile` | no | 0.25, 1 |
| `dom_piaskowy` | house | 9.0 | 2 | `apricot` | `slate` | yes | 0.35, 2 |
| `dom_parterowy` | house | 11.0 | 1 | `light_grey` | `old_tile` | yes | 0.35, 3 |
| `blok_niski` | block | 42.0 | 4 | `panel_cream` | `orange` | | 0.35, 4 |
| `wiezowiec` | block | 30.0 | 12 | `panel_white` | `green` | | 0.25, 5 |

### Colors (`Palette`)

| Group | Names and values |
|---|---|
| `WALLS` | `cream` E6D2A8 · `apricot` D9B48A · `light_grey` DFE0D6 · `sandstone` C9B9A0 · `straw` D7C36C · `sage` B9C4A5 · `panel_cream` E8DCC0 · `panel_white` DFE3DA |
| `ROOFS` | `tile` 8A4634 · `old_tile` 7D3F31 · `slate` 5B5F62 · `brown` 5F4A3C |
| `ACCENTS` | `orange` C98F5A · `green` 6F9E6A · `blue` 6B93B5 |
| `FENCES` | `green` 5D6B52 · `wood` 6B4A35 · `grey` 8A8F92. Posts B9A88F |
| `LEAVES` | `summer` 5F7D3A · `light` 76893C · `dark` 4F6F3C |
| Single colors | `TRIM` F1ECE0 · `GLASS` 34434F · `DOOR` 6B4430 · `BASE` 7D7770 · `CONCRETE` 8A857C · `CHIMNEY` 9D5B45 · `EXPOSED_BRICK` 9D5B45 · `BARE_PANEL` 9A968C · `BLIND` 8D8A80 · `GRASS` 7F9152 · `ROAD` 5A5652 · `PAVEMENT` A99D8B · `KERB` C9BDA8 · `METAL` 8D9296 · `STREET_SIGN` 1D4E89 with letters F7EFDC · `HERO_HOODIE` 2F4A7A |
| Screen | `TEXT` FFF6E3 · `MONEY` F2C14E · `DANGER` C8402F · `OUTLINE` 14120F at 90% · `HEALTH_BACK` 000000 at 50% |

No image textures on world surfaces. Color is flat, and shape does the rest. Color never carries meaning alone.

### Building shapes (metres)

Walls are flat boxes. Openings are not cut out, they are thin boxes laid on the wall. "Front" is how far a part's face stands out. The back has the same windows as the front, but no door, steps or balconies. Blocks have the accent strip on the back too. Balcony rails have side pieces that reach the wall. The two side walls are plain.

**Every window**: glass front 0.09, with a `TRIM` frame 0.12 wider on each side (front 0.07), one upright bar 0.07 wide (front 0.12), and a `TRIM` sill 0.3 wider than the glass and 0.08 high, 0.14 below it (front 0.19).

**Family house**, 10 deep, 3 equal columns

| Part | Size | Placed | Front | Color |
|---|---|---|---|---|
| Walls | `width_m` × (0.6 + 2.9 × `floors`) | from the ground | 0 | `wall` |
| Base | 0.6 high, all around | from the ground | 0.03 | `BASE` |
| Gable ends | triangle, height 0.42 × its base | on the wall top | 0 | `wall` |
| Roof | two slabs 0.22 thick along the gable slopes | 0.7 past the eaves, 0.5 past each gable | | `roof` |
| Window glass | 1.35 × 1.35 | centre 1.55 above the floor. Floor `n` (from 0) is at 0.6 + 2.9 × `n` | above | `GLASS` |
| Attic window | 1.1 × 1.2 | centre 1.5 above the wall top, only with `gable_to_street` | above | `GLASS` |
| Door frame, door | 1.3 × 2.3, 1.05 × 2.1 | middle column, centres 1.7 and 1.62 up | 0.09, 0.13 | `TRIM`, `DOOR` |
| Steps, porch roof | 2.0 × 0.5, 2.2 × 0.15 | centres 0.25 and 2.95 up | 1.3, 1.35 | `CONCRETE`, `roof` |
| Balcony, two floor houses | window 1.5 × 1.9, slab 3.0 × 0.15, rail 3.0 × 0.9 | upper middle column. Slab 1.2 and rail 0.65 below the window centre | slab 1.2, rail 1.21 | `CONCRETE`, `DOOR` |
| Chimney | 0.6 × 0.6, top 0.8 above the ridge | reaches down into the roof (at least 1.6 high, up to 3.2 on the shipped houses) so it never floats, 22% of the width to the side, 1 behind the middle | | `CHIMNEY` |

**Block**, 12 deep, flat roof, `floor(width_m / 10)` equal stair sections

| Part | Size | Placed | Front | Color |
|---|---|---|---|---|
| Walls | `width_m` × (1.6 + 2.8 × `floors`) | from the ground | 0 | `wall` |
| Base | 1.1 high, all around | from the ground | 0.03 | `BASE` |
| Roof edge | 0.35 high, 0.15 past every side | centred at the wall top | 0.15 | `CONCRETE` |
| Accent strip | 3.2 wide, from the base to the top | middle of each section | 0.06 | `accent` |
| Window glass | 1.3 × 1.35 | 36% of the section width left and right of its middle, centre 2.65 + 2.8 × `n` up | above | `GLASS` |
| Balcony, every floor but the ground | window 2.0 × 1.9, slab 3.0 × 0.14, rail 3.0 × 0.95 | middle of the section, window centre 0.1 lower than the others. Slab 1.25 and rail 0.72 below the normal window centre | slab 1.35, rail 1.36 | `TRIM`, wall 15% darker |
| Entrance | 1.6 × 2.3 | ground floor, middle of each section, centre 1.25 up | 0.14 | `DOOR` |

- **Wear**, from `wear` and `wear_seed`, front wall only: `round(wear × 12)` flat patches for a house, `round(wear × 30)` for a block, with 5 to 7 uneven corners, 0.4 to 1.4 across both ways, 2 cm in front of the wall. `EXPOSED_BRICK` on houses, `BARE_PANEL` on blocks. They avoid every other part: try 20 spots, then skip that patch. Each window except the attic one has a `wear × 0.4` chance of a roller blind (`BLIND`) covering the top 30% to 100% of its glass, front 0.14.
- **Mesh**: surface 0 is everything matte, colored per vertex (corner point) with `building_wall.tres` (`vertex_color_use_as_albedo` and `vertex_color_is_srgb` on, roughness 1). Surface 1 is glass with `building_glass.tres` (the same, roughness 0.25). Leave out texture coordinates and tangents.
- **Collision box**: the walls only, so porches and balconies do not catch cars. [Spec 0004](../0004-walking-camera/index.md) adds a second body that only the camera notices.

### Models and scale

| Scene | Source file (Poly Pizza id) | Changes in the scene |
|---|---|---|
| `hero.tscn` | Hoodie Character (`gKLBoRsyKe`) | turned 180°, purple hoodie recolored to `HERO_HOODIE`. It wears shorts |
| `passer_by.tscn` | Animated Woman (`nIItLV9nxS`) | turned 180° |
| `sedan.tscn` | Car (`Cz6yDaUcM9`) | turned 180°, scaled 1.15, gives 4.85 m |
| `sports.tscn` | Sports Car (`OyqKvX9xNh`) | turned 180°, scaled 1.15, gives 4.56 m |
| `street_lamp.tscn` | Street Light (`nFwrlcLvM5`) | turned 180°, 5.6 m tall. It gives no light in the afternoon |
| `tree.tscn` | Tree (`i4QMw4L64D`) | leaves recolored from `Palette.LEAVES` through an `@export` name, 5.6 m tall, scaled 0.8 to 1.3 where placed |

- The files face +Z and the project faces -Z, so the root stays unturned and unscaled, and a child `Model` node carries the turn and scale. Do not edit the `.glb` files.
- Recolor with a surface override in the scene, not in the shared material.
- `tools/flat_look_import.gd` is an `EditorScenePostImport` script (runs when Godot imports a model). It sets every material to roughness 1 and metallic 0, except `Windows` at roughness 0.25, and loops `Idle*`, `Walk` and `Run*` (not `Run_Shoot`).
- Animation names look like `CharacterArmature|Walk`. The hero plays `Idle_Neutral` and the passer by plays `Walk` on the spot.
- `sedan.tres` and `sports.tres` point to the new car scenes. Delete the two car files in `shared/data/placeholders/`. The gun boxes stay until feature 12 picks gun models.

### Street

A squeezed version of the real place, laid out by hand. No map data goes into the game. Houses are invented and carry no house numbers, because real people live there.

- Road 6 wide, pavement 2 each side and 0.11 high, with a kerb stripe 0.2 wide. The road runs along Z from +40 to -130. Grass reaches 200 from the middle.
- Garden plots are 17 long, with centres at z = 22, 5, -12, -29, -46, -63, -80, -97. House fronts stand at x = ±11.
- West side (-X), from +Z to -Z: `dom_parterowy`, `dom_kremowy`, `dom_piaskowy`, repeated for all eight plots.
- East side (+X): `dom_kremowy`, `dom_piaskowy`, `dom_parterowy` on the first three plots, then `blok_niski` in place of the next three (front at x = 14, centre z = -46), then `dom_kremowy` and `dom_piaskowy`.
- `wiezowiec` three times: (-45, 0, -78) turned 54° toward the street, (45, 0, -112) turned 36° the other way, and (-10, 0, -150) closing the view. All show their front to the street.
- **Garden fence** (`garden_fence.tscn`) at x = ±5.4 on every house plot: six posts 0.35 × 1.35 every 2.83, starting 8.5 toward +Z from the plot centre (the last plot in a row adds a seventh to close it), and panels 1.1 high between them. The third panel is left out for the drive, a strip 2.5 wide in `PAVEMENT` color from the pavement to the house. Panel colors take turns through `FENCES`. All posts are one `MultiMesh` (many copies drawn in one go) and all panels another. Each stretch has one collision box.
- One tree per house plot at x = ±7.8, 6 toward -Z from the plot centre. Five in front of the block at x = 8.2, from z = -29 every 8.5. Fourteen in a loose row at z = -134 to -140, from x = -32 every 5.
- Road, ground, pavements and tree trunks have simple collision, so feature 5 can walk here at once.

| Thing | Position | Facing |
|---|---|---|
| Hero | (0, 0, 8) | -Z |
| Passer by | (4.2, 0.11, 1) | -Z |
| Sedan | (1.9, 0, -5) | -Z |
| Sports car | (-1.9, 0, -17) | +Z |
| Lamps, east side only | x = 4.7, z = 0, -25, -50, -75, -100, on the pavement | arm over the road |
| Street sign `ul. Do Wilgi` | (4.8, 0, 4.5): post 2.8 high, plate 1.5 × 0.4 centred 2.55 up | +Z |
| Fixed camera | (0.9, 2.7, 14), 62° field of view | looks at (-0.4, 3.0, 0) |

Text on a sign is the one exception to "all text uses the theme", because the theme is for screen text. The sign is `STREET_SIGN` with a `Label3D` 2 cm in front (`font_size` 96, `pixel_size` 0.0029, `outline_size` 0). Godot text faces +Z.

### Light (`world_look.tscn`)

| Part | Value |
|---|---|
| Sun | color FFCF94, energy 1.9, rotation (-32°, -38°, 0°), shadows on to 120 m |
| Ambient light (no second sun) | source `Color`, 9FB0CC, energy 0.7 |
| Sky | `ProceduralSkyMaterial`: top 3F86C4, horizon F3D3A4, ground horizon E0C29A, ground bottom 8A7A6A |
| Picture | AgX tonemap (how bright light becomes screen color), exposure 1.55, saturation 1.3, contact shadows (SSAO) on |
| Haze | density 0.0015, color EDCFA6, sky affect 0.2 |
| Edges | MSAA 4x (smooth edges) in the project settings |

One fixed time of day. No other scene sets its own sun, sky or tonemap.

### Screen text and HUD

Base size 1920 × 1080. Project settings: `display/window/stretch/mode` = `canvas_items`, `display/window/stretch/aspect` = `expand`, `gui/theme/custom` = `res://shared/look/game_theme.tres`, `rendering/anti_aliasing/quality/msaa_3d` = `2` (4x).

| Theme type | Size | Color | Outline | Use |
|---|---|---|---|---|
| `Label` (default) | 28 | `TEXT` | 8 | anything else |
| `HudMoney` | 56 | `MONEY` | 12 | money |
| `HudMission` | 44 | `TEXT` | 12 | mission goal |
| `HudPlace` | 28 | `TEXT` | 10 | district and street |
| `HudSubtitle` | 40 | `TEXT` | 12 | spoken lines |
| `HudHealth` (`ProgressBar`) | 276 × 14 | `TEXT` on black at 50% | | health |

Font: Roboto Condensed at its default weight. No boxes behind text.

| Place, 48 pixels from the edges | Contents, top to bottom |
|---|---|
| Top right, right aligned | money, health bar, then room for wanted level (feature 13) and ammo (feature 12) |
| Top left | mission goal, then place name |
| Bottom left | 300 × 300 kept free for the minimap (feature 17) |
| Bottom middle | subtitle, at most 1100 wide and 2 lines, centred |

- 8 pixels between rows. Mission goal and place wrap at 900 wide, up to 2 lines, so they never reach the money.
- `HudHealth` has `show_percentage` off, or the text makes it taller.
- The HUD never catches the mouse (`mouse_filter` = ignore).
- Later menus use the same theme. Their screens and a text size setting belong to feature 19.
- The frame rate display moves from top left to bottom right, so it does not cover the mission goal.

### Language

Signs in the world are Polish with full diacritics. Missions, subtitles, menus and the HUD are English, but place names stay Polish (`Łagiewniki, ul. Do Wilgi`). Use real streets and landmarks. Never use real businesses, brands, logos, official crests, private house numbers or real living people.

### Flying camera (debug only)

F4 starts it at the fixed camera and F4 again returns there and frees the mouse. WASD moves, Q goes down, E goes up, the mouse looks. 8 m/s, four times faster with Shift, 0.1° per pixel, up and down limited to 89°. Physics interpolation is off on this node. It registers its own keys in the script, like `fps_overlay.gd`.

### Speed check

Exported builds leave out `debug/`, so the game itself carries a small meter. `main` adds `frame_meter.gd` only when `--measure` is among `OS.get_cmdline_user_args()`. It waits 120 frames, averages the next 600, prints window size, ms per frame and draw commands, then quits. Run the exported game with `--disable-vsync --resolution 1920x1080 -- --measure`, and accept the result only if the printed size is 1920 × 1080.

### API surface

There is no network. These are the public calls.

| Call | Inputs | Output | Errors |
|---|---|---|---|
| `BuildingData.validate()` | none | `PackedStringArray`, one line per problem | none |
| `BuildingBuilder.build_mesh(data)` | `BuildingData` (valid) | `ArrayMesh` with 1 matte and 1 glass surface | `push_error` and `null` when `validate()` finds a problem |
| `BuildingBuilder.build_scene(data, mesh)` | `BuildingData`, `ArrayMesh` | `Node3D`, owned by the caller | `push_error` and `null` when either is missing |
| `tools/make_buildings.sh` | every file in `shared/buildings/data/` | files in `shared/buildings/built/`, one line per building | exit 1 if any file is broken, does not load, or a save fails. Tests pass `-- --data=<folder> --out=<folder>` to use other folders |
| `Hud.setup(progress)` | `PlayerProgress` | shows and follows money | `null`: `push_error`, HUD hides |
| `Hud.set_health(ratio)` | float 0.0 to 1.0 | none | outside the range: `push_error`, value clamped |
| `Hud.show_mission(goal, place)` / `hide_mission()` | two Strings | none | more than 2 lines: `push_error`, cut with an ellipsis |
| `Hud.show_subtitle(speaker, line)` / `hide_subtitle()` | two Strings, speaker may be empty | none | more than 2 lines: `push_error`, cut with an ellipsis |
| `MoneyText.format(amount)` | int, 0 or more | `String` | none |

### Value sourcing

| Action | Value | Source |
|---|---|---|
| Build a building | sizes and colors | `BuildingData`, `Palette` and *Building shapes* above |
| Build a building | patch and blind positions | `RandomNumberGenerator` with `seed = wear_seed` and no other randomness |
| Save a building | Godot id of each file | `ResourceUID` value set with `ResourceSaver.set_uid(path, path.hash())`. Same path, same id |
| Check built files | expected mesh | built again in memory from `BuildingData`, compared with the file: same vertex count, positions within 1 mm, colors within 0.01. Also equal: collision box size and place, and both file ids |
| Save a building | whether to write | the same comparison. Write only when something differs, because Godot puts fresh random ids inside every saved scene |
| HUD money | amount | `PlayerProgress.get_money()` at `setup()`, then the `money_changed` signal. A new game shows `0 zł` |
| HUD money | grouping | `MoneyText`: groups of three with a no break space (U+00A0), then no break space and `zł`. No grosze |
| HUD health, goal, place, subtitle | sample values | constants in `sample_street.gd`: 0.72, `Lose the police`, `Łagiewniki, ul. Do Wilgi`, `Marek: Lose the cops, then meet me by the river.` |
| Subtitle | text shown | `speaker + ": " + line`, or only `line` when the speaker is empty |
| HUD access to progress | the object | `main` calls `hud.setup(progress)` after the new game starts |
| Sample street to HUD | how samples arrive | `main` owns both and calls `sample_street.fill_hud(hud)` once. The street never looks for the HUD itself |

### Assets list

`ASSETS.md` becomes one row per file: `File | Maker | Link | Licence | Added`, where `File` is the exact path from the repository root. Change its intro too: CC0 for everything, OFL allowed for fonts. The test accepts `CC0 1.0`, or `OFL 1.1` for `.ttf` only.

### Failure cases

- **Broken building file**: AC-4. A building made earlier from that file stays untouched.
- **Settings file deleted but built files remain**: the tool names the leftovers and exits 1, and never deletes them itself.
- **Forgot to run the tool**: the unit test in AC-5 fails with "run `tools/make_buildings.sh`".
- **`progress` is `null`** (the new game failed): `main` has already logged it, and `Hud.setup()` hides the HUD.
- **A model file is missing or fails to import**: the existing import and link checks in `tools/check.sh` fail.
- **Download refused**: Google Drive blocked the original packs on 2026-12-23 ("too many users"). Use the Poly Pizza page of each model instead.

### Key invariants

- One building has at most 2 mesh surfaces. Shadows add more draw commands.
- Built files are only ever written by the tool. The running game writes nothing under `res://`.
- All text styling lives in `game_theme.tres` and all named colors in `Palette`. A test checks that theme colors equal `Palette`.
- The licence is checked per file, not per maker. Some Quaternius models on Poly Pizza are CC BY and must not be used.

### Security model

A single player offline game with no accounts and no personal data. The only outside material is downloaded models and one font, all in open formats that are read and never run.

### Critical test scenarios

- Happy path: `tools/check.sh` runs the main scene for 300 frames with no errors, and a test loads both cars and reads `0 zł` from the HUD, verifies **AC-2**, **AC-7**, **AC-8**
- Building tool: build all five into memory twice, compare with each other and with the files, check at most 2 surfaces, verifies **AC-3**, **AC-5**, **AC-6**
- Broken building: `width_m = 2`, a house with 5 floors, a block with no accent and an unknown wall color each give one clear problem and no mesh. The tool, run on a test folder with one good and one broken file, writes only the good one and exits 1, verifies **AC-4**
- Money text: 0, 999, 1 250 and 999 999 999, then a change after `setup()`, verifies **AC-8**
- HUD layout in a `SubViewport` with the longest subtitle and goal, at the sizes the HUD sees after scaling: 1920 × 1080 (also covers 1280 × 720), 2560 × 1080, and 1920 × 1200 (for 1280 × 800). Inside the screen, no overlaps, verifies **AC-10**
- Font and theme: every letter of `ąćęłńóśźżĄĆĘŁŃÓŚŹŻ`, no HUD size under 24, colors equal `Palette`, verifies **AC-9**
- Asset rows: every `.glb` and `.ttf` has a row with its exact path, a link and an allowed licence, verifies **AC-13**
- By eye with `/check verify`: the street beside the approved picture, the F4 camera, frame time in the exported build, verifies **AC-1**, **AC-11**, **AC-12**

## Build plan

Skateboard order: a street you can see first, then the buildings that make it Do Wilgi, then text on top.

1. [x] Add the models, the font, their licence files, the `ASSETS.md` rows and the asset row test, satisfies **AC-13**
2. [x] Add the import script and the six model scenes. Point `sedan.tres`, `sports.tres` and the three test files that use the box sedan (`a_good`, `b_negative_speed`, `d_duplicate_id` in `tests/fixtures/data/vehicles/`) to them, then remove the two box cars, satisfies **AC-7**
3. [x] Add `Palette` and `world_look.tscn`. Build the sample street with grass, road, pavements, fences, trees, lamps, street sign, people, cars and collision. Show it from `main` in place of the grey floor, cube, sky and camera, satisfies **AC-2**
4. [x] Add the F4 flying camera in `debug/`, loaded only by `main`, and move the frame rate display, satisfies **AC-11**
5. [x] Write `BuildingData`, `BuildingBuilder`, the house shape and the tool without wear. Build `dom_kremowy` and put it on the street, satisfies **AC-3**, **AC-4**, **AC-6**
6. [x] Add the block shape, wear, the other four buildings and the "built files match" test, and fill the street and the towers behind it, satisfies **AC-2**, **AC-3**, **AC-5**
7. [x] Teach `tests/test_runner.gd` to wait: one `await process_frame` before the first test, and `await` on each test call. Add the theme, stretch settings and font tests, satisfies **AC-9**
8. [x] Build the HUD with money text, sample values and the layout test, satisfies **AC-8**, **AC-10**
9. [x] Write `design.md` from the final values, including any that changed by eye, satisfies **AC-1**
10. [x] Add the `--measure` meter, export, measure frame time and draw commands, compare with the approved picture, satisfies **AC-12**

## Consequences

**Positive**:
- The game has a place of its own, and a new house or block costs one small text file.
- Quiet streets, blocks with courtyards, a river park and the fast Zakopiańska sit close together in real life, which suits car chases.
- The same maker for people, cars, trees and lamps means they match without extra work.
- Later outdoor scenes get the look by adding one scene, and later screens get it from one theme.

**Negative / tradeoffs**:
- The building tool is code you own and must maintain. A pack would have been quicker today.
- An ordinary estate is less known abroad than the old town, so foreign friends may not see that it is Kraków.
- All three towers look the same until more settings files are added.
- A 6 m road with parked cars leaves about one free lane beside them. Fast driving needs the wider Zakopiańska, which comes in feature 6.
- Bare text with no box is weakest over bright walls. The dark outline carries it, so do not thin it.
- The free character models have no jump, sit or swim animation. Features 5 and 8 need them.
- Each car draws in 12 commands and each person in about 10. That is fine for a sample, but traffic and crowds will need joined models.
- Real Kraków invites comparison. Landmarks will need custom models later, because no free ones were found.

**Neutral**:
- Built files are kept in git, so a change to the builder also changes those files.
- Main now shows the sample street, and feature 6 replaces it.

## Follow-up

- [x] (done with this spec) The scope intro says the real Kraków, starting at ulica Do Wilgi.
- [x] `AGENTS.md` says "CC0 assets only". Add "fonts may be OFL" and a pointer to `design.md`.
- [x] (done with this spec) Spec 0001 has the same CC0 only rule. Add a note there pointing here for fonts.
- [ ] Feature 5 needs a jump animation and feature 8 a sitting one. The CC0 Universal Animation Library by the same maker is the first place to look. It uses another skeleton, so the moves must be transferred.
- [ ] Feature 6 should add a piece of Zakopiańska with tram rails, wires and shops with Polish signs, and the path to the Wilga park.
- [ ] Feature 7 should test a chase from Do Wilgi onto Zakopiańska early.
- [ ] Features 9 and 10 should join each car and person into fewer surfaces before adding crowds.
- [ ] Feature 13: a silver police car with a blue stripe and `POLICJA`, repainted from Police Car (`BwwnUrWGmV`, CC0), with no official crest.
- [ ] Feature 16: a tram, the river park and landmarks of the area.

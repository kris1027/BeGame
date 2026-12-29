# Design: BeGame

How the game looks and reads. Every feature follows this file. The values live in code and are the truth: colors in [`shared/look/palette.gd`](shared/look/palette.gd), light in [`shared/look/world_look.tscn`](shared/look/world_look.tscn), text in [`shared/look/game_theme.tres`](shared/look/game_theme.tres). The decision behind it is [spec 0003](docs/specs/0003-art-style-ui-foundation/index.md).

![The approved look](docs/specs/0003-art-style-ui-foundation/approved-look.jpg)

## Character

A golden late afternoon on an ordinary Kraków estate: ulica Do Wilgi in Łagiewniki. Family houses with gardens, blocks of flats, painted towers, trees everywhere. Warm, a little worn, lived in. Real everyday Kraków, not the tourist one, and not a generic city.

## Build mandate

- Flat colors and simple shapes. No image textures on world surfaces.
- Every outdoor scene uses `world_look.tscn`. No scene sets its own sun, sky or tonemap.
- Every color comes from `Palette`. Add a name there before you use a new one. A material stored in a scene is named after its `Palette` constant.
- Every text uses the project theme. No font, size or color overrides in a scene. The one exception is a sign in the world (`Label3D`): it sets its own size, with the project font and a `Palette` color.
- Color never carries meaning alone.
- The screen stays quiet: only what you need while playing, and no boxes behind text.

## World colors

| Group | Names and values |
|---|---|
| Walls | `cream` E6D2A8 · `apricot` D9B48A · `light_grey` DFE0D6 · `sandstone` C9B9A0 · `straw` D7C36C · `sage` B9C4A5 · `panel_cream` E8DCC0 · `panel_white` DFE3DA |
| Roofs | `tile` 8A4634 · `old_tile` 7D3F31 · `slate` 5B5F62 · `brown` 5F4A3C |
| Accents on blocks | `orange` C98F5A · `green` 6F9E6A · `blue` 6B93B5 |
| Fences | `green` 5D6B52 · `wood` 6B4A35 · `grey` 8A8F92, posts B9A88F |
| Leaves | `summer` 5F7D3A · `light` 76893C · `dark` 4F6F3C |
| Building parts | trim F1ECE0 · glass 34434F · door 6B4430 · base 7D7770 · concrete 8A857C · chimney 9D5B45 · blind 8D8A80 |
| Wear | exposed brick 9D5B45 · bare panel 9A968C |
| Ground | grass 7F9152 · road 5A5652 · pavement A99D8B · kerb C9BDA8 · water 4F6B66 |
| Cars | light smoke D9D4CC · dark smoke 3A3734 · dust B79F78 · spark FFC860 · skid mark 2B2826 · brake light FF5A3C |
| Other | roadworks red C8402F, in turn with trim · metal 8D9296 · street sign 1D4E89 with letters F7EFDC · hero hoodie 2F4A7A |

Balcony rails on blocks are the wall color, 15% darker.

## Model scale

1 unit is 1 metre. A model stands on the ground at y = 0 and faces -Z. Its root is never turned or scaled: a child called `Model` carries that. Never edit a `.glb`.

| Thing | Size |
|---|---|
| Hero | 1.8 to 1.95 m tall |
| Sedan, sports car | 4.7 to 5.0 m, 4.4 to 4.7 m long |
| Street lamp, tree | 5.6 m tall, trees scaled 0.8 to 1.3 where placed |
| House | 8 to 14 m wide, 10 deep, 1 to 2 floors of 2.9 m |
| Block | 20 to 60 m wide, 12 deep, 3 to 12 floors of 2.8 m |

`tools/flat_look_import.gd` runs on every imported model. It makes materials matte (roughness 1, metallic 0), car windows a bit shiny (0.25), and loops walking, running and idle moves. Set it as the import script of each new `.glb`.

## Street sizes

| Part | Size |
|---|---|
| Road | 6 m wide |
| Pavement | 2 m each side, 0.11 m high, with a 0.2 m kerb stripe |
| Garden fence | 5.4 m from the road's middle. Posts 1.35 m high, panels 1.1 m |
| House front | 11 m from the road's middle, a block 14 m |
| Garden plot | 17 m long, with a 2.5 m drive |

ulica Zakopiańska, the fast road on the east side:

| Part | Size |
|---|---|
| Roads | two, each 7.3 m wide with two lanes. Dashes 0.12 × 4 m every 12 m |
| Grass strip between them | 2.7 m wide, open where a street joins |
| Tram bed on its west side | 7.5 m wide, two tracks |
| Tram poles | 7 m high, every 30 m, wires 5.7 m above the ground |
| Pavement on its east side | 2.6 m wide |

Kerbs are round where streets meet, with a radius of 5 m.

These sizes are true to the real streets. Do not widen them to make driving easier: wider roads like Zakopiańska do that job.

## Ground and slopes

The ground is never flat for the sake of it. Do Wilgi lies 5 m lower than Zakopiańska, like in real life.

- A street climbs 7% at most. The street tool refuses more.
- Buildings stand level. The ground turns flat under them and blends back over 5 m, so no door floats or is buried.
- Fences, garages and walls step down with the ground. Cars tilt with it.

## The edge of the map

The world ends at things that belong there, with city behind them: the Wilga river, garages, a noise wall, a concrete fence and roadworks boards. A hidden wall runs along all of it, on the layer `thin_props`, so it never pulls the camera in. Do not end a street in an empty field or at a wall you can see is fake.

## The district

Streets, houses, trees, the rows along the edge of the map and everything else are in one plan, `features/starter_blocks/plan.tres`. Change it, then run `tools/make_district.sh`. Never edit the files in `built/` by hand. The tool names every mistake in the plan and then writes nothing.

## Moving around

What the hero can do sets the size of what you build. The values live in [`hero_move.tres`](features/player/hero_move.tres) and [`follow_camera.tres`](features/follow_camera/follow_camera.tres), the reasons in [spec 0004](docs/specs/0004-walking-camera/index.md).

| Thing | Number | What it means for a level |
|---|---|---|
| Hero's body | capsule, radius 0.35, 1.8 m tall | Leave gaps of at least 0.8 m and a height of 2 m |
| Speeds | walk 1.6, run 5.0, sprint 7.5 m/s | |
| Jump | 1.4 to 1.55 m high | A garden fence can be jumped, so it is no border |
| Kerb | 0.11 m | A higher step stops the hero. Use a ramp |
| Slope | up to 50° | Steeper is a wall |
| Camera | 3.6 m behind, 1.7 m above the feet | It comes closer in tight places |

## Driving

What a car can do sets the size of streets and yards. The values live in [`shared/data/vehicles/`](shared/data/vehicles/), [`car_feel.tres`](shared/cars/car_feel.tres) and [`drive_camera.tres`](features/driving/drive_camera.tres), the reasons in [spec 0006](docs/specs/0006-arcade-driving/index.md).

| Thing | Sedan | Sports car | What it means for a level |
|---|---|---|---|
| Top speed | 110 km/h | about 150 km/h | Needs a straight of 340 m. Only Zakopiańska has one |
| Turning circle | radius 7.8 m | radius 6.6 m | A full turn does not fit a 6 m road, it takes the pavement too |
| Bottom of the body | 0.3 m up | 0.3 m up | Kerbs pass under it. Anything higher stops the car |
| Room to be put back on its wheels | 2.1 × 4.9 m | the same | Leave it free on streets |
| Camera | 6 m behind | the same | |

- Fence panels, with the post at one end, and lamps break when a car hits them fast enough. Walls and trees do not. A new thing that should break gets a `BreakablePart`.
- Smoke, dust and sparks are small low poly balls in flat colors, at most 24 at a time from each source. No pictures.
- Rear lights are dark red and light up while braking.
- Every sound plays on the bus `Effects`. A sound that comes from a place in the world is 3D.

Physics layers, named in `project.godot`:

| Layer | Name | Who |
|---|---|---|
| 1 | `world` | ground, buildings, fences, tree trunks |
| 2 | `people` | the hero, later everyone on foot |
| 3 | `vehicles` | cars |
| 4 | `thin_props` | lamps, tram poles and the hidden wall at the edge of the map: solid, but the camera ignores them |
| 5 | `camera_only` | roofs, porches and balconies: only the camera notices them |
| 6 | `breakable` | fence panels and lamps, on top of their own layer: a fast car breaks them |

## Buildings

A building is one settings file in `shared/buildings/data/`. Run `tools/make_buildings.sh` to turn it into a scene in `shared/buildings/built/`, and never edit the built files by hand. A building has at most two surfaces (matte and glass) and one collision box around its walls. Roofs, porches and balconies get extra shapes that only the camera notices.

## Lighting

One fixed time of day: late afternoon.

| Part | Value |
|---|---|
| Sun | FFCF94, energy 1.9, rotation (-32°, -38°, 0°), shadows to 120 m |
| Ambient | 9FB0CC, energy 0.7. No second sun |
| Sky | top 3F86C4, horizon F3D3A4, ground horizon E0C29A, ground bottom 8A7A6A |
| Picture | AgX tonemap, exposure 1.55, saturation 1.3, contact shadows (SSAO) on |
| Haze | density 0.0015, EDCFA6, sky affect 0.2 |
| Edges | MSAA 4x |

Judge a color in the game, not on its hex value: the light warms it and brightens it.

## Wear

Buildings are a little worn, never ruined. `wear` runs from 0 to 1, and shipped buildings use 0.25 to 0.35. It adds flat patches (brick on houses, bare panel on blocks) and a few half closed roller blinds, on the front only. Patches never touch a window, door or balcony.

## Screen text

Roboto Condensed in its default weight, cream with a dark outline. Base size 1920 × 1080, scaled with the window.

| Theme type | Size | Color | Outline | Use |
|---|---|---|---|---|
| `Label` | 28 | FFF6E3 | 8 | anything else |
| `HudMoney` | 56 | F2C14E | 12 | money |
| `HudMission` | 44 | FFF6E3 | 12 | mission goal |
| `HudPlace` | 28 | FFF6E3 | 10 | district and street |
| `HudSubtitle` | 40 | FFF6E3 | 12 | spoken lines |
| `HudHealth` | 276 × 14 | FFF6E3 on `HEALTH_BACK` (black at 50%) | | health bar |

- The outline is 14120F at 90%. It is what keeps text readable over a bright wall, so do not thin it.
- Danger is C8402F, always together with a word, a shape or a movement.
- No game text under 24. Every letter of `ąćęłńóśźż` must be there.

## HUD layout

48 from every edge, 8 between rows.

| Place | Contents, top to bottom |
|---|---|
| Top right, right aligned | money, health bar, then room for the wanted level and ammo |
| Top left | mission goal, then place name. Each wraps at 900 wide, up to 2 lines. The place moves up when there is no goal |
| Bottom left | 300 × 300 kept free for the minimap |
| Bottom middle | subtitle, at most 1100 wide and 2 lines, centred |

Only money and the place are always there. Health, mission goal and subtitle stay hidden until there is something to show.

The HUD never catches the mouse. The debug frame rate sits bottom right.

## Language

- Signs in the world are Polish with full diacritics: `ul. Do Wilgi`.
- Missions, subtitles, menus and the HUD are English. Place names stay Polish: `Łagiewniki, ul. Do Wilgi`.
- Money is złoty with grouped thousands and no grosze: `1 250 zł`.
- Use real streets and landmarks. Never use real businesses, brands, logos, official crests, private house numbers or real living people.

## Asset rules

- Models and sounds are CC0 only. Fonts may also use the Open Font License.
- Check the licence of each file, not the maker. Some Quaternius models on Poly Pizza are CC BY and must not be used.
- Prefer Quaternius for people, cars, trees and props, so new models match the ones here.
- Each file gets a row in [`ASSETS.md`](ASSETS.md) in the same commit, and its folder keeps the licence text.

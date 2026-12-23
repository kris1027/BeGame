# 0003. Art style and UI foundation: rationale

The decision record behind [index.md](index.md). `/develop` builds from `index.md` and can skip this file.

## Context

BeGame needs one look before any real content is added, because each later feature brings models, light or text of its own. Without shared rules the pieces will not match, and fixing that later means touching every scene.

Some forces were settled earlier. The look is low poly with flat colors. The repository is public, so third party files must be free to share, and spec 0001 allows CC0 only. The target is 60 frames per second on an M1 Pro. You are new to games, the agent writes most of the work, and the priority is something fun soon.

This conversation added one large force: the city is the real Kraków, starting at ulica Do Wilgi in Łagiewniki. Family houses with gardens, blocks of flats and Polish signs now carry the identity of the game.

The first draft was set in Kazimierz, with tenement houses. You moved it to Do Wilgi on the same day, before anything was built, and dropped the Kazimierz design.

The screen text has to work over bright walls, pale sky and dark shade, show Polish letters, and leave room for a wanted level, ammo and a minimap that do not exist yet.

## Options considered

### Option 1: Quaternius models plus our own building tool

CC0 people, cars, trees and lamps from one maker, and Polish houses and blocks built by a tool from settings files.

**Pros**:
- The only option that looks like this part of Kraków and stays inside the licence rule.
- Any number of variations with no modelling skill.
- Tested: people, cars and generated buildings already look like one game.

**Cons**:
- You own and maintain the tool.
- Landmarks and unusual houses need more than the tool can do.

### Option 2: Ready made packs only

The same people and cars, with Quaternius Ultimate Buildings (76 models) recolored in Kraków tones.

**Pros**:
- The fastest route to a full street, with no tool to maintain.

**Cons**:
- The houses look American, which loses the main idea.
- Variety stops where the pack stops.

### Option 3: The Downtown City MegaKit

A much more detailed CC0 kit of over 300 building pieces.

**Pros**:
- The richest looking city available for free.

**Cons**:
- Made for Boston and New York blocks, by its own description.
- Its textured, detailed style clashes with flat colored people and cars.

### Option 4: Kenney kits

CC0 city, road, car and character kits in one style.

**Pros**:
- Many matching kits with a clear licence on every page.

**Cons**:
- Made around American suburbs and office blocks, so the building tool would still be needed.
- His site refused scripted image downloads, so this option was judged from page text and general knowledge, not from its files.

## Rationale

Kraków decides it. Once the city is real, the buildings matter most, and no free pack has them. The searches, made for the older Kazimierz plan, found medieval villages, American blocks, or paid models under licences that cannot sit in a public repository. No search was made for Polish estate buildings. Low poly houses and blocks are mostly boxes, slopes and window grids, which a tool does well and an agent can write.

Quaternius won over Kenney for people and cars because the actual files could be tested. The people are already real human size, carry 24 moves including walking, punching and shooting, and need no conversion.

Buildings are made once and saved, not when the game starts. Loading stays quick, you can see them in the editor, and mistakes show up in a test. The runner up was sliders inside the editor. It is nicer by hand, but it is more code, and here the agent does most of the building.

You chose bare outlined text over the recommended street sign plates. It covers the least of the city and suits the older open world games you like. The cost is weaker contrast on bright walls, handled by a thick dark outline and large sizes. The 6 m road keeps the quiet estate feeling, and a crash hits a garden fence, not a house wall. Fast driving belongs on Zakopiańska.

Smaller calls made here:
- **Sun at 38°** to the street. Low houses set back from the road leave it in full light.
- **Windows on the back** too, because the flying camera and later chases see it. Side walls stay plain, as on many real blocks.
- **A tree from the pack** over one of our own. The flat round one matches, and two larger tree packs there use leaf pictures that do not.
- **Sizes and spacing** scale up the approved picture from 900 to 1080 lines. Runner up: sizes from scratch, which would lose what you approved.
- **MSAA 4x** over the cheaper 2x. Thin ledges and wires shimmer without it, and it cost only 0.45 ms in the test.
- **Ids from the file path** over reading back the old id. The read back did not work reliably in the test.
- **One licence row per model** over one per pack, because the same maker has files under two licences.
- **Złoty** for money. The stored number does not change, only how it is shown.

## Evidence

Tests on 2026-12-23 with Godot 4.8 on the M1 Pro, in a throwaway project outside the repository. The numbers come from a rough street, so treat them as a guide.

| Test | Result |
|---|---|
| Older Kazimierz street with houses as loose boxes | 3,968 draw commands per frame |
| Same street with each house joined | 416 draw commands, 132,086 triangles |
| Frame time at 1920 × 1080, vsync off, MSAA 4x and SSAO | 5.12 ms, in a normal run and not an exported build |
| The same with MSAA 2x | 4.68 ms |
| The same with MSAA 4x and no SSAO | 4.59 ms |
| Do Wilgi layout from this spec, rough buildings with no wear, separate fence parts | 665 draw commands, 4.57 ms |
| Hoodie hero | 1.87 m tall, 24 animations, 10 surfaces |
| Sedan and sports car | 4.22 m and 3.97 m long before scaling, 12 surfaces, 3 wheel nodes (front left, front right, one for both back wheels) |
| Which way models face | front wheels at +Z, so models face +Z |
| Polish letters | all present in Roboto Condensed |
| Scenes saved by a script | get no Godot id unless `ResourceSaver.set_uid()` is called |

**Licences seen on each model's Poly Pizza page**: all six chosen models and the Police Car say CC0 1.0. Other Quaternius entries there say CC BY 3.0, such as Suit (`sOUciDsoVV`), Car (`HQ0hvRM2XR`) and Animated Zombie (`jkrEvQZb8J`). The tram models found there were CC BY 3.0 as well. The Quaternius site offers a CC0 Public Transport pack with a red train that could become a tram.

### What is really there

Read from OpenStreetMap on 2026-12-23, only to learn the character of the area. No map data is copied into the game or the repository beyond these notes.

- Do Wilgi has about 240 m of quiet road (30 km/h) with family houses of 1 to 3 floors, most about 14 m from the middle of the road, then a path through the Wilga river park.
- Blocks of 4, 5, 7 and 8 floors and several 12 floor towers stand nearby, the closest tower about 55 m from the road. Two towers have mapped colors, one green and one cream.
- The Wilga is about 75 m away at the nearest point.
- Zakopiańska (two lanes each way, 60 to 70 km/h) with trams, Trasa Łagiewnicka and a railway stop are close by.
- The map does not give the road width, so 6 m is a chosen value.

### Cross check

This check covered the Kazimierz draft, not the later move to Do Wilgi. A second model read the draft on 2026-12-23 and found 12 gaps. All were accepted and are now in `index.md`: sun, exact positions, building sizes, a fuller match test, stricter settings files, a test runner that can wait for frames, three test files that used the box sedan, a speed check for exported builds, the meaning of fill light, the asset list format, flying camera controls, and HUD spacing.

## References

**Project sources**:
- `AGENTS.md`: layout, naming, error, file and asset rules
- [Spec 0001](../0001-godot-stack-architecture/index.md): CC0 rule, `.glb` models, performance budget, screen size
- [Spec 0002](../0002-game-data-model/index.md): car definitions, placeholder scenes, `PlayerProgress`
- Installed skills `godot-ui-control`, `godot-3d-essentials`, `godot-resources`

**Practices & standards**:
- One theme file and one palette as the only source of style values
- Build artefacts checked against their source by a test
- Joined meshes to lower draw commands
- Never let color carry meaning alone

**Links** (opened and checked on 2026-12-23):
- [Hoodie Character](https://poly.pizza/m/gKLBoRsyKe) · [Animated Woman](https://poly.pizza/m/nIItLV9nxS) · [Car](https://poly.pizza/m/Cz6yDaUcM9) · [Sports Car](https://poly.pizza/m/OyqKvX9xNh) · [Street Light](https://poly.pizza/m/nFwrlcLvM5) · [Tree](https://poly.pizza/m/i4QMw4L64D) · [Police Car](https://poly.pizza/m/BwwnUrWGmV)
- [Quaternius licence answers](https://quaternius.com/faq.html): each kit is CC0 or QAL, listed on its page
- [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) · [Public Transport pack](https://quaternius.com/packs/publictransport.html) · [Ultimate Buildings](https://quaternius.com/packs/ultimatetexturedbuildings.html) · [Downtown City MegaKit](https://quaternius.com/packs/downtowncitymegakit.html)
- [Kenney Car Kit](https://kenney.nl/assets/car-kit) · [Kenney City Kit (Commercial)](https://kenney.nl/assets/city-kit-commercial)
- [Roboto Condensed licence (OFL)](https://raw.githubusercontent.com/google/fonts/main/ofl/robotocondensed/OFL.txt)
- [Godot guide to screen sizes](https://github.com/godotengine/godot-docs/blob/master/tutorials/rendering/multiple_resolutions.rst): recommends the `canvas_items` and `expand` settings for desktop games

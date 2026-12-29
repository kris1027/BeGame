# Scope: BeGame

A 3D open world crime game for desktop with one protagonist: a small time crook working up in the real Kraków, squeezed to be fun to drive, starting on ulica Do Wilgi and the area around it in Łagiewniki. It borrows the feeling of Grand Theft Auto 3 (free roaming, stealing cars, police chases, missions) with its own names, characters and story. BeGame is a working title.

**Version one:** one small city district where you can walk, steal and drive cars, fight, escape the police and finish a short set of missions.
**Version one worked when:** a friend plays for 20 minutes, finishes the missions without your help, and wants to keep messing around.

**Build approach:** Skateboard (ship the smallest thing that is fun to play first, then grow it).
**Workflow:** Alpha (after `/develop`, run `/check verify` in the real game). This is the project default level of rigor. `/architect` is the recommended first stop for a feature with a real decision, but you can skip it when you already know the build. Any feature can carry its own tag (e.g. `· Beta`) to do more or less.

**Shared choices, true for every feature:**
- Personal project, built solo by someone who codes but is new to games. Prefer small steps and ready made parts.
- Low poly look with flat colors. Models, animations and sounds come from free packs with open licences, and each pack's source and licence is written down when it is added.
- Arcade driving: fast, slidey and forgiving.
- Keyboard and mouse first, with room to add a controller later.
- 60 frames per second on your own Mac, checked again whenever the city gets busier.
- English text, subtitles for all story lines, volume and mouse speed settings.

_These are recommendations to keep your build orderly, not requirements. Skip anything that does not fit: if you already know how to build a feature, use `/develop` and skip `/architect`. You decide when a feature is `done`._

## At a glance

| # | Feature | Phase | Status |
|---|---------|-------|--------|
| 1 | Stack & architecture | Foundation | done |
| 2 | Coding standards & tooling | Foundation | done |
| 3 | Game data model | Foundation | done |
| 4 | Art style & UI foundation | Foundation | done |
| 5 | Walking & camera | Release 1 | done |
| 6 | Starter city blocks | Release 1 | done |
| 7 | Arcade driving | Release 1 | in-progress |
| 8 | Getting in and out of cars | Release 1 | planned |
| 9 | Street network & traffic | Release 2 | planned |
| 10 | People on the streets | Release 2 | planned |
| 11 | Health & fist fights | Release 3 | planned |
| 12 | Guns & aiming | Release 3 | planned |
| 13 | Wanted level & police | Release 3 | planned |
| 14 | Wasted & busted | Release 3 | planned |
| 15 | Mission system | Release 4 | planned |
| 16 | Full district | Release 4 | planned |
| 17 | Minimap & mission markers | Release 4 | planned |
| 18 | Story missions | Release 4 | planned |
| 19 | Title, pause & settings menus | Release 5 | planned |
| 20 | City sound | Release 5 | planned |
| 21 | Friend playtest build | Release 5 | planned |

## Foundations

### 1. Stack & architecture · done
Choose what the game is built with and set up an empty project that runs. This is the biggest choice in the plan, because it shapes driving, crowds, city size and how quickly you learn.
**Done when:** the choice is recorded in a spec, the project is under version control, an empty 3D scene opens on your Mac, and a standalone build can be made.
- [x] Decide the stack (spec): `/architect stack & architecture`
- [x] Scaffold from the decision: `/develop stack & architecture`

Spec [0001](../specs/0001-godot-stack-architecture/index.md) · code in `project.godot`, `main/`, `debug/`, `tools/`

### 2. Coding standards & tooling · done
Write down how the project is organised, then install the checks that keep it tidy.
**Done when:** root `AGENTS.md` describes the real project, and the formatting and code checks run clean.
- [x] Capture conventions and tooling choices: `/audit`
- [x] Install the tooling: `/develop tooling`

Code in `gdformatrc`, `gdlintrc`, `tools/check.sh`, `tools/hooks/`, `tests/`, `.github/workflows/ci.yml`

### 3. Game data model · done
Decide how the game describes its world: player, vehicles, people, weapons, wanted level, money and mission progress. Getting this right early makes saving and new content cheap to add.
**Done when:** a new car or weapon can be added as data without changing game code, and all progress lives in one place that save and load can use later.
- [x] Design it (spec): `/architect game data model`
- [x] Build it: `/develop game data model`
  - [x] Car and weapon data types, placeholder scenes and sample files (AC-2, AC-3)
  - [x] `GameData` catalog found by folder scan, wired into `main` and proven in the exported builds (AC-1, AC-3, AC-4, AC-14)
  - [x] `PlayerProgress` with money, weapon slots, missions, stats and signals, started from `new_game.tres` (AC-5 to AC-10)
  - [x] Progress to and from plain data with safe reading rules and a JSON round trip test (AC-10 to AC-13)
- [x] Verify it: `/check verify game data model`

Spec [0002](../specs/0002-game-data-model/index.md) · code in `shared/data/`, `main/main.gd`, `tests/`

### 4. Art style & UI foundation · done
Set the colors, scale, lighting and screen text style, and choose asset packs that look right together.
**Done when:** `design.md` covers colors, model scale, lighting and on screen text, and a test scene with a person, a car and a building from the chosen packs looks like one game.
- [x] Design it (spec): `/architect art style & UI foundation`
- [x] Build it: `/develop art style & UI foundation`
  - [x] Models, font, licence rows and the two real cars in `GameData` (AC-7, AC-13)
  - [x] Sample street with light, gardens, lamps and the flying camera (AC-2, AC-11)
  - [x] Building tool and the five buildings of Do Wilgi (AC-3 to AC-6)
  - [x] Text theme and sample HUD (AC-8 to AC-10)
  - [x] `design.md` and the speed check in the exported build (AC-1, AC-12)
- [x] Verify it: `/check verify art style & UI foundation`

Spec [0003](../specs/0003-art-style-ui-foundation/index.md) · code in `design.md`, `shared/look/`, `shared/buildings/`, `shared/models/`, `features/sample_street/`, `features/hud/`, `tools/make_buildings.sh`

## Release 1: Joyride
The smallest thing that is fun: run around a few blocks, jump in a car and drive like a maniac. Play it a lot before moving on. If driving is not fun here, more content will not fix it.

### 5. Walking & camera · done
The hero walks, runs and jumps, with a camera that follows behind and can be turned with the mouse. Combat and driving both lean on this.
**Done when:** movement feels quick to respond, animations match the speed, and the camera does not go through walls.
- [x] Design it (spec): `/architect walking & camera`
- [x] Build it: `/develop walking & camera`
  - [x] Solid cars and lamps, input keys and the two feel files (AC-12, AC-14)
  - [x] A hero you can steer with a follow camera and mouse capture (AC-1 to AC-3, AC-6, AC-11, AC-16)
  - [x] Jumping, the return to the start and the animations (AC-4, AC-5, AC-7, AC-13)
  - [x] Camera that stays out of walls and roofs, drifts and widens (AC-8 to AC-10)
  - [x] Docs and the speed check in the exported build (AC-15)
- [x] Verify it: `/check verify walking & camera`

Spec [0004](../specs/0004-walking-camera/index.md) · code in `features/player/`, `features/follow_camera/`, `main/mouse_capture.gd`

### 6. Starter city blocks · done
A few streets with buildings, pavements, ramps and open space to play in. It is a test ground for driving, not the final map.
**Done when:** you can walk and drive a full loop without falling through or getting stuck, and it holds 60 frames per second.
- [x] Design it (spec): `/architect starter city blocks`
- [x] Build it: `/develop starter city blocks`
  - [x] Street tool, ground and the streets you can walk, in place of the sample street (AC-1 to AC-3, AC-14)
  - [x] Test car that laps the loop both ways (AC-4)
  - [x] Houses, fences, drives and the plan checks (AC-6, AC-10, AC-13)
  - [x] River, mounds, trees, cars, tram line and the edge of the map (AC-5, AC-7 to AC-9, AC-11)
  - [x] Street names on the HUD, docs and the speed check in the exported build (AC-12, AC-15)
- [x] Verify it: `/check verify starter city blocks`

Spec [0005](../specs/0005-starter-city-blocks/index.md) · code in `features/starter_blocks/`, `shared/streets/`, `shared/props/`, `tools/make_district.sh`

### 7. Arcade driving · in-progress
Fast, slidey and forgiving car handling with a handbrake, crashes and engine sound. This is what players will do the most.
**Done when:** at least two cars feel clearly different, handbrake turns work, a flipped car does not leave the player stuck, and driving around is fun with no goal at all.
- [x] Design it (spec): `/architect arcade driving`
- [x] Build it: `/develop arcade driving`
  - [x] The sedan as a real car, then all parked cars to take with F and a driving camera (AC-1 to AC-5, AC-13, AC-16 to AC-19)
  - [x] The sports car, turning wheels, lean and rear lights (AC-3, AC-5, AC-6, AC-15)
  - [x] Never stuck: flipped cars, the river and jumps (AC-7 to AC-9)
  - [x] Fences and lamps that fall over, crashes, wear and sound (AC-10 to AC-12, AC-14)
  - [x] Tyre smoke, skid marks, dust, docs and the speed check in the exported build (AC-15, AC-20)
  - [x] Landings from big jumps hurt less (AC-12, AC-19)
- [ ] Verify it: `/check verify arcade driving` (only AC-14 is open: listen to the sounds)

Spec [0006](../specs/0006-arcade-driving/index.md) · code in `shared/cars/`, `features/driving/`, `main/car_swap.gd`

### 8. Getting in and out of cars
Walk up to any parked car, take it, and get out wherever you like. This joins walking and driving into one game.
**Done when:** you can enter and leave any car with one key, the camera and controls switch smoothly, and the player never ends up inside a wall.
- [ ] Build it: `/develop getting in and out of cars`

## Release 2: Living streets
The same joyride, now in a place that feels alive.

### 9. Street network & traffic · needs a decision
Cars that follow the roads, stop at junctions and react to you. The same street network later guides people and police.
**Done when:** traffic flows without lasting jams, cars appear and disappear out of sight, you can pull a driver out and take the car, and it holds 60 frames per second.
- [ ] Design it (spec): `/architect street network & traffic`

### 10. People on the streets
People who walk the pavements and react when trouble starts. It builds on the street network from feature 9.
**Done when:** people stay mostly on pavements, dodge or flee from cars and danger, and a busy street holds 60 frames per second.
- [ ] Build it: `/develop people on the streets`

## Release 3: Trouble
Your actions now have consequences. After this release you can cause chaos, get chased and try to escape.

### 11. Health & fist fights
Health for everyone in the city, plus simple punching. This sets how damage works before guns arrive.
**Done when:** you can win or lose a fist fight, people fight back or flee, cars can hurt people, and your health shows on screen.
- [ ] Build it: `/develop health & fist fights`

### 12. Guns & aiming
One pistol and one faster gun, with aiming, ammo and clear hits.
**Done when:** you can pick up, switch, aim and fire both guns, hits are easy to see and hear, ammo shows on screen, and shots can damage cars.
- [ ] Build it: `/develop guns & aiming`

### 13. Wanted level & police · needs a decision
Crimes raise a wanted level, and police chase you on foot and by car. Escaping is the heart of the fun.
**Done when:** worse crimes bring a stronger response, police can chase you through the streets, and you can lose them by getting away for long enough.
- [ ] Design it (spec): `/architect wanted level & police`

### 14. Wasted & busted
What happens when you die or get arrested: a short message, a cost, then back into the city.
**Done when:** dying puts you at a hospital, arrest puts you at a police station, you lose something small but fair, and the wanted level clears.
- [ ] Build it: `/develop wasted & busted`

## Release 4: A reason to play
The playground becomes a game, with a place, a story and goals.

### 15. Mission system · needs a decision
The shared machinery for starting, tracking, failing and finishing missions, so each new mission is mostly content.
**Done when:** one test mission can be started in the world, shows its goals, can fail and be tried again, pays money, and a second mission can be added without new machinery.
- [ ] Design it (spec): `/architect mission system`

### 16. Full district · needs a decision
Grow the starter blocks into one memorable district with landmarks, shortcuts and different streets. The way it is laid out and loaded should leave room for more districts.
**Done when:** you can find your way by landmarks, there are several good escape routes, the edges of the map feel natural, and it holds 60 frames per second with traffic and people.
- [ ] Design it (spec): `/architect full district`

### 17. Minimap & mission markers
A small map that shows where you are, where to go and where the police are.
**Done when:** the map turns with the player, mission targets show on the map and in the world, and a new player can find the first mission without help.
- [ ] Build it: `/develop minimap & mission markers`

### 18. Story missions
Around five short missions that introduce the hero, a boss and a rival, and use walking, driving, fighting and escaping. Roughly 20 minutes in total.
**Done when:** the missions play from start to finish in order, all story lines have subtitles, money is paid out, and the last mission gives a clear ending.
- [ ] Build it: `/develop story missions`

## Release 5: Hand it to a friend
Make it easy for someone else to open and play without you beside them.

### 19. Title, pause & settings menus
The screens around the game: start, pause, controls, settings and credits.
**Done when:** you can start, pause and quit, change volume and mouse speed, see all the controls, and the credits list every asset pack used.
- [ ] Build it: `/develop title, pause & settings menus`

### 20. City sound
Street noise, footsteps, crashes, sirens and short music moments for missions.
**Done when:** the city never feels silent, sounds come from the right direction, police can be heard before they are seen, and the volume settings work.
- [ ] Build it: `/develop city sound`

### 21. Friend playtest build
A download for Mac and Windows, then one real play session with a friend. It is the test of whether version one worked.
**Done when:** the game opens on another person's computer, a friend plays for 20 minutes without help, and what confused or bored them is written down for the next round.
- [ ] Build it: `/develop friend playtest build`

## Deferred
Out of scope for version one, kept here so the plan stays honest.
- **Save & load**: keep money and mission progress between sessions · needs a decision. A strong first pick after version one, since the data model already leaves room for it.
- **Car radio**: a few stations with free music
- **Controller support**: play with a gamepad
- **Day, night & weather**: a changing city mood · needs a decision
- **Shops & garages**: spend money on weapons, clothes and stored cars · needs a decision
- **Side jobs**: taxi runs, races and deliveries
- **More districts**: new areas that open as the story moves on · needs a decision
- **More vehicles**: motorbikes, trucks and boats
- **Own models**: replace the hero and key cars with original ones
- **Polish language**: translate all text
- **Public release**: a store or download page, crash reports and licence checks · needs a decision

## Legend

- **Next step** = the first unticked box. It is always a command or a tracked milestone.
- **needs a decision** = run `/architect` first, otherwise go straight to `/develop` (or `/audit` for standards and tooling). The tag drops once the spec is written.
- **The decision box** = the box whose label ends with `(spec)`. Only `/architect` ticks it.
- **After a spec is written**, `/architect` fills in the feature: `Design it` ticked, `Build it` with 2 to 5 milestones, then `Verify it: /check verify <feature>`. Small build tasks stay in the spec's `## Build plan`, not here.
- **Status** goes `planned` → `in-progress` → `done`. `dropped` means taken out of scope and kept for history. `done` is your call; after `/check verify` is the suggested moment.
- **Workflow levels**, what runs after `/develop`: **Prototype** = nothing; **Alpha** = `/check verify`; **Beta** = `/check verify` then `/test`; **GA** = adds `/check review` and `/document`. A tag beside a heading (e.g. `· Beta`) changes one feature only.
- **Approach tag** beside a heading (e.g. `· Facade`) changes the build approach for one feature only.
- **Pointer line** (`spec <n> · code in <path>`) appears once the spec and code exist.

# shared/streets

One plan file turned into a finished district: streets, sloped ground, houses, trees, cars and signs. Sizes, order of steps and acceptance criteria: [spec 0005](../../docs/specs/0005-starter-city-blocks/index.md).

## Changing the district

- Edit `features/starter_blocks/plan.tres` (`StreetPlan`), run `tools/make_district.sh`, and commit the plan and `built/` together. Never edit `built/` by hand.
- Also run it after any change to the code here, `shared/props/`, `shared/buildings/`, `shared/look/palette.gd`, or the `make_district` and `district_*` tools. They are all part of the fingerprint (a short code made from the sources), and `test_district_tool.gd` fails when it is old.
- A broken plan is refused: the tool names every problem, writes nothing and exits 1.
- What ends the map is in `edge_rows`. A row must lie along one side of `edge`, so after moving a corner of `edge` move its rows too. The tool names each one that is off.
- Places are metres as (x, z), north is -Z. A house row names its street, so its houses always face it.

## Code

- **Plan types** are `Resource`s with `validate()`: each checks only its own values, and number fields default to a value that fails. How parts stand to each other belongs in `PlanChecks`. `PlanParts` leaves broken parts out first, so the others are still measured.
- **Heights** come only from `GroundHeight.height_at()`. It also makes the ground level under each building (`FlatPad`).
- **Ground**: `PlanRegions` works out flat layers that never overlap, `GroundCutter` cuts them into 4 m squares, `SharedCorners` makes neighbours share corners (no gaps to fall through), `GroundBuilder` lifts them into one mesh.
- **Mesh surfaces**: the first is the ground, the second is paint. `GroundBody` makes only the first one solid, when the scene loads.
- **Things on the ground**: `PlanLayout` says where each one goes, `tools/district_builder.gd` puts them in the scene. What the map's edge, river water and tram line look like is in `tools/district_*.gd`, where they go is in the plan.
- The same plan must always give the same district. Trees use a generator seeded with `tree_seed`.
- Cars in the built district are only markers with a `car_id`. `CarFleet` puts the real cars there when the game starts ([shared/cars](../cars/AGENTS.md)).
- The game never runs the builder. While playing it uses only the plan, `StreetFinder` (one per followed thing, it remembers its last answer), `RoadFinder` (nearest free places on a street, hard or soft ground), `GroundHeight.WATER_LEVEL` and `GroundBody`.

## Tests

`tests/test_street_plan.gd`, `test_ground.gd`, `test_street_names.gd` and `test_district*.gd`. `tests/support/district_stage.gd` loads the shipped district, and `car_pilot.gd` drives it. Each rule in `PlanChecks` has one broken plan in `tests/fixtures/streets/`.

_Drafted by /sync from the introducing change, worth a quick human pass._

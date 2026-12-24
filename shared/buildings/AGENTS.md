# shared/buildings

Houses and blocks of flats, made by a tool from small settings files. Shapes, sizes and rules: [spec 0003](../../docs/specs/0003-art-style-ui-foundation/index.md).

## Adding or changing a building

- One `.tres` file (`BuildingData`) in `data/` per building, with `id` equal to the file name. Then run `tools/make_buildings.sh` and commit `data/` and `built/` together.
- Never edit `built/` by hand. After a change to the shape code or `Palette`, run the tool again, or the unit tests fail.
- After any change here, run `tools/make_district.sh` too: the district is built from these files, and its test fails when it is older.
- To remove a building, delete its settings file and both built files. The tool names leftovers but never deletes them.
- A rebuilt `.tscn` can show up in git with only new random ids, for example after you undo a change. File ids stay the same, so scenes that use it keep working.

## Code

- `BuildingBuilder` turns settings into a mesh and a scene. `HouseShape` and `BlockShape` extend `BuildingShape` and hold everything that differs between kinds: parts, sizes and patch settings. Only `BuildingBuilder._shape_for()` picks between them. `BuildingWear` adds patches and blinds and runs last, `BuildingSurface` collects faces. Reading, comparing and saving files lives in `tools/building_files.gd`.
- The root stands at the middle of the front wall on the ground, and the front faces -Z.
- At most two mesh surfaces (matte and glass) and one solid box around the walls only (`Body`), so porches and balconies do not catch cars.
- Roofs, porches and balconies get closed shapes without dents in a second body, `CameraBody`, on the layer `camera_only`: only the follow camera notices them ([spec 0004](../../docs/specs/0004-walking-camera/index.md)). Every `BuildingShape` returns them from `camera_shapes()`.
- The same settings must always give the same mesh. The only randomness is a generator seeded with `wear_seed`.
- Only the tool and the tests use this code. The game loads the finished scenes in `built/`.

## Tests

`tests/test_buildings.gd`; fixtures in `tests/fixtures/buildings/`.

_Drafted by /sync from the introducing change, worth a quick human pass._

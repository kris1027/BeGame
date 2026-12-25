class_name PhysicsLayers
extends RefCounted
## The physics layers as bits, for scripts that set a layer or a mask. The names
## are the ones in `project.godot`, and `design.md` says who is on which layer.
## Scenes can only store the plain numbers.

## Ground, buildings, fences and tree trunks.
const WORLD := 1 << 0
## The hero, later everyone on foot.
const PEOPLE := 1 << 1
## Cars.
const VEHICLES := 1 << 2
## Lamps, tram poles and the edge of the map: solid, but the camera ignores them.
const THIN_PROPS := 1 << 3
## Roofs, porches and balconies: only the camera notices them.
const CAMERA_ONLY := 1 << 4
## Fence panels and lamps, which a fast car knocks over. They keep their other layer.
const BREAKABLE := 1 << 5

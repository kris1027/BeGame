class_name StarterBlocks
extends Node3D
## The first district: the real loop around ulica Do Wilgi. The streets, houses and
## everything else are in `built/`, made from `plan.tres` by
## `tools/make_district.sh`.

@onready var _start: Marker3D = $District/Start


## Where the hero starts and which way they look, in the world.
func get_player_start() -> Transform3D:
	return _start.global_transform

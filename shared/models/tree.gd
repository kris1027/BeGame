extends Node3D
## One tree: the pack's model with a crown colored from the `Palette`, and a
## collision shape around the trunk only. Scale it from 0.8 to 1.3 where placed.

const CROWN_SURFACE := 0

## Which `Palette.LEAVES` color the crown has.
@export var leaves: StringName = &"summer"
## The mesh whose first surface is the crown.
@export var crown: MeshInstance3D


func _ready() -> void:
	if crown == null:
		push_error("Tree %s: crown is not set" % name)
		return
	if not Palette.LEAVES.has(leaves):
		push_error('Tree %s: "%s" is not a Palette.LEAVES color' % [name, leaves])
		return
	var material := crown.mesh.surface_get_material(CROWN_SURFACE).duplicate() as StandardMaterial3D
	material.albedo_color = Palette.LEAVES[leaves]
	crown.set_surface_override_material(CROWN_SURFACE, material)

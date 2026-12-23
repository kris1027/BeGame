@tool
extends EditorScenePostImport
## Gives every imported model the flat look and loops its walking and idle moves.
##
## Set as the import script of every `.glb` in `assets/`, so Godot runs it on
## import. The `.glb` files themselves are never edited.

const WINDOWS_MATERIAL := "Windows"
const MATTE_ROUGHNESS := 1.0
const WINDOWS_ROUGHNESS := 0.25


func _post_import(scene: Node) -> Object:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for surface in node.mesh.get_surface_count():
			_flatten(node.mesh.surface_get_material(surface) as BaseMaterial3D)
	for player: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		for animation_name in player.get_animation_list():
			if _should_loop(animation_name):
				player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	return scene


func _flatten(material: BaseMaterial3D) -> void:
	if material == null:
		return
	var is_glass := material.resource_name == WINDOWS_MATERIAL
	material.roughness = WINDOWS_ROUGHNESS if is_glass else MATTE_ROUGHNESS
	material.metallic = 0.0


## Names look like `CharacterArmature|Walk`; only the part after the bar matters.
func _should_loop(animation_name: String) -> bool:
	var move := animation_name.get_slice("|", animation_name.get_slice_count("|") - 1)
	if move == "Run_Shoot":
		return false
	return move == "Walk" or move.begins_with("Idle") or move.begins_with("Run")

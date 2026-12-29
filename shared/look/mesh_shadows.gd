class_name MeshShadows
extends RefCounted
## Hides somebody the camera is too close to, but leaves their shadow.


## Draws only the shadows of `meshes`, or the whole meshes again.
static func set_only(meshes: Array[MeshInstance3D], enabled: bool) -> void:
	for mesh in meshes:
		mesh.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)

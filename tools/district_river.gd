extends RefCounted
## The water of the river: one flat strip without collision. The bed is part of the
## ground.

const WATER_WIDTH := 10.0
const WATER_LEVEL := -4.0


## The finished node, empty for a plan without a river. The caller owns it.
static func build(plan: StreetPlan) -> MeshInstance3D:
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if plan.ground.river.is_empty():
		return water
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for outline in FlatRegion.from_line(plan.ground.river, WATER_WIDTH).outers:
		var corners := Geometry2D.triangulate_polygon(outline)
		for index in corners.size():
			# Godot shows the side whose corners go clockwise.
			var first := index - index % 3
			var a := outline[corners[first]]
			var turn := (outline[corners[first + 1]] - a).cross(outline[corners[first + 2]] - a)
			var corner := corners[index if turn > 0.0 else first + 2 - index % 3]
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(outline[corner].x, WATER_LEVEL, outline[corner].y))
	var material := StandardMaterial3D.new()
	material.resource_name = "WATER"
	material.albedo_color = Palette.WATER
	surface.set_material(material)
	water.mesh = surface.commit()
	return water

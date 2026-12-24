extends "res://tests/test_case.gd"
## The layer constants match the names in `project.godot` (spec 0004 AC-8, AC-12).


func test_names_match_the_project() -> bool:
	var constants := (PhysicsLayers as Script).get_script_constant_map()
	expect_eq(constants.size(), 5, "every layer has a constant")
	for number in range(1, 33):
		var layer: String = ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % number)
		if not layer.is_empty():
			expect_eq(constants.get(layer.to_upper()), 1 << (number - 1), "layer %s" % layer)
	return true

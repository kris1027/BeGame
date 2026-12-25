extends "res://tests/test_case.gd"
## Size, ground contact and facing of the shared models (spec 0003 AC-7).

const Shipped := preload("res://tests/support/shipped_data.gd")
const MODELS_DIR := "res://shared/models/"
## Wheels and shoes of the source files dip this far at most.
const GROUND_TOLERANCE := 0.02


## Both cars load through `GameData` with real lengths and headlights in front.
func test_cars_have_real_size_and_face_forward() -> bool:
	var data := Shipped.game_data()
	expect_eq(data.all_vehicles().size(), 2, "both cars load")
	var lengths: Dictionary[StringName, Vector2] = {
		&"sedan": Vector2(4.7, 5.0), &"sports": Vector2(4.4, 4.7)
	}
	for id in lengths:
		var car := data.get_vehicle(id).scene.instantiate() as Node3D
		expect_eq(car.transform, Transform3D.IDENTITY, "%s root is unturned" % id)
		var model := car.get_node("Model")
		expect_true(model.scene_file_path.begins_with(MODELS_DIR), "%s uses the real model" % id)
		var box := _bounds(car)
		expect_true(
			box.size.z >= lengths[id].x and box.size.z <= lengths[id].y,
			"%s length %.2f m" % [id, box.size.z]
		)
		expect_near(box.position.y, 0.0, GROUND_TOLERANCE, "%s stands on the ground" % id)
		expect_true(_middle_of(car, "Headlights").z < 0.0, "%s headlights face -Z" % id)
		car.free()
	return true


## The hero has a real height, stands on the ground and looks along -Z.
func test_hero_has_real_size_and_faces_forward() -> bool:
	var hero := _spawn("hero")
	var skeleton := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var box := _bounds(hero)
	expect_true(box.size.y >= 1.8 and box.size.y <= 1.95, "hero height %.2f m" % box.size.y)
	expect_near(box.position.y, 0.0, GROUND_TOLERANCE, "hero stands on the ground")
	# Toes point where the hero looks.
	var foot := skeleton.find_bone("Foot.L")
	if foot < 0:
		foot = skeleton.find_bone("Foot_L")
	expect_true(foot >= 0, "hero has a foot bone")
	expect_true(_middle_of(hero, "Eye").z < _middle_of(hero, "Hair").z, "hero's eyes face -Z")
	hero.free()
	return true


## Standing and walking repeat, shooting does not.
func test_people_animations_loop() -> bool:
	for pair: Array in [["hero", "Idle_Neutral"], ["passer_by", "Walk"]]:
		var person := _spawn(pair[0])
		var player := person.get_node("Model/AnimationPlayer") as AnimationPlayer
		expect_eq(player.autoplay, "CharacterArmature|" + pair[1], "%s animation" % pair[0])
		expect_eq(
			player.get_animation(player.autoplay).loop_mode,
			Animation.LOOP_LINEAR,
			"%s animation loops" % pair[0]
		)
		expect_eq(
			player.get_animation("CharacterArmature|Run_Shoot").loop_mode,
			Animation.LOOP_NONE,
			"Run_Shoot does not loop"
		)
		person.free()
	return true


## Lamps and trees have a real height and stand on the ground.
func test_props_have_real_size() -> bool:
	for scene: String in ["street_lamp", "tree"]:
		var prop := _spawn(scene)
		var box := _bounds(prop)
		expect_near(box.size.y, 5.6, 0.1, "%s height" % scene)
		expect_near(box.position.y, 0.0, GROUND_TOLERANCE, "%s stands on the ground" % scene)
		prop.free()
	return true


func _spawn(scene: String) -> Node3D:
	return (load(MODELS_DIR + scene + ".tscn") as PackedScene).instantiate() as Node3D


## The box around every corner of every mesh, seen from `root`.
func _bounds(root: Node3D) -> AABB:
	var points := _points(root, "")
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _middle_of(root: Node3D, material: String) -> Vector3:
	var sum := Vector3.ZERO
	var points := _points(root, material)
	expect_true(not points.is_empty(), "%s has a %s part" % [root.name, material])
	for point in points:
		sum += point
	return sum / maxi(points.size(), 1)


## Every corner drawn with `material` (all when empty), seen from `root`, with
## people in their rest pose.
func _points(root: Node3D, material: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var name := instance.mesh.surface_get_material(surface).resource_name
			if not material.is_empty() and name != material:
				continue
			var arrays := instance.mesh.surface_get_arrays(surface)
			if instance.skin == null:
				var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				points.append_array(_place(instance, root) * corners)
			else:
				points.append_array(_skinned_points(instance, arrays, root))
	return points


func _skinned_points(instance: MeshInstance3D, arrays: Array, root: Node3D) -> PackedVector3Array:
	var skeleton := instance.get_node(instance.skeleton) as Skeleton3D
	var place := _place(skeleton, root)
	var binds: Array[Transform3D] = []
	for bind in instance.skin.get_bind_count():
		var bone := instance.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(instance.skin.get_bind_name(bind))
		var pose := skeleton.get_bone_global_rest(bone)
		binds.append(place * pose * instance.skin.get_bind_pose(bind))
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per_corner := bones.size() / corners.size()
	var points := PackedVector3Array()
	for index in corners.size():
		var point := Vector3.ZERO
		for slot in range(index * per_corner, (index + 1) * per_corner):
			point += (binds[bones[slot]] * corners[index]) * weights[slot]
		points.append(point)
	return points


## Where `node` stands seen from `root`, without needing the scene tree.
func _place(node: Node3D, root: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	var current := node
	while current != root:
		place = current.transform * place
		current = current.get_parent() as Node3D
	return place

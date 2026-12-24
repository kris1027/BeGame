extends "res://tests/test_case.gd"
## Which clip the hero shows, and how fast it plays (spec 0004 AC-7).

const HERO := preload("res://shared/models/hero.tscn")
const MOVE_PATH := "res://features/player/hero_move.tres"
const STEP := 1.0 / 120.0


## Standing, walking, running and sprinting have their own clip and speed.
func test_clips_follow_speed() -> bool:
	var hero := HERO.instantiate() as Node3D
	var player := _player(hero)
	var animation := _animation(player)
	var cases: Array[Array] = [
		[0.1, HeroAnimation.IDLE, 1.0],
		[0.3, HeroAnimation.WALK, 0.6],
		[1.6, HeroAnimation.WALK, 1.6 / 1.3],
		[5.0, HeroAnimation.RUN, 5.0 / 3.0],
		[7.5, HeroAnimation.RUN, 2.2],
		[0.0, HeroAnimation.IDLE, 1.0],
	]
	for case in cases:
		animation.update(STEP, case[0], true, false)
		expect_eq(player.current_animation, String(case[1]), "clip at %s m/s" % case[0])
		expect_near(player.get_playing_speed(), case[2], 0.001, "speed at %s m/s" % case[0])
	animation.free()
	hero.free()
	return true


## A new speed keeps the clip's place, so the feet do not jump back.
func test_new_speed_keeps_the_place() -> bool:
	var hero := HERO.instantiate() as Node3D
	var player := _player(hero)
	var animation := _animation(player)
	animation.update(STEP, 4.0, true, false)
	player.advance(0.2)
	var place := player.current_animation_position
	animation.update(STEP, 5.0, true, false)
	expect_true(place > 0.1, "the clip runs")
	expect_near(player.current_animation_position, place, 0.001, "place in the clip")
	animation.free()
	hero.free()
	return true


## The leap shows at once after a jump, late after a fall and never on a kerb.
func test_leap() -> bool:
	var hero := HERO.instantiate() as Node3D
	var player := _player(hero)
	var animation := _animation(player)
	animation.update(STEP, 5.0, true, false)
	for step in 17:
		animation.update(STEP, 5.0, false, false)
	expect_eq(player.current_animation, String(HeroAnimation.RUN), "no leap in a short fall")
	for step in 3:
		animation.update(STEP, 5.0, false, false)
	expect_eq(player.current_animation, String(HeroAnimation.LEAP), "a leap in a longer fall")
	animation.update(STEP, 5.0, true, false)
	expect_eq(player.current_animation, String(HeroAnimation.RUN), "runs on after landing")
	animation.update(STEP, 0.0, false, true)
	expect_eq(player.current_animation, String(HeroAnimation.LEAP), "a leap at once in a jump")
	expect_near(player.get_playing_speed(), 1.0, 0.001, "leap speed")
	animation.free()
	hero.free()
	return true


## The leap is the running pose at 0.3 s, for every bone that clip moves.
func test_leap_pose() -> bool:
	var poses: Array[Array] = []
	for clip: StringName in [HeroAnimation.RUN, HeroAnimation.LEAP]:
		var hero := HERO.instantiate() as Node3D
		(Engine.get_main_loop() as SceneTree).root.add_child(hero)
		var player := _player(hero)
		var animation := _animation(player)
		player.play(clip, 0.0)
		player.seek(HeroAnimation.LEAP_POSE_TIME if clip == HeroAnimation.RUN else 0.0, true)
		var skeleton := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var pose := []
		for bone in skeleton.get_bone_count():
			pose.append(skeleton.get_bone_global_pose(bone))
		poses.append(pose)
		var moved := not (pose[-1] as Transform3D).is_equal_approx(
			skeleton.get_bone_global_rest(skeleton.get_bone_count() - 1)
		)
		expect_true(moved, "%s poses the hero" % clip)
		animation.free()
		hero.free()
	for bone in poses[0].size():
		var run: Transform3D = poses[0][bone]
		var leap: Transform3D = poses[1][bone]
		expect_true(run.origin.distance_to(leap.origin) < 0.001, "bone %d" % bone)
	return true


func _player(hero: Node3D) -> AnimationPlayer:
	return hero.get_node("Model/AnimationPlayer") as AnimationPlayer


func _animation(player: AnimationPlayer) -> HeroAnimation:
	var animation := HeroAnimation.new()
	animation.setup(player, load(MOVE_PATH) as HeroMoveData)
	return animation

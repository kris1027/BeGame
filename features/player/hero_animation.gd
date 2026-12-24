class_name HeroAnimation
extends Node
## Picks the hero's animation clip and its speed from how they move. The model has
## no jump, so this makes a leap: one still pose taken out of the running clip.

const IDLE := &"CharacterArmature|Idle_Neutral"
const WALK := &"CharacterArmature|Walk"
const RUN := &"CharacterArmature|Run"
const LEAP := &"hero/leap"
const LEAP_LIBRARY := &"hero"
const LEAP_NAME := &"leap"
## Moment of the running clip that looks like a leap.
const LEAP_POSE_TIME := 0.3
const BLEND_TIME := 0.15
## Slower than the first is standing, slower than the second is walking.
const WALK_FROM := 0.2
const RUN_FROM := 2.5
const SLOWEST_CLIP := 0.6
const FASTEST_CLIP := 2.2
## A fall shorter than this shows no leap, so kerbs never trigger it.
const FALL_BEFORE_LEAP := 0.15

var _player: AnimationPlayer
var _data: HeroMoveData
var _air_time := 0.0
var _leaps := false


## Call once, before `update()`. `player` belongs to the hero's model.
func setup(player: AnimationPlayer, data: HeroMoveData) -> void:
	_player = player
	_data = data
	_add_leap()


## Plays the right clip. Call it every physics step, after moving. `jumped` is
## true only on the step of the jump.
func update(delta: float, flat_speed: float, on_floor: bool, jumped: bool) -> void:
	if on_floor:
		_air_time = 0.0
		_leaps = false
	else:
		_air_time += delta
		_leaps = _leaps or jumped or _air_time > FALL_BEFORE_LEAP
	if _leaps:
		_play(LEAP if _player.has_animation(LEAP) else IDLE, 1.0)
	elif flat_speed < WALK_FROM:
		_play(IDLE, 1.0)
	elif flat_speed < RUN_FROM:
		_play(WALK, _clip_speed(flat_speed, _data.walk_clip_speed))
	else:
		_play(RUN, _clip_speed(flat_speed, _data.run_clip_speed))


func _clip_speed(flat_speed: float, natural_speed: float) -> float:
	return clampf(flat_speed / natural_speed, SLOWEST_CLIP, FASTEST_CLIP)


## Playing the clip that already plays keeps its place and only changes its speed.
## The blend time goes along each time, because 0 would cut a blend short.
func _play(clip: StringName, speed: float) -> void:
	var is_same := _player.is_playing() and _player.current_animation == clip
	if is_same and is_equal_approx(_player.get_playing_speed(), speed):
		return
	_player.play(clip, BLEND_TIME, speed)


func _add_leap() -> void:
	if _player.has_animation(LEAP):
		return
	if not _player.has_animation(RUN):
		push_error("HeroAnimation: the model has no %s clip to make the leap from" % RUN)
		return
	var library := AnimationLibrary.new()
	library.add_animation(LEAP_NAME, _still_pose(_player.get_animation(RUN), LEAP_POSE_TIME))
	_player.add_animation_library(LEAP_LIBRARY, library)


func _still_pose(clip: Animation, time: float) -> Animation:
	var pose := Animation.new()
	pose.loop_mode = Animation.LOOP_LINEAR
	for track in clip.get_track_count():
		var type := clip.track_get_type(track)
		var value: Variant
		match type:
			Animation.TYPE_POSITION_3D:
				value = clip.position_track_interpolate(track, time)
			Animation.TYPE_ROTATION_3D:
				value = clip.rotation_track_interpolate(track, time)
			Animation.TYPE_SCALE_3D:
				value = clip.scale_track_interpolate(track, time)
			_:
				continue
		var copy := pose.add_track(type)
		pose.track_set_path(copy, clip.track_get_path(track))
		pose.track_insert_key(copy, 0.0, value)
	return pose

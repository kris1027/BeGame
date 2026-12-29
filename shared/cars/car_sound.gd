class_name CarSound
extends RefCounted
## What you hear of a car: engine, tyres, wind and hits. A sound that is not set stays
## silent. Players are made when they are first needed.

const BUS := &"Effects"
const SILENT_DB := -60.0
## The engine has this many made up gears. Each but the first starts this far up.
const GEARS := 5.0
const GEAR_START := 0.45
## How fast tyres and wind get louder or quieter, in decibels per second.
const FADE_DB := 200.0
const MOST_HITS := 3
## How far away a car is still at full loudness.
const NEAR := 8.0

var _car: Car
var _sounds: CarSoundData
var _engine: AudioStreamPlayer3D
var _tyres: AudioStreamPlayer3D
var _wind: AudioStreamPlayer
var _hits: Dictionary[AudioStream, AudioStreamPlayer3D] = {}


func _init(car: Car, sounds: CarSoundData) -> void:
	_car = car
	_sounds = sounds


## Follows what the car does now.
func step(delta: float, is_sliding: bool) -> void:
	_run_engine(delta)
	if _sounds.tyre_loop != null and (is_sliding or _tyres != null):
		if _tyres == null:
			_tyres = _add_player(_sounds.tyre_loop)
		_fade(_tyres, _sounds.tyre_db if is_sliding else SILENT_DB, FADE_DB * delta)
	_blow_wind(delta)


## Goes quiet at once, for a car that falls asleep.
func rest() -> void:
	for player: AudioStreamPlayer3D in [_engine, _tyres]:
		if player != null:
			player.stop()
	if _wind != null:
		_wind.stop()


## The sound of a crash, as a change of speed in m/s.
func hit(strength: float, place: Vector3) -> void:
	var is_heavy := strength >= _sounds.heavy_from
	_play_hit(_sounds.heavy_hit if is_heavy else _sounds.light_hit, strength, place)


## The sound of something the car broke.
func break_part(part: BreakablePart) -> void:
	var stream := _sounds.metal_hit if part.is_metal else _sounds.wood_break
	_play_hit(stream, _car.linear_velocity.length(), part.global_position)


## Pitch of the engine at `ratio` of the top speed: it climbs in every gear.
func engine_pitch(ratio: float) -> float:
	var place := clampf(ratio, 0.0, 1.0) * GEARS
	var gear := minf(floorf(place), GEARS - 1.0)
	var share := lerpf(0.0 if gear == 0.0 else GEAR_START, 1.0, place - gear)
	return lerpf(_car.data.engine_pitch_low, _car.data.engine_pitch_high, share)


## Loudness of a hit of this strength, in decibels.
func hit_loudness(strength: float) -> float:
	var share := inverse_lerp(_sounds.hit_from, _sounds.hit_full, strength)
	return lerpf(_sounds.hit_quiet_db, _sounds.hit_loud_db, clampf(share, 0.0, 1.0))


func _run_engine(delta: float) -> void:
	if _car.data.engine_sound == null:
		return
	if _car.is_driven():
		if _engine == null:
			_engine = _add_player(_car.data.engine_sound)
		_engine.pitch_scale = engine_pitch(absf(_car.forward_speed()) / _car.data.top_speed)
		var has_gas := not is_zero_approx(_car.gas) and not _car.is_braking()
		var goal := _sounds.engine_gas_db if has_gas else _sounds.engine_coast_db
		_fade(_engine, goal, FADE_DB * delta)
	elif _engine != null:
		var fall := (_sounds.engine_gas_db - SILENT_DB) / _sounds.engine_fade
		_fade(_engine, SILENT_DB, fall * delta)


## Only the player hears it, so it has no place in the world.
func _blow_wind(delta: float) -> void:
	if _sounds.wind_loop == null or (_wind == null and not _car.is_driven()):
		return
	if _wind == null:
		_wind = AudioStreamPlayer.new()
		_wind.stream = _sounds.wind_loop
		_wind.volume_db = SILENT_DB
		_wind.bus = BUS
		_car.add_child(_wind)
	var speed := _car.linear_velocity.length() if _car.is_driven() else 0.0
	var share := clampf(inverse_lerp(_sounds.wind_from, _sounds.wind_full, speed), 0.0, 1.0)
	var goal := maxf(_sounds.wind_db + linear_to_db(share), SILENT_DB) if share > 0.0 else SILENT_DB
	_wind.volume_db = move_toward(_wind.volume_db, goal, FADE_DB * delta)
	if _wind.playing != _is_heard(_wind.volume_db):
		_wind.playing = not _wind.playing


## Moves the loudness of a loop, and stops it when it cannot be heard.
func _fade(player: AudioStreamPlayer3D, goal: float, most: float) -> void:
	player.volume_db = move_toward(player.volume_db, goal, most)
	if player.playing != _is_heard(player.volume_db):
		player.playing = not player.playing


func _is_heard(volume: float) -> bool:
	return volume > SILENT_DB


func _play_hit(stream: AudioStream, strength: float, place: Vector3) -> void:
	if stream == null:
		return
	if not _hits.has(stream):
		_hits[stream] = _add_player(stream)
		_hits[stream].max_polyphony = MOST_HITS
	var player := _hits[stream]
	player.global_position = place
	player.volume_db = hit_loudness(strength)
	player.play()


func _add_player(stream: AudioStream) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = SILENT_DB
	player.unit_size = NEAR
	player.bus = BUS
	_car.add_child(player)
	return player

extends "res://tests/test_case.gd"
## Engine, tyres, wind and hits (spec 0006 AC-14, AC-19).

const CarStage := preload("res://tests/support/car_stage.gd")


## The pitch climbs in every gear and drops in between, from low to high.
func test_engine_pitch() -> bool:
	var stage := CarStage.open()
	var car := stage.add_car("sedan", CarStage.on_floor(0.0, 0.0))
	var sound := CarSound.new(car, load(CarStage.SOUNDS_PATH) as CarSoundData)
	expect_near(sound.engine_pitch(0.0), 0.7, 0.001, "lowest standing still")
	expect_near(sound.engine_pitch(1.0), 1.6, 0.001, "highest at top speed")
	expect_near(sound.engine_pitch(0.2), 0.7 + 0.45 * 0.9, 0.001, "second gear")
	var drops := 0
	var before := 0.0
	for step in 101:
		var pitch := sound.engine_pitch(step / 100.0)
		drops += int(pitch < before)
		before = pitch
	expect_eq(drops, 4, "four gear changes")
	expect_near(sound.hit_loudness(1.0), -20.0, 0.001, "a small hit is quiet")
	expect_near(sound.hit_loudness(30.0), 0.0, 0.001, "a big one is loud")
	stage.close()
	return true


## Only a driven car has a running engine, and it goes quiet when you get out. All
## sounds use the `Effects` bus. Missing ones are silent and no error.
func test_sounds() -> bool:
	expect_true(AudioServer.get_bus_index(CarSound.BUS) > 0, "the bus is there")
	var stage := CarStage.open()
	var data := CarStage.data_of("sedan").duplicate() as VehicleData
	var sounds := (load(CarStage.SOUNDS_PATH) as CarSoundData).duplicate() as CarSoundData
	data.engine_sound = _loop()
	for field: String in [
		"tyre_loop", "wind_loop", "light_hit", "heavy_hit", "wood_break", "metal_hit"
	]:
		sounds.set(field, _loop())
	var car := data.scene.instantiate() as Car
	stage.add_child(car)
	car.setup(data, CarWorld.new(load(CarStage.FEEL_PATH) as CarFeelData, sounds, null, -INF))
	await stage.seconds(0.2)
	expect_eq(_players(car).size(), 0, "a parked car is silent")
	car.set_driven(true)
	car.set_controls(1.0, 0.0, false)
	await stage.seconds(0.5)
	expect_true(_is_playing(car, data.engine_sound), "the engine runs")
	car.linear_velocity = -car.global_basis.z * 25.0
	car.set_controls(0.0, 1.0, true)
	await stage.seconds(0.5)
	expect_true(_is_playing(car, sounds.tyre_loop), "tyres squeal")
	expect_true(_is_playing(car, sounds.wind_loop), "wind blows")
	car.crashed.emit(2.0, Vector3.ZERO)
	expect_true(_is_playing(car, sounds.light_hit), "a light hit")
	car.crashed.emit(9.0, Vector3.ZERO)
	expect_true(_is_playing(car, sounds.heavy_hit), "a heavy hit")
	for player in _players(car):
		expect_eq(player.get(&"bus"), CarSound.BUS, "on the bus")
	car.set_driven(false)
	await stage.seconds(0.4)
	expect_true(not _is_playing(car, data.engine_sound), "the engine is quiet after")
	expect_true(not _is_playing(car, sounds.wind_loop), "and the wind")
	stage.close()
	return true


func _is_playing(car: Car, stream: AudioStream) -> bool:
	return _players(car).any(
		func(player: Node) -> bool:
			return player.get(&"stream") == stream and player.get(&"playing")
	)


func _players(car: Car) -> Array[Node]:
	return car.get_children().filter(
		func(node: Node) -> bool: return node is AudioStreamPlayer3D or node is AudioStreamPlayer
	)


## Two seconds of silence that repeats.
func _loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.data = PackedByteArray()
	stream.data.resize(22050 * 2)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 22050
	return stream

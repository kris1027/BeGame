extends "res://tests/test_case.gd"
## Crashes, health, effects and sound (spec 0006 AC-12, AC-14, AC-15, AC-19).

const CarStage := preload("res://tests/support/car_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const KMH := 3.6
## South of the big mound, looking at it, and where its top is.
const JUMP_START := Vector2(38.0, 150.0)
const MOUND_TOP_Z := 118.0


## Every told crash of a car: how hard, in which physics step, and the health it cost.
class CrashLog:
	var strengths: Array[float] = []
	var steps: Array[int] = []
	var losses: Array[float] = []

	var _health: float
	var _last_loss := 0.0
	var _last_loss_step := -1
	var _biggest_loss := 0.0

	func _init(car: Car) -> void:
		_health = car.get_health()
		car.health_changed.connect(_on_health_changed)
		car.crashed.connect(_on_crashed)

	## Whether the step that cost the most health was told.
	func hardest_loss_is_told() -> bool:
		return _biggest_loss > 0.0 and losses.has(_biggest_loss)

	func _on_health_changed(health: float) -> void:
		_last_loss = _health - health
		_last_loss_step = Engine.get_physics_frames()
		_biggest_loss = maxf(_biggest_loss, _last_loss)
		_health = health

	## Comes right after the health of the same step.
	func _on_crashed(strength: float, _place: Vector3) -> void:
		var step := Engine.get_physics_frames()
		strengths.append(strength)
		steps.append(step)
		losses.append(_last_loss if step == _last_loss_step else 0.0)


## Health falls by the strength of the crash, and never below 0.
func test_wall() -> bool:
	var losses: Array[float] = []
	for speed_kmh: float in [10.0, 18.0, 54.0, 108.0]:
		var stage := CarStage.open()
		stage.add_box(Vector3(0.0, 5.0, -2.0), Vector3(20.0, 5.0, 2.0))
		var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 2.0), speed_kmh / KMH)
		var crashes: Array[float] = []
		var told: Array[float] = []
		car.crashed.connect(
			func(strength: float, _place: Vector3) -> void: crashes.append(strength)
		)
		car.health_changed.connect(func(health: float) -> void: told.append(health))
		await stage.seconds(1.5)
		var lost := car.data.max_health - car.get_health()
		losses.append(lost)
		expect_true(not crashes.is_empty(), "%d km/h is told" % speed_kmh)
		var formula := maxf(crashes.max() - 3.0, 0.0) * 25.0
		expect_near(lost, formula, 40.0, "%d km/h: strength %.1f" % [speed_kmh, crashes.max()])
		expect_eq(told.is_empty(), lost == 0.0, "health is told when it changes")
		for index in 5:
			car.hurt(400.0)
		expect_eq(car.get_health(), 0.0, "never below 0")
		stage.close()
	expect_eq(losses[0], 0.0, "a small bump is free")
	expect_true(
		losses[2] > 200.0 and losses[3] > losses[2] * 2.0, "faster hurts more: %s" % [losses]
	)
	return true


## A light first touch does not hide the hard hit right after it.
func test_hard_landing_is_told() -> bool:
	for id: String in ["sedan", "sports"]:
		var stage := CarStage.open()
		var nose_down := Basis(Vector3.RIGHT, deg_to_rad(-15.0))
		var car := stage.add_driven(id, Transform3D(nose_down, Vector3.UP * 10.0), 20.0)
		# Every hit costs health here, so the log knows about those that are not told.
		car.feel = car.feel.duplicate() as CarFeelData
		car.feel.crash_from = 1.0
		car.feel.landing_from = 1.0
		var log := CrashLog.new(car)
		await stage.seconds(2.0)
		var told := log.strengths
		expect_true(told.size() > 1, "%s: touches, then hits" % id)
		if told.size() > 1:
			expect_true(told.max() > told[0] + 1.0, "%s: the first is not the hardest" % id)
		expect_true(log.hardest_loss_is_told(), "%s: the hardest is told" % id)
		for index in range(1, told.size()):
			var is_soon := (
				log.steps[index] - log.steps[index - 1] < 0.15 * CarStage.STEPS_PER_SECOND
			)
			expect_true(not is_soon or told[index] > told[index - 1], "%s: no weaker one soon" % id)
		stage.close()
	return true


## A fall on the wheels hurts from `landing_from`, one on the roof or the side from
## `crash_from` like any crash.
func test_falls() -> bool:
	var falls: Dictionary[String, Array] = {
		"wheels": [Vector3.ZERO, 6.0],
		"roof": [Vector3(0.0, 0.0, PI), 7.0],
		"side": [Vector3(0.0, 0.0, PI / 2.0), 7.0],
	}
	for id: String in ["sedan", "sports"]:
		for fall in falls:
			var label := "%s on its %s" % [id, fall]
			var stage := CarStage.open()
			var turn := Basis.from_euler(falls[fall][0])
			# Nobody inside, so it does not level itself on the way down.
			var car := stage.add_car(id, Transform3D(turn, Vector3.UP * float(falls[fall][1])))
			var log := CrashLog.new(car)
			await stage.seconds(2.0)
			var limit := car.feel.landing_from if fall == "wheels" else car.feel.crash_from
			expect_true(not log.strengths.is_empty(), "%s is told" % label)
			if not log.strengths.is_empty():
				var hardest: float = log.strengths.max()
				var lost := log.losses[log.strengths.find(hardest)]
				expect_true(hardest > limit, "%s is hard: %.1f" % [label, hardest])
				expect_near(lost, (hardest - limit) * car.feel.crash_damage, 0.1, label)
			stage.close()
	return true


## A normal jump over the big mound is free, but still heard.
func test_jumps_are_free() -> bool:
	var stage := CarStage.open_on(DistrictStage.ground())
	await stage.steps(2)
	for id: String in ["sedan", "sports"]:
		for speed_kmh: float in [65.0, 88.0, 105.0]:
			var label := "%s at %d km/h" % [id, speed_kmh]
			var place := DistrictStage.on_ground(stage, JUMP_START)
			var car := stage.add_driven(id, Transform3D(Basis.IDENTITY, place), speed_kmh / KMH)
			var log := CrashLog.new(car)
			var flown := 0
			for step in 4 * CarStage.STEPS_PER_SECOND:
				var is_before := car.position.z > MOUND_TOP_Z
				var gas := speed_kmh / KMH - car.forward_speed() if is_before else 1.0
				car.set_controls(gas, 0.0, false)
				await stage.steps(1)
				flown += int(car.count_wheels_down() == 0)
			expect_true(flown > 20, "%s flies: %d steps" % [label, flown])
			expect_true(not log.strengths.is_empty(), "%s: the landing is told" % label)
			expect_eq(car.get_health(), car.data.max_health, "%s costs nothing" % label)
			car.free()
	stage.close()
	return true


## A broken car drives exactly like a new one.
func test_health_changes_nothing_else() -> bool:
	var stage := CarStage.open()
	var fresh := stage.add_driven("sports", CarStage.on_floor(0.0, 0.0))
	var broken := stage.add_driven("sports", CarStage.on_floor(50.0, 0.0))
	broken.hurt(10000.0)
	for controls: Array in [[1.0, 0.0, false], [1.0, 0.6, false], [0.0, 1.0, true]]:
		for car: Car in [fresh, broken]:
			car.set_controls(controls[0], controls[1], controls[2])
		await stage.seconds(2.0)
	expect_near(broken.position.z, fresh.position.z, 0.2, "as far")
	expect_near(broken.position.x - 50.0, fresh.position.x, 0.2, "the same way")
	stage.close()
	return true


## No smoke, then light below half, then dark below a quarter, on a sleeping car too.
func test_damage_smoke() -> bool:
	var stage := CarStage.open()
	var car := stage.add_car("sedan", CarStage.on_floor(0.0, 0.0))
	car.hurt(500.0)
	expect_eq(_puffs(car).size(), 0, "none at half")
	car.hurt(1.0)
	expect_eq(_color(_puffs(car)[0]), Palette.SMOKE_LIGHT, "light below half")
	car.hurt(250.0)
	await stage.seconds(2.0)
	expect_eq(_puffs(car).size(), 1, "one smoke")
	expect_eq(_color(_puffs(car)[0]), Palette.SMOKE_DARK, "dark below a quarter")
	expect_true(car.sleeping and _puffs(car)[0].emitting, "goes on while the car sleeps")
	stage.close()
	return true


## A slide smokes and leaves marks on a road. On grass it throws dust instead.
func test_slide_effects() -> bool:
	for is_hard: bool in [true, false]:
		var stage := CarStage.open()
		var roads := null if is_hard else RoadFinder.new(StreetPlan.new())
		var car := stage.add_driven("sedan", CarStage.on_floor(0.0, 0.0), 17.0, roads)
		var marks: Array[float] = []
		car.skidded.connect(
			func(from: Vector3, to: Vector3, up: Vector3) -> void:
				marks.append(from.distance_to(to))
				expect_true(up.y > 0.99 and absf(from.y) < 0.01, "marks lie on the ground")
		)
		car.set_controls(1.0, 0.0, false)
		await stage.seconds(0.3)
		expect_eq(marks.size(), 0, "no marks straight on")
		car.set_controls(0.0, 1.0, true)
		await stage.seconds(0.6)
		var colors: Array[Color] = []
		for puffs in _puffs(car):
			if puffs.emitting:
				colors.append(_color(puffs))
		if is_hard:
			expect_eq(colors, [Palette.SMOKE_LIGHT, Palette.SMOKE_LIGHT], "smoke, hard ground")
			expect_true(marks.size() > 10 and marks.max() <= 0.6, "marks: %d" % marks.size())
		else:
			expect_eq(colors, [Palette.DUST, Palette.DUST], "dust on soft ground")
			expect_eq(marks.size(), 0, "no marks on grass")
		car.set_driven(false)
		await stage.seconds(5.0)
		expect_true(car.sleeping, "falls asleep after")
		for puffs in _puffs(car):
			expect_true(not puffs.emitting, "and everything stops")
		stage.close()
	return true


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


func _puffs(car: Car) -> Array[Puffs]:
	var found: Array[Puffs] = []
	for node in car.get_children():
		if node is Puffs and not node.is_queued_for_deletion() and not (node as Puffs).one_shot:
			found.append(node)
	return found


func _color(puffs: Puffs) -> Color:
	return ((puffs.mesh as SphereMesh).material as StandardMaterial3D).albedo_color

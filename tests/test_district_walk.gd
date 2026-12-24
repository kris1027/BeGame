extends "res://tests/test_case.gd"
## The hero on the streets of the district: kerbs and both walking loops (spec 0005
## AC-2, AC-3).

const WalkStage := preload("res://tests/support/walk_stage.gd")
const DistrictStage := preload("res://tests/support/district_stage.gd")
const SPEEDS: Dictionary[float, Array] = {5.0: [], 7.5: [&"sprint"], 1.6: [&"walk"]}
const KERB_SPOTS: Array[Vector2] = [
	Vector2(0, -60),
	Vector2(0, -25),
	Vector2(68, -40),
	Vector2(100, -200.5),
	Vector2(-7, -160),
	Vector2(30, -102),
	Vector2(6, 31),
	Vector2(1, -101),
	Vector2(71, 42),
	Vector2(-12.5, -213),
	Vector2(108, 56.5),
]
const DIRECTIONS := 12
## Each run ends this far from its spot, past the kerb and before the fences.
const RUN_M := 4.7
## 0.2 seconds to get up to speed.
const START_STEPS := 24
const LOOPS: Dictionary[String, Array] = {
	"outer": [&"do_wilgi", &"cegielniana", &"ciesielska", &"zakopianska_south"],
	"inner": [&"do_wilgi", &"hoffmanowej", &"deotymy"],
}


## From the middle of the road over the generated kerbs in 12 directions, at
## every speed, without slowing or leaving the floor.
func test_kerbs() -> bool:
	for speed in SPEEDS:
		await _check_kerbs(speed)
	return true


## A hero sprints along the middle of every street of both loops.
func test_walking_loops() -> bool:
	var stage := WalkStage.open_on(DistrictStage.blocks())
	await stage.steps(2)
	var routes: Dictionary[String, StreetLine] = {}
	var heroes: Dictionary[String, Player] = {}
	var progress: Dictionary[String, float] = {}
	for loop in LOOPS:
		var ids: Array[StringName] = []
		ids.assign(LOOPS[loop])
		routes[loop] = _loop(ids)
		var start := DistrictStage.on_ground(stage, routes[loop].points[0])
		heroes[loop] = stage.add_hero(start + Vector3.UP * 0.05)
		progress[loop] = 0.0
	stage.hold([&"move_forward", &"sprint"])
	var left := heroes.size()
	var steps := 0
	var limit := ceili(routes["outer"].length / 7.5 * 1.1 * Engine.physics_ticks_per_second)
	while left > 0 and steps < limit:
		left = 0
		for loop in heroes:
			if progress[loop] < routes[loop].length:
				left += 1
				progress[loop] = _follow(heroes[loop], routes[loop], progress[loop])
				if progress[loop] >= routes[loop].length:
					heroes[loop].set_control(false)
		await stage.steps(1)
		steps += 1
	for loop in heroes:
		expect_true(
			progress[loop] >= routes[loop].length,
			"%s loop, got to %.0f of %.0f m" % [loop, progress[loop], routes[loop].length]
		)
	stage.close()
	return true


## The hero's way along `route`: turns them to a point just ahead. Returns how far
## they got.
func _follow(hero: Player, route: StreetLine, progress: float) -> float:
	var place := Vector2(hero.position.x, hero.position.z)
	while progress < route.length and place.distance_to(route.point_at(progress + 1.5)) < 1.6:
		progress += 0.1
	var way := route.point_at(progress + 1.5) - place
	WalkStage.turn_view(hero, atan2(-way.x, -way.y))
	return progress


## Along the middles of the streets, cut where the next street starts.
func _loop(ids: Array[StringName]) -> StreetLine:
	var plan := DistrictStage.plan()
	var points := PackedVector2Array()
	for index in ids.size():
		var line := plan.find_street(ids[index]).line()
		var before := plan.find_street(ids[index - 1]).line()
		var after := plan.find_street(ids[(index + 1) % ids.size()]).line()
		points.append_array(_between(line, _meeting(line, before), _meeting(line, after)))
	points.append(points[0])
	return StreetLine.new(points)


## The point of `line` nearest to `other`.
func _meeting(line: StreetLine, other: StreetLine) -> Vector2:
	var best := line.points[0]
	for metre in ceili(line.length) + 1:
		var candidate := line.point_at(metre)
		if other.distance_to(candidate) < other.distance_to(best) - 0.01:
			best = candidate
	return best


func _between(line: StreetLine, from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := 0
	var end := 0
	for metre in ceili(line.length) + 1:
		if line.point_at(metre).distance_to(from) < line.point_at(start).distance_to(from):
			start = metre
		if line.point_at(metre).distance_to(to) < line.point_at(end).distance_to(to):
			end = metre
	var points := PackedVector2Array()
	for metre in absi(end - start) + 1:
		points.append(line.point_at(start + metre * signi(end - start)))
	return points


func _check_kerbs(speed: float) -> void:
	var stage := WalkStage.open_on(DistrictStage.ground())
	await stage.steps(2)
	var labels: Dictionary[Player, String] = {}
	var starts: Dictionary[Player, Vector2] = {}
	for spot in KERB_SPOTS:
		for direction in DIRECTIONS:
			var yaw := TAU * direction / DIRECTIONS
			var place := DistrictStage.on_ground(stage, spot) + Vector3.UP * 0.02
			var hero := stage.add_hero(place, yaw)
			labels[hero] = "%s m/s from %s at %d°" % [speed, spot, roundi(rad_to_deg(yaw))]
			starts[hero] = spot
	await stage.steps(3)
	var actions: Array[StringName] = [&"move_forward"]
	actions.append_array(SPEEDS[speed])
	stage.hold(actions)
	await stage.steps(START_STEPS)
	var slowest: Dictionary[Player, float] = {}
	var in_air: Dictionary[Player, bool] = {}
	var running: Array[Player] = labels.keys()
	while not running.is_empty():
		await stage.steps(1)
		for hero: Player in running.duplicate():
			slowest[hero] = minf(slowest.get(hero, INF), stage.flat_speed(hero))
			in_air[hero] = in_air.get(hero, false) or not hero.is_on_floor()
			var way := Vector2(hero.position.x, hero.position.z).distance_to(starts[hero])
			if way >= RUN_M or slowest[hero] < speed * 0.5:
				running.erase(hero)
				hero.set_control(false)
	for hero in labels:
		var label := labels[hero]
		expect_true(slowest[hero] >= speed * 0.95, "%s slowed to %.2f" % [label, slowest[hero]])
		expect_true(not in_air[hero], "%s stays on the floor" % label)
	stage.close()

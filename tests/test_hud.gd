extends "res://tests/test_case.gd"
## Money text, following the player's money, and the HUD layout at every window
## shape (spec 0003 AC-8, AC-10).

const Shipped := preload("res://tests/support/shipped_data.gd")
const HUD_PATH := "res://features/hud/hud.tscn"
const EDGE := 48.0
## Sizes the HUD sees after scaling. The first also covers 1280 x 720, the last
## is what a 1280 x 800 window gives.
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1920, 1200)]
## Each fills two lines at its width.
const LONG_GOAL := "Drive the car to the garage behind the tram depot without a single scratch"
const LONG_PLACE := (
	"Łagiewniki, ulica Do Wilgi, the last house before the footbridge over the river,"
	+ " next to the old tram depot"
)
const LONG_LINE := (
	"Lose the cops, leave the car behind the garages, then meet me by the river and"
	+ " do not tell anyone where you are."
)


## Thousands are grouped, with spaces that never break a line.
func test_money_text() -> bool:
	var cases: Dictionary[int, String] = {
		0: "0_zł",
		999: "999_zł",
		1000: "1_000_zł",
		1250: "1_250_zł",
		999_999_999: "999_999_999_zł",
	}
	for amount in cases:
		var expected := cases[amount].replace("_", MoneyText.NO_BREAK_SPACE)
		expect_eq(MoneyText.format(amount), expected, "%d" % amount)
	return true


## The HUD follows the latest progress it was given, and hides without one.
func test_hud_follows_money() -> bool:
	var hud := _add_hud(_tree().root)
	var money := hud.get_node("%Money") as Label
	var progress := Shipped.started_progress()
	hud.setup(progress)
	expect_eq(money.text, MoneyText.format(0), "a new game shows 0 zł")
	progress.add_money(1250)
	expect_eq(money.text, MoneyText.format(1250), "earned money shows")
	var other := Shipped.started_progress()
	hud.setup(other)
	progress.add_money(5)
	expect_eq(money.text, MoneyText.format(0), "the old progress is no longer followed")
	hud.setup(null)
	expect_true(not hud.visible, "no progress hides the HUD")
	hud.setup(other)
	expect_true(hud.visible, "a progress shows it again")
	hud.free()
	return true


## Health is clamped, and everything but money starts hidden, then shows and hides
## on its own.
func test_hud_values() -> bool:
	var hud := _add_hud(_tree().root)
	var health := hud.get_node("%Health") as ProgressBar
	var subtitle := hud.get_node("%Subtitle") as Label
	var goal := hud.get_node("%Goal") as Label
	var place := hud.get_node("%Place") as Label
	for part: Control in [health, goal, place, subtitle]:
		expect_true(not part.visible, "%s starts hidden" % part.name)
	for pair: Array in [[0.72, 0.72], [0.0, 0.0], [1.5, 1.0], [-1.0, 0.0], [NAN, 0.0]]:
		hud.set_health(pair[0])
		expect_near(health.value, pair[1], 0.001, "health %s" % pair[0])
	expect_true(health.visible, "the first health shows the bar")
	hud.show_subtitle("Marek", "Go.")
	expect_eq(subtitle.text, "Marek: Go.", "speaker and line")
	hud.show_subtitle("", "Go.")
	expect_eq(subtitle.text, "Go.", "no speaker")
	hud.hide_subtitle()
	expect_true(not subtitle.visible, "subtitle hides")
	hud.show_place("Place")
	expect_true(place.visible and not goal.visible, "a place shows without a goal")
	hud.show_mission("Goal")
	expect_true(goal.visible, "the goal shows")
	hud.hide_mission()
	expect_true(place.visible and not goal.visible, "only the goal hides")
	hud.hide_place()
	expect_true(not place.visible, "the place hides")
	hud.free()
	return true


## The longest texts stay on screen and apart at every window shape.
func test_layout_at_every_screen() -> bool:
	for screen in SCREENS:
		var viewport := SubViewport.new()
		viewport.size = screen
		_tree().root.add_child(viewport)
		var hud := _add_hud(viewport)
		var progress := Shipped.started_progress()
		progress.add_money(PlayerProgress.MONEY_CAP)
		hud.setup(progress)
		hud.set_health(1.0)
		hud.show_mission(LONG_GOAL)
		hud.show_place(LONG_PLACE)
		hud.show_subtitle("Marek", LONG_LINE)
		for frame in 3:
			await _tree().process_frame
		_check_layout(hud, Vector2(screen))
		viewport.free()
	return true


## Text over two lines is cut and stays on two lines.
func test_too_long_text_is_cut() -> bool:
	var hud := _add_hud(_tree().root)
	hud.show_subtitle("Marek", LONG_LINE + LONG_LINE)
	for frame in 3:
		await _tree().process_frame
	var subtitle := hud.get_node("%Subtitle") as Label
	expect_eq(subtitle.get_visible_line_count(), 2, "two lines stay visible")
	expect_eq(
		subtitle.text_overrun_behavior, TextServer.OVERRUN_TRIM_ELLIPSIS, "the cut shows as …"
	)
	hud.free()
	return true


func _check_layout(hud: Hud, screen: Vector2) -> void:
	var inside := Rect2(Vector2.ZERO, screen).grow(-EDGE + 0.5)
	var rects: Dictionary[String, Rect2] = {}
	for name: String in ["Goal", "Place", "Money", "Health", "Subtitle"]:
		rects[name] = (hud.get_node("%" + name) as Control).get_global_rect()
	rects["MinimapSpace"] = (hud.get_node("Layout/MinimapSpace") as Control).get_global_rect()
	for name in rects:
		expect_true(rects[name].has_area(), "%s has a size at %s" % [name, screen])
		expect_true(inside.encloses(rects[name]), "%s is inside %s" % [name, screen])
		for other in rects:
			if name < other:
				var overlaps := rects[name].intersects(rects[other])
				expect_true(not overlaps, "%s and %s apart at %s" % [name, other, screen])
	expect_near(rects["Money"].end.x, screen.x - EDGE, 0.5, "money hugs the right edge")
	expect_near(rects["Subtitle"].end.y, screen.y - EDGE, 0.5, "subtitle hugs the bottom")
	expect_near(rects["Subtitle"].get_center().x, screen.x / 2.0, 0.5, "subtitle is centred")
	expect_eq(rects["Health"].size, Vector2(276.0, 14.0), "health bar size")
	for name: String in ["Goal", "Place", "Subtitle"]:
		var label := hud.get_node("%" + name) as Label
		expect_eq(label.get_line_count(), 2, "%s fills two lines" % name)


func _add_hud(parent: Node) -> Hud:
	var hud := (load(HUD_PATH) as PackedScene).instantiate() as Hud
	parent.add_child(hud)
	return hud


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

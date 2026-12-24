extends "res://tests/test_case.gd"
## The text theme, the font and the colors stored in scenes (spec 0003 AC-9).

const FONT_PATH := "res://assets/fonts/roboto_condensed/RobotoCondensed.ttf"
const THEME_PATH := "res://shared/look/game_theme.tres"
const POLISH_LETTERS := "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ"
const MIN_TEXT_SIZE := 24
const SIGN_PATH := "res://shared/props/street_sign.tscn"
const PLAN_PATH := "res://features/starter_blocks/plan.tres"
const GROUND_PATH := "res://features/starter_blocks/built/ground_mesh.res"
## Scenes with materials named after a `Palette` constant.
const COLORED_SCENES: Array[String] = [
	SIGN_PATH, "res://features/starter_blocks/built/district.tscn", "res://shared/models/hero.tscn"
]


## The project settings point to the theme, and the theme to the font.
func test_project_uses_the_theme() -> bool:
	var settings: Dictionary[String, Variant] = {
		"gui/theme/custom": THEME_PATH,
		"display/window/stretch/mode": "canvas_items",
		"display/window/stretch/aspect": "expand",
		"rendering/anti_aliasing/quality/msaa_3d": 2,
	}
	for setting in settings:
		expect_eq(ProjectSettings.get_setting(setting), settings[setting], setting)
	var theme := load(THEME_PATH) as Theme
	expect_eq(theme.default_font.resource_path, FONT_PATH, "theme font")
	return true


## Polish text, money and cut lines never show an empty box.
func test_font_has_every_polish_letter() -> bool:
	var font := load(FONT_PATH) as FontFile
	for letter in POLISH_LETTERS + MoneyText.NO_BREAK_SPACE + "…":
		expect_true(font.has_char(letter.unicode_at(0)), "font has %s" % letter)
	return true


## Sizes, colors and outlines are the ones in the spec.
func test_text_styles_match_the_spec() -> bool:
	var theme := load(THEME_PATH) as Theme
	var styles: Dictionary[StringName, Array] = {
		&"Label": [28, Palette.TEXT, 8],
		&"HudMoney": [56, Palette.MONEY, 12],
		&"HudMission": [44, Palette.TEXT, 12],
		&"HudPlace": [28, Palette.TEXT, 10],
		&"HudSubtitle": [40, Palette.TEXT, 12],
	}
	for type in styles:
		var size := theme.get_font_size(&"font_size", type)
		expect_true(size >= MIN_TEXT_SIZE, "%s is not too small" % type)
		expect_eq(size, styles[type][0], "%s size" % type)
		_expect_color(theme.get_color(&"font_color", type), styles[type][1], "%s color" % type)
		var outline := theme.get_color(&"font_outline_color", type)
		_expect_color(outline, Palette.OUTLINE, "%s outline color" % type)
		expect_eq(theme.get_constant(&"outline_size", type), styles[type][2], "%s outline" % type)
	var fill := theme.get_stylebox(&"fill", &"HudHealth") as StyleBoxFlat
	_expect_color(fill.bg_color, Palette.TEXT, "health bar color")
	var back := theme.get_stylebox(&"background", &"HudHealth") as StyleBoxFlat
	_expect_color(back.bg_color, Palette.HEALTH_BACK, "health bar background")
	return true


## A material named like a `Palette` constant has exactly that color.
func test_scene_colors_match_the_palette() -> bool:
	var constants := (Palette as GDScript).get_script_constant_map()
	var checked: Dictionary[String, bool] = {}
	for path in COLORED_SCENES:
		var root := (load(path) as PackedScene).instantiate()
		for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if instance.mesh == null:
				continue
			for surface in instance.mesh.get_surface_count():
				var material := instance.get_active_material(surface) as StandardMaterial3D
				if constants.has(material.resource_name):
					checked[material.resource_name] = true
					_expect_color(
						material.albedo_color,
						constants[material.resource_name],
						"%s in %s" % [material.resource_name, path.get_file()]
					)
		root.free()
	for name: String in ["METAL", "STREET_SIGN", "WATER"]:
		expect_true(checked.has(name), "%s was checked" % name)
	expect_true(checked.has("HERO_HOODIE"), "HERO_HOODIE was checked")
	return true


## The ground keeps its colors in its corners, not in named materials.
func test_ground_colors_match_the_palette() -> bool:
	var ground := load(GROUND_PATH) as ArrayMesh
	var expected: Array[Array] = [
		[Palette.ROAD, Palette.CONCRETE, Palette.KERB, Palette.PAVEMENT, Palette.GRASS],
		[Palette.TRIM, Palette.METAL],
	]
	for surface in expected.size():
		var found: Dictionary[String, bool] = {}
		for color: Color in ground.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
			found[color.to_html()] = true
		var wanted: Dictionary[String, bool] = {}
		for color: Color in expected[surface]:
			wanted[color.to_html()] = true
		found.sort()
		wanted.sort()
		expect_eq(found, wanted, "colors of ground surface %d" % surface)
	return true


## Text on a sign cannot use the theme, so its color is checked here.
func test_sign_text_matches_the_palette() -> bool:
	var root := (load(SIGN_PATH) as PackedScene).instantiate()
	var text := root.get_node("Text") as Label3D
	_expect_color(text.modulate, Palette.STREET_SIGN_TEXT, "street sign text")
	root.free()
	return true


## The plate is wide enough for every street name of the district, with blue on both
## sides of the text.
func test_sign_plates_fit_their_text() -> bool:
	var plan := load(PLAN_PATH) as StreetPlan
	var tree := Engine.get_main_loop() as SceneTree
	for street in plan.streets:
		if street.display_name.is_empty():
			continue
		var sign_post := (load(SIGN_PATH) as PackedScene).instantiate() as StreetSign
		sign_post.street_name = street.display_name
		tree.root.add_child(sign_post)
		# Godot measures the drawn text a frame later.
		await tree.process_frame
		var text := (sign_post.get_node("Text") as Label3D).get_aabb().size.x
		var plate := sign_post.get_node("Plate") as MeshInstance3D
		var width := plate.get_aabb().size.x * plate.scale.x
		expect_true(text > 0.5, "%s has a text: %.2f m" % [street.display_name, text])
		expect_true(
			width >= text + 0.2,
			"%s, %.2f m wide, fits its plate of %.2f m" % [street.display_name, text, width]
		)
		sign_post.free()
	return true


func _expect_color(actual: Color, expected: Color, label: String) -> void:
	expect_eq(actual.to_html(), expected.to_html(), label)

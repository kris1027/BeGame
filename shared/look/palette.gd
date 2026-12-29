class_name Palette
extends RefCounted
## Every named color of the game, from `design.md`. Colors are written as sRGB hex.
##
## World surfaces are flat colors with no textures. Scenes that store a color of
## their own name the material after the constant here (`ROAD`, `HERO_HOODIE`),
## and a test checks that the two still match.

## House and block walls.
const WALLS: Dictionary[StringName, Color] = {
	&"cream": Color("e6d2a8"),
	&"apricot": Color("d9b48a"),
	&"light_grey": Color("dfe0d6"),
	&"sandstone": Color("c9b9a0"),
	&"straw": Color("d7c36c"),
	&"sage": Color("b9c4a5"),
	&"panel_cream": Color("e8dcc0"),
	&"panel_white": Color("dfe3da"),
}
## Pitched roofs of family houses.
const ROOFS: Dictionary[StringName, Color] = {
	&"tile": Color("8a4634"),
	&"old_tile": Color("7d3f31"),
	&"slate": Color("5b5f62"),
	&"brown": Color("5f4a3c"),
}
## The painted strips on blocks of flats.
const ACCENTS: Dictionary[StringName, Color] = {
	&"orange": Color("c98f5a"),
	&"green": Color("6f9e6a"),
	&"blue": Color("6b93b5"),
}
## Garden fence panels.
const FENCES: Dictionary[StringName, Color] = {
	&"green": Color("5d6b52"),
	&"wood": Color("6b4a35"),
	&"grey": Color("8a8f92"),
}
## Tree crowns.
const LEAVES: Dictionary[StringName, Color] = {
	&"summer": Color("5f7d3a"),
	&"light": Color("76893c"),
	&"dark": Color("4f6f3c"),
}

const FENCE_POST := Color("b9a88f")
const TRIM := Color("f1ece0")
const GLASS := Color("34434f")
const DOOR := Color("6b4430")
const BASE := Color("7d7770")
const CONCRETE := Color("8a857c")
const CHIMNEY := Color("9d5b45")
const EXPOSED_BRICK := Color("9d5b45")
const BARE_PANEL := Color("9a968c")
const BLIND := Color("8d8a80")
const GRASS := Color("7f9152")
const ROAD := Color("5a5652")
const PAVEMENT := Color("a99d8b")
const KERB := Color("c9bda8")
const METAL := Color("8d9296")
const STREET_SIGN := Color("1d4e89")
const STREET_SIGN_TEXT := Color("f7efdc")
const WATER := Color("4f6b66")
const ROADWORKS_RED := Color("c8402f")
const HERO_HOODIE := Color("2f4a7a")

## Smoke, dust and marks of cars.
const SMOKE_LIGHT := Color("d9d4cc")
const SMOKE_DARK := Color("3a3734")
const DUST := Color("b79f78")
const SPARK := Color("ffc860")
const SKID_MARK := Color("2b2826")
## A rear light while braking.
const TAIL_GLOW := Color("ff5a3c")

## On screen text.
const TEXT := Color("fff6e3")
const MONEY := Color("f2c14e")
const DANGER := Color("c8402f")
## The dark edge around all on screen text.
const OUTLINE := Color("14120f", 0.9)
## The empty part of the health bar.
const HEALTH_BACK := Color("000000", 0.5)

class_name SampleStreet
extends Node3D
## The sample piece of ulica Do Wilgi that shows the look of the game. Feature 6
## replaces it with the real starter blocks.

const SAMPLE_HEALTH := 0.72
const SAMPLE_GOAL := "Lose the police"
const SAMPLE_PLACE := "Łagiewniki, ul. Do Wilgi"
const SAMPLE_SPEAKER := "Marek"
const SAMPLE_LINE := "Lose the cops, then meet me by the river."

@onready var _player_start: Marker3D = $Actors/PlayerStart


## Shows sample values on `hud`, for everything no feature fills in yet.
func fill_hud(hud: Hud) -> void:
	hud.set_health(SAMPLE_HEALTH)
	hud.show_mission(SAMPLE_GOAL, SAMPLE_PLACE)
	hud.show_subtitle(SAMPLE_SPEAKER, SAMPLE_LINE)


## Where the hero starts and which way they look, in the world.
func get_player_start() -> Transform3D:
	return _player_start.global_transform

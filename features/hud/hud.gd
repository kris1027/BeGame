class_name Hud
extends CanvasLayer
## The text shown while you play: money and health on the top right, mission goal
## and place on the top left, spoken lines at the bottom.
##
## All fonts, sizes and colors come from `shared/look/game_theme.tres`.
## Money follows the `PlayerProgress` given to `setup()`. The other values are
## told by whoever owns this HUD, and start hidden.

const MAX_LINES := 2

var _progress: PlayerProgress

@onready var _money: Label = %Money
@onready var _health: ProgressBar = %Health
@onready var _goal: Label = %Goal
@onready var _place: Label = %Place
@onready var _subtitle: Label = %Subtitle


func _ready() -> void:
	_health.hide()
	hide_mission()
	hide_place()
	hide_subtitle()


## Shows the money of `progress` and follows it. With `null` it logs and hides
## the whole HUD.
func setup(progress: PlayerProgress) -> void:
	if _progress != null:
		_progress.money_changed.disconnect(_show_money)
	_progress = progress
	visible = progress != null
	if progress == null:
		push_error("Hud.setup: progress is null, the HUD stays hidden")
		return
	progress.money_changed.connect(_show_money)
	_show_money(progress.get_money())


## Shows the health bar, filled from 0.0 (empty) to 1.0. Logs and clamps anything
## else.
func set_health(ratio: float) -> void:
	if not (ratio >= 0.0 and ratio <= 1.0):
		push_error("Hud.set_health: ratio must be from 0 to 1, got %s" % ratio)
		ratio = clampf(ratio, 0.0, 1.0) if is_finite(ratio) else 0.0
	_health.value = ratio
	_health.show()


## Shows what to do, in up to two lines.
func show_mission(goal: String) -> void:
	_show_text(_goal, goal, "show_mission")
	_goal.show()


## Hides the mission goal. The place stays.
func hide_mission() -> void:
	_goal.hide()


## Shows where the player is, in up to two lines.
func show_place(place: String) -> void:
	_show_text(_place, place, "show_place")
	_place.show()


## Hides the place name.
func hide_place() -> void:
	_place.hide()


## Shows a spoken line, up to two lines long. `speaker` may be empty.
func show_subtitle(speaker: String, line: String) -> void:
	_show_text(_subtitle, line if speaker.is_empty() else speaker + ": " + line, "show_subtitle")
	_subtitle.show()


## Hides the spoken line.
func hide_subtitle() -> void:
	_subtitle.hide()


func _show_money(amount: int) -> void:
	_money.text = MoneyText.format(amount)


## Sets the text. The label itself cuts what does not fit with an ellipsis.
func _show_text(label: Label, text: String, caller: String) -> void:
	label.text = text
	var lines := _count_lines(label)
	if lines > MAX_LINES:
		push_error("Hud.%s: %d lines, at most %d fit: %s" % [caller, lines, MAX_LINES, text])


## Counts lines at the label's fixed width, before the layout has run.
func _count_lines(label: Label) -> int:
	var paragraph := TextParagraph.new()
	paragraph.width = label.custom_minimum_size.x
	paragraph.break_flags = (
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	)
	paragraph.add_string(
		label.text, label.get_theme_font(&"font"), label.get_theme_font_size(&"font_size")
	)
	return paragraph.get_line_count()

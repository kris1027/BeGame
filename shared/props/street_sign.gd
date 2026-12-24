class_name StreetSign
extends Node3D
## A Kraków street sign on a post, with the name of the street. The root stands on
## the ground and the text faces +Z. The plate gets wider for a long name.

## Blue left free on each side of the text, in metres.
const MARGIN := 0.12

## What the sign says, such as `ul. Do Wilgi`.
@export var street_name: String = ""

@onready var _text: Label3D = $Text
@onready var _plate: MeshInstance3D = $Plate


func _ready() -> void:
	if street_name.is_empty():
		push_error("StreetSign %s: street_name is empty" % name)
		return
	_text.text = street_name
	# Measured with the font, because the label has no size yet.
	var pixels := _text.font.get_string_size(
		street_name, HORIZONTAL_ALIGNMENT_LEFT, -1, _text.font_size
	)
	var needed := pixels.x * _text.pixel_size + 2.0 * MARGIN
	# Scaled, because all signs share one plate mesh.
	_plate.scale.x = maxf(1.0, needed / _plate.mesh.get_aabb().size.x)

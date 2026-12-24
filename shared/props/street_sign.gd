class_name StreetSign
extends Node3D
## A Kraków street sign on a post, with the name of the street. The root stands on
## the ground and the text faces +Z.

## What the sign says, such as `ul. Do Wilgi`.
@export var street_name: String = ""

@onready var _text: Label3D = $Text


func _ready() -> void:
	if street_name.is_empty():
		push_error("StreetSign %s: street_name is empty" % name)
	_text.text = street_name

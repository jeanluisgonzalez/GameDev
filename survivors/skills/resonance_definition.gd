class_name ResonanceDefinition
extends Resource

@export var title: String
@export_range(1, 50) var maximum_level: int = 10


func _init(display_title: String = "") -> void:
	title = display_title

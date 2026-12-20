class_name ResonanceDefinition
extends Resource

@export var title: String
@export_range(1, 100, 1, "or_greater") var maximum_level: int = 10


func _init(display_title: String = "", level_cap: int = 10) -> void:
	title = display_title
	maximum_level = level_cap

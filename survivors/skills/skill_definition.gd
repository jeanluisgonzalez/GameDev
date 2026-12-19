class_name SkillDefinition
extends Resource

@export var damage: float = 7.0
@export_range(0.01, 10.0, 0.01, "or_greater") var cooldown: float = 1.0 / 0.75

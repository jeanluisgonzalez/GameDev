class_name EnemyArchetype
extends Resource

@export var scene: PackedScene
@export_range(0.0, 100.0, 0.1, "or_greater") var spawn_weight: float = 1.0


func _init(enemy_scene: PackedScene = null, weight: float = 1.0) -> void:
	scene = enemy_scene
	spawn_weight = weight

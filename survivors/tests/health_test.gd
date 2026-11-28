
extends Node

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)

	print("Initial health: ", health.current_health)

	health.take_damage(5)
	health.heal(3)
	health.heal(100)
	health.take_damage(25)
	health.take_damage(5)
	health.heal(10)


func _on_health_changed(current: float, maximum: float) -> void:
	print("Health: ", current, "/", maximum)


func _on_died() -> void:
	print("Entity died!")


class_name HealthComponent
extends Node

signal health_changed(current_health: float, max_health: float)
signal died

@export var max_health: float = 100.0

var current_health: float


func _ready() -> void:
	current_health = max_health


func take_damage(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return

	current_health = maxf(current_health - amount, 0.0)
	var reached_zero := is_dead()

	health_changed.emit(current_health, max_health)

	if reached_zero:
		died.emit()


func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return

	current_health = minf(current_health + amount, max_health)

	health_changed.emit(current_health, max_health)


func is_dead() -> bool:
	return current_health <= 0.0

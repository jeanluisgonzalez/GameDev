
class_name HurtboxComponent
extends Area3D

@export var health_component: HealthComponent


func _ready() -> void:
	if not is_instance_valid(health_component):
		push_warning("HurtboxComponent: HealthComponent is not assigned.")


func receive_damage(amount: float) -> void:
	if not is_instance_valid(health_component):
		return

	health_component.take_damage(amount)


class_name HitboxComponent
extends Area3D

@export var damage: float = 5.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	if area is HurtboxComponent:
		area.receive_damage(damage)


class_name HitboxComponent
extends Area3D

@export var damage: float = 5.0
@export var hit_once_per_target: bool = false

var _hit_targets: Dictionary = {}

func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	if not area is HurtboxComponent:
		return

	var target_id: int = area.get_instance_id()
	
	if hit_once_per_target:
		if _hit_targets.has(target_id):
			return
		_hit_targets[target_id] = true
		area.receive_damage(damage)


func reset_hits() -> void:
	_hit_targets.clear()

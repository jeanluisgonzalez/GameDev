
class_name HitboxComponent
extends Area3D

signal damage_applied(target: HurtboxComponent, amount: float)

@export var damage: float = 5.0
@export var hit_once_per_target: bool = false
@export var damage_on_entry: bool = true

var _hit_targets: Dictionary = {}

func _ready() -> void:
	if damage_on_entry:
		area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	try_damage(area)


func try_damage(area: Area3D) -> bool:
	var hurtbox := area as HurtboxComponent
	if hurtbox == null or not is_instance_valid(hurtbox.health_component) \
			or hurtbox.health_component.is_dead() or damage <= 0.0:
		return false

	if hit_once_per_target:
		var target_id: int = area.get_instance_id()
		if _hit_targets.has(target_id):
			return false
		_hit_targets[target_id] = true

	hurtbox.receive_damage(damage)
	damage_applied.emit(hurtbox, damage)
	return true


func reset_hits() -> void:
	_hit_targets.clear()

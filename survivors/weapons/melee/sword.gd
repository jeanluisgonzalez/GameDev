class_name Sword
extends Node3D

const SLASH_ATTACK = preload(
	"res://attacks/melee/slash/slash_attack.tscn"
)

@export var damage: float = 10.0
@export var cooldown: float = 1.0

@onready var attack_cooldown: Timer = $AttackCooldown


func attack(origin: Vector3, direction: Vector3) -> void:
	if not attack_cooldown.is_stopped():
		return

	var attack_direction := direction
	attack_direction.y = 0.0

	if attack_direction.is_zero_approx():
		return

	attack_direction = attack_direction.normalized()

	var slash := SLASH_ATTACK.instantiate() as SlashAttack

	slash.damage = damage
	slash.position = origin
	slash.rotation.y = atan2(attack_direction.x, attack_direction.z)

	get_tree().current_scene.add_child(slash)

	attack_cooldown.start(cooldown)

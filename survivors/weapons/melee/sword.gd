class_name Sword
extends Node

const SLASH_ATTACK = preload(
	"res://attacks/melee/slash/slash_attack.tscn"
)

@export var damage: float = 10.0
@export var cooldown: float = 1.0

@onready var attack_cooldown: Timer = $AttackCooldown


func attack(attack_parent: Node3D, world_origin: Vector3, world_direction: Vector3) -> SlashAttack:
	if not attack_cooldown.is_stopped():
		return null

	if not is_instance_valid(attack_parent):
		return null
	if not attack_parent.is_inside_tree() or attack_parent.is_queued_for_deletion():
		return null

	var attack_direction := world_direction
	attack_direction.y = 0.0

	if attack_direction.is_zero_approx():
		return null

	attack_direction = attack_direction.normalized()

	var slash := SLASH_ATTACK.instantiate() as SlashAttack

	slash.damage = damage
	slash.spawn(attack_parent, world_origin, attack_direction)
	attack_cooldown.start(cooldown)
	return slash

class_name Sword
extends Node

const SLASH_ATTACK = preload(
	"res://attacks/melee/slash/slash_attack.tscn"
)

@export var damage: float = 7.0
@export var cooldown: float = 1.0 / 0.75
var resonances: SlashResonances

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

	var wave_damage := damage
	var wave_size := 1.0
	var frequency := 1.0
	if resonances != null:
		wave_damage *= resonances.damage_factor()
		wave_size = resonances.size_factor()
		frequency = resonances.frequency_factor()
		for index in range(1, resonances.wave_count()):
			var timer := Timer.new()
			timer.one_shot = true
			timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
			attack_parent.add_child(timer)
			timer.timeout.connect(func() -> void:
				Sword._spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size)
				timer.queue_free()
			)
			timer.start(resonances.rules.echo_repeat_delay * index)

	attack_cooldown.start(cooldown / frequency)
	return _spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size)


static func _spawn_wave(
		parent: Node3D, origin: Vector3, direction: Vector3, wave_damage: float, size: float
) -> SlashAttack:
	var slash := SLASH_ATTACK.instantiate() as SlashAttack
	slash.damage = wave_damage
	slash.inner_radius *= size
	slash.outer_radius *= size
	slash.hit_height *= size
	slash.spawn(parent, origin, direction)
	return slash

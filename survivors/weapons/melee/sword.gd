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
	var wave_count := 1
	var fan_angle := 0.0
	if resonances != null:
		wave_damage *= resonances.damage_factor()
		wave_size = resonances.size_factor()
		frequency = resonances.frequency_factor()
		wave_count = resonances.wave_count()
		fan_angle = deg_to_rad(resonances.rules.echo_fan_degrees) if wave_count > 1 else 0.0

	attack_cooldown.start(cooldown / frequency)
	var first_wave: SlashAttack
	for index in range(wave_count):
		var offset := lerpf(-fan_angle * 0.5, fan_angle * 0.5, float(index) / maxi(1, wave_count - 1))
		var direction := attack_direction.rotated(Vector3.UP, offset)
		var wave := _spawn_wave(attack_parent, world_origin, direction, wave_damage, wave_size)
		if index == 0:
			first_wave = wave
	return first_wave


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

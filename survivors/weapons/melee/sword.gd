class_name Sword
extends Node

const SLASH_ATTACK := preload("res://attacks/melee/slash/slash_attack.tscn")


func execute(
		attack_parent: Node3D, world_origin: Vector3, attack_direction: Vector3,
		stats: Dictionary[SkillDefinition.Stat, float], skill_resonances: SkillResonances,
		empowered: bool = false, echoed: bool = false
) -> SlashAttack:
	var wave_damage := stats[SkillDefinition.Stat.DAMAGE]
	var wave_size := stats[SkillDefinition.Stat.SIZE]
	var build := skill_resonances as SlashResonances
	if build != null:
		wave_damage *= build.damage_factor()
		wave_size *= build.size_factor()
		for index in range(1, build.wave_count()):
			var timer := Timer.new()
			timer.one_shot = true
			timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
			attack_parent.add_child(timer)
			timer.timeout.connect(func() -> void:
				Sword._spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size)
				timer.queue_free()
			)
			timer.start(build.rules.echo_repeat_delay * index)

	return _spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size, empowered, echoed)

static func _spawn_wave(
		parent: Node3D, origin: Vector3, direction: Vector3, wave_damage: float, size: float,
		empowered: bool = false, echoed: bool = false
) -> SlashAttack:
	var slash := SLASH_ATTACK.instantiate() as SlashAttack
	slash.damage = wave_damage
	slash.inner_radius *= size
	slash.outer_radius *= size
	slash.hit_height *= size
	slash.set_meta(&"empowered", empowered)
	slash.set_meta(&"echoed", echoed)
	slash.spawn(parent, origin, direction)
	return slash

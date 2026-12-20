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
	var range_factor := stats[SkillDefinition.Stat.TRAVEL_RANGE]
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
				Sword._spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size, range_factor)
				timer.queue_free()
			)
			timer.start(build.rules.echo_repeat_delay * index)

	return _spawn_wave(attack_parent, world_origin, attack_direction, wave_damage, wave_size, range_factor, empowered, echoed)

static func _spawn_wave(
		parent: Node3D, origin: Vector3, direction: Vector3, wave_damage: float, size: float,
		range_factor: float, empowered: bool = false, echoed: bool = false
) -> SlashAttack:
	var slash := SLASH_ATTACK.instantiate() as SlashAttack
	slash.damage = wave_damage
	_scale_wave(slash, size, range_factor)
	slash.set_meta(&"empowered", empowered)
	slash.set_meta(&"echoed", echoed)
	slash.spawn(parent, origin, direction)
	return slash


func describe_resolved_geometry(stats: Dictionary[SkillDefinition.Stat, float]) -> Dictionary[String, String]:
	var slash := SLASH_ATTACK.instantiate() as SlashAttack
	_scale_wave(slash, stats[SkillDefinition.Stat.SIZE], stats[SkillDefinition.Stat.TRAVEL_RANGE])
	var details: Dictionary[String, String] = {
		"Outer radius": "%.2f m" % slash.outer_radius,
		"Travel distance": "%.2f m" % minf(slash.max_travel_distance, slash.travel_speed * slash.damage_lifetime),
		"Sweep arc": "%s°" % slash.arc_degrees,
	}
	slash.free()
	return details


static func _scale_wave(slash: SlashAttack, size: float, range_factor: float) -> void:
	slash.inner_radius *= size
	slash.outer_radius *= size
	slash.hit_height *= size
	slash.max_travel_distance *= range_factor
	# Preserve wave speed and extend both timelines together when more travel is needed.
	var extra_time := maxf(0.0, slash.max_travel_distance / slash.travel_speed - slash.damage_lifetime)
	slash.damage_lifetime += extra_time
	slash.visual_lifetime = maxf(slash.visual_lifetime + extra_time, slash.damage_lifetime + 0.05)

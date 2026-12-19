class_name SkillDefinition
extends Resource

enum Stat { DAMAGE, COOLDOWN, SIZE, BLADE_COUNT, DURATION, ORBIT_RADIUS, ROTATION_SPEED, HIT_INTERVAL }

@export var damage: float = 7.0
@export_range(0.01, 10.0, 0.01, "or_greater") var cooldown: float = 1.0 / 0.75
@export var additional_stats: Array[Stat] = []


func supports_stat(stat: Stat) -> bool:
	return stat == Stat.DAMAGE or stat == Stat.COOLDOWN or stat in additional_stats

class_name ReapingAxesDefinition
extends SkillDefinition

@export_range(1, 16) var axe_count: int = 1
@export_range(0.1, 30.0, 0.1, "or_greater") var outbound_range: float = 4.0
@export_range(0.1, 40.0, 0.1, "or_greater") var outbound_speed: float = 10.0
@export_range(0.1, 40.0, 0.1, "or_greater") var return_speed: float = 12.0
@export_range(0.0, 10.0, 0.1, "or_greater") var rotations_per_second: float = 3.0
@export_range(0.0, 180.0, 1.0) var spread_degrees: float = 50.0
@export_range(0.1, 60.0, 0.1, "or_greater") var lifetime_limit: float = 25.0


func base_stat(stat: Stat) -> float:
	match stat:
		Stat.PROJECTILE_COUNT: return axe_count
		Stat.OUTBOUND_RANGE: return outbound_range
		Stat.OUTBOUND_SPEED: return outbound_speed
		Stat.RETURN_SPEED: return return_speed
		Stat.ROTATION_SPEED: return rotations_per_second
		Stat.SPREAD: return spread_degrees
		Stat.LIFETIME: return lifetime_limit
	return super.base_stat(stat)

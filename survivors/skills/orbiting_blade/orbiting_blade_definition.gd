class_name OrbitingBladeDefinition
extends SkillDefinition

@export_range(0.1, 60.0, 0.1, "or_greater") var duration: float = 3.0
@export_range(0.1, 10.0, 0.1, "or_greater") var orbital_radius: float = 2.0
## Fraction of the resolved radius used for the innermost multi-blade orbit.
@export_range(0.1, 0.95, 0.01) var inner_radius_fraction: float = 0.5
@export_range(0.0, 1.0, 0.01) var layer_transition: float = 0.2
@export_range(0.1, 5.0, 0.1, "or_greater") var rotations_per_second: float = 1.0
@export_range(0.05, 3.0, 0.05, "or_greater") var hit_interval: float = 0.5


func _init() -> void:
	damage = 15.0
	cooldown = 3.0
	additional_stats.assign([
		Stat.DURATION, Stat.ORBIT_RADIUS, Stat.ROTATION_SPEED, Stat.HIT_INTERVAL,
	])


func base_stat(stat: Stat) -> float:
	match stat:
		Stat.DURATION: return duration
		Stat.ORBIT_RADIUS: return orbital_radius
		Stat.ROTATION_SPEED: return rotations_per_second
		Stat.HIT_INTERVAL: return hit_interval
	return super.base_stat(stat)


func describe_transition(current: int, next: int) -> String:
	var preview := super.describe_transition(current, next)
	return preview + "\nOne blade per activation" if current == 0 else preview

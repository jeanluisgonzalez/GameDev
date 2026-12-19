class_name OrbitingBladeDefinition
extends SkillDefinition

@export_range(1, 12) var blade_count: int = 1
@export_range(0.1, 60.0, 0.1, "or_greater") var duration: float = 3.0
@export_range(0.1, 10.0, 0.1, "or_greater") var orbital_radius: float = 2.0
@export_range(0.1, 5.0, 0.1, "or_greater") var rotations_per_second: float = 1.0
@export_range(0.05, 3.0, 0.05, "or_greater") var hit_interval: float = 0.5


func _init() -> void:
	damage = 15.0
	cooldown = 8.0
	additional_stats.assign([
		Stat.BLADE_COUNT, Stat.DURATION, Stat.ORBIT_RADIUS, Stat.ROTATION_SPEED, Stat.HIT_INTERVAL,
	])

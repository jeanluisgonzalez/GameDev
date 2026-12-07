class_name AetherLevelCurve
extends Resource

@export_range(1, 100) var starting_level: int = 1
@export_range(1, 100) var maximum_level: int = 100
@export_range(1, 10000) var base_requirement: int = 9
@export_range(1.001, 1.25, 0.001) var growth_multiplier: float = 1.085
@export_range(0.01, 10.0, 0.01) var requirement_multiplier: float = 1.0


func required_aether(level: int) -> int:
	var steps := maxi(0, level - starting_level)
	return maxi(1, ceili(base_requirement * pow(growth_multiplier, steps) * requirement_multiplier))

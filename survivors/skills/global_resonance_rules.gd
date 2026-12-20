class_name GlobalResonanceRules
extends Resource

enum Kind { POWER, EXPANSION, HASTE, ECHO }

## Zero allows the entire catalog to be acquired in one run.
@export_range(0, 100, 1, "or_greater") var acquisition_limit: int = 0
@export var power := ResonanceDefinition.new("Power", 100)
@export var expansion := ResonanceDefinition.new("Expansion", 100)
@export var haste := ResonanceDefinition.new("Haste", 100)
@export var echo := ResonanceDefinition.new("Echo", 100)
@export_range(1, 20) var power_interval: int = 3
@export var power_initial_multiplier: float = 1.5
@export var power_per_upgrade: float = 0.1
@export_range(0.0, 1.0, 0.01, "or_greater") var expansion_initial_bonus: float = 0.25
@export_range(0.0, 1.0, 0.01, "or_greater") var expansion_per_upgrade: float = 0.10
@export_range(0.0, 1.0, 0.01, "or_greater") var haste_initial_bonus: float = 0.20
@export_range(0.0, 1.0, 0.01, "or_greater") var haste_per_upgrade: float = 0.10
@export_range(0.0, 1.0, 0.01) var echo_initial_chance: float = 0.2
@export_range(0.0, 1.0, 0.01) var echo_chance_per_upgrade: float = 0.05
@export_range(1, 100, 1, "or_greater") var echo_interpolation_start: int = 10
@export_range(2, 100, 1, "or_greater") var echo_interpolation_end: int = 100
@export_range(0.0, 1.0, 0.01) var echo_final_chance: float = 1.0
@export_range(0.02, 2.0, 0.01) var echo_repeat_delay: float = 0.12


func catalog() -> Array[ResonanceDefinition]:
	return [power, expansion, haste, echo]


func power_multiplier(level: int) -> float:
	return 1.0 if level == 0 else power_initial_multiplier + (level - 1) * power_per_upgrade


func echo_chance(level: int) -> float:
	if level <= 0:
		return 0.0
	var early_level := mini(level, echo_interpolation_start)
	var chance := echo_initial_chance + (early_level - 1) * echo_chance_per_upgrade
	if level > echo_interpolation_start:
		var end := maxi(echo_interpolation_start + 1, echo_interpolation_end)
		var weight := clampf(inverse_lerp(echo_interpolation_start, end, level), 0.0, 1.0)
		chance = lerpf(clampf(chance, 0.0, 1.0), echo_final_chance, weight)
	return clampf(chance, 0.0, 1.0)


func expansion_multiplier(level: int) -> float:
	return 1.0 if level == 0 else 1.0 + expansion_initial_bonus + (level - 1) * expansion_per_upgrade


func haste_multiplier(level: int) -> float:
	return 1.0 if level == 0 else 1.0 + haste_initial_bonus + (level - 1) * haste_per_upgrade


func describe(kind: int, level: int) -> String:
	match kind:
		Kind.POWER:
			return "%.2f× damage every %d original activations per skill" % [power_multiplier(level), power_interval]
		Kind.EXPANSION:
			return "+%d%% attack size and range or orbit radius" % roundi((expansion_multiplier(level) - 1.0) * 100.0)
		Kind.HASTE:
			return "+%d%% activation frequency" % roundi((haste_multiplier(level) - 1.0) * 100.0)
	return "%.2f%% chance to repeat with full damage" % (echo_chance(level) * 100.0)

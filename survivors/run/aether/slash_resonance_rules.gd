class_name SlashResonanceRules
extends Resource

enum Kind { POWER, EXPANSION, HASTE, ECHO }

const TITLES := ["Power", "Expansion", "Haste", "Echo"]

@export_range(1, 4) var slot_count: int = 3
@export_group("Maximum Levels")
@export_range(1, 50) var power_max: int = 10
@export_range(1, 50) var expansion_max: int = 10
@export_range(1, 50) var haste_max: int = 10
@export_range(1, 50) var echo_max: int = 10
@export_group("Bonuses Per Level")
@export_range(0.0, 1.0, 0.01) var power_per_level: float = 0.25
@export_range(0.0, 1.0, 0.01) var expansion_per_level: float = 0.15
@export_range(0.0, 1.0, 0.01) var haste_per_level: float = 0.15
@export_group("Echo")
@export_range(0.0, 1.0, 0.01) var echo_initial_penalty: float = 0.45
@export_range(0.0, 1.0, 0.01) var echo_penalty_reduction: float = 0.05
@export_range(0.0, 1.0, 0.01) var echo_initial_frequency: float = 0.10
@export_range(0.0, 1.0, 0.01) var echo_frequency_per_upgrade: float = 0.05
@export_range(2, 50) var echo_third_wave_level: int = 5
@export_range(2, 50) var echo_fourth_wave_level: int = 10
@export_range(0.02, 2.0, 0.01) var echo_interval: float = 0.16


func max_level(kind: int) -> int:
	return [power_max, expansion_max, haste_max, echo_max][kind]


func echo_damage_factor(level: int) -> float:
	return 1.0 - maxf(0.0, echo_initial_penalty - (level - 1) * echo_penalty_reduction) if level > 0 else 1.0


func echo_frequency_bonus(level: int) -> float:
	return echo_initial_frequency + (level - 1) * echo_frequency_per_upgrade if level > 0 else 0.0


func wave_count(level: int) -> int:
	if level == 0:
		return 1
	return 2 + int(level >= echo_third_wave_level) + int(level >= echo_fourth_wave_level)


func describe(kind: int, level: int) -> String:
	match kind:
		Kind.POWER:
			return "+%d%% damage" % roundi(power_per_level * level * 100.0)
		Kind.EXPANSION:
			return "+%d%% attack size" % roundi(expansion_per_level * level * 100.0)
		Kind.HASTE:
			return "+%d%% attack frequency" % roundi(haste_per_level * level * 100.0)
	return "%d waves · %d%% damage per hit · +%d%% frequency" % [
		wave_count(level), roundi(echo_damage_factor(level) * 100.0),
		roundi(echo_frequency_bonus(level) * 100.0),
	]

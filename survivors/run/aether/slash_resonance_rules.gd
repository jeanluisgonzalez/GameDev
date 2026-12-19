class_name SlashResonanceRules
extends Resource

enum Kind { POWER, EXPANSION, HASTE, ECHO }

@export_range(1, 3) var slot_count: int = 3
@export var power: ResonanceDefinition = ResonanceDefinition.new("Power")
@export var expansion: ResonanceDefinition = ResonanceDefinition.new("Expansion")
@export var haste: ResonanceDefinition = ResonanceDefinition.new("Haste")
@export var echo: ResonanceDefinition = ResonanceDefinition.new("Echo")
@export_group("Bonuses Per Level")
@export_range(0.0, 1.0, 0.01) var power_per_level: float = 0.25
@export_range(0.0, 1.0, 0.01) var expansion_per_level: float = 0.15
@export_range(0.0, 1.0, 0.01) var haste_per_level: float = 0.15
@export_group("Echo")
@export_range(0.0, 1.0, 0.01) var echo_initial_penalty: float = 0.45
@export_range(0.0, 1.0, 0.01) var echo_penalty_reduction: float = 0.05
@export_range(0.0, 1.0, 0.01) var echo_initial_frequency: float = 0.10
@export_range(0.0, 1.0, 0.01) var echo_frequency_per_upgrade: float = 0.05
@export_range(2, 5) var echo_wave_count: int = 2
@export_range(0.02, 2.0, 0.01) var echo_repeat_delay: float = 0.12


func catalog() -> Array[ResonanceDefinition]:
	return [power, expansion, haste, echo]


func echo_damage_factor(level: int) -> float:
	return 1.0 - maxf(0.0, echo_initial_penalty - (level - 1) * echo_penalty_reduction) if level > 0 else 1.0


func echo_frequency_bonus(level: int) -> float:
	return echo_initial_frequency + (level - 1) * echo_frequency_per_upgrade if level > 0 else 0.0


func wave_count(level: int) -> int:
	if level == 0:
		return 1
	return echo_wave_count


func describe(kind: int, level: int) -> String:
	match kind:
		Kind.POWER:
			return "+%d%% damage" % roundi(power_per_level * level * 100.0)
		Kind.EXPANSION:
			return "+%d%% attack size" % roundi(expansion_per_level * level * 100.0)
		Kind.HASTE:
			return "+%d%% attack frequency" % roundi(haste_per_level * level * 100.0)
	return "%d sequential waves · %d%% damage per hit · +%d%% frequency" % [
		wave_count(level), roundi(echo_damage_factor(level) * 100.0),
		roundi(echo_frequency_bonus(level) * 100.0),
	]

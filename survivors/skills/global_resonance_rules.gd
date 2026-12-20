class_name GlobalResonanceRules
extends Resource

enum Kind { POWER, EXPANSION, HASTE, ECHO }

@export_range(1, 3) var slot_count: int = 3
@export var power := ResonanceDefinition.new("Power")
@export var expansion := ResonanceDefinition.new("Expansion")
@export var haste := ResonanceDefinition.new("Haste")
@export var echo := ResonanceDefinition.new("Echo")
@export_range(1, 20) var power_interval: int = 3
@export var power_initial_multiplier: float = 1.5
@export var power_per_upgrade: float = 0.1
@export_range(0.0, 1.0, 0.01, "or_greater") var expansion_initial_bonus: float = 0.25
@export_range(0.0, 1.0, 0.01, "or_greater") var expansion_per_upgrade: float = 0.10
@export_range(0.0, 1.0, 0.01) var haste_per_level: float = 0.15
@export_range(0.0, 1.0, 0.01) var echo_initial_chance: float = 0.2
@export_range(0.0, 1.0, 0.01) var echo_chance_per_upgrade: float = 0.05
@export_range(0.02, 2.0, 0.01) var echo_repeat_delay: float = 0.12


func catalog() -> Array[ResonanceDefinition]:
	return [power, expansion, haste, echo]


func power_multiplier(level: int) -> float:
	return 1.0 if level == 0 else power_initial_multiplier + (level - 1) * power_per_upgrade


func echo_chance(level: int) -> float:
	return 0.0 if level == 0 else clampf(echo_initial_chance + (level - 1) * echo_chance_per_upgrade, 0.0, 1.0)


func expansion_multiplier(level: int) -> float:
	return 1.0 if level == 0 else 1.0 + expansion_initial_bonus + (level - 1) * expansion_per_upgrade


func describe(kind: int, level: int) -> String:
	match kind:
		Kind.POWER:
			return "%.2f× damage every %d original activations per skill" % [power_multiplier(level), power_interval]
		Kind.EXPANSION:
			return "+%d%% wave size and range or orbit radius" % roundi((expansion_multiplier(level) - 1.0) * 100.0)
		Kind.HASTE:
			return "+%d%% activation frequency" % roundi(haste_per_level * level * 100.0)
	return "%d%% chance to repeat with full damage" % roundi(echo_chance(level) * 100.0)

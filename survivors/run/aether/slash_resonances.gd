class_name SlashResonances
extends RefCounted

var rules: SlashResonanceRules
var _levels: Dictionary[int, int] = {}


func _init(config: SlashResonanceRules) -> void:
	rules = config


func level_of(kind: int) -> int:
	return _levels.get(kind, 0)


func valid_choices() -> Array[int]:
	var choices: Array[int] = []
	for kind in range(SlashResonanceRules.TITLES.size()):
		var level := level_of(kind)
		if level < rules.max_level(kind) and (level > 0 or _levels.size() < rules.slot_count):
			choices.append(kind)
	return choices


func select(kind: int) -> bool:
	if kind not in valid_choices():
		return false
	_levels[kind] = level_of(kind) + 1
	return true


func damage_factor() -> float:
	var power := level_of(SlashResonanceRules.Kind.POWER)
	var echo := level_of(SlashResonanceRules.Kind.ECHO)
	return (1.0 + power * rules.power_per_level) * rules.echo_damage_factor(echo)


func size_factor() -> float:
	return 1.0 + level_of(SlashResonanceRules.Kind.EXPANSION) * rules.expansion_per_level


func frequency_factor() -> float:
	var haste := level_of(SlashResonanceRules.Kind.HASTE)
	var echo := level_of(SlashResonanceRules.Kind.ECHO)
	return 1.0 + haste * rules.haste_per_level + rules.echo_frequency_bonus(echo)


func wave_count() -> int:
	return rules.wave_count(level_of(SlashResonanceRules.Kind.ECHO))

class_name SlashResonances
extends SkillResonances

var rules: SlashResonanceRules


func _init(config: SlashResonanceRules) -> void:
	super(config.catalog(), config.slot_count)
	rules = config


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

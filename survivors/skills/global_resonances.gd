class_name GlobalResonances
extends SkillResonances

var rules: GlobalResonanceRules
var rng := RandomNumberGenerator.new()


func _init(config: GlobalResonanceRules) -> void:
	super(config.catalog(), config.slot_count)
	rules = config


func occupied_slots() -> int:
	return _levels.size()


func empowers(activation: int) -> bool:
	return activation > 0 and level_of(GlobalResonanceRules.Kind.POWER) > 0 \
		and activation % maxi(1, rules.power_interval) == 0


func apply(stats: Dictionary[SkillDefinition.Stat, float], activation: int) -> void:
	var power := level_of(GlobalResonanceRules.Kind.POWER)
	if empowers(activation):
		stats[SkillDefinition.Stat.DAMAGE] *= rules.power_multiplier(power)
	var expansion := 1.0 + level_of(GlobalResonanceRules.Kind.EXPANSION) * rules.expansion_per_level
	for stat in [SkillDefinition.Stat.SIZE, SkillDefinition.Stat.ORBIT_RADIUS]:
		if stats.has(stat):
			stats[stat] *= expansion
	stats[SkillDefinition.Stat.COOLDOWN] /= 1.0 + level_of(GlobalResonanceRules.Kind.HASTE) * rules.haste_per_level


func roll_echo() -> bool:
	var chance := rules.echo_chance(level_of(GlobalResonanceRules.Kind.ECHO))
	return chance > 0.0 and rng.randf() <= chance

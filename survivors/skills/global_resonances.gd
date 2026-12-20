class_name GlobalResonances
extends SkillResonances

var rules: GlobalResonanceRules
var rng := RandomNumberGenerator.new()


func _init(config: GlobalResonanceRules) -> void:
	super(config.catalog(), config.acquisition_limit)
	rules = config


func acquired_count() -> int:
	return _levels.size()


func describe_acquired_count() -> String:
	if _slot_count == 0:
		return "%d acquired · Unlimited" % acquired_count()
	return "%d / %d acquired" % [acquired_count(), _slot_count]


func empowers(activation: int) -> bool:
	return activation > 0 and level_of(GlobalResonanceRules.Kind.POWER) > 0 \
		and activation % maxi(1, rules.power_interval) == 0


func apply(stats: Dictionary[SkillDefinition.Stat, float], activation: int) -> void:
	var expansion := rules.expansion_multiplier(level_of(GlobalResonanceRules.Kind.EXPANSION))
	for stat in [SkillDefinition.Stat.SIZE, SkillDefinition.Stat.TRAVEL_RANGE,
			SkillDefinition.Stat.OUTBOUND_RANGE, SkillDefinition.Stat.ORBIT_RADIUS]:
		if stats.has(stat):
			stats[stat] *= expansion
	stats[SkillDefinition.Stat.COOLDOWN] /= rules.haste_multiplier(level_of(GlobalResonanceRules.Kind.HASTE))
	if empowers(activation):
		stats[SkillDefinition.Stat.DAMAGE] *= rules.power_multiplier(level_of(GlobalResonanceRules.Kind.POWER))


func roll_echo() -> bool:
	var chance := rules.echo_chance(level_of(GlobalResonanceRules.Kind.ECHO))
	return chance > 0.0 and rng.randf() <= chance

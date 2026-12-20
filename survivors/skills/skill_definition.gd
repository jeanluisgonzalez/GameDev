class_name SkillDefinition
extends Resource

enum Stat {
	DAMAGE, COOLDOWN, SIZE, BLADE_COUNT, DURATION, ORBIT_RADIUS, ROTATION_SPEED, HIT_INTERVAL, TRAVEL_RANGE,
	PROJECTILE_COUNT, OUTBOUND_RANGE, OUTBOUND_SPEED, RETURN_SPEED, SPREAD, LIFETIME,
}
enum CooldownPolicy { ON_ACTIVATION, ON_COMPLETION }

const STAT_LABELS := ["Damage", "Cooldown", "Area size", "Blades", "Duration", "Radius", "Rotation", "Hit interval",
	"Travel range", "Projectiles", "Outbound range", "Outbound speed", "Return speed", "Fan spread", "Lifetime limit"]
const STAT_UNITS := ["", " s", "×", "", " s", " m", " rev/s", " s", "×", "", " m", " m/s", " m/s", "°", " s"]

@export var title: String
@export var icon_glyph: String = "◆"
@export var damage: float = 7.0
@export_range(0.01, 10.0, 0.01, "or_greater") var cooldown: float = 1.0 / 0.75
@export var cooldown_policy: CooldownPolicy = CooldownPolicy.ON_ACTIVATION
@export var additional_stats: Array[Stat] = []
@export_range(1, 100, 1, "or_greater") var maximum_level: int = 1
## Flat units added for each level gained after level 1.
@export var flat_bonus_per_level: Dictionary[Stat, float] = {}
## Extra original activations per second for each level gained after level 1.
@export_range(0.0, 1.0, 0.001, "or_greater") var activation_rate_per_level: float = 0.0
## Sorted (level, cumulative flat bonus) pairs. Bonuses change only at milestones.
@export var milestones: Dictionary[Stat, PackedVector2Array] = {}
@export var minimum_stats: Dictionary[Stat, float] = {Stat.COOLDOWN: 0.01}
@export var maximum_stats: Dictionary[Stat, float] = {}


func supports_stat(stat: Stat) -> bool:
	return stat == Stat.DAMAGE or stat == Stat.COOLDOWN or stat in additional_stats


func base_stat(stat: Stat) -> float:
	match stat:
		Stat.DAMAGE: return damage
		Stat.COOLDOWN: return cooldown
		Stat.SIZE, Stat.TRAVEL_RANGE: return 1.0
	return 0.0


func stat_at_level(stat: Stat, level: int) -> float:
	var resolved_level := clampi(level, 1, maximum_level)
	var value := base_stat(stat)
	if stat == Stat.COOLDOWN and activation_rate_per_level > 0.0:
		value = 1.0 / (1.0 / maxf(value, 0.01) + activation_rate_per_level * (resolved_level - 1))
	value += flat_bonus_per_level.get(stat, 0.0) * (resolved_level - 1)
	var points: PackedVector2Array = milestones.get(stat, PackedVector2Array())
	for index in range(points.size() - 1, -1, -1):
		if resolved_level >= points[index].x:
			value += points[index].y
			break
	value = clampf(value, minimum_stats.get(stat, -INF), maximum_stats.get(stat, INF))
	return floorf(value + 0.00001) if stat in [Stat.BLADE_COUNT, Stat.PROJECTILE_COUNT] else value


func describe_transition(current: int, next: int) -> String:
	var lines := PackedStringArray()
	var available_stats: Array[Stat] = [Stat.DAMAGE, Stat.COOLDOWN]
	available_stats.append_array(additional_stats)
	for stat in available_stats:
		var after := stat_at_level(stat, next)
		if current == 0 and (stat in [Stat.SPREAD, Stat.LIFETIME]
				or (stat == Stat.SIZE and is_equal_approx(after, 1.0))):
			continue
		var value := _display_stat(stat, after)
		if current > 0:
			var before := stat_at_level(stat, current)
			if is_equal_approx(before, after):
				continue
			value = "%s → %s" % [_display_stat(stat, before), value]
		var label: String = STAT_LABELS[stat]
		if stat == Stat.COOLDOWN and cooldown_policy == CooldownPolicy.ON_COMPLETION:
			label = "Cooldown after active phase"
		elif stat == Stat.DURATION:
			label = "Active duration"
		lines.append("%s  %s" % [label, value])
	return "\n".join(lines)


func _display_stat(stat: Stat, value: float) -> String:
	return str(snappedf(value, 0.01)) + STAT_UNITS[stat]

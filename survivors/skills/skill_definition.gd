class_name SkillDefinition
extends Resource

enum Stat { DAMAGE, COOLDOWN, SIZE, BLADE_COUNT, DURATION, ORBIT_RADIUS, ROTATION_SPEED, HIT_INTERVAL }
enum CooldownPolicy { ON_ACTIVATION, ON_COMPLETION }

const STAT_LABELS := ["Damage", "Cooldown", "Area size", "Blades", "Duration", "Radius", "Rotation", "Hit interval"]
const STAT_UNITS := ["", " s", "×", "", " s", " m", " rev/s", " s"]

@export var title: String
@export var icon_glyph: String = "◆"
@export var damage: float = 7.0
@export_range(0.01, 10.0, 0.01, "or_greater") var cooldown: float = 1.0 / 0.75
@export var cooldown_policy: CooldownPolicy = CooldownPolicy.ON_ACTIVATION
@export var additional_stats: Array[Stat] = []
@export_range(1, 100, 1, "or_greater") var maximum_level: int = 1
## When enabled, milestone targets are direct multipliers of the base stat.
@export var milestones_are_multipliers: bool = false
## Sorted (level, target) pairs. Absolute targets scale relative to the first target.
@export var milestones: Dictionary[Stat, PackedVector2Array] = {}
@export var minimum_stats: Dictionary[Stat, float] = {Stat.COOLDOWN: 0.01}
@export var maximum_stats: Dictionary[Stat, float] = {}


func supports_stat(stat: Stat) -> bool:
	return stat == Stat.DAMAGE or stat == Stat.COOLDOWN or stat in additional_stats


func base_stat(stat: Stat) -> float:
	match stat:
		Stat.DAMAGE: return damage
		Stat.COOLDOWN: return cooldown
		Stat.SIZE: return 1.0
	return 0.0


func stat_at_level(stat: Stat, level: int) -> float:
	var value := base_stat(stat)
	var points: PackedVector2Array = milestones.get(stat, PackedVector2Array())
	if not points.is_empty():
		var reference := 1.0 if milestones_are_multipliers else points[0].y
		if not is_zero_approx(reference):
			value = (value / reference) * _milestone_target(points, clampi(level, 1, maximum_level))
	value = clampf(value, minimum_stats.get(stat, -INF), maximum_stats.get(stat, INF))
	return floorf(value + 0.00001) if stat == Stat.BLADE_COUNT else value


func _milestone_target(points: PackedVector2Array, level: int) -> float:
	var previous := points[0]
	for index in range(1, points.size()):
		var next := points[index]
		if level < next.x:
			var weight := clampf(inverse_lerp(previous.x, next.x, level), 0.0, 1.0)
			return lerpf(previous.y, next.y, weight)
		previous = next
	return previous.y


func describe_transition(current: int, next: int) -> String:
	var lines := PackedStringArray()
	for stat in milestones:
		var after := stat_at_level(stat, next)
		var value := _display_stat(stat, after)
		if current > 0:
			var before := stat_at_level(stat, current)
			value = "%s → %s" % [_display_stat(stat, before), value]
		var label: String = STAT_LABELS[stat]
		if stat == Stat.COOLDOWN and cooldown_policy == CooldownPolicy.ON_COMPLETION:
			label = "Cooldown after active phase"
		lines.append("%s  %s" % [label, value])
	if supports_stat(Stat.DURATION) and not milestones.has(Stat.DURATION):
		lines.append("Active duration  %s" % _display_stat(Stat.DURATION, stat_at_level(Stat.DURATION, next)))
	return "\n".join(lines)


func _display_stat(stat: Stat, value: float) -> String:
	return str(snappedf(value, 0.01)) + STAT_UNITS[stat]

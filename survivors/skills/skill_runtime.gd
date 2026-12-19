class_name SkillRuntime
extends Node

@export var definition: SkillDefinition
@export var executor: Node
@export var requires_aim: bool = true
@export var automatic: bool = false
@export_range(0, 100, 1) var starting_level: int = 1

var resonances: SkillResonances
var level: int

@onready var attack_cooldown: Timer = $AttackCooldown


func _ready() -> void:
	level = mini(starting_level, definition.maximum_level)


func activate(attack_parent: Node3D, world_origin: Vector3, world_direction: Vector3) -> Node3D:
	if level == 0 or not attack_cooldown.is_stopped():
		return null
	if not is_instance_valid(executor) or not is_instance_valid(attack_parent):
		return null
	if not attack_parent.is_inside_tree() or attack_parent.is_queued_for_deletion():
		return null

	var direction := world_direction
	direction.y = 0.0
	if requires_aim and direction.is_zero_approx():
		return null

	var execute := Callable(executor, &"execute")
	if not execute.is_valid():
		return null

	var frequency := resonances.frequency_factor() if resonances != null else 1.0
	var stats: Dictionary[SkillDefinition.Stat, float] = {}
	stats[SkillDefinition.Stat.DAMAGE] = definition.stat_at_level(SkillDefinition.Stat.DAMAGE, level)
	stats[SkillDefinition.Stat.COOLDOWN] = definition.stat_at_level(SkillDefinition.Stat.COOLDOWN, level)
	for stat in definition.additional_stats:
		stats[stat] = definition.stat_at_level(stat, level)
	attack_cooldown.start(stats[SkillDefinition.Stat.COOLDOWN] / frequency)
	return execute.call(attack_parent, world_origin, direction.normalized(),
		stats, resonances) as Node3D

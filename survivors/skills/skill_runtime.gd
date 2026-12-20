class_name SkillRuntime
extends Node

@export var definition: SkillDefinition
@export var executor: Node
@export var requires_aim: bool = true
@export var automatic: bool = false
@export_range(0, 100, 1) var starting_level: int = 1

var resonances: SkillResonances
var global_resonances: GlobalResonances
var level: int
var original_activations: int
var _original_active := false
var _echo_timers: Array[Timer] = []

@onready var attack_cooldown: Timer = $AttackCooldown


func _ready() -> void:
	level = mini(starting_level, definition.maximum_level)


func is_original_active() -> bool:
	return _original_active


func can_activate() -> bool:
	return level > 0 and not _original_active and attack_cooldown.is_stopped()


func resolved_stats(activation: int = 0) -> Dictionary[SkillDefinition.Stat, float]:
	var stats: Dictionary[SkillDefinition.Stat, float] = {}
	stats[SkillDefinition.Stat.DAMAGE] = definition.stat_at_level(SkillDefinition.Stat.DAMAGE, level)
	stats[SkillDefinition.Stat.COOLDOWN] = definition.stat_at_level(SkillDefinition.Stat.COOLDOWN, level)
	for stat in definition.additional_stats:
		stats[stat] = definition.stat_at_level(stat, level)
	if global_resonances != null:
		global_resonances.apply(stats, activation)
	var frequency := resonances.frequency_factor() if resonances != null else 1.0
	stats[SkillDefinition.Stat.COOLDOWN] = maxf(stats[SkillDefinition.Stat.COOLDOWN] / frequency,
		definition.minimum_stats.get(SkillDefinition.Stat.COOLDOWN, 0.01))
	return stats


func activate(attack_parent: Node3D, world_origin: Vector3, world_direction: Vector3) -> Node3D:
	if not can_activate():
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

	var next_activation := original_activations + 1
	var stats := resolved_stats(next_activation)
	direction = direction.normalized()
	var empowered := global_resonances != null and global_resonances.empowers(next_activation)
	var instance := execute.call(attack_parent, world_origin, direction,
		stats, resonances, empowered, false) as Node3D
	if instance == null:
		return null
	var cooldown := stats[SkillDefinition.Stat.COOLDOWN]
	if definition.cooldown_policy == SkillDefinition.CooldownPolicy.ON_COMPLETION:
		if not instance.has_signal(&"attack_completed"):
			push_error("Completion-based skill must emit attack_completed")
			instance.queue_free()
			return null
		_original_active = true
		instance.connect(&"attack_completed", func() -> void:
			_original_active = false
			attack_cooldown.start(cooldown)
		, CONNECT_ONE_SHOT)
		# Removal without completion releases the lock without starting a cooldown.
		instance.tree_exiting.connect(func() -> void: _original_active = false, CONNECT_ONE_SHOT)
	else:
		attack_cooldown.start(cooldown)
	original_activations += 1
	if global_resonances != null and global_resonances.roll_echo():
		var timer := Timer.new()
		timer.one_shot = true
		timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
		_echo_timers.append(timer)
		add_child(timer)
		timer.timeout.connect(func() -> void:
			_echo_timers.erase(timer)
			if is_instance_valid(attack_parent) and not attack_parent.is_queued_for_deletion() and execute.is_valid():
				execute.call(attack_parent, world_origin, direction, stats, resonances, empowered, true)
			timer.queue_free()
		)
		timer.start(global_resonances.rules.echo_repeat_delay)
	return instance


func cancel_echoes() -> void:
	for timer in _echo_timers:
		timer.stop()
		timer.queue_free()
	_echo_timers.clear()

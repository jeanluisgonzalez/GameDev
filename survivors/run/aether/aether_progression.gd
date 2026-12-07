class_name AetherProgression
extends RefCounted

signal level_gained(level: int)

var level: int
var current_aether: int = 0
var total_aether: int = 0
var pending_rewards: int = 0

var _curve: AetherLevelCurve


func _init(curve: AetherLevelCurve) -> void:
	_curve = curve
	level = mini(_curve.starting_level, _curve.maximum_level)


func next_requirement() -> int:
	if level >= _curve.maximum_level:
		return 0
	return _curve.required_aether(level)


func absorb(amount: int) -> void:
	if amount <= 0:
		return
	total_aether += amount
	var requirement := next_requirement()
	if requirement == 0:
		return
	current_aether += amount
	while requirement > 0 and current_aether >= requirement:
		current_aether -= requirement
		level += 1
		pending_rewards += 1
		level_gained.emit(level)
		requirement = next_requirement()


func consume_pending_reward() -> bool:
	if pending_rewards == 0:
		return false
	pending_rewards -= 1
	return true

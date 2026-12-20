class_name SkillResonances
extends RefCounted

var _catalog: Array[ResonanceDefinition]
var _slot_count: int
var _levels: Dictionary[int, int] = {}


func _init(catalog: Array[ResonanceDefinition], slot_count: int) -> void:
	_catalog = catalog
	_slot_count = slot_count


func level_of(kind: int) -> int:
	return _levels.get(kind, 0)


func valid_choices() -> Array[int]:
	var choices: Array[int] = []
	var can_acquire := _slot_count == 0 or _levels.size() < _slot_count
	for kind in range(_catalog.size()):
		var level := level_of(kind)
		if level < _catalog[kind].maximum_level and (level > 0 or can_acquire):
			choices.append(kind)
	return choices


func select(kind: int) -> bool:
	if kind not in valid_choices():
		return false
	_levels[kind] = level_of(kind) + 1
	return true


func frequency_factor() -> float:
	return 1.0

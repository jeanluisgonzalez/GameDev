class_name SkillRuntime
extends Node

@export var definition: SkillDefinition
@export var executor: Node
@export var requires_aim: bool = true

var resonances: SkillResonances

@onready var attack_cooldown: Timer = $AttackCooldown


func activate(attack_parent: Node3D, world_origin: Vector3, world_direction: Vector3) -> Node3D:
	if not attack_cooldown.is_stopped():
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
	attack_cooldown.start(definition.cooldown / frequency)
	return execute.call(attack_parent, world_origin, direction.normalized(),
		definition.damage, resonances) as Node3D

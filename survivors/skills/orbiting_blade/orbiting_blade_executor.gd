extends Node

const GROUP := preload("res://skills/orbiting_blade/orbiting_blade_group.tscn")

var _active: OrbitingBladeGroup


func execute(
		attack_parent: Node3D, world_origin: Vector3, _direction: Vector3,
		damage: float, _resonances: SkillResonances
) -> Node3D:
	var runtime := get_parent() as SkillRuntime
	var player := runtime.get_parent() as PlayerController
	var tuning := runtime.definition as OrbitingBladeDefinition
	if not is_instance_valid(_active) or _active.is_queued_for_deletion():
		_active = GROUP.instantiate() as OrbitingBladeGroup
		_active.player = player
		_active.position = attack_parent.to_local(world_origin)
		attack_parent.add_child(_active)
		var health := player.get_node("HealthComponent") as HealthComponent
		health.died.connect(_active.queue_free, CONNECT_ONE_SHOT)
	_active.refresh(tuning, damage)
	return _active

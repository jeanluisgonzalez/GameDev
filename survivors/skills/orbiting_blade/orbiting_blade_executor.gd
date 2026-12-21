extends Node

const GROUP := preload("res://skills/orbiting_blade/orbiting_blade_group.tscn")

@export_range(1, 64) var instance_limit: int = 24
@export_range(15.0, 180.0, 0.5) var overlap_offset_degrees: float = 137.5
var _active: Array[OrbitingBladeGroup] = []


func execute(
		attack_parent: Node3D, world_origin: Vector3, _direction: Vector3,
		stats: Dictionary[SkillDefinition.Stat, float], _resonances: SkillResonances,
		empowered: bool = false, echoed: bool = false
) -> Node3D:
	var runtime := get_parent() as SkillRuntime
	var player := runtime.get_parent() as PlayerController
	if _active.size() >= instance_limit:
		return null
	var group := GROUP.instantiate() as OrbitingBladeGroup
	group.player = player
	group.position = attack_parent.to_local(world_origin)
	group.set_meta(&"empowered", empowered)
	group.set_meta(&"echoed", echoed)
	var definition := runtime.definition as OrbitingBladeDefinition
	var base_radius := definition.stat_at_level(SkillDefinition.Stat.ORBIT_RADIUS, runtime.level)
	var radius_scale := stats[SkillDefinition.Stat.ORBIT_RADIUS] / maxf(base_radius, 0.001)
	var phase: float = 0.0 if _active.is_empty() else _active[-1].outer_angle() + deg_to_rad(overlap_offset_degrees)
	_active.append(group)
	group.tree_exiting.connect(func() -> void: _active.erase(group), CONNECT_ONE_SHOT)
	attack_parent.add_child(group)
	var health := player.get_node("HealthComponent") as HealthComponent
	health.died.connect(group.queue_free, CONNECT_ONE_SHOT)
	group.configure(stats, phase, radius_scale, definition.inner_radius_fraction)
	return group

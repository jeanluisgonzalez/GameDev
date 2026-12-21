extends Node

const BLADE := preload("res://skills/orbiting_blade/orbiting_blade.tscn")

@export_range(1, 64) var instance_limit: int = 24
@export_range(15.0, 180.0, 0.5) var overlap_offset_degrees: float = 137.5
var _active: Array[OrbitingBlade] = []


func describe_resolved_geometry(_stats: Dictionary[SkillDefinition.Stat, float]) -> Dictionary[String, String]:
	return {"Blades per activation": "1", "Active orbital blades": str(_active.size())}


func execute(attack_parent: Node3D, origin: Vector3, _direction: Vector3,
		stats: Dictionary[SkillDefinition.Stat, float], _resonances: SkillResonances,
		empowered: bool = false, echoed: bool = false) -> Node3D:
	if _active.size() >= instance_limit:
		return null
	var runtime := get_parent() as SkillRuntime
	var player := runtime.get_parent() as PlayerController
	var definition := runtime.definition as OrbitingBladeDefinition
	var blade := BLADE.instantiate() as OrbitingBlade
	blade.player = player
	blade.position = attack_parent.to_local(origin)
	blade.set_meta(&"empowered", empowered)
	blade.set_meta(&"echoed", echoed)
	var phase := 0.0 if _active.is_empty() else _active[-1].angle + deg_to_rad(overlap_offset_degrees)
	var base_radius := definition.stat_at_level(SkillDefinition.Stat.ORBIT_RADIUS, runtime.level)
	blade.configure(stats, phase, stats[SkillDefinition.Stat.ORBIT_RADIUS] / maxf(base_radius, 0.001))
	# Preserve ordering between survivors even when the build's resolved radius changes.
	var index := _active.size()
	while index > 0 and _active[index - 1].max_radius > blade.max_radius:
		index -= 1
	_active.insert(index, blade)
	attack_parent.add_child(blade)
	var health := player.get_node("HealthComponent") as HealthComponent
	health.died.connect(blade.queue_free, CONNECT_ONE_SHOT)
	blade.tree_exiting.connect(func() -> void:
		_active.erase(blade)
		if is_instance_valid(health) and not health.is_dead() and attack_parent.is_inside_tree() \
				and not attack_parent.is_queued_for_deletion():
			_layout(definition)
	, CONNECT_ONE_SHOT)
	_layout(definition, blade)
	return blade


func _layout(definition: OrbitingBladeDefinition, initial: OrbitingBlade = null) -> void:
	var count := _active.size()
	if count == 0:
		return
	# Use a surviving blade as the direction anchor so removing an inner blade
	# doesn't reverse every other blade.
	var first_direction := _active[0].target_direction
	if initial == _active[0] and count > 1:
		first_direction = -_active[1].target_direction
	for index in range(count):
		var blade := _active[index]
		if blade.is_queued_for_deletion() or not blade.is_inside_tree():
			continue
		var fraction := 1.0 if count == 1 else lerpf(definition.inner_radius_fraction, 1.0, float(index) / (count - 1))
		var direction := first_direction if index % 2 == 0 else -first_direction
		blade.set_layer(blade.max_radius * fraction, direction, definition.layer_transition,
			count, index == count - 1, blade == initial)

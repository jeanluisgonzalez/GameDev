class_name OrbitingBladeGroup
extends Node3D

signal attack_completed

const BLADE := preload("res://skills/orbiting_blade/orbiting_blade.tscn")

var player: Node3D
var _blades: Array[HitboxComponent] = []
var _hit_ready_at: Dictionary[int, float] = {}
var _elapsed: float = 0.0
var _remaining: float = 0.0
var _rotation_phase: float = 0.0
var _layer_radii := PackedFloat32Array()
var _layer_offsets := PackedFloat32Array()
var _layer_directions := PackedFloat32Array()
var _radius: float
var _rotation_speed: float
var _hit_interval: float
var _damage: float


func configure(stats: Dictionary[SkillDefinition.Stat, float], phase: float, radius_scale: float,
		inner_radius_fraction: float) -> void:
	_remaining = stats[SkillDefinition.Stat.DURATION]
	_radius = stats[SkillDefinition.Stat.ORBIT_RADIUS]
	_rotation_speed = stats[SkillDefinition.Stat.ROTATION_SPEED] * TAU
	_hit_interval = stats[SkillDefinition.Stat.HIT_INTERVAL]
	_damage = stats[SkillDefinition.Stat.DAMAGE]
	var blade_count := int(stats[SkillDefinition.Stat.BLADE_COUNT])
	for index in range(blade_count):
		var outermost := index == blade_count - 1
		var radius := _radius if blade_count == 1 else lerpf(
			_radius * inner_radius_fraction, _radius, float(index) / (blade_count - 1))
		# Viewed from above with -Z up, a decreasing yaw moves clockwise.
		var direction := -1.0 if index % 2 == 0 else 1.0
		_layer_radii.append(radius)
		_layer_offsets.append(phase + TAU * (index - blade_count + 1) / blade_count)
		_layer_directions.append(direction)
		var blade := BLADE.instantiate() as HitboxComponent
		var collision := blade.get_node("CollisionShape3D") as CollisionShape3D
		var box := collision.shape as BoxShape3D
		var outer_edge := collision.position.z + box.size.z * 0.5
		var inner_edge := collision.position.z - box.size.z * 0.5
		if radius_scale > 1.0:
			box = box.duplicate() as BoxShape3D
			inner_edge = -radius
			box.size.x *= radius_scale
			box.size.z = outer_edge - inner_edge
			collision.position.z = (outer_edge + inner_edge) * 0.5
			collision.shape = box
		var visuals := blade.get_node_or_null("Visuals")
		if visuals != null and visuals.has_method(&"configure"):
			visuals.configure(radius, box.size.x, inner_edge, outer_edge,
				get_meta(&"empowered", false), get_meta(&"echoed", false), blade_count, outermost, direction)
		_blades.append(blade)
		add_child(blade)
	_place_blades()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or is_queued_for_deletion():
		queue_free()
		return
	_remaining -= delta
	if _remaining <= 0.0:
		attack_completed.emit()
		queue_free()
		return

	_elapsed += delta
	for target_id in _hit_ready_at.keys():
		if _hit_ready_at[target_id] <= _elapsed:
			_hit_ready_at.erase(target_id)
	for blade in _blades:
		for area in blade.get_overlapping_areas():
			var hurtbox := area as HurtboxComponent
			if hurtbox == null:
				continue
			var target_id := hurtbox.get_instance_id()
			if not _hit_ready_at.has(target_id):
				_hit_ready_at[target_id] = _elapsed + _hit_interval
				hurtbox.receive_damage(_damage)

	_rotation_phase = fposmod(_rotation_phase + _rotation_speed * delta, TAU)
	_place_blades()


func _place_blades() -> void:
	global_position = player.global_position
	for index in range(_blades.size()):
		var angle := _layer_offsets[index] + _layer_directions[index] * _rotation_phase
		var radius := _layer_radii[index]
		var blade := _blades[index]
		blade.position = Vector3(sin(angle) * radius, 0.85, cos(angle) * radius)
		# The functional blade's local +Z points toward the tip.
		blade.rotation.y = angle


func outer_angle() -> float:
	return _blades[-1].rotation.y

class_name OrbitingBlade
extends Node3D

var player: Node3D
var max_radius: float
var angle: float
var radius: float
var target_radius: float
var target_direction := -1.0
var _angular_speed: float
var _rotation_speed: float
var _remaining: float
var _hit_interval: float
var _damage: float
var _elapsed: float
var _expansion: float
var _hit_ready_at: Dictionary[int, float] = {}
var _box: BoxShape3D
var _tip: float
var _layout: Tween

@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var _collider: CollisionShape3D = $HitboxComponent/CollisionShape3D
@onready var _visuals: Node3D = get_node_or_null("HitboxComponent/Visuals")


func configure(stats: Dictionary[SkillDefinition.Stat, float], phase: float, expansion: float) -> void:
	angle = phase
	max_radius = stats[SkillDefinition.Stat.ORBIT_RADIUS]
	radius = max_radius
	_rotation_speed = stats[SkillDefinition.Stat.ROTATION_SPEED] * TAU
	_remaining = stats[SkillDefinition.Stat.DURATION]
	_hit_interval = stats[SkillDefinition.Stat.HIT_INTERVAL]
	_damage = stats[SkillDefinition.Stat.DAMAGE]
	_expansion = expansion


func _ready() -> void:
	hitbox.damage = _damage
	_box = _collider.shape as BoxShape3D
	var inner := _collider.position.z - _box.size.z * 0.5
	_tip = _collider.position.z + _box.size.z * 0.5
	if _visuals != null:
		_visuals.configure(radius, _box.size.x, inner, _tip,
			get_meta(&"empowered", false), get_meta(&"echoed", false))
	if _expansion > 1.0:
		_box = _box.duplicate() as BoxShape3D
		_box.size.x *= _expansion
		_collider.shape = _box


func set_layer(next_radius: float, direction: float, transition: float,
		count: int, show_coverage: bool, initial: bool = false) -> void:
	target_radius = next_radius
	target_direction = direction
	if _visuals != null:
		_visuals.set_layer(count, show_coverage and _expansion > 1.0)
	if _layout != null:
		_layout.kill()
	if initial or transition <= 0.0:
		radius = next_radius
		_angular_speed = _rotation_speed * direction
		_place()
		return
	_layout = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	_layout.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_layout.tween_property(self, "radius", next_radius, transition)
	_layout.tween_property(self, "_angular_speed", _rotation_speed * direction, transition)


func _physics_process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0 or not is_instance_valid(player) or is_queued_for_deletion():
		queue_free()
		return
	_elapsed += delta
	for target_id in _hit_ready_at.keys():
		if _hit_ready_at[target_id] <= _elapsed:
			_hit_ready_at.erase(target_id)
	for area in hitbox.get_overlapping_areas():
		var hurtbox := area as HurtboxComponent
		if hurtbox == null:
			continue
		var target_id := hurtbox.get_instance_id()
		if not _hit_ready_at.has(target_id) and hitbox.try_damage(hurtbox):
			_hit_ready_at[target_id] = _elapsed + _hit_interval
	angle = fposmod(angle + _angular_speed * delta, TAU)
	_place()


func _place() -> void:
	global_position = player.global_position
	hitbox.position = Vector3(sin(angle) * radius, 0.85, cos(angle) * radius)
	hitbox.rotation.y = angle
	if _expansion > 1.0 and not is_equal_approx(_box.size.z, radius + _tip):
		_box.size.z = radius + _tip
		_collider.position.z = (_tip - radius) * 0.5
	if _visuals != null:
		_visuals.follow_orbit(radius, -1.0 if _angular_speed < 0.0 else 1.0)

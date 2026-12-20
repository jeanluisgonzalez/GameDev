class_name SkeletonMage
extends SkeletonMinion

signal cast_started(duration: float)
signal cast_ended

const FIREBALL := preload("res://attacks/ranged/enemy_fireball.tscn")

@export_range(0.1, 10.0, 0.1, "or_greater") var attack_cooldown: float = 2.5
@export_range(0.1, 30.0, 0.1, "or_greater") var projectile_speed: float = 6.0
@export_range(0.1, 10.0, 0.1, "or_greater") var projectile_lifetime: float = 3.0

var _windup_left: float
var _cooldown_left: float


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	super._physics_process(delta)


func _attack_ready() -> bool:
	return _cooldown_left <= 0.0


func _prepare_attack(direction: Vector3) -> void:
	_begin_windup(direction)
	_windup_left = attack_preparation
	cast_started.emit(attack_preparation)


func _update_preparation(delta: float) -> void:
	_windup_left -= delta
	if _windup_left > 0.0:
		return
	cast_ended.emit()
	_state = State.RECOVER
	_recovery_left = attack_recovery
	if not is_instance_valid(target) or not is_instance_valid(attack_parent) or attack_parent.is_queued_for_deletion():
		return
	var direction := (target.global_position - global_position).slide(Vector3.UP).normalized()
	if direction.is_zero_approx():
		return
	_face_attack(direction)
	var projectile := FIREBALL.instantiate() as EnemyFireball
	projectile.damage = attack_damage
	projectile.speed = projectile_speed
	projectile.lifetime = projectile_lifetime
	health_component.died.connect(projectile.queue_free, CONNECT_ONE_SHOT)
	var target_health := target.get_node_or_null("HealthComponent") as HealthComponent
	if target_health != null:
		target_health.died.connect(projectile.queue_free, CONNECT_ONE_SHOT)
	projectile.spawn(attack_parent, global_position + Vector3.UP * 0.85 + direction * 0.45, direction)
	_cooldown_left = attack_cooldown


func _on_died() -> void:
	cast_ended.emit()
	super._on_died()

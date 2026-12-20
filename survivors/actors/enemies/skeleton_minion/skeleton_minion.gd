class_name SkeletonMinion
extends CharacterBody3D

signal facing_changed(yaw: float)

enum State { CHASE, PREPARE, STRIKE, RECOVER }

const STRIKE_SCENE := preload("res://attacks/melee/enemy_strike/enemy_strike.tscn")

@export var move_speed: float = 3.5
@export var rotation_speed: float = 10.0
@export var stopping_distance: float = 1.0
@export_group("Attack")
@export_range(0.1, 30.0, 0.1, "or_greater") var attack_damage: float = 5.0
@export_range(0.1, 20.0, 0.05, "or_greater") var attack_range: float = 1.45
@export_range(0.05, 2.0, 0.05, "or_greater") var attack_preparation: float = 0.45
@export_range(0.05, 2.0, 0.05, "or_greater") var attack_active_duration: float = 0.15
@export_range(0.05, 2.0, 0.05, "or_greater") var attack_recovery: float = 0.5
@export_range(0.1, 5.0, 0.05, "or_greater") var attack_width: float = 1.4
@export_range(0.1, 5.0, 0.05, "or_greater") var attack_depth: float = 1.55
@export_group("Lifecycle")
@export_range(0.0, 2.0, 0.01) var death_cleanup_delay: float = 0.45
@export_group("Rewards")
@export_range(0, 20, 1, "or_greater") var aether_reward: int = 1
@export_range(0.0, 1.0, 0.001) var resonance_drop_chance: float = 0.01

var target: Node3D
var attack_parent: Node3D
var _facing_yaw: float = 0.0
var _state := State.CHASE
var _recovery_left: float
var _strike: EnemyStrike

@onready var movement_shape: CollisionShape3D = $CollisionShape3D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var health_component: HealthComponent = $HealthComponent


func _ready() -> void:
	health_component.died.connect(_on_died)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D


func _physics_process(delta: float) -> void:
	if _state == State.PREPARE:
		_update_preparation(delta)
		return
	if _state == State.RECOVER:
		_recovery_left -= delta
		if _recovery_left <= 0.0:
			_state = State.CHASE
		return
	if _state != State.CHASE:
		return

	if not is_instance_valid(target):
		velocity = Vector3.ZERO
		return

	var direction := target.global_position - global_position
	direction.y = 0.0
	var distance := direction.length()
	direction = direction.normalized()

	var can_attack := is_instance_valid(attack_parent) and not attack_parent.is_queued_for_deletion()
	if can_attack and _attack_ready() and distance <= attack_range and not direction.is_zero_approx():
		_prepare_attack(direction)
		return

	var stop_at := attack_range if can_attack else stopping_distance
	velocity = direction * move_speed if distance > stop_at else Vector3.ZERO

	if not direction.is_zero_approx():
		var local_direction := global_basis.inverse() * direction
		var target_rotation := atan2(local_direction.x, local_direction.z)
		_facing_yaw = lerp_angle(
			_facing_yaw,
			target_rotation,
			1.0 - exp(-rotation_speed * delta)
		)
		facing_changed.emit(_facing_yaw)

	move_and_slide()


func _prepare_attack(direction: Vector3) -> void:
	_begin_windup(direction)

	_strike = STRIKE_SCENE.instantiate() as EnemyStrike
	_strike.damage = attack_damage
	_strike.preparation = attack_preparation
	_strike.active_duration = attack_active_duration
	_strike.width = attack_width
	_strike.depth = attack_depth
	_strike.activated.connect(_on_strike_activated)
	_strike.finished.connect(_on_strike_finished)
	_strike.spawn(attack_parent, global_position, direction)


func _begin_windup(direction: Vector3) -> void:
	velocity = Vector3.ZERO
	_state = State.PREPARE
	_face_attack(direction)


func _face_attack(direction: Vector3) -> void:
	var local_direction := global_basis.inverse() * direction
	_facing_yaw = atan2(local_direction.x, local_direction.z)
	facing_changed.emit(_facing_yaw)


func _attack_ready() -> bool:
	return true


func _update_preparation(_delta: float) -> void:
	pass


func _on_strike_activated() -> void:
	_state = State.STRIKE


func _on_strike_finished() -> void:
	_strike = null
	_state = State.RECOVER
	_recovery_left = attack_recovery


func _on_died() -> void:
	set_physics_process(false)
	velocity = Vector3.ZERO
	if _state == State.PREPARE and is_instance_valid(_strike):
		_strike.queue_free()
	movement_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	get_tree().create_timer(death_cleanup_delay, false, true).timeout.connect(queue_free)

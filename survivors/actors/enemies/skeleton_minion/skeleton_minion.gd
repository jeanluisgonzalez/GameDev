extends CharacterBody3D

signal facing_changed(yaw: float)

@export var move_speed: float = 2.5
@export var rotation_speed: float = 10.0
@export var stopping_distance: float = 1.0
@export_range(0.0, 2.0, 0.01) var death_cleanup_delay: float = 0.45

var _facing_yaw: float = 0.0

@onready var movement_shape: CollisionShape3D = $CollisionShape3D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var target: Node3D = get_tree().get_first_node_in_group("player") as Node3D


func _ready() -> void:
	health_component.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		velocity = Vector3.ZERO
		return

	var direction := target.global_position - global_position
	direction.y = 0.0
	var distance := direction.length()
	direction = direction.normalized()

	velocity = direction * move_speed if distance > stopping_distance else Vector3.ZERO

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


func _on_died() -> void:
	set_physics_process(false)
	velocity = Vector3.ZERO
	movement_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	get_tree().create_timer(death_cleanup_delay, false, true).timeout.connect(queue_free)

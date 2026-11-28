
extends CharacterBody3D

@export var move_speed: float = 2.5
@export var rotation_speed: float = 10.0
@export var stopping_distance: float = 1.0

@onready var visuals: Node3D = $Visuals
@onready var animation_player: AnimationPlayer = $Visuals/AnimationPlayer
@onready var health_component: HealthComponent = $HealthComponent
@onready var target: Node3D = get_tree().get_first_node_in_group("player") as Node3D

func _ready() -> void:
	health_component.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		velocity = Vector3.ZERO
		update_animation(false)
		return

	var direction = target.global_position - global_position
	direction.y = 0.0
	
	var distance = direction.length()
	direction = direction.normalized()
	var is_moving: bool = distance > stopping_distance

	if is_moving:
		velocity = direction * move_speed
	else:
		velocity = Vector3.ZERO

	if direction.length_squared() > 0.0:
		var target_rotation = atan2(direction.x, direction.z)

		visuals.rotation.y = lerp_angle(
			visuals.rotation.y,
			target_rotation,
			1.0 - exp(-rotation_speed * delta)
		)

	move_and_slide()
	update_animation(is_moving)
	
func update_animation(is_moving: bool) -> void:
	if is_moving:
		animation_player.play("Rig_Medium_MovementBasic/Walking_A", 0.15
		)
	else:
		animation_player.play("Rig_Medium_General/Idle_A", 0.15
		)

func _on_died() -> void:
	set_physics_process(false)
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", true)
	$HurtboxComponent.set_deferred("monitorable", false)
	
	animation_player.play("Rig_Medium_General/Death_A", 0.1)
	
	await animation_player.animation_finished
	queue_free()

class_name PlayerController
extends CharacterBody3D

@export var move_speed: float = 5.0
@export var rotation_speed: float = 12.0

var _facing_yaw: float = 0.0

@onready var sword: Sword = $Sword
@onready var visuals: Node3D = get_node_or_null("Visuals") as Node3D
@onready var animation_player: AnimationPlayer = get_node_or_null("Visuals/AnimationPlayer") as AnimationPlayer


func attack_with_sword(attack_parent: Node3D) -> void:
	var local_direction := Basis(Vector3.UP, _facing_yaw).z
	sword.attack(attack_parent, global_position, global_basis * local_direction)


func _physics_process(delta: float) -> void:
	var input_direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	velocity.x = input_direction.x * move_speed
	velocity.z = input_direction.y * move_speed
	
	var is_moving: bool = input_direction.length_squared() > 0.0
	
	if is_moving:
		var target_rotation = atan2(velocity.x, velocity.z)
		_facing_yaw = lerp_angle(
			_facing_yaw,
			target_rotation,
			1.0 - exp(-rotation_speed * delta)
		)

	move_and_slide()
	if is_instance_valid(visuals):
		visuals.rotation.y = _facing_yaw
	update_animation(is_moving)
	
func update_animation(is_moving: bool) -> void:
	if not is_instance_valid(animation_player):
		return

	if is_moving:
		animation_player.play("Rig_Medium_MovementBasic/Running_A", 0.15)
	else:
		animation_player.play("Rig_Medium_General/Idle_A", 0.15)

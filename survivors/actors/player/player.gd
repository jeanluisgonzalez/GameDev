class_name PlayerController
extends CharacterBody3D

signal facing_changed(yaw: float)

@export var move_speed: float = 5.0
@export var rotation_speed: float = 12.0

var _facing_yaw: float = 0.0

@onready var sword: Sword = $Sword


func attack_with_sword(attack_parent: Node3D) -> void:
	var local_direction := Basis(Vector3.UP, _facing_yaw).z
	sword.attack(attack_parent, global_position, global_basis * local_direction)


func _physics_process(delta: float) -> void:
	var input_direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	velocity.x = input_direction.x * move_speed
	velocity.z = input_direction.y * move_speed

	if not input_direction.is_zero_approx():
		var target_rotation = atan2(velocity.x, velocity.z)
		_facing_yaw = lerp_angle(
			_facing_yaw,
			target_rotation,
			1.0 - exp(-rotation_speed * delta)
		)
		facing_changed.emit(_facing_yaw)

	move_and_slide()

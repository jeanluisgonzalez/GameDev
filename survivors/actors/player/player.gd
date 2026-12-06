class_name PlayerController
extends CharacterBody3D

signal facing_changed(yaw: float)

const AIM_EPSILON := 0.01

@export var move_speed: float = 5.0

var _facing_yaw: float = 0.0

@onready var sword: Sword = $Sword


func attack_with_sword(attack_parent: Node3D, cursor_position: Vector2) -> void:
	_update_aim(get_viewport().get_camera_3d(), cursor_position)
	var local_direction := Basis(Vector3.UP, _facing_yaw).z
	sword.attack(attack_parent, global_position, global_basis * local_direction)


func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var input_direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	var right := Vector3.RIGHT
	if camera != null:
		var camera_right := camera.global_basis.x
		camera_right.y = 0.0
		if camera_right.length_squared() > AIM_EPSILON * AIM_EPSILON:
			right = camera_right.normalized()
	var back := right.cross(Vector3.UP)
	velocity = (right * input_direction.x + back * input_direction.y) * move_speed

	move_and_slide()
	_update_aim(camera, get_viewport().get_mouse_position())


func _update_aim(camera: Camera3D, cursor_position: Vector2) -> void:
	if camera == null or not cursor_position.is_finite():
		return
	var ray_origin := camera.project_ray_origin(cursor_position)
	var ray_direction := camera.project_ray_normal(cursor_position)
	if absf(ray_direction.y) < AIM_EPSILON:
		return
	var travel := (global_position.y - ray_origin.y) / ray_direction.y
	if travel < 0.0:
		return

	var direction := ray_origin + ray_direction * travel - global_position
	direction.y = 0.0
	if not direction.is_finite() or direction.length_squared() < AIM_EPSILON * AIM_EPSILON:
		return
	var local_direction := global_basis.inverse() * direction
	_facing_yaw = atan2(local_direction.x, local_direction.z)
	facing_changed.emit(_facing_yaw)

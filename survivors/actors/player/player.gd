class_name PlayerController
extends CharacterBody3D

signal facing_changed(yaw: float)
signal dash_started(duration: float)

const AIM_EPSILON := 0.01

@export var move_speed: float = 5.0

@export_group("Dash")
@export_range(0.1, 20.0, 0.1, "or_greater") var dash_distance: float = 3.0
@export_range(0.01, 2.0, 0.01, "or_greater") var dash_duration: float = 0.15
@export_range(0.1, 10.0, 0.1, "or_greater") var dash_cooldown: float = 2.0

var _facing_yaw: float = 0.0
var _slash_held: bool = false
var _dash_direction: Vector3
var _dash_speed: float
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0

@onready var slash_skill: SkillRuntime = $Sword
@onready var orbiting_skill: SkillRuntime = $OrbitingBlade


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_slash_held = false


func _input(event: InputEvent) -> void:
	if _slash_held and event.is_action_released(&"sword_attack"):
		_slash_held = false


func start_slash_hold(attack_parent: Node3D, cursor_position: Vector2) -> void:
	_slash_held = true
	attack_with_sword(attack_parent, cursor_position)


func update_slash_hold(attack_parent: Node3D) -> void:
	if not _slash_held:
		return
	if not Input.is_action_pressed(&"sword_attack"):
		_slash_held = false
		return
	attack_with_sword(attack_parent, get_viewport().get_mouse_position())


func attack_with_sword(attack_parent: Node3D, cursor_position: Vector2) -> void:
	_update_aim(get_viewport().get_camera_3d(), cursor_position)
	slash_skill.activate(attack_parent, global_position, _world_facing())


func try_dash(cursor_position: Vector2) -> bool:
	if _dash_time_left > 0.0 or _dash_cooldown_left > 0.0:
		return false

	var camera := get_viewport().get_camera_3d()
	var direction := _movement_direction(camera)
	if direction.is_zero_approx():
		_update_aim(camera, cursor_position)
		direction = _world_facing()
		direction.y = 0.0
	_dash_direction = direction.normalized()
	_dash_speed = dash_distance / dash_duration
	_dash_time_left = dash_duration
	_dash_cooldown_left = dash_cooldown
	dash_started.emit(dash_duration)
	return true


func dash_recharge_time() -> float:
	return maxf(_dash_cooldown_left, _dash_time_left)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	if _dash_time_left > 0.0:
		var step := minf(delta, _dash_time_left)
		velocity = _dash_direction * _dash_speed
		if move_and_collide(velocity * step) != null:
			_dash_time_left = 0.0
		else:
			_dash_time_left -= step
	else:
		velocity = _movement_direction(camera) * move_speed
		move_and_slide()
	_update_aim(camera, get_viewport().get_mouse_position())


func _movement_direction(camera: Camera3D) -> Vector3:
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
	return right * input_direction.x + back * input_direction.y


func _world_facing() -> Vector3:
	return global_basis * Basis(Vector3.UP, _facing_yaw).z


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

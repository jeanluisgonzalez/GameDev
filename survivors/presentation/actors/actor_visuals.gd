extends Node3D

@export var left_step: Node3D
@export var right_step: Node3D

@onready var actor := get_parent() as CharacterBody3D
@onready var model: Node3D = $Model
@onready var _left_rest := left_step.position if left_step != null else Vector3.ZERO
@onready var _right_rest := right_step.position if right_step != null else Vector3.ZERO
@onready var _dash_flash := get_node_or_null("DashFlash") as MeshInstance3D

var _phase: float = 0.0
var _dash_tween: Tween


func set_facing(yaw: float) -> void:
	rotation.y = yaw


func play_dash(duration: float) -> void:
	if _dash_tween != null:
		_dash_tween.kill()
	var material := _dash_flash.material_override as StandardMaterial3D
	material.albedo_color.a = 0.85
	_dash_flash.scale = Vector3(0.7, 0.12, 0.7)
	_dash_flash.show()
	var flash_time := maxf(duration, 0.2)
	_dash_tween = create_tween().set_parallel()
	_dash_tween.tween_property(_dash_flash, "scale", Vector3(1.45, 0.12, 1.45), flash_time)
	_dash_tween.tween_property(material, "albedo_color:a", 0.0, flash_time)
	_dash_tween.chain().tween_callback(_dash_flash.hide)


func _process(delta: float) -> void:
	var local_motion := global_basis.inverse() * actor.get_real_velocity()
	local_motion.y = 0.0
	var moving := local_motion.length_squared() > 0.01
	_phase = fmod(_phase + delta * (12.0 if moving else 2.5), TAU)
	var stride := sin(_phase)
	var travel := local_motion.normalized() if moving else Vector3.ZERO
	model.position.y = absf(stride) * (0.08 if moving else 0.025)
	model.rotation.x = travel.z * (0.12 + 0.04 * stride)
	model.rotation.z = -travel.x * 0.14 + stride * (0.04 if moving else 0.02)
	if left_step != null and right_step != null:
		var step := travel * stride * 0.13
		var lift := 0.07 if moving else 0.0
		left_step.position = _left_rest + step + Vector3.UP * maxf(stride, 0.0) * lift
		right_step.position = _right_rest - step + Vector3.UP * maxf(-stride, 0.0) * lift


func play_death() -> void:
	set_process(false)
	var tween := create_tween().set_parallel()
	tween.tween_property(model, "rotation", Vector3(-PI / 2.0, 0.0, 0.0), 0.26)
	tween.tween_property(model, "position:y", 0.15, 0.26)

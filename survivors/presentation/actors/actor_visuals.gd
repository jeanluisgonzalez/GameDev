extends Node3D

@onready var actor := get_parent() as CharacterBody3D
@onready var model: Node3D = $Model

var _phase: float = 0.0


func set_facing(yaw: float) -> void:
	rotation.y = yaw


func _process(delta: float) -> void:
	var moving := actor.velocity.length_squared() > 0.01
	_phase = fmod(_phase + delta * (12.0 if moving else 2.5), TAU)
	var stride := sin(_phase)
	model.position.y = absf(stride) * (0.08 if moving else 0.025)
	model.rotation.z = stride * (0.10 if moving else 0.02)


func play_death() -> void:
	set_process(false)
	var tween := create_tween().set_parallel()
	tween.tween_property(model, "rotation", Vector3(-PI / 2.0, 0.0, 0.0), 0.26)
	tween.tween_property(model, "position:y", 0.15, 0.26)

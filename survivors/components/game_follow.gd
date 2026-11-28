extends Camera3D

@export var target: Node3D
@export var offset: Vector3 = Vector3(0, 18, 18)
@export var look_height: float = 1.0

func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return

	global_position = target.global_position + offset

	look_at(target.global_position + Vector3.UP * look_height)

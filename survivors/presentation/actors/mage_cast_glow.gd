extends MeshInstance3D

var _cast_tween: Tween


func start_cast(duration: float) -> void:
	stop_cast()
	scale = Vector3.ONE * 0.35
	show()
	_cast_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_cast_tween.tween_property(self, "scale", Vector3.ONE * 1.5, duration)


func stop_cast() -> void:
	if _cast_tween != null:
		_cast_tween.kill()
	hide()

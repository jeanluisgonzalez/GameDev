class_name AetherOrb
extends Node3D

signal absorbed(amount: int)

@export_range(0.1, 10.0, 0.1, "or_greater") var attraction_radius: float = 2.0
@export_range(0.1, 20.0, 0.1, "or_greater") var attraction_speed: float = 8.0
@export_range(0.01, 2.0, 0.01, "or_greater") var absorption_radius: float = 0.3

var amount: int = 1
var player: Node3D
var _attracted: bool = false
var _absorbed: bool = false


func _physics_process(delta: float) -> void:
	if _absorbed or not is_instance_valid(player):
		return

	var target := player.global_position
	target.y = global_position.y
	if not _attracted:
		if global_position.distance_squared_to(target) > attraction_radius * attraction_radius:
			return
		_attracted = true

	global_position = global_position.move_toward(target, attraction_speed * delta)
	if global_position.distance_squared_to(target) <= absorption_radius * absorption_radius:
		_absorbed = true
		set_physics_process(false)
		absorbed.emit(amount)
		queue_free()

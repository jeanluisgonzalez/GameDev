class_name EnemyStrike
extends Node3D

signal activated
signal finished

const NEAR_EDGE := 0.2

var damage: float = 5.0
var preparation: float = 0.45
var active_duration: float = 0.15
var width: float = 1.4
var depth: float = 1.55

var _time_left: float
var _active: bool = false

@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var collision_shape: CollisionShape3D = $HitboxComponent/CollisionShape3D


func spawn(attack_parent: Node3D, origin: Vector3, direction: Vector3) -> void:
	var yaw := atan2(direction.x, direction.z)
	var pose := Transform3D(Basis(Vector3.UP, yaw), origin)
	transform = attack_parent.global_transform.affine_inverse() * pose
	attack_parent.add_child(self)


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.8, depth)
	collision_shape.shape = box
	collision_shape.position = Vector3(0.0, 0.9, NEAR_EDGE + depth * 0.5)
	hitbox.damage = damage
	_time_left = preparation


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_time_left -= delta
	if _time_left > 0.0:
		return

	if _active:
		finished.emit()
		queue_free()
		return

	_active = true
	_time_left = active_duration
	hitbox.monitoring = true
	activated.emit()

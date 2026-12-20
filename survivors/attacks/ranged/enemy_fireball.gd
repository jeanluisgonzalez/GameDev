class_name EnemyFireball
extends Node3D

var damage: float
var speed: float
var lifetime: float
var direction: Vector3

@onready var _hitbox: HitboxComponent = $HitboxComponent


func spawn(parent: Node3D, origin: Vector3, heading: Vector3) -> void:
	direction = heading.normalized()
	var yaw := atan2(direction.x, direction.z)
	var pose := Transform3D(Basis(Vector3.UP, yaw), origin)
	transform = parent.global_transform.affine_inverse() * pose
	parent.add_child(self)


func _ready() -> void:
	_hitbox.damage = damage
	_hitbox.area_entered.connect(_on_contact)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * minf(delta, lifetime)
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_contact(area: Area3D) -> void:
	if not is_queued_for_deletion() and _hitbox.try_damage(area):
		queue_free()

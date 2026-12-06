class_name SlashAttack
extends Node3D

@export var damage: float = 10.0
@export var duration: float = 0.2

@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var lifetime: Timer = $Lifetime


func spawn(attack_parent: Node3D, world_origin: Vector3, planar_direction: Vector3) -> void:
	var yaw := atan2(planar_direction.x, planar_direction.z)
	var world_pose := Transform3D(Basis(Vector3.UP, yaw), world_origin)
	transform = attack_parent.global_transform.affine_inverse() * world_pose
	attack_parent.add_child(self)


func _ready() -> void:
	hitbox.damage = damage
	lifetime.timeout.connect(_on_lifetime_timeout)
	lifetime.start(duration)


func _on_lifetime_timeout() -> void:
	queue_free()

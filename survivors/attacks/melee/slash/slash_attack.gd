class_name SlashAttack
extends Node3D

@export var damage: float = 10.0
@export var duration: float = 0.2

@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var lifetime: Timer = $Lifetime
@onready var visuals: Node3D = $Visuals
@onready var slash_mesh: MeshInstance3D = $Visuals/SlashMesh


func _ready() -> void:
	hitbox.damage = damage

	lifetime.timeout.connect(_on_lifetime_timeout)
	lifetime.start(duration)
	
	animate_slash()

func animate_slash() -> void:
	var material := slash_mesh.material_override.duplicate() as ShaderMaterial
	slash_mesh.material_override = material
	
	visuals.scale = Vector3(0.65, 1.0, 0.65)
	material.set_shader_parameter("opacity", 1.0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_property(
		visuals,
		"scale",
		Vector3(1.2, 1.0, 1.2),
		duration
	)
	tween.tween_property(
		material,
		"shader_parameter/opacity",
		0.0,
		duration
	)
func _on_lifetime_timeout() -> void:
	queue_free()

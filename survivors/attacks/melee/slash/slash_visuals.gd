extends Node3D

@onready var slash_mesh: MeshInstance3D = $SlashMesh


func _ready() -> void:
	var slash := get_parent() as SlashAttack
	var material := slash_mesh.material_override.duplicate() as ShaderMaterial
	slash_mesh.material_override = material
	scale = Vector3(0.65, 1.0, 0.65)
	material.set_shader_parameter("opacity", 1.0)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.2, 1.0, 1.2), slash.duration)
	tween.tween_property(material, "shader_parameter/opacity", 0.0, slash.duration)

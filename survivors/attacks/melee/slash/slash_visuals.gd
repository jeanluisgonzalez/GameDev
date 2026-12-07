extends Node3D

@onready var slash_mesh: MeshInstance3D = $SlashMesh


func _ready() -> void:
	var slash := get_parent() as SlashAttack
	var material := slash_mesh.material_override.duplicate() as ShaderMaterial
	slash_mesh.material_override = material
	var mesh := slash_mesh.mesh.duplicate() as TorusMesh
	mesh.inner_radius = slash.inner_radius
	mesh.outer_radius = slash.outer_radius
	slash_mesh.mesh = mesh
	slash_mesh.position.y = slash.hit_height * 0.5
	material.set_shader_parameter("arc_degrees", slash.arc_degrees)
	material.set_shader_parameter("inner_radius", slash.inner_radius)
	material.set_shader_parameter("outer_radius", slash.outer_radius)
	material.set_shader_parameter("opacity", 1.0)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var fade := minf(slash.fade_duration, slash.visual_lifetime)
	var opacity_tween := tween.tween_property(material, "shader_parameter/opacity", 0.0, fade)
	opacity_tween.set_delay(slash.visual_lifetime - fade)

extends Node3D

@export var surface_height: float = 0.72

@onready var slash_mesh: MeshInstance3D = $SlashMesh


func _ready() -> void:
	var slash := get_parent() as SlashAttack
	var material := slash_mesh.material_override.duplicate() as ShaderMaterial
	slash_mesh.material_override = material
	if slash.get_meta(&"empowered", false):
		material.set_shader_parameter("edge_color", Color(1.0, 0.77, 0.37))
		material.set_shader_parameter("base_opacity", 1.0)
	if slash.get_meta(&"echoed", false):
		material.set_shader_parameter("slash_color", Color(0.67, 0.55, 0.95))
	var mesh := slash_mesh.mesh.duplicate() as PlaneMesh
	mesh.size = Vector2.ONE * slash.outer_radius * 2.0
	slash_mesh.mesh = mesh
	slash_mesh.position.y = clampf(surface_height, 0.0, slash.hit_height)
	material.set_shader_parameter("arc_degrees", slash.arc_degrees)
	material.set_shader_parameter("arc_segments", float(SlashAttack.ARC_SEGMENTS))
	material.set_shader_parameter("inner_radius", slash.inner_radius)
	material.set_shader_parameter("outer_radius", slash.outer_radius)
	material.set_shader_parameter("opacity", 1.0)
	material.set_shader_parameter("phase", 0.0)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	var fade := minf(slash.fade_duration, slash.visual_lifetime)
	tween.tween_property(material, "shader_parameter/phase", 1.0, slash.visual_lifetime)
	var opacity_tween := tween.tween_property(material, "shader_parameter/opacity", 0.0, fade)
	opacity_tween.set_delay(slash.visual_lifetime - fade).set_trans(Tween.TRANS_SINE)

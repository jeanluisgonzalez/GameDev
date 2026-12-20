extends Node3D


func configure(radius: float, expanded: bool, empowered: bool, echoed: bool) -> void:
	var tint := Color(0.48, 0.78, 1.0)
	if empowered:
		tint = Color(1.0, 0.75, 0.30)
	if empowered or echoed:
		var edge_material := StandardMaterial3D.new()
		edge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge_material.albedo_color = tint if empowered else Color(0.75, 0.55, 1.0)
		($Edge as MeshInstance3D).material_override = edge_material
	if echoed:
		tint = Color(0.75, 0.55, 1.0)

	var trail := ImmediateMesh.new()
	trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index in range(9):
		var progress := float(index) / 8.0
		var angle := -0.35 * progress
		var inner := lerpf(-radius if expanded else 0.12, 0.36, progress)
		tint.a = 0.29 * (1.0 - progress)
		for radial in [inner, 0.585]:
			var distance: float = radius + radial
			trail.surface_set_color(tint)
			trail.surface_add_vertex(Vector3(sin(angle) * distance, -0.035, cos(angle) * distance - radius))
	trail.surface_end()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	var trail_node := $Trail as MeshInstance3D
	trail_node.mesh = trail
	trail_node.material_override = material

extends Node3D

static var _wake_mesh: ImmediateMesh
static var _vortex_mesh: ImmediateMesh


func configure(radius: float, width: float, inner_edge: float, outer_edge: float,
		empowered: bool, echoed: bool, blade_count: int, leads_group: bool, direction: float) -> void:
	var sword := $Sword as MeshInstance3D
	sword.position.z = (inner_edge + outer_edge) * 0.5
	sword.scale = Vector3(width, 1.0, outer_edge - inner_edge)
	var color := Color("#64e5ff")
	if empowered:
		color = Color("#ffc468")
	sword.set_instance_shader_parameter(&"energy_color", color)
	sword.set_instance_shader_parameter(&"gain", 1.15 if empowered else 1.0)

	var trail := $Trail as MeshInstance3D
	if _wake_mesh == null:
		_wake_mesh = _create_wake()
	trail.mesh = _wake_mesh
	var outer_radius := radius + outer_edge
	trail.position.z = -radius
	trail.scale = Vector3(outer_radius * direction, 1.0, outer_radius)
	trail.set_instance_shader_parameter(&"is_trail", true)
	var trail_color := Color("#b69aff") if echoed else color
	trail.set_instance_shader_parameter(&"energy_color", trail_color)
	trail.set_instance_shader_parameter(&"trail_span", clampf(0.42 + (blade_count - 1) * 0.08, 0.42, 1.0))
	trail.set_instance_shader_parameter(&"gain", 0.73 if blade_count >= 6 else 1.0)

	var vortex := $Vortex as MeshInstance3D
	if not leads_group or blade_count < 2:
		return
	if _vortex_mesh == null:
		_vortex_mesh = _create_vortex()
	vortex.mesh = _vortex_mesh
	vortex.position.z = -radius
	vortex.scale = Vector3(outer_radius * direction, 1.0, outer_radius)
	vortex.set_instance_shader_parameter(&"inner_ratio", clampf((radius + inner_edge) / outer_radius, 0.0, 1.0))
	vortex.set_instance_shader_parameter(&"blade_count", float(blade_count))
	vortex.set_instance_shader_parameter(&"ribbon_count", 3.0 if blade_count >= 6 else 2.0)
	vortex.set_instance_shader_parameter(&"energy_color", trail_color)
	vortex.set_instance_shader_parameter(&"intensity", 0.72 if echoed else (1.15 if empowered else 1.0))


static func _create_wake() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index in range(11):
		var age := index / 10.0
		var angle := -0.40 * age
		var radial := Vector3(sin(angle), 0.0, cos(angle))
		mesh.surface_set_uv(Vector2(0.0, age))
		mesh.surface_add_vertex(radial * 0.82)
		mesh.surface_set_uv(Vector2(1.0, age))
		mesh.surface_add_vertex(radial)
	mesh.surface_end()
	return mesh


static func _create_vortex() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1),
		Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for ring in range(3):
		var center: float = [0.85, 0.66, 0.45][ring]
		for segment in range(48):
			for corner in corners:
				var fraction := (segment + corner.x) / 48.0
				var angle := fraction * TAU
				var radius := center + (corner.y - 0.5) * 0.09
				mesh.surface_set_uv(Vector2(corner.y, fraction))
				mesh.surface_set_uv2(Vector2(ring, 0))
				mesh.surface_add_vertex(Vector3(sin(angle), 0.0, cos(angle)) * radius)
	mesh.surface_end()
	return mesh

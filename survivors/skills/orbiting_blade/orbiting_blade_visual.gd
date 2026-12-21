extends Node3D

static var _wake_mesh: ImmediateMesh


func configure(radius: float, width: float, inner_edge: float, outer_edge: float,
		empowered: bool, echoed: bool) -> void:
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
	trail.scale = Vector3(outer_radius, 1.0, outer_radius)
	trail.set_instance_shader_parameter(&"is_trail", true)
	trail.set_instance_shader_parameter(&"energy_color", Color("#b69aff") if echoed else color)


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

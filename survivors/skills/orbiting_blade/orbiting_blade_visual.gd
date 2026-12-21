extends Node3D

static var _wake_mesh: ImmediateMesh
static var _vortex_mesh: ImmediateMesh

var _outer_edge: float
var _trail_color: Color
var _radius: float = -1.0
var _direction: float
var _empowered: bool
var _echoed: bool


func configure(radius: float, width: float, inner_edge: float, outer_edge: float,
		empowered: bool, echoed: bool) -> void:
	_outer_edge = outer_edge
	_empowered = empowered
	_echoed = echoed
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
	trail.set_instance_shader_parameter(&"is_trail", true)
	_trail_color = Color("#b69aff") if echoed else color
	trail.set_instance_shader_parameter(&"energy_color", _trail_color)
	follow_orbit(radius, -1.0)


func set_layer(blade_count: int, show_coverage: bool) -> void:
	var trail := $Trail as MeshInstance3D
	trail.set_instance_shader_parameter(&"trail_span", clampf(0.42 + (blade_count - 1) * 0.08, 0.42, 1.0))
	trail.set_instance_shader_parameter(&"gain", 0.73 if blade_count >= 6 else 1.0)

	var vortex := $Vortex as MeshInstance3D
	if not show_coverage:
		vortex.hide()
		return
	if _vortex_mesh == null:
		_vortex_mesh = _create_vortex()
	vortex.mesh = _vortex_mesh
	vortex.show()
	vortex.set_instance_shader_parameter(&"blade_count", float(blade_count))
	vortex.set_instance_shader_parameter(&"ribbon_count", 3.0 if blade_count >= 6 else 2.0)
	vortex.set_instance_shader_parameter(&"energy_color", _trail_color)
	vortex.set_instance_shader_parameter(&"intensity", 0.56 if _echoed else (0.88 if _empowered else 0.72))


func follow_orbit(radius: float, direction: float) -> void:
	if is_equal_approx(radius, _radius) and direction == _direction:
		return
	_radius = radius
	_direction = direction
	var outer_radius := radius + _outer_edge
	for mesh in [$Trail, $Vortex]:
		mesh.position.z = -radius
		mesh.scale = Vector3(outer_radius * direction, 1.0, outer_radius)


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

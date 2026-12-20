extends Node3D

static var _blade_mesh: ImmediateMesh
static var _trail_mesh: ImmediateMesh

var _spin: float


func _ready() -> void:
	var axe := get_parent() as ReapingAxe
	_spin = axe.rotations_per_second * TAU
	scale *= axe.size_factor
	if _blade_mesh == null:
		_build_meshes()
	var blade := $Blade as MeshInstance3D
	var trail := $Trail as MeshInstance3D
	blade.mesh = _blade_mesh
	trail.mesh = _trail_mesh
	var empowered: bool = axe.get_meta(&"empowered", false)
	var echoed: bool = axe.get_meta(&"echoed", false)
	if empowered:
		var edge := blade.material_override.duplicate() as StandardMaterial3D
		edge.albedo_color = Color("#ffa951")
		blade.material_override = edge
	if empowered or echoed:
		var wake := trail.material_override.duplicate() as StandardMaterial3D
		wake.albedo_color = Color("#bd8dff") if echoed else Color("#ffb353")
		trail.material_override = wake


func _physics_process(delta: float) -> void:
	rotation.y = fposmod(rotation.y + _spin * delta, TAU)


static func _build_meshes() -> void:
	_blade_mesh = ImmediateMesh.new()
	_blade_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	# Paired points form the haft socket and curved, flared cutting edge.
	var roots := PackedVector2Array([Vector2(-0.04, 0.12), Vector2(0.04, 0.09),
		Vector2(0.04, 0.06), Vector2(0.03, 0.04), Vector2(-0.04, 0.03)])
	var edge := PackedVector2Array([Vector2(0.42, 0.42), Vector2(0.56, 0.24),
		Vector2(0.59, 0.03), Vector2(0.53, -0.18), Vector2(0.38, -0.36)])
	for index in range(edge.size()):
		_blade_mesh.surface_set_color(Color("#596579"))
		_blade_mesh.surface_add_vertex(Vector3(roots[index].x, 0.02, roots[index].y))
		_blade_mesh.surface_set_color(Color("#f1e6cb"))
		_blade_mesh.surface_add_vertex(Vector3(edge[index].x, 0.04, edge[index].y))
	_blade_mesh.surface_end()

	_trail_mesh = ImmediateMesh.new()
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index in range(11):
		var progress := index / 10.0
		var angle := progress * 1.75
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		_trail_mesh.surface_set_color(Color(1.0, 1.0, 1.0, 0.0))
		_trail_mesh.surface_add_vertex(radial * 0.39)
		_trail_mesh.surface_set_color(Color(1.0, 1.0, 1.0, 0.40 * (1.0 - progress)))
		_trail_mesh.surface_add_vertex(radial * 0.62)
	_trail_mesh.surface_end()

extends MeshInstance3D

const STRIKE_MARKER := preload("res://attacks/melee/enemy_strike/strike_marker.gdshader")

var _material: ShaderMaterial


func _ready() -> void:
	var strike := get_parent() as EnemyStrike
	var plane := PlaneMesh.new()
	plane.size = Vector2(strike.width, strike.depth)
	mesh = plane
	position = Vector3(0.0, 0.035, EnemyStrike.NEAR_EDGE + strike.depth * 0.5)
	_material = ShaderMaterial.new()
	_material.shader = STRIKE_MARKER
	material_override = _material
	strike.activated.connect(_on_activated)


func _on_activated() -> void:
	_material.set_shader_parameter("striking", true)

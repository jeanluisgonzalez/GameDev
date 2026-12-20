class_name ReapingAxe
extends Node3D

enum Phase { OUTBOUND, RETURNING }

var player: Node3D
var heading: Vector3
var phase := Phase.OUTBOUND
var rotations_per_second: float
var size_factor: float
var _damage: float
var _distance_left: float
var _outbound_speed: float
var _return_speed: float
var _life_left: float

@export_range(0.05, 2.0, 0.05) var catch_radius: float = 0.35

@onready var hitbox: HitboxComponent = $HitboxComponent


func configure(stats: Dictionary[SkillDefinition.Stat, float], empowered: bool, echoed: bool) -> void:
	_damage = stats[SkillDefinition.Stat.DAMAGE]
	_distance_left = stats[SkillDefinition.Stat.OUTBOUND_RANGE]
	_outbound_speed = stats[SkillDefinition.Stat.OUTBOUND_SPEED]
	_return_speed = stats[SkillDefinition.Stat.RETURN_SPEED]
	_life_left = stats[SkillDefinition.Stat.LIFETIME]
	rotations_per_second = stats[SkillDefinition.Stat.ROTATION_SPEED]
	size_factor = stats[SkillDefinition.Stat.SIZE]
	set_meta(&"empowered", empowered)
	set_meta(&"echoed", echoed)


func _ready() -> void:
	hitbox.damage = _damage
	var collider := hitbox.get_node("CollisionShape3D") as CollisionShape3D
	var sphere := collider.shape.duplicate() as SphereShape3D
	sphere.radius *= size_factor
	collider.shape = sphere


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or is_queued_for_deletion():
		queue_free()
		return
	for area in hitbox.get_overlapping_areas():
		hitbox.try_damage(area)
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return

	if phase == Phase.OUTBOUND:
		if _distance_left > 0.0:
			var step := minf(_outbound_speed * delta, _distance_left)
			global_position += heading * step
			_distance_left -= step
			return
		# The endpoint overlaps above belong to the outbound phase.
		phase = Phase.RETURNING
		hitbox.reset_hits()

	var destination := player.global_position
	destination.y = global_position.y
	if global_position.distance_squared_to(destination) <= catch_radius * catch_radius:
		queue_free()
		return
	global_position = global_position.move_toward(destination, _return_speed * delta)

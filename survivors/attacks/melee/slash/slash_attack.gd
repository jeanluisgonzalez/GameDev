class_name SlashAttack
extends Node3D

const ARC_SEGMENTS := 8

@export var damage: float = 7.0
@export_range(0.1, 40.0, 0.1, "or_greater") var travel_speed: float = 8.0
@export_range(0.01, 5.0, 0.01, "or_greater") var max_travel_distance: float = 1.44
@export_range(0.01, 2.0, 0.01, "or_greater") var damage_lifetime: float = 0.18
@export_range(0.01, 2.0, 0.01, "or_greater") var visual_lifetime: float = 0.27
@export_range(0.01, 2.0, 0.01, "or_greater") var fade_duration: float = 0.18
@export_range(10.0, 180.0, 1.0) var arc_degrees: float = 140.0
@export_range(0.01, 5.0, 0.01, "or_greater") var inner_radius: float = 0.52
@export_range(0.01, 5.0, 0.01, "or_greater") var outer_radius: float = 1.24
@export_range(0.01, 4.0, 0.01, "or_greater") var hit_height: float = 1.44

var _world_direction: Vector3
var _age: float = 0.0
var _distance_left: float

@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var first_segment: CollisionShape3D = $HitboxComponent/CollisionShape3D


func spawn(attack_parent: Node3D, world_origin: Vector3, planar_direction: Vector3) -> void:
	_world_direction = planar_direction.normalized()
	var yaw := atan2(planar_direction.x, planar_direction.z)
	var world_pose := Transform3D(Basis(Vector3.UP, yaw), world_origin)
	transform = attack_parent.global_transform.affine_inverse() * world_pose
	attack_parent.add_child(self)


func _ready() -> void:
	hitbox.damage = damage
	_distance_left = max_travel_distance
	_build_arc()


func _physics_process(delta: float) -> void:
	if _age < damage_lifetime:
		var step := minf(delta, damage_lifetime - _age)
		var distance := minf(travel_speed * step, _distance_left)
		global_position += _world_direction * distance
		_distance_left -= distance
	elif hitbox.monitoring:
		# Physics has sampled the last active position. The remaining visual stays put.
		hitbox.monitoring = false

	_age += delta
	if _age >= maxf(visual_lifetime, damage_lifetime) and not hitbox.monitoring:
		queue_free()


func _build_arc() -> void:
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var angle_step := 2.0 * half_arc / ARC_SEGMENTS
	for index in range(ARC_SEGMENTS):
		var start_angle := -half_arc + angle_step * index
		var end_angle := start_angle + angle_step
		var points := PackedVector3Array()
		for angle in [start_angle, end_angle]:
			var radial := Vector3(sin(angle), 0.0, cos(angle))
			for radius in [inner_radius, outer_radius]:
				var edge: Vector3 = radial * radius
				points.append(edge)
				points.append(edge + Vector3.UP * hit_height)

		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		if index == 0:
			first_segment.shape = shape
		else:
			var segment := CollisionShape3D.new()
			segment.shape = shape
			hitbox.add_child(segment)

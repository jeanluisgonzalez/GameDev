extends CharacterBody3D

@export var move_speed: float = 5.0
@export var rotation_speed: float = 12.0

@onready var visuals: Node3D = $Visuals
@onready var animation_player: AnimationPlayer = $Visuals/AnimationPlayer

func _physics_process(delta: float) -> void:
	var input_direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)

	velocity.x = input_direction.x * move_speed
	velocity.z = input_direction.y * move_speed
	
	var is_moving: bool = input_direction.length_squared() > 0.0
	
	if is_moving:
		var target_rotation = atan2(velocity.x, velocity.z)
		visuals.rotation.y = lerp_angle(
			visuals.rotation.y,
			target_rotation,
			1.0 - exp(-rotation_speed * delta)
		)

	move_and_slide()
	update_animation(is_moving)
	
func update_animation(is_moving: bool) -> void:
	if is_moving:
		animation_player.play("Rig_Medium_MovementBasic/Running_A", 0.15)
	else:
		animation_player.play("Rig_Medium_General/Idle_A", 0.15)

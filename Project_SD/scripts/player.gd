class_name Player
extends CharacterBody3D

@onready var anim_player: AnimationPlayer = $Knight/AnimationPlayer
@onready var anim_tree: AnimationTree = $AnimationTree
var last_lean := 0.0

#Determines how fast the player moves
@export var base_speed := 5.0
const JUMP_VELOCITY = 4.5
@onready var camera:Node3D = $CameraRig/Camera3D

## speed that the player is considered "running".
var run_speed := 3.5

## Default speed used to blend animations
const BLEND_SPEED := 0.2

## The current state that our player is in.
var state: BasePlayerState = PlayerStates.IDLE

func _ready() -> void:
	state.enter(self)
	
## Changes the current player state and runs the correct functions
func change_state_to(next_state :BasePlayerState) -> void:
	state.exit(self)
	state = next_state
	state.enter(self)
	
func _physics_process(delta: float) -> void:
	state.pre_update(self)
	state.update(self, delta)

func turn_to(direction: Vector3) -> void:
		if direction:
			var yaw:= atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y,yaw,0.25)

## Reads the diractional movement input for the player, adjusts base 
## on the camera and returns it.
func get_move_input() -> Vector3:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (camera.global_basis * Vector3(input_dir.x, 0, input_dir.y))
	direction = Vector3(direction.x,0,direction.z).normalized() * input_dir.length()
	return direction

## returns the player's current speed
func get_current_speed() -> float:
	return velocity.length()

## Applies velocity based on directional movement input.
func update_velocity(direction: Vector3,speed: float = base_speed) -> void:
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

## this fuction gets called when the player needs to move base on running or walking.
func move_player(delta: float, speed: float = base_speed) -> void:
	var direction := get_move_input()
	update_velocity(direction,speed)
	move_and_slide()
	turn_to(direction)

extends Node3D

@export var sword: Sword

@onready var player: CharacterBody3D = $Player
@onready var player_visuals: Node3D = $Player/Visuals
@onready var player_health: HealthComponent = $Player/HealthComponent


func _ready() -> void:
	player_health.health_changed.connect(_on_health_changed)
	player_health.died.connect(_on_player_died)

	print("Initial player health: ", player_health.current_health)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("test_attack"):
		if is_instance_valid(sword):
			sword.attack(
				player.global_position,
				player_visuals.global_transform.basis.z
			)


func _on_health_changed(current: float, maximum: float) -> void:
	print("Player HP: ", current, "/", maximum)


func _on_player_died() -> void:
	print("Player died!")

extends Node3D

@onready var player: PlayerController = $Player
@onready var attacks: Node3D = $Attacks
@onready var player_health: HealthComponent = $Player/HealthComponent


func _ready() -> void:
	player_health.health_changed.connect(_on_health_changed)
	player_health.died.connect(_on_player_died)

	print("Initial player health: ", player_health.current_health)


func _unhandled_input(event: InputEvent) -> void:
	if not player_health.is_dead() and not get_tree().paused \
			and event is InputEventMouseButton and event.is_action_pressed(&"sword_attack"):
		player.start_slash_hold(attacks, event.position)


func _physics_process(_delta: float) -> void:
	if not player_health.is_dead():
		player.update_slash_hold(attacks)


func _on_health_changed(current: float, maximum: float) -> void:
	print("Player HP: ", current, "/", maximum)


func _on_player_died() -> void:
	print("Player died!")

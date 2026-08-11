class_name FallPlayerState
extends BasePlayerState

func enter(player: Player) ->void:
	player.anim_tree.set("parameters/movement/transition_request", "fall")	

func pre_update(player: Player) -> void:
	if player.is_on_floor():
		player.change_state_to(PlayerStates.LANDING)

func update(player: Player ,delta: float) -> void:
	
		player.velocity += player.get_gravity() * delta
		player.move_player(delta, player.base_speed * 0.8)

class_name WalkPlayerState
extends BasePlayerState

func enter(player: Player) ->void:
	player.anim_tree.set("parameters/movement/transition_request", "walk")

func pre_update(player: Player) -> void:
	var curren_speed :=  player.get_current_speed()
	
	if curren_speed == 0:
		player.change_state_to(PlayerStates.IDLE)
	elif curren_speed > player.run_speed:
		player.change_state_to(PlayerStates.RUN)

func update(player: Player ,delta: float) -> void:
	player.move_player(delta)
	
	var walk_speed:= lerpf(0.5,1.75,player.get_current_speed()/player.run_speed)
	player.anim_tree.set("parameters/TimeSca",walk_speed)
	

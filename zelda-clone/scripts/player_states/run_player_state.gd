class_name RunPlayerState
extends BasePlayerState


func  enter(player: Player) ->void:
	player.anim_tree.set("parameters/movement/transition_request", "run")
	
func pre_update(player: Player) -> void:
	var curren_speed :=  player.get_current_speed()
	if not player.is_on_floor():
		player.change_state_to(PlayerStates.FALL)
	elif curren_speed == 0:
		player.change_state_to(PlayerStates.IDLE)
	elif curren_speed < player.run_speed:
		player.change_state_to(PlayerStates.WALK)
	elif Input.is_action_just_pressed("jump"):
		player.change_state_to(PlayerStates.JUMP)

func update(player: Player ,delta: float) -> void:
	var direction := player.get_move_input()
	player.move_player(delta)
	
	var lean := direction.dot(player.global_basis.x)
	player.last_lean = lerpf(player.last_lean,lean,0.3)
	player.anim_tree.set("parameters/run_lean/add_amount",player.last_lean)

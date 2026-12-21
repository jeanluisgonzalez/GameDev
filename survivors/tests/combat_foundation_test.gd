extends SceneTree

const HEALTH_SCENE := preload("res://components/health/HealthComponent.tscn")
const HURTBOX_SCENE := preload("res://components/hurtbox/hurtbox_component.tscn")
const HITBOX_SCENE := preload("res://components/hitbox/HitboxComponent.tscn")
const SWORD_SCENE := preload("res://weapons/melee/Sword.tscn")
const PLAYER_SCENE := preload("res://actors/player/Player.tscn")
const COMBAT_SCENE := preload("res://tests/combat_test.tscn")
const RUN_SCENE := preload("res://run/survival_run.tscn")
const SKELETON_SCENE := preload("res://actors/enemies/skeleton_minion/SkeletonMinion.tscn")
const SLASH_SCENE := preload("res://attacks/melee/slash/slash_attack.tscn")
const ENEMY_HURTBOX_LAYER := 1 << 4
const PLAYER_HURTBOX_LAYER := 1 << 3
const OUTSIDE := Vector3(8.0, 0.0, 0.0)

var _fixture: Node3D
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	await process_frame
	var cases: Array[Callable] = [
		_test_health,
		_test_reentrant_death,
		_test_single_hit,
		_test_repeat_hit,
		_test_collision_filtering,
		_test_sword,
		_test_transformed_attack_parent,
		_test_attack_owner_teardown,
		_test_attack_without_visuals,
		_test_combat_scene_input,
		_test_mouse_aim_and_movement,
		_test_slash_wave,
		_test_slash_fade_and_damage_window,
		_test_presentation_parity,
		_test_death_with_paused_presentation,
		_test_enemy_strike,
		_test_enemy_strike_dodge,
		_test_skeleton_mage,
		_test_mage_spawn_and_drops,
		_test_run_lifecycle,
		_test_spawn_progression,
		_test_orbiting_blade,
		_test_orbiting_blade_continuity,
		_test_slash_hold_input,
		_test_dash_movement,
		_test_dash_collision_and_damage,
		_test_aether_collection,
		_test_aether_leveling,
		_test_leveling_hud_and_reset,
		_test_skill_progression,
		_test_advanced_slash,
		_test_advanced_orbiting_blade,
		_test_global_resonances,
		_test_global_resonance_rewards,
		_test_maximum_resonance_build,
		_test_reaping_axes_travel,
		_test_reaping_axes_activation,
		_test_build_overview,
		_test_resonance_limits,
		_test_independent_skill_runtimes,
		_test_resonant_slash,
		_test_echo_fast_attacks,
		_test_exhausted_skill_rewards,
	]
	for test_case in cases:
		_fixture = Node3D.new()
		root.add_child(_fixture)
		if await test_case.call() != true:
			_expect(false, "%s completed" % test_case.get_method())
		_fixture.queue_free()
		await process_frame
	print("Combat foundation: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + label)


func _add_health(maximum: float) -> HealthComponent:
	var health := HEALTH_SCENE.instantiate() as HealthComponent
	health.max_health = maximum
	_fixture.add_child(health)
	return health


func _add_hurtbox(health: HealthComponent, location: Vector3, layer: int) -> HurtboxComponent:
	var hurtbox := HURTBOX_SCENE.instantiate() as HurtboxComponent
	hurtbox.health_component = health
	hurtbox.position = location
	hurtbox.collision_layer = layer
	_fixture.add_child(hurtbox)
	return hurtbox


func _add_hitbox(single_hit: bool) -> HitboxComponent:
	var hitbox := HITBOX_SCENE.instantiate() as HitboxComponent
	hitbox.damage = 5.0
	hitbox.hit_once_per_target = single_hit
	hitbox.collision_mask = ENEMY_HURTBOX_LAYER
	var collision := hitbox.get_node("CollisionShape3D") as CollisionShape3D
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 4.0)
	collision.shape = box
	collision.position.y = 0.9
	_fixture.add_child(hitbox)
	return hitbox


func _settle_overlaps() -> void:
	for step in range(3):
		await physics_frame
	# Resume after the last physics step before changing fixture positions.
	await process_frame


func _test_health() -> bool:
	var health := _add_health(20.0)
	var events: Array[String] = []
	health.health_changed.connect(
		func(hp: float, maximum: float) -> void: events.append("%.1f/%.1f" % [hp, maximum])
	)
	health.died.connect(func() -> void: events.append("died"))
	_expect(health.current_health == 20.0, "health starts at configured maximum")
	health.take_damage(5.0)
	_expect(health.current_health == 15.0, "positive damage subtracts HP")
	health.take_damage(0.0)
	_expect(health.current_health == 15.0, "zero damage is ignored")
	health.take_damage(-2.0)
	_expect(health.current_health == 15.0, "negative damage is ignored")
	health.heal(3.0)
	_expect(health.current_health == 18.0, "positive healing restores HP")
	health.heal(0.0)
	_expect(health.current_health == 18.0, "zero healing is ignored")
	health.heal(-2.0)
	_expect(health.current_health == 18.0, "negative healing is ignored")
	health.heal(100.0)
	_expect(health.current_health == 20.0, "healing caps at maximum HP")
	health.take_damage(25.0)
	_expect(health.current_health == 0.0 and health.is_dead(), "overkill clamps HP to zero")
	health.take_damage(5.0)
	health.heal(10.0)
	_expect(health.current_health == 0.0, "damage and healing leave a dead target at zero")
	_expect(
		events == ["15.0/20.0", "18.0/20.0", "20.0/20.0", "0.0/20.0", "died"],
		"health emits expected values, then one death after the lethal update: %s" % [events]
	)
	return true


func _test_reentrant_death() -> bool:
	var health := _add_health(20.0)
	var events: Array[String] = []
	health.health_changed.connect(
		func(hp: float, _maximum: float) -> void:
			events.append("health %.1f" % hp)
			if hp == 15.0:
				health.take_damage(20.0)
	)
	health.died.connect(func() -> void: events.append("died"))
	health.take_damage(5.0)
	_expect(health.current_health == 0.0, "nested damage reaches zero")
	_expect(
		events == ["health 15.0", "health 0.0", "died"],
		"nested lethal damage emits exactly one death after the lethal update: %s" % [events]
	)
	return true


func _test_single_hit() -> bool:
	var first := _add_health(20.0)
	var second := _add_health(20.0)
	var hurtbox := _add_hurtbox(first, Vector3.ZERO, ENEMY_HURTBOX_LAYER)
	_add_hurtbox(second, Vector3.RIGHT, ENEMY_HURTBOX_LAYER)
	var hitbox := _add_hitbox(true)
	await _settle_overlaps()
	_expect(first.current_health == 15.0, "single-hit mode damages the first target")
	_expect(second.current_health == 15.0, "single-hit mode damages the second target")
	await _settle_overlaps()
	_expect(first.current_health == 15.0 and second.current_health == 15.0,
		"single-hit sustained overlap leaves both targets at 15 HP")
	hurtbox.position = OUTSIDE
	await _settle_overlaps()
	hurtbox.position = Vector3.ZERO
	await _settle_overlaps()
	_expect(first.current_health == 15.0, "single-hit mode suppresses re-entry")
	hitbox.reset_hits()
	await _settle_overlaps()
	_expect(first.current_health == 15.0, "reset does not damage continuous overlap")
	hurtbox.position = OUTSIDE
	await _settle_overlaps()
	hurtbox.position = Vector3.ZERO
	await _settle_overlaps()
	_expect(first.current_health == 10.0, "reset restores eligibility on the next entry")
	hitbox.queue_free()
	await process_frame
	_add_hitbox(true)
	await _settle_overlaps()
	_expect(first.current_health == 5.0, "a fresh hitbox can damage the same target")
	return true


func _test_repeat_hit() -> bool:
	var first := _add_health(20.0)
	var second := _add_health(20.0)
	var hurtbox := _add_hurtbox(first, Vector3.ZERO, ENEMY_HURTBOX_LAYER)
	_add_hurtbox(second, Vector3.RIGHT, ENEMY_HURTBOX_LAYER)
	_add_hitbox(false)
	await _settle_overlaps()
	_expect(first.current_health == 15.0, "repeat-hit initial entry: HP %s, expected 15" %
		first.current_health)
	_expect(second.current_health == 15.0, "repeat-hit second target: HP %s, expected 15" %
		second.current_health)
	var hp_after_entry := first.current_health
	var second_hp_after_entry := second.current_health
	await _settle_overlaps()
	_expect(first.current_health == hp_after_entry and second.current_health == second_hp_after_entry,
		"repeat-hit sustained overlap leaves both targets unchanged")
	hurtbox.position = OUTSIDE
	await _settle_overlaps()
	hurtbox.position = Vector3.ZERO
	await _settle_overlaps()
	_expect(first.current_health == 10.0, "repeat-hit re-entry: HP %s, expected 10" %
		first.current_health)
	_expect(second.current_health == second_hp_after_entry,
		"first target re-entry leaves the second target unchanged")
	return true


func _test_collision_filtering() -> bool:
	var excluded_health := _add_health(20.0)
	var excluded := _add_hurtbox(excluded_health, Vector3.ZERO, PLAYER_HURTBOX_LAYER)
	var plain := Area3D.new()
	plain.collision_layer = ENEMY_HURTBOX_LAYER
	plain.monitoring = false
	var collision := CollisionShape3D.new()
	collision.shape = SphereShape3D.new()
	collision.position.y = 0.9
	plain.add_child(collision)
	var plain_health := HEALTH_SCENE.instantiate() as HealthComponent
	plain.add_child(plain_health)
	_fixture.add_child(plain)
	var eligible_health := _add_health(20.0)
	_add_hurtbox(eligible_health, Vector3.RIGHT, ENEMY_HURTBOX_LAYER)
	var hitbox := _add_hitbox(true)
	await _settle_overlaps()
	_expect(eligible_health.current_health == 15.0, "filter fixture damages an eligible control")
	_expect(not hitbox.overlaps_area(excluded) and excluded_health.current_health == 20.0,
		"wrong-layer hurtbox is excluded by the collision mask")
	_expect(hitbox.overlaps_area(plain) and plain_health.current_health == plain_health.max_health,
		"an overlapping area without HurtboxComponent does not forward damage")
	return true


func _test_sword() -> bool:
	var sword := SWORD_SCENE.instantiate() as SkillRuntime
	_fixture.add_child(sword)
	var surviving := _add_health(20.0)
	var lethal := _add_health(6.0)
	_add_hurtbox(surviving, Vector3(-0.6, 0.0, 1.25), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(lethal, Vector3(0.6, 0.0, 1.25), ENEMY_HURTBOX_LAYER)
	await _settle_overlaps()
	var slash := sword.activate(_fixture, Vector3.ZERO, Vector3.BACK) as SlashAttack
	_expect(slash != null and slash.get_parent() == _fixture,
		"Slash activation works without a current scene and uses its explicit parent")
	_expect(slash != null and slash.global_transform.is_equal_approx(Transform3D.IDENTITY),
		"identity attack parent preserves the requested world pose")
	_expect(surviving.current_health == 20.0 and lethal.current_health == 6.0,
		"sword does not damage targets before a physics overlap")
	await _settle_overlaps()
	_expect(surviving.current_health == 6.0, "level-one Slash applies 14 damage via overlap")
	_expect(lethal.current_health == 0.0 and lethal.is_dead(), "the same slash can kill a target")
	return true


func _test_transformed_attack_parent() -> bool:
	var attacks := Node3D.new()
	attacks.transform = Transform3D(
		Basis.from_euler(Vector3(0.2, -0.7, 0.1)).scaled(Vector3(2.0, 1.5, 0.5)),
		Vector3(18.0, -3.0, 9.0)
	)
	_fixture.add_child(attacks)
	var sword := SWORD_SCENE.instantiate() as SkillRuntime
	_fixture.add_child(sword)
	var origin := Vector3(3.0, 0.0, -5.0)
	var world_pose := Transform3D(Basis(Vector3.UP, PI / 2.0), origin)
	var target := _add_health(20.0)
	_add_hurtbox(target, origin + Vector3.RIGHT * 1.25, ENEMY_HURTBOX_LAYER)
	var behind := _add_health(20.0)
	_add_hurtbox(behind, origin + Vector3.LEFT * 1.25, ENEMY_HURTBOX_LAYER)
	_expect(sword.activate(null, origin, Vector3.RIGHT) == null, "absent attack parent rejects spawn")
	_expect(sword.activate(attacks, origin, Vector3.UP) == null, "vertical-only aim rejects spawn")

	var slash := sword.activate(attacks, origin, Vector3(3.0, 2.0, 0.0)) as SlashAttack
	_expect(slash != null and slash.get_parent() == attacks, "transformed parent owns the slash")
	if slash == null:
		return true
	_expect(slash.global_transform.is_equal_approx(world_pose),
		"translated, rotated, scaled parent preserves world origin, heading and size")
	_expect(sword.activate(attacks, origin, Vector3.RIGHT) == null,
		"successful attack starts the sword cooldown")
	sword.free()
	_expect(is_instance_valid(slash), "slash survives immediate removal of its spawning weapon")
	await _settle_overlaps()
	_expect(slash.global_position.x > origin.x + 0.15
		and is_equal_approx(slash.global_position.z, origin.z),
		"transformed attack parent preserves the slash's world-space travel direction")
	_expect(target.current_health == 6.0 and behind.current_health == 20.0,
		"independent slash damages only the target ahead at the requested world pose")
	await create_timer(0.35).timeout
	_expect(not is_instance_valid(slash), "independent slash expires on its own timer")
	return true


func _test_attack_owner_teardown() -> bool:
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var sword := SWORD_SCENE.instantiate() as SkillRuntime
	_fixture.add_child(sword)
	var slash := sword.activate(attacks, Vector3.ZERO, Vector3.BACK) as SlashAttack
	_expect(is_instance_valid(slash), "teardown fixture spawns an attack")
	attacks.free()
	_expect(not is_instance_valid(slash) and is_instance_valid(sword),
		"destroying the attack container removes its attacks while the weapon survives")
	return true


func _test_attack_without_visuals() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	player.get_node("Visuals").free()
	player.rotation.y = PI / 2.0
	_fixture.add_child(player)
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var target := _add_health(20.0)
	_add_hurtbox(target, Vector3.RIGHT * 1.25, ENEMY_HURTBOX_LAYER)

	player.attack_with_sword(attacks, Vector2.ZERO)
	_expect(attacks.get_child_count() == 1, "player attacks without a visual rig or held model")
	if attacks.get_child_count() != 1:
		return true
	var slash := attacks.get_child(0) as SlashAttack
	slash.get_node("Visuals").free()
	await _settle_overlaps()
	_expect(target.current_health == 6.0, "slash still applies damage after its effect is removed")
	await create_timer(0.35).timeout
	_expect(not is_instance_valid(slash), "slash still expires after its effect is removed")
	return true


func _test_combat_scene_input() -> bool:
	var combat := COMBAT_SCENE.instantiate() as Node3D
	_fixture.add_child(combat)
	var attacks := combat.get_node("Attacks") as Node3D
	var camera := combat.get_node("GameCamera") as Camera3D
	combat.call("_unhandled_input", _left_click(camera.unproject_position(Vector3.RIGHT * 3.0)))
	_expect(attacks.get_child_count() == 1 and attacks.get_child(0) is SlashAttack,
		"combat scene routes left click to the run attack container")
	if attacks.get_child_count() == 1:
		var slash := attacks.get_child(0) as SlashAttack
		_expect(slash.global_basis.z.is_equal_approx(Vector3.RIGHT),
			"left click captures the projected mouse direction")
	return true


func _left_click(cursor_position: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = cursor_position
	event.pressed = true
	return event


func _test_mouse_aim_and_movement() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	_fixture.add_child(player)
	player.set_physics_process(false)
	var camera := Camera3D.new()
	_fixture.add_child(camera)
	camera.position = Vector3(8.0, 10.0, 0.0)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var visual := player.get_node("Visuals") as Node3D
	var model := visual.get_node("Model") as Node3D

	player._update_aim(camera, camera.unproject_position(Vector3.BACK * 3.0))
	_expect(visual.global_basis.z.is_equal_approx(Vector3.BACK), "idle player faces the projected aim")
	var directions: Dictionary[StringName, Vector3] = {
		&"move_forward": Vector3.LEFT,
		&"move_backward": Vector3.RIGHT,
		&"move_left": Vector3.BACK,
		&"move_right": Vector3.FORWARD,
	}
	for action in directions:
		Input.action_press(action)
		player._physics_process(0.0)
		Input.action_release(action)
		_expect(player.velocity.is_equal_approx(directions[action] * player.move_speed),
			"%s uses the rotated camera basis independently of aim" % action)
		player._update_aim(camera, camera.unproject_position(player.global_position + Vector3.LEFT * 3.0))
		visual.call("_process", 0.0)
		var relative_motion := visual.global_basis.inverse() * directions[action]
		var lean := Vector3(-model.rotation.z, 0.0, model.rotation.x)
		_expect(lean.dot(relative_motion) > 0.08,
			"%s has a directional pose relative to gameplay facing" % action)
	Input.action_press(&"move_forward")
	Input.action_press(&"move_right")
	player._physics_process(0.0)
	Input.action_release(&"move_forward")
	Input.action_release(&"move_right")
	var diagonal := (Vector3.LEFT + Vector3.FORWARD).normalized()
	_expect(player.velocity.is_equal_approx(diagonal * player.move_speed),
		"diagonal input preserves the same speed")

	var origin := player.global_position
	var aim := camera.unproject_position(origin + Vector3.RIGHT * 3.0)
	player.attack_with_sword(attacks, aim)
	_expect(attacks.get_child_count() == 1, "attack fires during diagonal movement")
	if attacks.get_child_count() != 1:
		return true
	var slash := attacks.get_child(0) as SlashAttack
	_expect(slash.global_basis.z.is_equal_approx(Vector3.RIGHT)
		and player.velocity.is_equal_approx(diagonal * player.move_speed),
		"click determines slash direction without changing movement")
	player._update_aim(camera, camera.unproject_position(origin))
	_expect(visual.global_basis.z.is_equal_approx(Vector3.RIGHT),
		"near-zero projection keeps the last valid facing")
	player._update_aim(camera, Vector2.INF)
	_expect(visual.global_basis.z.is_equal_approx(Vector3.RIGHT),
		"invalid cursor coordinates keep the last valid facing")
	player.attack_with_sword(attacks, camera.unproject_position(origin + Vector3.LEFT * 3.0))
	_expect(attacks.get_child_count() == 1 and visual.global_basis.z.is_equal_approx(Vector3.LEFT),
		"aim tracks a new cursor direction during the existing sword cooldown")
	await _settle_overlaps()
	_expect(slash.global_position.x > origin.x + 0.1 and is_equal_approx(slash.global_position.z, origin.z),
		"the spawned slash continues along its captured direction after aim changes")
	return true


func _test_slash_wave() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	_fixture.add_child(player)
	player.set_physics_process(false)
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var close := _add_health(20.0)
	var close_hurtbox := _add_hurtbox(close, Vector3(0.0, 0.0, 1.25), ENEMY_HURTBOX_LAYER)
	var side := _add_health(20.0)
	_add_hurtbox(side, Vector3(1.1, 0.0, 0.85), ENEMY_HURTBOX_LAYER)
	var ahead := _add_health(20.0)
	_add_hurtbox(ahead, Vector3(0.0, 0.0, 2.7), ENEMY_HURTBOX_LAYER)
	var out_of_reach := _add_health(20.0)
	_add_hurtbox(out_of_reach, Vector3(0.0, 0.0, 4.25), ENEMY_HURTBOX_LAYER)
	player.attack_with_sword(attacks, Vector2.ZERO)
	if attacks.get_child_count() != 1:
		_expect(false, "wave fixture spawns one slash")
		return true
	var slash := attacks.get_child(0) as SlashAttack
	var visual := slash.get_node("Visuals") as Node3D
	var max_travel := minf(slash.max_travel_distance, slash.travel_speed * slash.damage_lifetime)
	var final_positions: Array[Vector3] = []
	slash.tree_exiting.connect(func() -> void: final_positions.append(slash.global_position))
	_expect(slash.travel_speed > player.move_speed, "slash travels faster than the player")
	player.position = Vector3(10.0, 0.0, 10.0)
	player.rotation.y = PI / 2.0

	await _settle_overlaps()
	_expect(slash.global_position.z > 0.0 and is_zero_approx(slash.global_position.x),
		"slash advances along captured facing after the player moves and turns")
	_expect(visual.global_position.is_equal_approx(slash.hitbox.global_position),
		"visual and hitbox travel together")
	_expect(side.current_health == 6.0, "wide forward arc hits a target off the centerline")
	_expect(close.current_health == 6.0, "close target is hit across overlapping arc segments")
	_expect(ahead.current_health == 20.0, "target beyond the initial arc has not yet been hit")
	close_hurtbox.position = OUTSIDE
	await _settle_overlaps()
	_expect(not slash.hitbox.overlaps_area(close_hurtbox), "close target has left the moving arc")
	close_hurtbox.position = slash.global_position + Vector3.BACK
	await _settle_overlaps()
	_expect(slash.hitbox.overlaps_area(close_hurtbox), "close target re-enters the moving arc")
	_expect(close.current_health == 6.0, "re-entering the moving arc does not deal damage again")
	await create_timer(0.3).timeout
	_expect(ahead.current_health == 6.0, "moving arc reaches a target beyond its initial area")
	_expect(out_of_reach.current_health == 20.0, "target outside short melee reach remains unharmed")
	_expect(not is_instance_valid(slash), "moving slash expires automatically")
	_expect(final_positions.size() == 1
		and final_positions[0].is_equal_approx(Vector3.BACK * max_travel),
		"final position matches the configured lifetime and travel speed")
	return true


func _test_slash_fade_and_damage_window() -> bool:
	var slash := SLASH_SCENE.instantiate() as SlashAttack
	slash.max_travel_distance = 0.4
	slash.spawn(_fixture, Vector3.ZERO, Vector3.BACK)
	for tick in range(13):
		await physics_frame
	if not is_instance_valid(slash):
		_expect(false, "slash mesh outlives its damage window")
		return true
	var mesh := slash.get_node("Visuals/SlashMesh") as MeshInstance3D
	var material := mesh.material_override as ShaderMaterial
	var opacity: float = material.get_shader_parameter("opacity")
	var phase: float = material.get_shader_parameter("phase")
	_expect(not slash.hitbox.monitoring and opacity > 0.0 and opacity < 1.0,
		"visible slash gradually fades after the damage window closes")
	var second := SLASH_SCENE.instantiate() as SlashAttack
	second.spawn(_fixture, Vector3.RIGHT * 10.0, Vector3.BACK)
	var second_material := (second.get_node("Visuals/SlashMesh") as MeshInstance3D).material_override as ShaderMaterial
	_expect(phase > 0.0 and phase < 1.0 and second_material != material
		and second_material.get_shader_parameter("phase") == 0.0,
		"overlapping waves keep independent shader motion and fade state")
	_expect(slash.global_position.is_equal_approx(Vector3.BACK * 0.4)
		and slash.hitbox.global_position.is_equal_approx(mesh.global_position - Vector3.UP * slash.hit_height * 0.5),
		"explicit travel cap holds and the visual and hitbox stay aligned")
	var target := _add_health(20.0)
	_add_hurtbox(target, Vector3.BACK, ENEMY_HURTBOX_LAYER)
	await _settle_overlaps()
	_expect(target.current_health == 20.0, "entering a lingering visual deals no damage")
	return true


func _test_presentation_parity() -> bool:
	var native := await _run_presentation_case(false)
	var empty := await _run_presentation_case(true)
	_expect(not native.is_empty() and not empty.is_empty(),
		"both presentation variants complete a lethal sword attack")
	if native.is_empty() or empty.is_empty():
		return true
	_expect(native[0] == empty[0] and native[1] == empty[1],
		"controlled movement and pursuit agree with and without visuals")
	_expect(native[2] == empty[2] and native[3] == empty[3],
		"attack pose and physics ticks to lethal damage agree with and without visuals")
	return true


func _run_presentation_case(strip_visuals: bool) -> Array:
	var combat := COMBAT_SCENE.instantiate() as Node3D
	var player := combat.get_node("Player") as PlayerController
	var enemy := combat.get_node("SkeletonMinion") as CharacterBody3D
	var attacks := combat.get_node("Attacks") as Node3D
	var health := enemy.get_node("HealthComponent") as HealthComponent
	var movement_shape := enemy.get_node("CollisionShape3D") as CollisionShape3D
	var hurtbox := enemy.get_node("HurtboxComponent") as HurtboxComponent
	if strip_visuals:
		player.get_node("Visuals").free()
		enemy.get_node("Visuals").free()
		combat.get_node("ArenaVisuals").free()
	enemy.position = Vector3(3.0, 0.0, 0.0)
	_fixture.add_child(combat)
	await _settle_overlaps()

	var floor_hit := player.move_and_collide(Vector3.DOWN * 0.5, true)
	_expect(floor_hit != null and floor_hit.get_collider() == combat.get_node("Ground"),
		"ground collision is available with visual removal set to %s" % strip_visuals)
	var enemy_before_input := enemy.position
	Input.action_press(&"move_right")
	# Sample before the same numbered physics callback in each variant.
	for tick in range(12):
		await physics_frame
	Input.action_release(&"move_right")
	var player_position := player.position
	var enemy_position := enemy.position
	_expect(player_position.x > 0.5 and enemy_position.x < enemy_before_input.x,
		"player moves and enemy pursues with visual removal set to %s" % strip_visuals)
	player.slash_skill.definition = player.slash_skill.definition.duplicate() as SkillDefinition
	player.slash_skill.definition.damage = 20.0
	var camera := combat.get_node("GameCamera") as Camera3D
	var aim := camera.unproject_position(player.global_position + Vector3.RIGHT * 3.0)
	player.attack_with_sword(attacks, aim)
	if attacks.get_child_count() != 1:
		combat.queue_free()
		await process_frame
		return []
	var slash := attacks.get_child(0) as SlashAttack
	var attack_pose := slash.global_transform
	_expect(attack_pose.basis.z.dot(Vector3.RIGHT) > 0.9,
		"attack follows gameplay facing with visual removal set to %s" % strip_visuals)
	if strip_visuals:
		slash.get_node("Visuals").free()

	var lethal_tick := -1
	for tick in range(16):
		await physics_frame
		if health.is_dead():
			lethal_tick = tick
			break
	if lethal_tick < 0:
		combat.queue_free()
		await process_frame
		return []
	await process_frame
	_expect(health.current_health == 0.0 and enemy.velocity.is_zero_approx()
		and not enemy.is_physics_processing() and movement_shape.disabled and not hurtbox.monitorable,
		"lethal hit disables enemy movement and damage detection with visual removal set to %s"
		% strip_visuals)
	await create_timer(0.60).timeout
	_expect(not is_instance_valid(enemy),
		"death frees the enemy within the cleanup bound with visual removal set to %s" % strip_visuals)
	combat.queue_free()
	await process_frame
	return [player_position, enemy_position, attack_pose, lethal_tick]


func _test_death_with_paused_presentation() -> bool:
	var combat := COMBAT_SCENE.instantiate() as Node3D
	_fixture.add_child(combat)
	var enemy := combat.get_node("SkeletonMinion") as CharacterBody3D
	var visual := enemy.get_node("Visuals") as Node3D
	var model := visual.get_node("Model") as Node3D
	visual.process_mode = Node.PROCESS_MODE_DISABLED
	var health := enemy.get_node("HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	await create_timer(0.18).timeout
	_expect(is_instance_valid(enemy) and is_zero_approx(model.rotation.x),
		"paused presentation stays in its initial pose during the cleanup delay")
	await create_timer(0.42).timeout
	_expect(not is_instance_valid(enemy), "enemy cleanup completes while the death tween is paused")
	return true


func _test_enemy_strike() -> bool:
	return await _run_enemy_strike_case(false)


func _test_enemy_strike_dodge() -> bool:
	return await _run_enemy_strike_case(true)


func _run_enemy_strike_case(dodge: bool) -> bool:
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var player := PLAYER_SCENE.instantiate() as PlayerController
	player.position = Vector3.BACK * 1.25
	_fixture.add_child(player)
	var health := player.get_node("HealthComponent") as HealthComponent
	var enemy := SKELETON_SCENE.instantiate() as SkeletonMinion
	enemy.get_node("Visuals").free()
	enemy.target = player
	enemy.attack_parent = attacks
	_fixture.add_child(enemy)

	await _settle_overlaps()
	_expect(attacks.get_child_count() == 1 and enemy.velocity.is_zero_approx(),
		"enemy stops and creates a run-owned warning in attack range")
	if attacks.get_child_count() != 1:
		return true
	var strike := attacks.get_child(0) as EnemyStrike
	var pose := strike.global_transform
	var contact := player.move_and_collide(Vector3.FORWARD, false)
	_expect(contact != null and contact.get_collider() == enemy,
		"player movement makes physical contact with the preparing enemy")
	for tick in range(20):
		await physics_frame
	_expect(is_equal_approx(strike.preparation, 0.45) and not strike.hitbox.monitoring
		and health.current_health == health.max_health,
		"0.45-second preparation and physical proximity cause no damage")
	player.position = Vector3.BACK * 1.25
	if dodge:
		player.position.x = 2.0

	for tick in range(24):
		await physics_frame
		if not is_instance_valid(strike) or strike.hitbox.monitoring:
			break
	_expect(is_instance_valid(strike) and strike.hitbox.monitoring
		and strike.global_transform.is_equal_approx(pose),
		"active strike uses the direction and position captured during preparation")
	await _settle_overlaps()
	_expect(health.current_health == (100.0 if dodge else 95.0),
		"directional strike is avoidable or applies exactly five damage when in range")
	if not dodge:
		player.position.x = 2.0
		for tick in range(2):
			await physics_frame
		player.position.x = 0.0
		for tick in range(2):
			await physics_frame
		_expect(is_instance_valid(strike) and strike.hitbox.overlaps_area(
			player.get_node("HurtboxComponent") as Area3D) and health.current_health == 95.0,
			"re-entering the same active strike does not deal damage twice")

	for tick in range(18):
		await physics_frame
		if not is_instance_valid(strike):
			break
	var recovery_start := enemy.position
	player.position = Vector3(0.0, 0.0, 3.0)
	for tick in range(12):
		await physics_frame
	_expect(not is_instance_valid(strike) and enemy.position.is_equal_approx(recovery_start),
		"attack expires and enemy stays still during recovery")
	for tick in range(24):
		await physics_frame
	_expect(enemy.position.z > recovery_start.z + 0.1, "enemy resumes pursuit after recovery")
	return true


func _test_skeleton_mage() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.MAGE)]
	_fixture.add_child(run)
	run._spawn_enemy()
	var player := run.get_node("World/Player") as PlayerController
	var health := player.get_node("HealthComponent") as HealthComponent
	var enemies := run.get_node("World/Enemies")
	var mage := enemies.get_child(0) as SkeletonMage
	var attacks := run.get_node("World/Attacks") as Node3D
	mage.global_position = Vector3.BACK * 9.0
	await _settle_overlaps()
	_expect(mage.global_position.z < 9.0 and mage.health_component.max_health == 14.0
		and is_equal_approx(mage.move_speed, 2.8), "Mage approaches using the shared movement and configured health")
	mage.global_position = Vector3.BACK * 5.0
	await _settle_overlaps()
	var windup_position := mage.global_position
	var glow := mage.get_node("Visuals/Model/CastGlow") as MeshInstance3D
	_expect(glow.visible and attacks.get_child_count() == 0 and mage.velocity.is_zero_approx(),
		"Mage stops and telegraphs before the projectile exists")
	player.global_position = Vector3.RIGHT * 1.5
	await create_timer(0.62).timeout
	var projectile := attacks.get_child(0) as EnemyFireball if attacks.get_child_count() else null
	_expect(projectile != null and projectile.direction.dot((player.global_position - windup_position).normalized()) > 0.999
		and mage.global_position.is_equal_approx(windup_position) and not glow.visible,
		"release samples the player's new position and begins stationary recovery")
	if projectile == null:
		return false
	var heading := projectile.direction
	var origin := projectile.global_position
	Input.action_press(&"move_right")
	var dodged := player.try_dash(Vector2.ZERO)
	Input.action_release(&"move_right")
	await create_timer(0.35).timeout
	_expect(dodged and projectile.direction.is_equal_approx(heading)
		and (projectile.global_position - origin).dot(heading) > 1.8 and attacks.get_child_count() == 1,
		"Dodge changes player position while the fireball keeps flying at its captured heading")
	await create_timer(0.65).timeout
	_expect(health.current_health == 100.0 and attacks.get_child_count() == 1,
		"the dodged fireball misses and the Mage cannot immediately cast again")
	mage.health_component.take_damage(14.0)
	await _settle_overlaps()
	_expect(not is_instance_valid(projectile), "Mage death removes its outstanding projectile")

	var shot := SurvivalRun.MAGE.instantiate() as SkeletonMage
	shot.target = player
	shot.attack_parent = attacks
	shot.position = enemies.to_local(player.global_position + Vector3.BACK * 2.0)
	enemies.add_child(shot)
	shot.get_node("Visuals").free()
	var friendly := _add_health(20.0)
	_add_hurtbox(friendly, player.global_position + Vector3.BACK, ENEMY_HURTBOX_LAYER)
	await create_timer(1.0).timeout
	_expect(health.current_health == 90.0 and friendly.current_health == 20.0 and attacks.get_child_count() == 0,
		"without Mage visuals a fireball still filters enemies, deals 10 damage once, and despawns")
	var expired := SkeletonMage.FIREBALL.instantiate() as EnemyFireball
	expired.speed = 6.0
	expired.lifetime = 0.1
	expired.spawn(attacks, Vector3(10, 0.85, 10), Vector3.RIGHT)
	await create_timer(0.15).timeout
	_expect(not is_instance_valid(expired), "a missed fireball expires at its configured lifetime")
	shot._prepare_attack(Vector3.FORWARD)
	shot._update_preparation(shot.attack_preparation)
	_expect(attacks.get_child_count() == 1, "Mage can own a live projectile when the player dies")
	health.take_damage(health.max_health)
	await _settle_overlaps()
	_expect(attacks.get_child_count() == 0, "player death clears live fireballs")
	return true


func _test_mage_spawn_and_drops() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	run._rng.seed = 2026
	var mage_count := 0
	for sample in range(1000):
		if run._pick_enemy_scene() == SurvivalRun.MAGE:
			mage_count += 1
	_expect(mage_count >= 160 and mage_count <= 240, "default weighted selection samples near 20 percent Mages")
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.SKELETON, 0.0), EnemyArchetype.new(SurvivalRun.MAGE)]
	run._spawn_enemy()
	var mage := run.get_node("World/Enemies").get_child(0) as SkeletonMage
	var orbs := run.get_node("World/AetherOrbs")
	mage.health_component.take_damage(100.0)
	mage.health_component.take_damage(100.0)
	_expect(run.defeated == 1 and orbs.get_child_count() == 2
		and orbs.get_child(1).scene_file_path == "res://run/aether/resonance_orb.tscn",
		"Mage death awards one Aether orb and exactly one guaranteed Resonance orb")
	run._spawn_enemy()
	var caster := run.get_node("World/Enemies").get_child(1) as SkeletonMage
	caster._prepare_attack(Vector3.FORWARD)
	caster._update_preparation(caster.attack_preparation)
	var attacks := run.get_node("World/Attacks")
	_expect(attacks.get_child_count() == 1, "restart fixture contains an active fireball")
	run.request_restart()
	await _settle_overlaps()
	_expect(not is_instance_valid(orbs) and not is_instance_valid(attacks),
		"restart clears uncollected Mage drops and the old fireball container")
	return true


func _test_run_lifecycle() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.SKELETON)]
	run.spawn_interval = 0.2
	_fixture.add_child(run)
	var world := run.get_node("World") as Node3D
	var player := world.get_node("Player") as PlayerController
	var health := player.get_node("HealthComponent") as HealthComponent
	var enemies := world.get_node("Enemies") as Node3D
	var attacks := world.get_node("Attacks") as Node3D
	var summary := run.get_node("HUD/Summary") as ColorRect

	player.position = Vector3(18.5, 0.0, 18.5)
	await _settle_overlaps()
	var wall_hit := player.move_and_collide(Vector3.RIGHT * 4.0, true)
	_expect(wall_hit != null and wall_hit.get_collider() == world.get_node("ArenaCollision"),
		"arena boundary blocks the player")
	_expect(enemies.get_child_count() == 0, "run starts with a fresh spawn countdown")
	for tick in range(20):
		await physics_frame
		if enemies.get_child_count() > 0:
			break
	_expect(enemies.get_child_count() == 1, "configurable cadence spawns a skeleton")
	if enemies.get_child_count() == 0:
		return true
	var enemy := enemies.get_child(0) as SkeletonMinion
	var distance := enemy.global_position.distance_to(player.global_position)
	_expect(absf(distance - run.spawn_distance) < 0.25 and absf(enemy.position.x) <= 19.0
		and absf(enemy.position.z) <= 19.0 and enemy.target == player and enemy.attack_parent == attacks,
		"spawning near an arena corner keeps the intended distance and injects run ownership")
	for tick in range(20):
		await physics_frame
		if enemies.get_child_count() >= 2:
			break
	_expect(enemies.get_child_count() >= 2 and run.survival_time > run.spawn_interval,
		"spawning continues at the configured cadence while survival time advances")

	enemy.health_component.take_damage(20.0)
	var defeated_label := run.get_node("HUD/Stats/Readout/Defeated") as Label
	_expect(run.defeated == 1 and defeated_label.text.ends_with("1"),
		"enemy death updates both the run's defeat count and HUD")
	var camera := world.get_node("GameCamera") as Camera3D
	var attack_event := _left_click(camera.unproject_position(player.global_position + Vector3.LEFT * 3.0))
	run._unhandled_input(attack_event)
	_expect(attacks.get_children().any(func(node: Node) -> bool: return node is SlashAttack),
		"playable run routes the manual sword action to the run attack container")
	health.take_damage(100.0)
	var ended_at := run.survival_time
	await _settle_overlaps()
	var result := summary.get_node("Center/Card/Content/Result") as Label
	var health_label := run._health_label
	_expect(summary.visible and not player.is_physics_processing()
		and world.process_mode == Node.PROCESS_MODE_DISABLED and run.survival_time == ended_at
		and result.text.ends_with("1") and health_label.text == "HEALTH  0 / 100",
		"player death freezes the run and shows its final health and defeat count")
	var restart_button := summary.get_node("Center/Card/Content/Restart") as Button
	restart_button.pressed.emit()
	await _settle_overlaps()
	_expect(not is_instance_valid(world) and not is_instance_valid(attacks) and not is_instance_valid(enemy),
		"restarting after death frees the old world, attacks, and enemies")
	var fresh := run.get_node("World") as Node3D
	var fresh_player := fresh.get_node("Player") as PlayerController
	var fresh_health := fresh_player.get_node("HealthComponent") as HealthComponent
	_expect(not summary.visible and run.defeated == 0 and run.survival_time < run.spawn_interval
		and fresh_health.current_health == fresh_health.max_health
		and fresh_player.position.is_zero_approx() and fresh_player.slash_skill.attack_cooldown.is_stopped()
		and fresh.get_node("Enemies").get_child_count() == 0,
		"restart restores health, position, cooldown, clock, count, and initial spawn delay")

	var dash_event := InputEventKey.new()
	dash_event.physical_keycode = KEY_SHIFT
	dash_event.location = KEY_LOCATION_LEFT
	dash_event.pressed = true
	var dash_label := run.get_node("HUD/Stats/Readout/Dash") as Label
	run._unhandled_input(dash_event)
	_expect(fresh_player.dash_recharge_time() > 1.9 and dash_label.text == "DODGE  2.0 s",
		"Left Shift starts dash and the HUD reports recharge")
	var restart_event := InputEventAction.new()
	restart_event.action = &"restart_run"
	restart_event.pressed = true
	run._unhandled_input(restart_event)
	await _settle_overlaps()
	_expect(not is_instance_valid(fresh) and not summary.visible and dash_label.text == "DODGE  READY",
		"restarting a live run clears dash state and restores its HUD indicator")
	return true


func _test_spawn_progression() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.SKELETON)]
	run.active_enemy_limit = 18
	_fixture.add_child(run)
	run.set_physics_process(false)
	var thresholds := [0.0, 60.0, 120.0, 180.0, 300.0, 420.0, 600.0, 900.0]
	var rates := [1.0, 1.5, 2.0, 3.0, 5.0, 8.0, 12.0, 15.0]
	var stage_boundaries_match := true
	for index in range(thresholds.size()):
		stage_boundaries_match = stage_boundaries_match and run._spawn_rate_at(thresholds[index]) == rates[index]
		if index > 0:
			stage_boundaries_match = stage_boundaries_match and run._spawn_rate_at(thresholds[index] - 0.01) == rates[index - 1]
	_expect(stage_boundaries_match, "all spawn multipliers start at the approved active-time boundaries")

	var enemies := run.get_node("World/Enemies")
	var player := run.get_node("World/Player") as PlayerController
	run._update_spawning(2.0)
	_expect(enemies.get_child_count() == 1, "initial spawn cadence remains one skeleton every two seconds")
	enemies.get_child(0).free()
	run.survival_time = 900.0
	run._update_spawning(2.0)
	_expect(enemies.get_child_count() == 15, "late cadence spawns fifteen skeletons in the same time")
	var safe_spawns := true
	for child in enemies.get_children():
		var enemy := child as SkeletonMinion
		var health := enemy.get_node("HealthComponent") as HealthComponent
		safe_spawns = safe_spawns and health.max_health == 20.0 and is_equal_approx(
			enemy.global_position.distance_to(player.global_position), run.spawn_distance)
	_expect(safe_spawns, "late skeletons retain their health and spawn at the original safe distance")
	run._update_spawning(2.0)
	_expect(enemies.get_child_count() == 18, "the configurable safety cap bounds the horde")
	for index in range(4):
		enemies.get_child(0).free()
	run._update_spawning(0.01)
	_expect(enemies.get_child_count() == 14, "the safety cap does not bank a burst of missed spawns")
	run._update_spawning(0.13)
	_expect(enemies.get_child_count() == 15, "spawning resumes at regular cadence after space opens")

	run.survival_time = 59.99
	var spawn_left := run._spawn_left
	paused = true
	run.set_physics_process(true)
	await _settle_overlaps()
	_expect(run.survival_time == 59.99 and run._spawn_left == spawn_left,
		"pause freezes the stage clock and the spawn countdown")
	paused = false
	run.request_restart()
	await _settle_overlaps()
	var fresh_enemies := run.get_node("World/Enemies")
	_expect(run.survival_time < 1.0 and fresh_enemies.get_child_count() == 0
		and run._spawn_rate_at(run.survival_time) == 1.0,
		"restart restores first-stage cadence and clears the horde")
	return true


func _test_orbiting_blade() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	var player := run.get_node("World/Player") as PlayerController
	var attacks := run.get_node("World/Attacks") as Node3D
	var skill := player.get_node("OrbitingBlade") as SkillRuntime
	skill.level = 1
	var tuning := skill.definition.duplicate() as OrbitingBladeDefinition
	_expect(tuning.damage == 15.0 and tuning.cooldown == 5.0 and tuning.duration == 3.0
		and tuning.blade_count == 1 and tuning.orbital_radius == 2.0
		and tuning.rotations_per_second == 1.0, "Orbiting Blade uses the approved defaults")
	_expect(tuning.supports_stat(SkillDefinition.Stat.DAMAGE)
		and not tuning.supports_stat(SkillDefinition.Stat.SIZE), "Orbiting Blade declares compatible stats")
	tuning.blade_count = 2
	tuning.rotations_per_second = 0.1
	tuning.hit_interval = 0.15
	tuning.cooldown = 0.85
	tuning.duration = 0.43
	skill.definition = tuning
	var health := _add_health(100.0)
	_add_hurtbox(health, player.global_position + Vector3(0.0, 0.0, 2.0), ENEMY_HURTBOX_LAYER)
	await create_timer(0.09).timeout
	var group := attacks.get_child(0) as OrbitingBladeGroup if attacks.get_child_count() else null
	_expect(group != null and skill.attack_cooldown.is_stopped()
		and skill.activate(attacks, player.global_position, Vector3.ZERO) == null,
		"Orbiting Blade activates without starting cooldown and blocks another original")
	if group == null:
		return true
	var inner := group.get_child(0) as Node3D
	var outer := group.get_child(1) as Node3D
	_expect(group.get_child_count() == 2
		and is_equal_approx(inner.position.slide(Vector3.UP).length(), 1.0)
		and is_equal_approx(outer.position.slide(Vector3.UP).length(), 2.0),
		"two blades have distinct concentric radii while the outer orbit stays at base range")
	_expect(health.current_health == 85.0, "orbital contact deals damage once before the hit interval elapses")
	var slash := player.slash_skill.activate(attacks, player.global_position, Vector3.FORWARD)
	_expect(slash != null and not player.slash_skill.attack_cooldown.is_stopped()
		and skill.attack_cooldown.is_stopped(),
		"Slash activates independently while Orbiting Blade is active")
	await create_timer(0.15).timeout
	_expect(health.current_health <= 70.0, "orbital contact can repeat after the target interval")
	await create_timer(0.27).timeout
	_expect(not is_instance_valid(group) and not skill.attack_cooldown.is_stopped(),
		"the blade group starts its cooldown when it expires")
	await create_timer(0.88).timeout
	_expect(attacks.get_child_count() == 1 and attacks.get_child(0) is OrbitingBladeGroup,
		"a fresh group activates when cooldown becomes ready")
	return true


func _test_orbiting_blade_continuity() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	var player := run.get_node("World/Player") as PlayerController
	var attacks := run.get_node("World/Attacks") as Node3D
	var skill := player.get_node("OrbitingBlade") as SkillRuntime
	skill.level = 1
	var tuning := skill.definition.duplicate() as OrbitingBladeDefinition
	tuning.cooldown = 0.25
	tuning.duration = 1.8
	tuning.blade_count = 2
	skill.definition = tuning
	await _settle_overlaps()
	var group := attacks.get_child(0) as OrbitingBladeGroup if attacks.get_child_count() else null
	_expect(group != null, "uptime fixture starts an orbital group")
	if group == null:
		return true
	var inner_start: float = group.get_child(0).rotation.y
	var outer_start: float = group.get_child(1).rotation.y
	await _settle_overlaps()
	var inner_turn := angle_difference(inner_start, group.get_child(0).rotation.y)
	var outer_turn := angle_difference(outer_start, group.get_child(1).rotation.y)
	_expect(inner_turn < 0.0 and outer_turn > 0.0 and is_equal_approx(-inner_turn, outer_turn),
		"adjacent layers rotate clockwise and counterclockwise at equal resolved speed")
	var start := player.position
	Input.action_press(&"move_right")
	var dodged := player.try_dash(Vector2.ZERO)
	await create_timer(0.34).timeout
	Input.action_release(&"move_right")
	_expect(dodged and start.distance_to(player.position) > 1.0 and is_instance_valid(group)
		and group.global_position.is_equal_approx(player.global_position),
		"the original group follows movement and Dodge")
	_expect(is_instance_valid(group) and attacks.get_child_count() == 1 and attacks.get_child(0) == group,
		"a short cooldown cannot start an original while another is active")
	if not is_instance_valid(group):
		return true
	var radial_throughout := true
	for sample in range(5):
		for child in group.get_children():
			var orbiting_blade := child as Node3D
			var outward := (orbiting_blade.global_position - group.global_position).slide(Vector3.UP)
			radial_throughout = radial_throughout and orbiting_blade.global_basis.z.is_equal_approx(
				outward.normalized())
		await create_timer(0.23).timeout
	_expect(radial_throughout, "both blade tips point outward through a full orbit")

	var blade := group.get_child(1) as Node3D
	var collider := blade.get_node("CollisionShape3D") as CollisionShape3D
	var box := collider.shape as BoxShape3D
	var edge := blade.get_node("Visuals/Sword") as MeshInstance3D
	var trail := blade.get_node("Visuals/Trail") as MeshInstance3D
	_expect(collider.position.is_equal_approx(edge.position)
		and is_equal_approx(box.size.x, edge.get_aabb().size.x * edge.scale.x)
		and is_equal_approx(box.size.z, edge.get_aabb().size.z * edge.scale.z),
		"damage footprint matches the cutting blade on the gameplay plane")
	_expect(trail.get_aabb().position.x < 0.0 and trail.get_aabb().position.z > 0.7
		and trail.mesh == group.get_child(0).get_node("Visuals/Trail").mesh
		and trail.scale.x > 0.0 and group.get_child(0).get_node("Visuals/Trail").scale.x < 0.0,
		"opposing trails reuse geometry and taper behind each blade")
	var vortex := blade.get_node("Visuals/Vortex") as MeshInstance3D
	_expect(vortex.mesh != null and vortex.get_instance_shader_parameter(&"ribbon_count") == 2.0
		and group.get_child(0).get_node("Visuals/Vortex").mesh == null,
		"two blades share one decorative two-ribbon vortex")
	var pose := blade.position
	var cooldown := skill.attack_cooldown.time_left
	paused = true
	await create_timer(0.3).timeout
	_expect(blade.position.is_equal_approx(pose)
		and is_equal_approx(skill.attack_cooldown.time_left, cooldown),
		"pause freezes orbital motion and cooldown")
	paused = false
	var health := player.get_node("HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	await _settle_overlaps()
	_expect(not is_instance_valid(group) and attacks.get_child_count() == 0 and skill.attack_cooldown.is_stopped(),
		"death despawns Orbiting Blade and prevents reactivation")
	run.request_restart()
	await _settle_overlaps()
	var new_attacks := run.get_node("World/Attacks")
	_expect(not is_instance_valid(attacks) and new_attacks.get_child_count() == 0,
		"restart removes old attacks and leaves Orbiting Blade unacquired")
	return true


func _test_slash_hold_input() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	var player := run.get_node("World/Player") as PlayerController
	var health := player.get_node("HealthComponent") as HealthComponent
	var attacks := run.get_node("World/Attacks")
	var launches: Array[int] = []
	attacks.child_entered_tree.connect(func(child: Node) -> void:
		if child is SlashAttack:
			launches.append(child.get_instance_id())
	)
	player.slash_skill.definition = player.slash_skill.definition.duplicate() as SkillDefinition
	player.slash_skill.definition.cooldown = 0.1
	var press := _left_click(Vector2(200, 120))
	Input.action_press(&"sword_attack")
	run._unhandled_input(press)
	_expect(launches.size() == 1, "press requests Slash immediately")
	run._unhandled_input(press)
	_expect(launches.size() == 1, "press during cooldown does not create an extra Slash")
	await create_timer(0.15).timeout
	_expect(launches.size() >= 2, "holding requests another Slash when cooldown expires")
	Input.action_release(&"sword_attack")
	var released_count := launches.size()
	await create_timer(0.16).timeout
	_expect(launches.size() == released_count, "release stops requests and leaves no buffered attack")

	Input.action_press(&"sword_attack")
	run._unhandled_input(press)
	run._on_aether_absorbed(9)
	await _settle_overlaps()
	var paused_count := launches.size()
	run._unhandled_input(press)
	_expect(paused and run._reward_menu.visible and launches.size() == paused_count,
		"reward selection and pause block held attack input")
	run._reward_buttons[0].pressed.emit()
	await create_timer(0.18).timeout
	_expect(not paused and launches.size() == paused_count, "holding across the reward modal requires a fresh click")
	Input.action_release(&"sword_attack")

	var echo := SlashResonances.new(SlashResonanceRules.new())
	echo.select(SlashResonanceRules.Kind.ECHO)
	player.slash_skill.resonances = echo
	Input.action_press(&"sword_attack")
	run._unhandled_input(press)
	Input.action_release(&"sword_attack")
	await create_timer(0.23).timeout
	_expect(launches.size() == paused_count + 2, "release preserves the scheduled Echo repeat")
	health.take_damage(health.max_health)
	Input.action_press(&"sword_attack")
	run._unhandled_input(press)
	await create_timer(0.16).timeout
	Input.action_release(&"sword_attack")
	_expect(launches.size() == paused_count + 2, "dead player cannot start or hold Slash")
	return true


func _test_dash_movement() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	_fixture.add_child(player)
	player.set_physics_process(false)
	var camera := Camera3D.new()
	_fixture.add_child(camera)
	camera.position = Vector3(8.0, 10.0, 0.0)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var cursor := camera.unproject_position(Vector3.RIGHT * 3.0)
	var player_visual := player.get_node("Visuals") as Node3D
	var visual_flash := player_visual.get_node("DashFlash") as MeshInstance3D
	var origin := player.global_position
	player._update_aim(camera, cursor)
	Input.action_press(&"move_forward")
	Input.action_press(&"move_right")
	var started := player.try_dash(cursor)
	Input.action_release(&"move_forward")
	Input.action_release(&"move_right")
	_expect(started and visual_flash.visible and player_visual.global_basis.z.is_equal_approx(Vector3.RIGHT),
		"starting a movement dash gives visual feedback without changing mouse facing")
	_expect(not player.try_dash(cursor) and player.slash_skill.attack_cooldown.is_stopped(),
		"dash uses one charge and leaves the sword cooldown available")

	for tick in range(9):
		player._physics_process(1.0 / 60.0)
	var diagonal := (Vector3.LEFT + Vector3.FORWARD).normalized()
	_expect(player.global_position.is_equal_approx(origin + diagonal * 3.0),
		"dash follows the captured camera-relative diagonal for three meters in 0.15 seconds")
	_expect(not player.try_dash(cursor), "charge is unavailable after travel until recharge completes")

	player._physics_process(2.0)
	player.dash_distance = 1.7
	player.dash_duration = 0.10
	player.dash_cooldown = 0.55
	var second_origin := player.global_position
	cursor = camera.unproject_position(second_origin + Vector3.BACK * 2.0)
	_expect(player.try_dash(cursor) and is_equal_approx(player.dash_recharge_time(), 0.55),
		"stationary dash recharges using its configured cooldown")
	for tick in range(6):
		player._physics_process(1.0 / 60.0)
	_expect(player.global_position.is_equal_approx(second_origin + Vector3.BACK * 1.7),
		"stationary dash samples the projected cursor and uses configured distance and duration")
	return true


func _test_dash_collision_and_damage() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 10.0
	_fixture.add_child(run)
	var world := run.get_node("World") as Node3D
	var player := world.get_node("Player") as PlayerController
	var health := player.get_node("HealthComponent") as HealthComponent
	player.position = Vector3(18.2, 0.0, 0.0)
	var enemy_health := _add_health(20.0)
	_add_hurtbox(enemy_health, Vector3(19.25, 0.0, 0.0), ENEMY_HURTBOX_LAYER)
	var strike := _add_hitbox(true)
	strike.collision_mask = 0
	strike.position = Vector3(20.8, 0.0, 0.0)
	await _settle_overlaps()
	Input.action_press(&"move_right")
	var started := player.try_dash(Vector2.ZERO)
	Input.action_release(&"move_right")
	strike.collision_mask = PLAYER_HURTBOX_LAYER
	await _settle_overlaps()
	_expect(started and health.current_health == 95.0 and enemy_health.current_health == 20.0,
		"dash grants no invulnerability and deals no damage to enemy hurtboxes")
	for tick in range(12):
		await physics_frame
	_expect(player.position.x > 19.4 and player.position.x < 19.7
		and player.dash_recharge_time() > 1.5,
		"dash stops at the arena wall and still spends its charge")
	return true


func _test_aether_collection() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.SKELETON)]
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	run.global_resonances.rng.seed = 2026
	var world := run.get_node("World") as Node3D
	var player := world.get_node("Player") as PlayerController
	var orbs := world.get_node("AetherOrbs") as Node3D
	var enemies := world.get_node("Enemies") as Node3D
	var label := run.get_node("HUD/Leveling/Readout/Aether") as Label
	_expect(run.progression.total_aether == 0 and label.text == "0 / 9 AETHER", "run starts with no Aether")

	run._spawn_enemy()
	var enemy := enemies.get_child(0) as SkeletonMinion
	var death_position := Vector3(5.0, 0.0, 0.0)
	enemy.global_position = death_position
	enemy.health_component.take_damage(20.0)
	enemy.health_component.take_damage(20.0)
	_expect(orbs.get_child_count() == 1 and run.progression.total_aether == 0,
		"one skeleton death drops one orb without credit")
	if orbs.get_child_count() != 1:
		return true
	var orb := orbs.get_child(0) as AetherOrb
	_expect(orb.amount == 1 and orb.global_position.is_equal_approx(death_position),
		"skeleton drops one unit of Aether at its death location")
	await _settle_overlaps()
	_expect(orb.global_position.is_equal_approx(death_position), "unattracted orb waits outside range")
	orb.get_node("Visuals").free()
	player.global_position = death_position + Vector3.RIGHT * 1.8
	orb._physics_process(0.1)
	var first_step := death_position + Vector3.RIGHT * 0.8
	_expect(orb.global_position.is_equal_approx(first_step), "orb is attracted within two meters and travels at eight meters per second")
	player.global_position = first_step + Vector3.BACK * 3.0
	orb._physics_process(0.1)
	_expect(orb.global_position.is_equal_approx(first_step + Vector3.BACK * 0.8),
		"latched orb keeps following a moving player outside the attraction radius")
	player.global_position = orb.global_position + Vector3.RIGHT * 0.4
	orb._physics_process(0.02)
	orb._physics_process(0.02)
	_expect(run.progression.total_aether == 1 and label.text == "1 / 9 AETHER" and label.modulate.r > 1.0,
		"entering the absorption radius credits one Aether and pulses the HUD once")
	await _settle_overlaps()
	_expect(not is_instance_valid(orb) and orbs.get_child_count() == 0 and run.progression.total_aether == 1,
		"absorbed orb is removed and cannot be credited again")

	run._spawn_enemy()
	var second := enemies.get_child(enemies.get_child_count() - 1) as SkeletonMinion
	second.global_position = Vector3(-5.0, 0.0, 0.0)
	second.health_component.take_damage(20.0)
	var uncollected := orbs.get_child(0) as AetherOrb
	run.request_restart()
	await _settle_overlaps()
	_expect(not is_instance_valid(uncollected) and run.progression.total_aether == 0 and label.text == "0 / 9 AETHER",
		"restart removes uncollected Aether and clears the balance")

	var fresh := run.get_node("World") as Node3D
	var fresh_orbs := fresh.get_node("AetherOrbs") as Node3D
	run.global_resonances.rng.seed = 2026
	run._spawn_enemy()
	var fresh_enemy := fresh.get_node("Enemies").get_child(0) as SkeletonMinion
	fresh_enemy.health_component.take_damage(20.0)
	_expect(fresh_orbs.get_child_count() == 1, "new run can drop Aether again")
	var health := fresh.get_node("Player/HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	await _settle_overlaps()
	_expect(not is_instance_valid(fresh_orbs) and run.progression.total_aether == 0,
		"run end removes uncollected orbs without credit")
	return true


func _test_aether_leveling() -> bool:
	var curve := AetherLevelCurve.new()
	var progress := AetherProgression.new(curve)
	var levels: Array[int] = []
	progress.level_gained.connect(func(level: int) -> void: levels.append(level))
	_expect(progress.level == 1 and progress.next_requirement() == 9,
		"defaults start at level 1 with a requirement of 9")
	progress.absorb(-5)
	progress.absorb(8)
	_expect(progress.level == 1 and progress.current_aether == 8 and progress.total_aether == 8,
		"positive Aether advances progress and negative grants are ignored")
	progress.absorb(2)
	_expect(progress.level == 2 and progress.next_requirement() == 10 and progress.current_aether == 1,
		"level-up spends its requirement and preserves overflow")
	progress.absorb(25)
	_expect(progress.level == 4 and progress.current_aether == 5 and progress.total_aether == 35
		and levels == [2, 3, 4] and progress.pending_rewards == 3,
		"a large gain crosses multiple thresholds and adds one pending reward per level")
	_expect(progress.consume_pending_reward() and progress.consume_pending_reward()
		and progress.consume_pending_reward() and not progress.consume_pending_reward(),
		"pending rewards can be resolved individually without overconsuming")
	progress.absorb(1000000)
	_expect(progress.level == 100 and progress.next_requirement() == 0 and progress.pending_rewards == 96,
		"a large gain stops at level 100 and queues only earned rewards")
	var overflow := progress.current_aether
	progress.absorb(5)
	_expect(progress.total_aether == 1000040 and progress.current_aether == overflow
		and levels.back() == 100 and levels.size() == 99,
		"post-cap gains advance only cumulative Aether and emit no additional rewards")

	var accelerated := AetherLevelCurve.new()
	accelerated.starting_level = 5
	accelerated.maximum_level = 7
	accelerated.requirement_multiplier = 0.1
	var custom := AetherProgression.new(accelerated)
	_expect(custom.level == 5 and custom.next_requirement() == 1,
		"Inspector curve can configure starting level, cap, and acceleration")
	custom.absorb(2)
	_expect(custom.level == 7 and custom.pending_rewards == 2,
		"accelerated curve stops at its configured cap")
	return true


func _test_leveling_hud_and_reset() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.level_curve = AetherLevelCurve.new()
	run.level_curve.base_requirement = 2
	run.level_curve.maximum_level = 3
	_fixture.add_child(run)
	var level := run.get_node("HUD/Leveling/Readout/Level") as Label
	var aether := run.get_node("HUD/Leveling/Readout/Aether") as Label
	var bar := run.get_node("HUD/Leveling/Progress") as ProgressBar
	var notice := run.get_node("HUD/Leveling/Notice") as Label
	var player := run.get_node("World/Player") as PlayerController
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var icons := run._interface.skill_icons
	await _settle_overlaps()
	_expect(icons.size() == 1 and icons.has(player.slash_skill) and orbit.level == 0 and orbit.attack_cooldown.is_stopped(),
		"only Slash starts equipped and the locked Orbiting Blade stays inactive")
	run._on_aether_absorbed(1)
	_expect(level.text == "LEVEL 1" and aether.text == "1 / 2 AETHER" and bar.ratio == 0.5,
		"leveling HUD shows current-level progress")
	run._on_aether_absorbed(4)
	_expect(level.text == "LEVEL 3" and aether.text == "MAX LEVEL" and bar.ratio == 1.0
		and notice.modulate.a == 1.0 and run.progression.pending_rewards == 2,
		"max-level HUD and level-up feedback work while rewards remain pending")
	var time := run.survival_time
	await _settle_overlaps()
	_expect(paused and run.survival_time == time and run._reward_choices.size() == 3,
		"pending rewards pause the run and show all three eligible skills")
	var first_choices := run._reward_choices
	var acquire_index := first_choices.find(orbit)
	_expect(first_choices.count(orbit) == 1 and first_choices.count(player.slash_skill) == 1,
		"each skill is offered once")
	if acquire_index < 0 or first_choices.size() != 3:
		return false
	_expect(run._reward_buttons[acquire_index].text.contains("Acquire Orbiting Blade")
		and run._reward_buttons[acquire_index].text.contains("Cooldown after active phase")
		and run._reward_buttons[acquire_index].text.contains("Active duration  3"),
		"acquisition previews duration and post-activation cooldown separately")
	var attacks := run.get_node("World/Attacks")
	run._unhandled_input(_left_click(Vector2(100, 100)))
	_expect(not attacks.get_children().any(func(node: Node) -> bool: return node is SlashAttack),
		"Slash input cannot fire while reward selection is open")
	run._reward_buttons[acquire_index].pressed.emit()
	_expect(paused and run.progression.pending_rewards == 1 and orbit.level == 1
		and player.slash_skill.level == 1 and orbit.attack_cooldown.is_stopped(),
		"one acquisition leaves Slash unchanged and the next reward paused")
	var upgrade_index := run._reward_choices.find(orbit)
	_expect(upgrade_index >= 0 and run._reward_choices.count(orbit) == 1
		and run._reward_buttons[upgrade_index].text.contains("Lv 1 → 2"),
		"an acquired skill is offered as an upgrade instead of another acquisition")
	if upgrade_index < 0:
		return false
	run._reward_buttons[upgrade_index].pressed.emit()
	await _settle_overlaps()
	_expect(not paused and run.survival_time > time and run.progression.pending_rewards == 0,
		"completing the last selection resumes play")
	_expect(icons.size() == 2 and icons.has(orbit) and orbit.original_activations == 1,
		"HUD shows the independent levels and the acquired skill auto-activates after resume")
	run.request_restart()
	await _settle_overlaps()
	_expect(level.text == "LEVEL 1" and aether.text == "0 / 2 AETHER" and bar.ratio == 0.0
		and notice.modulate.a == 0.0 and run.progression.pending_rewards == 0
		and run.progression.total_aether == 0 and icons.size() == 1,
		"restart resets character progression and the skill loadout")
	return true


func _test_skill_progression() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	_fixture.add_child(player)
	var slash := player.slash_skill
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var slash_definition := slash.definition
	var orbit_definition := orbit.definition
	_expect(is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, 1), 14.0)
		and is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, 3), 24.0)
		and is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.SIZE, 50), 1.98)
		and is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.TRAVEL_RANGE, 50), 2.47)
		and is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.COOLDOWN, 30), 1.0 / 1.185)
		and is_equal_approx(slash_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, 100), 259.0),
		"Slash adds flat damage, activation rate, size, and travel range and caps at level 50")
	_expect(orbit_definition.stat_at_level(SkillDefinition.Stat.BLADE_COUNT, 4) == 1.0
		and orbit_definition.stat_at_level(SkillDefinition.Stat.BLADE_COUNT, 5) == 2.0
		and orbit_definition.stat_at_level(SkillDefinition.Stat.COOLDOWN, 50) == 5.0
		and orbit_definition.stat_at_level(SkillDefinition.Stat.DURATION, 50) == 3.0
		and orbit_definition.stat_at_level(SkillDefinition.Stat.ORBIT_RADIUS, 50) == 2.0
		and is_equal_approx(orbit_definition.stat_at_level(SkillDefinition.Stat.ROTATION_SPEED, 50), 3.45)
		and orbit_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, 50) == 211.0,
		"Orbiting Blade adds discrete blades and flat rotation and damage with fixed timing and radius")
	var gains_are_flat := true
	for next_level in range(2, 51):
		var slash_gain := slash_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, next_level) - (
			slash_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, next_level - 1))
		var orbit_gain := orbit_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, next_level) - (
			orbit_definition.stat_at_level(SkillDefinition.Stat.DAMAGE, next_level - 1))
		gains_are_flat = gains_are_flat and slash_gain == 5.0 and orbit_gain == 4.0
	_expect(gains_are_flat, "both skills gain the same flat amount every level")
	var preview := slash_definition.describe_transition(4, 5)
	_expect(preview.contains("Area size") and preview.contains("Travel range"),
		"Slash level-up previews include area and travel scaling")
	_expect(orbit.activate(_fixture, player.global_position, Vector3.ZERO) == null,
		"an unacquired runtime refuses even an explicit activation")
	slash.level = 5
	var wave := slash.activate(_fixture, player.global_position, Vector3.FORWARD) as SlashAttack
	var base_wave := SLASH_SCENE.instantiate() as SlashAttack
	_expect(wave != null and is_equal_approx(wave.damage, 34.0)
		and is_equal_approx(wave.outer_radius, base_wave.outer_radius * 1.08)
		and is_equal_approx(wave.max_travel_distance, base_wave.max_travel_distance * 1.12)
		and is_equal_approx(slash.attack_cooldown.wait_time, 1.0 / 0.81)
		and orbit.level == 0 and orbit.attack_cooldown.is_stopped(),
		"Slash passes level stats to combat without changing the other runtime")
	base_wave.free()
	return true


func _test_advanced_slash() -> bool:
	var slash := SWORD_SCENE.instantiate() as SkillRuntime
	_fixture.add_child(slash)
	slash.level = 50
	var build := GlobalResonances.new(GlobalResonanceRules.new())
	var expansion_matches := build.rules.expansion_multiplier(0) == 1.0
	for level in range(10):
		build.select(GlobalResonanceRules.Kind.EXPANSION)
		expansion_matches = expansion_matches and is_equal_approx(
			build.rules.expansion_multiplier(level + 1), 1.25 + level * 0.10)
	_expect(expansion_matches, "Expansion uses the approved bonus at every Resonance level")
	slash.global_resonances = build
	var center := _add_health(500.0)
	var distant := _add_health(500.0)
	var left := _add_health(20.0)
	var right := _add_health(20.0)
	var behind := _add_health(20.0)
	_add_hurtbox(center, Vector3(0, 0, 3.8), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(left, Vector3(-1.1, 0, 3.8), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(right, Vector3(1.1, 0, 3.8), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(distant, Vector3(0, 0, 12.6), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(behind, Vector3(0, 0, -5.0), ENEMY_HURTBOX_LAYER)
	var wave := slash.activate(_fixture, Vector3.ZERO, Vector3.BACK) as SlashAttack
	var expected_range := 1.44 * 2.47 * 2.15
	_expect(wave != null and is_equal_approx(wave.outer_radius, 1.24 * 1.98 * 2.15)
		and is_equal_approx(wave.max_travel_distance, expected_range)
		and is_equal_approx(slash.attack_cooldown.wait_time, 1.0 / 1.485)
		and slash.activate(_fixture, Vector3.ZERO, Vector3.BACK) == null,
		"Expansion multiplies level-adjusted geometry and travel without changing cooldown")
	if wave == null:
		return false
	var mesh := wave.get_node("Visuals/SlashMesh") as MeshInstance3D
	var material := mesh.material_override as ShaderMaterial
	var late_hit_opacity: Array[float] = []
	var endpoint: Array[Vector3] = []
	distant.health_changed.connect(func(_hp: float, _max_hp: float) -> void:
		late_hit_opacity.append(material.get_shader_parameter("opacity")))
	wave.tree_exiting.connect(func() -> void: endpoint.append(wave.global_position))
	_expect(is_equal_approx((mesh.mesh as PlaneMesh).size.x, wave.outer_radius * 2.0)
		and is_equal_approx(material.get_shader_parameter("outer_radius"), wave.outer_radius),
		"scaled visual dimensions match the functional crescent")
	await _settle_overlaps()
	_expect(center.current_health == 241.0 and left.is_dead() and right.is_dead()
		and behind.current_health == 20.0,
		"expanded level-50 Slash deals 259 damage across the horde and leaves enemies behind untouched")
	await create_timer(1.15).timeout
	_expect(distant.current_health == 241.0 and late_hit_opacity.size() == 1 and late_hit_opacity[0] > 0.0
		and endpoint.size() == 1 and endpoint[0].is_equal_approx(Vector3.BACK * expected_range),
		"the enlarged wave reaches its full travel cap and remains visible on its late hit")
	_expect(slash.activate(_fixture, Vector3.ZERO, Vector3.BACK) != null,
		"level-50 Slash can activate again after its shorter cooldown")
	return true


func _test_advanced_orbiting_blade() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	run.resonance_rules = GlobalResonanceRules.new()
	run.resonance_rules.echo_initial_chance = 1.0
	run.resonance_rules.echo_repeat_delay = 0.5
	_fixture.add_child(run)
	run.global_resonances.select(GlobalResonanceRules.Kind.HASTE)
	run.global_resonances.select(GlobalResonanceRules.Kind.ECHO)
	var player := run.get_node("World/Player") as PlayerController
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var attacks := run.get_node("World/Attacks") as Node3D
	var target := _add_health(500.0)
	_add_hurtbox(target, player.global_position + Vector3(0, 0, 2.0), ENEMY_HURTBOX_LAYER)
	orbit.level = 20
	await create_timer(0.14).timeout
	var group := attacks.get_child(0) as OrbitingBladeGroup if attacks.get_child_count() else null
	_expect(group != null and group.get_child_count() == 4 and target.current_health == 409.0
		and orbit.attack_cooldown.is_stopped(),
		"level 20 applies four blades and 91 damage before the cooldown starts")
	if group == null:
		return true
	await create_timer(0.5).timeout
	_expect(is_instance_valid(group) and attacks.get_child_count() == 2
		and orbit.attack_cooldown.is_stopped() and orbit.original_activations == 1,
		"Echo overlaps the original without consuming a cooldown or creating a new original")
	await create_timer(2.48).timeout
	_expect(not is_instance_valid(group) and attacks.get_child_count() == 1
		and is_equal_approx(orbit.attack_cooldown.wait_time, 5.0 / 1.20),
		"the fixed three-second original starts the Haste-adjusted cooldown while Echo stays active")
	var time_left := orbit.attack_cooldown.time_left
	await create_timer(0.55).timeout
	_expect(attacks.get_child_count() == 0 and orbit.original_activations == 1
		and orbit.attack_cooldown.time_left < time_left - 0.30,
		"Echo expires independently without resetting or extending the cooldown")
	return true


func _test_global_resonances() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	run.resonance_rules = GlobalResonanceRules.new()
	run.resonance_rules.acquisition_limit = 3
	run.resonance_rules.echo_initial_chance = 1.0
	_fixture.add_child(run)
	run.set_physics_process(false)
	var build := run.global_resonances
	var kind := GlobalResonanceRules.Kind
	_expect(is_equal_approx(GlobalResonanceRules.new().echo_chance(10), 0.65)
		and is_equal_approx(run.resonance_rules.power_multiplier(10), 2.4),
		"Echo and Power meet the level-ten targets")
	build.select(kind.POWER)
	build.select(kind.EXPANSION)
	build.select(kind.ECHO)
	_expect(not build.select(kind.HASTE) and build.acquired_count() == 3,
		"an optional acquisition limit allows only owned Resonance upgrades once full")
	var player := run.get_node("World/Player") as PlayerController
	var slash := player.slash_skill
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var attacks := run.get_node("World/Attacks") as Node3D
	slash.level = 2
	for index in range(2):
		slash.activate(attacks, player.global_position, Vector3.FORWARD)
		slash.attack_cooldown.stop()
	var wave := slash.activate(attacks, player.global_position, Vector3.FORWARD) as SlashAttack
	orbit.level = 1
	var near_target := _add_health(100.0)
	var opposite_target := _add_health(100.0)
	_add_hurtbox(near_target, player.global_position + Vector3.BACK, ENEMY_HURTBOX_LAYER)
	_add_hurtbox(opposite_target, player.global_position + Vector3.RIGHT, ENEMY_HURTBOX_LAYER)
	var orbit_group := orbit.activate(attacks, player.global_position, Vector3.ZERO) as OrbitingBladeGroup
	_expect(wave != null and wave.damage == 28.5 and wave.get_meta(&"empowered")
		and is_equal_approx(wave.outer_radius, 1.24 * 1.02 * 1.25)
		and is_equal_approx(wave.max_travel_distance, 1.44 * 1.03 * 1.25) and slash.original_activations == 3,
		"Power multiplies the flat damage and Expansion multiplies the level-adjusted Slash area and range")
	_expect(orbit_group != null and orbit.original_activations == 1 and orbit_group._damage == 15.0
		and is_equal_approx(orbit_group._radius, 2.5),
		"newly acquired Orbiting Blade inherits Expansion and keeps its own Power counter")
	if orbit_group != null:
		var visual := orbit_group.get_child(0).get_node("Visuals")
		_expect(visual.get_node("Vortex").mesh == null
			and is_equal_approx(visual.get_node("Trail").get_instance_shader_parameter(&"trail_span"), 0.42),
			"a single blade uses a short wake without extra ribbons")
	await _settle_overlaps()
	_expect(near_target.current_health == 85.0 and opposite_target.current_health == 100.0,
		"expanded radial strip damages inside the orbit without becoming an aura")
	await create_timer(0.16).timeout
	var echo_count := 0
	var empowered_echo := false
	var echoed_group: OrbitingBladeGroup
	for attack in attacks.get_children():
		if attack.get_meta(&"echoed", false):
			echo_count += 1
			if attack is SlashAttack and attack.damage == 28.5:
				empowered_echo = attack.global_basis.z.is_equal_approx(Vector3.FORWARD) \
					and is_equal_approx(attack.max_travel_distance, wave.max_travel_distance)
			if attack is OrbitingBladeGroup:
				echoed_group = attack
	_expect(echo_count == 4 and empowered_echo and echoed_group != null and echoed_group != orbit_group
		and slash.original_activations == 3 and orbit.original_activations == 1,
		"each original rolls one independent Echo with inherited stats and no extra Power count")
	var haste := GlobalResonances.new(GlobalResonanceRules.new())
	haste.select(kind.HASTE)
	slash.global_resonances = haste
	slash.attack_cooldown.stop()
	slash.activate(attacks, player.global_position, Vector3.BACK)
	_expect(is_equal_approx(slash.attack_cooldown.wait_time, 1.0 / (0.765 * 1.20))
		and orbit.attack_cooldown.is_stopped(),
		"Haste reduces the activation-based Slash cooldown while Orbiting Blade is still active")
	return true


func _test_global_resonance_rewards() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	_fixture.add_child(run)
	var enemy := Node3D.new()
	_fixture.add_child(enemy)
	run._on_enemy_defeated(enemy, 0, 1.0)
	await _settle_overlaps()
	_expect(paused and run._pending_resonance_rewards == 1 and run._resonance_choices.size() == 3,
		"guaranteed Resonance drop uses the same menu with three distinct offers")
	run._on_aether_absorbed(9)
	run._reward_buttons[0].pressed.emit()
	_expect(paused and run.global_resonances.acquired_count() == 1
		and run.progression.pending_rewards == 1 and run._resonance_choices.is_empty(),
		"Resonance selection preserves the pending character reward")
	run._reward_buttons[0].pressed.emit()
	_expect(not paused and run.progression.pending_rewards == 0, "the shared menu resumes after both rewards")
	run.request_restart()
	await _settle_overlaps()
	_expect(run.global_resonances.acquired_count() == 0 and run._pending_resonance_rewards == 0,
		"restart clears the global build and pending orb rewards")
	return true


func _test_maximum_resonance_build() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	run.set_physics_process(false)
	var build := run.global_resonances
	var rules := build.rules
	var kinds := [GlobalResonanceRules.Kind.POWER, GlobalResonanceRules.Kind.EXPANSION,
		GlobalResonanceRules.Kind.HASTE, GlobalResonanceRules.Kind.ECHO]
	for kind in kinds:
		build.select(kind)
	for upgrade in range(99):
		build.select(kinds[0])
	_expect(build.acquired_count() == 4 and build.level_of(kinds[0]) == 100
		and build.level_of(kinds[1]) == 1 and not build.select(kinds[0]),
		"unlimited acquisition allows all four Resonances and caps their levels independently")
	for kind in kinds.slice(1):
		for upgrade in range(99):
			build.select(kind)
	_expect(build.valid_choices().is_empty() and build.level_of(kinds[3]) == 100,
		"every Resonance can reach level 100 in the same run")
	_expect(is_equal_approx(rules.power_multiplier(100), 11.4)
		and is_equal_approx(rules.expansion_multiplier(100), 11.15)
		and is_equal_approx(rules.haste_multiplier(100), 11.1)
		and is_equal_approx(rules.echo_chance(55), 0.825)
		and rules.echo_chance(100) == 1.0 and rules.echo_chance(120) == 1.0,
		"max-level scaling and the late Echo interpolation match the experimental targets")
	run._on_resonance_absorbed(1)
	await _settle_overlaps()
	_expect(not paused and not run._reward_menu.visible and run._pending_resonance_rewards == 0,
		"a fully leveled build clears an exhausted orb reward without pausing")

	var player := run.get_node("World/Player") as PlayerController
	var slash := player.slash_skill
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var attacks := run.get_node("World/Attacks") as Node3D
	slash.level = 50
	orbit.level = 50
	slash.original_activations = 2
	orbit.original_activations = 2
	var wave := slash.activate(attacks, player.global_position, Vector3.FORWARD) as SlashAttack
	var group := orbit.activate(attacks, player.global_position, Vector3.ZERO) as OrbitingBladeGroup
	if wave == null or group == null:
		return false
	var mesh := (wave.get_node("Visuals/SlashMesh") as MeshInstance3D).mesh as PlaneMesh
	var blade := group.get_child(group.get_child_count() - 1) as HitboxComponent
	var radial := blade.get_node("CollisionShape3D") as CollisionShape3D
	var box := radial.shape as BoxShape3D
	var energy_sword := blade.get_node("Visuals/Sword") as MeshInstance3D
	var vortex := blade.get_node("Visuals/Vortex") as MeshInstance3D
	_expect(is_equal_approx(wave.damage, 259.0 * 11.4)
		and is_equal_approx(wave.max_travel_distance, 1.44 * 2.47 * 11.15)
		and is_equal_approx(mesh.size.x, wave.outer_radius * 2.0)
		and is_equal_approx(slash.attack_cooldown.wait_time, 1.0 / (1.485 * 11.1)),
		"Power, Expansion and Haste apply together to the real Slash without losing visual coverage")
	_expect(group.get_child_count() == 10 and is_equal_approx(group._damage, 211.0 * 11.4)
		and is_equal_approx(group._remaining, 3.0) and orbit.attack_cooldown.is_stopped()
		and is_equal_approx(group._radius + radial.position.z - box.size.z * 0.5, 0.0)
		and is_equal_approx(group._radius + radial.position.z + box.size.z * 0.5, 2.0 * 11.15 + 0.585)
		and is_equal_approx(box.size.x, 0.19 * 11.15)
		and energy_sword.position.is_equal_approx(radial.position)
		and is_equal_approx(energy_sword.scale.z, box.size.z)
		and is_equal_approx(energy_sword.scale.x, box.size.x)
		and energy_sword.get_instance_shader_parameter(&"energy_color") == Color("#ffc468"),
		"max Expansion aligns the empowered sword with the inner sweep and preserves its outer edge and timing")
	_expect(vortex.mesh != null and vortex.get_instance_shader_parameter(&"ribbon_count") == 3.0
		and is_equal_approx(absf(vortex.scale.x), group._radius + 0.585)
		and is_zero_approx(vortex.get_instance_shader_parameter(&"inner_ratio")),
		"advanced blades share a three-ribbon vortex bounded by the resolved sweep")
	var previous_radius := 0.0
	var ordered := true
	for child in group.get_children():
		var layer := child as HitboxComponent
		var layer_radius := layer.position.slide(Vector3.UP).length()
		var collider := layer.get_node("CollisionShape3D") as CollisionShape3D
		var layer_box := collider.shape as BoxShape3D
		ordered = ordered and layer_radius > previous_radius and (
			is_equal_approx(layer_radius + collider.position.z - layer_box.size.z * 0.5, 0.0)
			and layer_radius + collider.position.z + layer_box.size.z * 0.5 <= group._radius + 0.586)
		previous_radius = layer_radius
	_expect(ordered and is_equal_approx(group.get_child(0).position.slide(Vector3.UP).length(), group._radius * 0.5)
		and is_equal_approx(previous_radius, group._radius),
		"ten distinct expanded layers each sweep inward and none exceeds the preserved outer boundary")
	paused = true
	await create_timer(0.2).timeout
	_expect(attacks.get_child_count() == 2, "pending high-level Echo activations freeze during pause")
	paused = false
	await create_timer(0.3).timeout
	var echoed_wave: SlashAttack
	var echoed_orbit: OrbitingBladeGroup
	for attack in attacks.get_children():
		if attack.get_meta(&"echoed", false):
			if attack is SlashAttack:
				echoed_wave = attack
			elif attack is OrbitingBladeGroup:
				echoed_orbit = attack
	_expect(attacks.get_child_count() == 4 and echoed_wave != null and echoed_orbit != null
		and is_equal_approx(echoed_wave.damage, wave.damage)
		and is_equal_approx(echoed_wave.max_travel_distance, wave.max_travel_distance)
		and echoed_orbit.get_child_count() == 10 and is_equal_approx(echoed_orbit._damage, group._damage)
		and absf(angle_difference(group.outer_angle(), echoed_orbit.outer_angle())) > 0.3
		and slash.original_activations == 3 and orbit.original_activations == 3,
		"guaranteed Echo duplicates both empowered attacks once without incrementing Power")
	slash.activate(attacks, player.global_position, Vector3.BACK)
	var health := player.get_node("HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	await create_timer(0.2).timeout
	_expect(attacks.get_child_count() == 0 and slash._echo_timers.is_empty(),
		"death clears the large live attacks and cancels pending Echo")
	run.request_restart()
	await _settle_overlaps()
	_expect(not is_instance_valid(attacks) and run.global_resonances.acquired_count() == 0,
		"restart clears the max-level build and old attack ownership")
	return true


func _test_reaping_axes_travel() -> bool:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	_fixture.add_child(player)
	player.set_physics_process(false)
	var skill := player.get_node("ReapingAxes") as SkillRuntime
	skill.level = 1
	var first := _add_health(100.0)
	var second := _add_health(100.0)
	_add_hurtbox(first, Vector3.BACK * 1.25, ENEMY_HURTBOX_LAYER)
	_add_hurtbox(second, Vector3.BACK * 3.0, ENEMY_HURTBOX_LAYER)
	var axe := skill.activate(_fixture, player.global_position, Vector3.BACK) as ReapingAxe
	if axe == null:
		return false
	var hits: Array[ReapingAxe.Phase] = []
	axe.hitbox.damage_applied.connect(func(_target: HurtboxComponent, _amount: float) -> void:
		hits.append(axe.phase))
	await create_timer(0.37).timeout
	_expect(first.current_health == 70.0 and second.current_health == 70.0
		and axe.phase == ReapingAxe.Phase.OUTBOUND,
		"one axe pierces both enemies and hits each only once outbound")
	await create_timer(0.25).timeout
	_expect(first.current_health == 40.0 and second.current_health == 40.0
		and hits == [ReapingAxe.Phase.OUTBOUND, ReapingAxe.Phase.OUTBOUND,
			ReapingAxe.Phase.RETURNING, ReapingAxe.Phase.RETURNING],
		"the returning axe hits both targets once again and emits one valid event per hit")
	player.global_position = Vector3.RIGHT * 4.0
	await create_timer(0.10).timeout
	_expect(is_instance_valid(axe) and axe.global_position.x > 0.5
		and not skill.attack_cooldown.is_stopped(), "the returning axe follows the moved player")
	await create_timer(0.45).timeout
	_expect(not is_instance_valid(axe), "the axe despawns when it catches the player")
	var tuning := skill.definition.duplicate() as ReapingAxesDefinition
	tuning.lifetime_limit = 0.15
	skill.definition = tuning
	skill.attack_cooldown.stop()
	var limited := skill.activate(_fixture, player.global_position, Vector3.BACK) as ReapingAxe
	await create_timer(0.22).timeout
	_expect(not is_instance_valid(limited), "the lifetime guard expires an uncaught axe")
	return true


func _test_reaping_axes_activation() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	run.enemy_archetypes = [EnemyArchetype.new(SurvivalRun.SKELETON)]
	_fixture.add_child(run)
	var player := run.get_node("World/Player") as PlayerController
	var skill := player.get_node("ReapingAxes") as SkillRuntime
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	var attacks := run.get_node("World/Attacks") as Node3D
	run._on_aether_absorbed(9)
	await _settle_overlaps()
	var index := run._reward_choices.find(skill)
	_expect(index >= 0 and run._reward_buttons[index].text.contains("Outbound range"),
		"Reaping Axes is offered through character level-up with its resolved capabilities")
	if index < 0:
		return false
	run._reward_buttons[index].pressed.emit()
	await _settle_overlaps()
	_expect(skill.level == 1 and skill.can_activate() and skill.original_activations == 0,
		"the acquired automatic skill waits without spending cooldown when no target exists")
	skill.level = 50
	orbit.level = 1
	var actual := skill.resolved_stats()
	_expect(actual[SkillDefinition.Stat.DAMAGE] == 520.0 and actual[SkillDefinition.Stat.PROJECTILE_COUNT] == 6.0
		and actual[SkillDefinition.Stat.OUTBOUND_RANGE] == 16.25 and actual[SkillDefinition.Stat.OUTBOUND_SPEED] == 22.25
		and actual[SkillDefinition.Stat.RETURN_SPEED] == 24.25 and actual[SkillDefinition.Stat.COOLDOWN] == 2.5,
		"level 50 resolves the approved flat bonuses and axe milestones")
	for kind in range(run.resonance_rules.catalog().size()):
		for upgrade in range(100):
			run.global_resonances.select(kind)
	skill.original_activations = 2
	run._spawn_enemy()
	run._spawn_enemy()
	var enemies := run.get_node("World/Enemies")
	var far := enemies.get_child(0) as SkeletonMinion
	var near := enemies.get_child(1) as SkeletonMinion
	far.set_physics_process(false)
	near.set_physics_process(false)
	far.health_component.current_health = 100000.0
	near.health_component.current_health = 100000.0
	far.global_position = Vector3.RIGHT * 7.0
	near.global_position = Vector3.BACK * 4.0
	player.slash_skill.activate(attacks, player.global_position, Vector3.LEFT)
	await _settle_overlaps()
	var axes := attacks.get_children().filter(func(node: Node) -> bool: return node is ReapingAxe)
	_expect(axes.size() == 6 and axes[0].heading.dot(Vector3.BACK) > 0.9
		and axes[-1].heading.dot(Vector3.BACK) > 0.9 and not axes[0].heading.is_equal_approx(axes[-1].heading)
		and is_equal_approx(axes[0].hitbox.damage, 520.0 * 11.4)
		and is_equal_approx(axes[0].size_factor, 11.15)
		and is_equal_approx(skill.attack_cooldown.wait_time, 2.5 / 11.1),
		"the nearest target centers an empowered fan with Expansion and Haste applied")
	if axes.size() != 6:
		return false
	var original_heading: Vector3 = axes[0].heading
	near.global_position = Vector3.FORWARD * 10.0
	paused = true
	var position_before: Vector3 = axes[0].global_position
	await create_timer(0.18).timeout
	_expect(axes[0].global_position == position_before and skill.original_activations == 3,
		"pause stops axe movement and pending activations")
	paused = false
	await create_timer(0.14).timeout
	var echoes := attacks.get_children().filter(func(node: Node) -> bool:
		return node is ReapingAxe and node.get_meta(&"echoed", false))
	_expect(echoes.size() == 6 and echoes[0].heading.is_equal_approx(original_heading)
		and is_equal_approx(echoes[0].hitbox.damage, axes[0].hitbox.damage) and skill.original_activations == 3,
		"Echo repeats the complete fan and captured heading without changing Power count")
	await create_timer(0.18).timeout
	_expect(skill.original_activations > 3 and is_instance_valid(axes[0])
		and player.slash_skill.original_activations == 1 and orbit.original_activations == 1,
		"all three skills operate independently and axes relaunch before old axes return")
	var health := player.get_node("HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	await _settle_overlaps()
	_expect(attacks.get_child_count() == 0 and skill._echo_timers.is_empty(),
		"death clears every axe and cancels pending Echo repeats")
	run.request_restart()
	await _settle_overlaps()
	var fresh := run.get_node("World/Player/ReapingAxes") as SkillRuntime
	_expect(fresh.level == 0 and fresh.original_activations == 0 and not is_instance_valid(attacks),
		"restart clears axe acquisition, activations and attack ownership")
	return true


func _test_build_overview() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.spawn_interval = 30.0
	_fixture.add_child(run)
	var overview := run._interface
	var player := run.get_node("World/Player") as PlayerController
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	run.global_resonances.select(GlobalResonanceRules.Kind.HASTE)
	var before := run.survival_time
	overview._input(tab)
	await _settle_overlaps()
	_expect(paused and overview.visible and run.survival_time == before,
		"Tab opens the overview and freezes active run time")
	_expect(overview._sections.size() == 3 and overview.skill_icons.size() == 1
		and is_equal_approx(player.slash_skill.resolved_stats()[SkillDefinition.Stat.COOLDOWN], (1.0 / 0.75) / 1.20),
		"overview has three sections, one acquired icon and access to resolved Haste cooldown")
	var skill_labels := PackedStringArray()
	for node in overview._sections[1].find_children("*", "Label", true, false):
		skill_labels.append((node as Label).text)
	_expect("1.11 s  (1.33 s before Resonances)" in skill_labels and "1.24 m" in skill_labels
		and "1.44 m" in skill_labels,
		"the skill tab shows the effective cooldown and resolved Slash geometry and travel")
	overview._input(tab)
	_expect(not paused and not overview.visible, "Tab closes the overview and resumes the run")
	overview._input(tab)
	run._on_aether_absorbed(9)
	run._on_resonance_absorbed(1)
	await _settle_overlaps()
	_expect(overview.visible and not run._reward_menu.visible, "pending rewards wait for the overview to close")
	overview._input(escape)
	_expect(paused and not overview.visible and run._reward_menu.visible
		and not run._resonance_choices.is_empty(), "Escape transfers pause to the Resonance reward")
	overview._input(tab)
	overview._input(escape)
	_expect(paused and run._reward_menu.visible and not overview.visible,
		"the overview shortcut cannot close or unpause a reward")
	run._reward_buttons[0].pressed.emit()
	_expect(paused and run._reward_menu.visible and run._resonance_choices.is_empty(),
		"the shared reward queue keeps the skill reward after the Resonance choice")
	run._reward_buttons[0].pressed.emit()
	overview._input(tab)
	var health := run.get_node("World/Player/HealthComponent") as HealthComponent
	health.take_damage(health.max_health)
	overview._input(tab)
	_expect(not paused and run._summary.visible and not overview.visible,
		"death closes the overview and blocks reopening over the summary")
	return true


func _test_resonance_limits() -> bool:
	var rules := SlashResonanceRules.new()
	rules.power.maximum_level = 2
	var build := SlashResonances.new(rules)
	var power := SlashResonanceRules.Kind.POWER
	var expansion := SlashResonanceRules.Kind.EXPANSION
	var haste := SlashResonanceRules.Kind.HASTE
	var echo := SlashResonanceRules.Kind.ECHO
	_expect(build.select(power) and build.select(power) and not build.select(power)
		and is_equal_approx(build.damage_factor(), 1.5), "Power upgrades one slot and respects its configured cap")
	_expect(build.select(expansion) and build.select(haste) and not build.select(echo)
		and build.valid_choices() == [expansion, haste], "full slots offer only acquired, uncapped upgrades")
	var echo_build := SlashResonances.new(rules)
	for level in range(1, 11):
		echo_build.select(echo)
		if level == 1:
			_expect(echo_build.wave_count() == 2 and is_equal_approx(echo_build.damage_factor(), 0.55)
				and is_equal_approx(echo_build.frequency_factor(), 1.10), "Echo starts with two waves and 45 percent penalty")
		elif level == 5:
			_expect(echo_build.wave_count() == 2 and is_equal_approx(echo_build.damage_factor(), 0.75)
				and is_equal_approx(echo_build.frequency_factor(), 1.30), "Echo improves stats at level five without adding waves")
	_expect(echo_build.wave_count() == 2 and is_equal_approx(echo_build.damage_factor(), 1.0)
		and is_equal_approx(echo_build.frequency_factor(), 1.55) and not echo_build.select(echo),
		"Echo caps at ten with two waves and zero penalty")
	var haste_build := SlashResonances.new(rules)
	haste_build.select(echo)
	haste_build.select(haste)
	_expect(is_equal_approx(haste_build.frequency_factor(), 1.25), "Haste adds to Echo's attack frequency")
	return true


func _test_independent_skill_runtimes() -> bool:
	var rules := SlashResonanceRules.new()
	var first := SWORD_SCENE.instantiate() as SkillRuntime
	var second := SWORD_SCENE.instantiate() as SkillRuntime
	second.definition = first.definition
	first.resonances = SlashResonances.new(rules)
	second.resonances = SlashResonances.new(rules)
	_fixture.add_child(first)
	_fixture.add_child(second)
	var power := SlashResonanceRules.Kind.POWER
	first.resonances.select(power)
	first.resonances.select(power)
	_expect(first.resonances.level_of(power) == 2 and second.resonances.level_of(power) == 0
		and first.definition == second.definition and rules.power.maximum_level == 10,
		"two skills share definitions while keeping separate acquired levels")
	var first_wave := first.activate(_fixture, Vector3.ZERO, Vector3.BACK) as SlashAttack
	_expect(first_wave != null and is_equal_approx(first_wave.damage, 21.0)
		and second.attack_cooldown.is_stopped(), "first skill does not start the second cooldown")
	second.definition = first.definition.duplicate() as SkillDefinition
	second.definition.damage = 8.0
	second.definition.cooldown = 0.45
	var second_wave := second.activate(_fixture, Vector3.ZERO, Vector3.RIGHT) as SlashAttack
	_expect(second_wave != null and is_equal_approx(second_wave.damage, 8.0)
		and is_equal_approx(second.attack_cooldown.wait_time, 0.45)
		and is_equal_approx(first.attack_cooldown.wait_time, 1.0 / 0.75),
		"each skill can activate with its own damage and cooldown configuration")
	_expect(first.activate(_fixture, Vector3.ZERO, Vector3.BACK) == null
		and second.activate(_fixture, Vector3.ZERO, Vector3.RIGHT) == null,
		"both runtimes enforce their own readiness")
	return true


func _test_resonant_slash() -> bool:
	var rules := SlashResonanceRules.new()
	var build := SlashResonances.new(rules)
	build.select(SlashResonanceRules.Kind.POWER)
	build.select(SlashResonanceRules.Kind.EXPANSION)
	build.select(SlashResonanceRules.Kind.ECHO)
	var sword := SWORD_SCENE.instantiate() as SkillRuntime
	sword.resonances = build
	_fixture.add_child(sword)
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var waves: Array[SlashAttack] = []
	var target := _add_health(40.0)
	_add_hurtbox(target, Vector3.BACK * 1.2, ENEMY_HURTBOX_LAYER)
	attacks.child_entered_tree.connect(func(child: Node) -> void:
		if child is SlashAttack:
			waves.append(child)
	)
	var slash := sword.activate(attacks, Vector3.ZERO, Vector3.BACK) as SlashAttack
	_expect(slash != null and is_equal_approx(sword.attack_cooldown.wait_time, (1.0 / 0.75) / 1.10),
		"Echo's frequency bonus applies to the revised base cooldown")
	_expect(waves.size() == 1 and slash.global_basis.z.is_equal_approx(Vector3.BACK),
		"Echo emits only the first wave at the captured heading immediately")
	var mesh := (slash.get_node("Visuals/SlashMesh") as MeshInstance3D).mesh as PlaneMesh
	_expect(is_equal_approx(slash.outer_radius, 1.24 * 1.15)
		and is_equal_approx(mesh.size.x, slash.outer_radius * 2.0)
		and is_equal_approx(slash.hit_height, 1.44 * 1.15),
		"Expansion scales the attack dimensions and matching visual")
	var wave_damage := 14.0 * 1.25 * 0.55
	_expect(is_equal_approx(slash.damage, wave_damage), "Power and Echo set per-wave damage")
	sword.queue_free()
	for tick in range(5):
		await physics_frame
	_expect(waves.size() == 1, "Echo does not repeat before the configured delay")
	for tick in range(5):
		await physics_frame
	_expect(waves.size() == 2 and waves[1].global_basis.z.is_equal_approx(Vector3.BACK)
		and is_equal_approx(waves[1].damage, wave_damage)
		and is_equal_approx(waves[1].outer_radius, slash.outer_radius),
		"the delayed wave retains heading and effective stats after weapon removal")
	await create_timer(0.40).timeout
	_expect(is_equal_approx(target.current_health, 40.0 - 2.0 * wave_damage),
		"each sequential wave independently damages the same target once")
	return true


func _test_echo_fast_attacks() -> bool:
	var rules := SlashResonanceRules.new()
	var build := SlashResonances.new(rules)
	build.select(SlashResonanceRules.Kind.ECHO)
	build.select(SlashResonanceRules.Kind.HASTE)
	var sword := SWORD_SCENE.instantiate() as SkillRuntime
	sword.definition = sword.definition.duplicate() as SkillDefinition
	sword.definition.cooldown = 0.05
	sword.resonances = build
	_fixture.add_child(sword)
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var headings: Array[Vector3] = []
	attacks.child_entered_tree.connect(func(child: Node) -> void:
		if child is SlashAttack:
			headings.append(child.global_basis.z)
	)
	sword.activate(attacks, Vector3.ZERO, Vector3.BACK)
	await create_timer(0.065).timeout
	sword.activate(attacks, Vector3.ZERO, Vector3.RIGHT)
	_expect(headings.size() == 2, "a fast second attack can start before the first Echo repeats")
	await create_timer(0.23).timeout
	_expect(headings.size() == 4 and headings[0].is_equal_approx(Vector3.BACK)
		and headings[1].is_equal_approx(Vector3.RIGHT) and headings[2].is_equal_approx(Vector3.BACK)
		and headings[3].is_equal_approx(Vector3.RIGHT), "accepted attacks retain both repeats and their own aim without queuing inputs")
	sword.activate(attacks, Vector3.ZERO, Vector3.BACK)
	attacks.queue_free()
	await create_timer(0.20).timeout
	_expect(not is_instance_valid(attacks) and headings.size() == 5,
		"attack container cleanup cancels a repeat that was still pending")
	return true


func _test_exhausted_skill_rewards() -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.equipped_skill_limit = 1
	_fixture.add_child(run)
	var player := run.get_node("World/Player") as PlayerController
	_expect(run._eligible_skills() == [player.slash_skill], "a full loadout still permits upgrades")
	player.slash_skill.level = player.slash_skill.definition.maximum_level
	run._on_aether_absorbed(35)
	await _settle_overlaps()
	_expect(not paused and not run._reward_menu.visible and run.progression.level == 4
		and run.progression.pending_rewards == 0,
		"full loadout and capped skills allow character levels without an empty modal")
	return true

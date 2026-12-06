extends SceneTree

const HEALTH_SCENE := preload("res://components/health/HealthComponent.tscn")
const HURTBOX_SCENE := preload("res://components/hurtbox/hurtbox_component.tscn")
const HITBOX_SCENE := preload("res://components/hitbox/HitboxComponent.tscn")
const SWORD_SCENE := preload("res://weapons/melee/Sword.tscn")
const PLAYER_SCENE := preload("res://actors/player/Player.tscn")
const COMBAT_SCENE := preload("res://tests/combat_test.tscn")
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
		_test_slash_wave,
		_test_presentation_parity,
		_test_death_with_paused_presentation,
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
	var sword := SWORD_SCENE.instantiate() as Sword
	sword.damage = 7.0
	_fixture.add_child(sword)
	var surviving := _add_health(20.0)
	var lethal := _add_health(6.0)
	_add_hurtbox(surviving, Vector3(-0.6, 0.0, 1.25), ENEMY_HURTBOX_LAYER)
	_add_hurtbox(lethal, Vector3(0.6, 0.0, 1.25), ENEMY_HURTBOX_LAYER)
	await _settle_overlaps()
	var slash := sword.attack(_fixture, Vector3.ZERO, Vector3.BACK)
	_expect(slash != null and slash.get_parent() == _fixture,
		"Sword.attack works without a current scene and uses its explicit parent")
	_expect(slash != null and slash.global_transform.is_equal_approx(Transform3D.IDENTITY),
		"identity attack parent preserves the requested world pose")
	_expect(surviving.current_health == 20.0 and lethal.current_health == 6.0,
		"sword does not damage targets before a physics overlap")
	await _settle_overlaps()
	_expect(surviving.current_health == 13.0, "slash applies configured sword damage via overlap")
	_expect(lethal.current_health == 0.0 and lethal.is_dead(), "the same slash can kill a target")
	return true


func _test_transformed_attack_parent() -> bool:
	var attacks := Node3D.new()
	attacks.transform = Transform3D(
		Basis.from_euler(Vector3(0.2, -0.7, 0.1)).scaled(Vector3(2.0, 1.5, 0.5)),
		Vector3(18.0, -3.0, 9.0)
	)
	_fixture.add_child(attacks)
	var sword := SWORD_SCENE.instantiate() as Sword
	_fixture.add_child(sword)
	var origin := Vector3(3.0, 0.0, -5.0)
	var world_pose := Transform3D(Basis(Vector3.UP, PI / 2.0), origin)
	var target := _add_health(20.0)
	_add_hurtbox(target, origin + Vector3.RIGHT * 1.25, ENEMY_HURTBOX_LAYER)
	var behind := _add_health(20.0)
	_add_hurtbox(behind, origin + Vector3.LEFT * 1.25, ENEMY_HURTBOX_LAYER)
	_expect(sword.attack(null, origin, Vector3.RIGHT) == null, "absent attack parent rejects spawn")
	_expect(sword.attack(attacks, origin, Vector3.UP) == null, "vertical-only aim rejects spawn")

	var slash := sword.attack(attacks, origin, Vector3(3.0, 2.0, 0.0))
	_expect(slash != null and slash.get_parent() == attacks, "transformed parent owns the slash")
	if slash == null:
		return true
	_expect(slash.global_transform.is_equal_approx(world_pose),
		"translated, rotated, scaled parent preserves world origin, heading and size")
	_expect(sword.attack(attacks, origin, Vector3.RIGHT) == null,
		"successful attack starts the sword cooldown")
	sword.free()
	_expect(is_instance_valid(slash), "slash survives immediate removal of its spawning weapon")
	await _settle_overlaps()
	_expect(slash.global_position.x > origin.x + 0.15
		and is_equal_approx(slash.global_position.z, origin.z),
		"transformed attack parent preserves the slash's world-space travel direction")
	_expect(target.current_health == 10.0 and behind.current_health == 20.0,
		"independent slash damages only the target ahead at the requested world pose")
	await create_timer(0.35).timeout
	_expect(not is_instance_valid(slash), "independent slash expires on its own timer")
	return true


func _test_attack_owner_teardown() -> bool:
	var attacks := Node3D.new()
	_fixture.add_child(attacks)
	var sword := SWORD_SCENE.instantiate() as Sword
	_fixture.add_child(sword)
	var slash := sword.attack(attacks, Vector3.ZERO, Vector3.BACK)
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

	player.attack_with_sword(attacks)
	_expect(attacks.get_child_count() == 1, "player attacks without a visual rig or held model")
	if attacks.get_child_count() != 1:
		return true
	var slash := attacks.get_child(0) as SlashAttack
	slash.get_node("Visuals").free()
	await _settle_overlaps()
	_expect(target.current_health == 10.0, "slash still applies damage after its effect is removed")
	await create_timer(0.35).timeout
	_expect(not is_instance_valid(slash), "slash still expires after its effect is removed")
	return true


func _test_combat_scene_input() -> bool:
	var combat := COMBAT_SCENE.instantiate() as Node3D
	_fixture.add_child(combat)
	var attacks := combat.get_node("Attacks") as Node3D
	var event := InputEventAction.new()
	event.action = &"test_attack"
	event.pressed = true
	combat.call("_unhandled_input", event)
	_expect(attacks.get_child_count() == 1 and attacks.get_child(0) is SlashAttack,
		"combat scene routes its configured attack action to the run attack container")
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
	player.attack_with_sword(attacks)
	if attacks.get_child_count() != 1:
		_expect(false, "wave fixture spawns one slash")
		return true
	var slash := attacks.get_child(0) as SlashAttack
	var visual := slash.get_node("Visuals") as Node3D
	var max_travel := slash.travel_speed * slash.duration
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
	_expect(side.current_health == 10.0, "wide forward arc hits a target off the centerline")
	_expect(close.current_health == 10.0, "close target is hit across overlapping arc segments")
	_expect(ahead.current_health == 20.0, "target beyond the initial arc has not yet been hit")
	close_hurtbox.position = OUTSIDE
	await _settle_overlaps()
	_expect(not slash.hitbox.overlaps_area(close_hurtbox), "close target has left the moving arc")
	close_hurtbox.position = slash.global_position + Vector3.BACK
	await _settle_overlaps()
	_expect(slash.hitbox.overlaps_area(close_hurtbox), "close target re-enters the moving arc")
	_expect(close.current_health == 10.0, "re-entering the moving arc does not deal damage again")
	await create_timer(0.3).timeout
	_expect(ahead.current_health == 10.0, "moving arc reaches a target beyond its initial area")
	_expect(out_of_reach.current_health == 20.0, "target outside short melee reach remains unharmed")
	_expect(not is_instance_valid(slash), "moving slash expires automatically")
	_expect(final_positions.size() == 1
		and final_positions[0].is_equal_approx(Vector3.BACK * max_travel),
		"final position matches the configured lifetime and travel speed")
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
	player.sword.damage = 20.0
	player.attack_with_sword(attacks)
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

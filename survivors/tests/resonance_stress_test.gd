extends SceneTree

const RUN_SCENE := preload("res://run/survival_run.tscn")
const FIXTURE_HEALTH := 100000000.0
const SAMPLE_TICKS := 180


func _initialize() -> void:
	await process_frame
	print("Resonance stress CPU: ", OS.get_processor_name())
	for stage: Vector2i in [Vector2i(180, 30), Vector2i(420, 75), Vector2i(900, 150)]:
		if not await _measure(stage):
			quit(1)
			return
	quit()


func _measure(stage: Vector2i) -> bool:
	var run := RUN_SCENE.instantiate() as SurvivalRun
	run.active_enemy_limit = stage.y
	root.add_child(run)
	run.survival_time = stage.x
	run._rng.seed = 2026
	var player := run.get_node("World/Player") as PlayerController
	_preserve_health(player)
	var enemies := run.get_node("World/Enemies")
	for tick in range(1800):
		if enemies.get_child_count() >= stage.y:
			break
		await physics_frame
	if enemies.get_child_count() != stage.y:
		push_error("Horde did not reach %d enemies" % stage.y)
		return false
	for enemy in enemies.get_children():
		_preserve_health(enemy)

	var build := run.global_resonances
	for kind in range(build.rules.catalog().size()):
		for upgrade in range(100):
			build.select(kind)
	player.slash_skill.level = 50
	var orbit := player.get_node("OrbitingBlade") as SkillRuntime
	orbit.level = 50
	var attacks := run.get_node("World/Attacks") as Node3D
	for tick in range(360):
		player.slash_skill.activate(attacks, player.global_position, Vector3.BACK)
		await physics_frame

	var samples: Array[float] = []
	var peak_waves := 0
	var peak_groups := 0
	var peak_fireballs := 0
	var original_start := player.slash_skill.original_activations
	var previous := Time.get_ticks_usec()
	for tick in range(SAMPLE_TICKS):
		player.slash_skill.activate(attacks, player.global_position, Vector3.BACK)
		await physics_frame
		var now := Time.get_ticks_usec()
		samples.append((now - previous) / 1000.0)
		previous = now
		var waves := 0
		var groups := 0
		var fireballs := 0
		for attack in attacks.get_children():
			waves += int(attack is SlashAttack)
			groups += int(attack is OrbitingBladeGroup)
			fireballs += int(attack is EnemyFireball)
		peak_waves = maxi(peak_waves, waves)
		peak_groups = maxi(peak_groups, groups)
		peak_fireballs = maxi(peak_fireballs, fireballs)

	samples.sort()
	var originals := player.slash_skill.original_activations - original_start
	print("%d enemies · p95 %.2f ms · peak %.2f ms · %d Slash waves, %d orbital groups, %d fireballs · %.2f original Slash/s" % [
		enemies.get_child_count(), samples[ceili(samples.size() * 0.95) - 1], samples[-1],
		peak_waves, peak_groups, peak_fireballs, originals * 60.0 / SAMPLE_TICKS,
	])
	var held_population := enemies.get_child_count() == stage.y and peak_waves > 1 and peak_groups >= 2
	run.queue_free()
	await process_frame
	if not held_population:
		push_error("Stress fixture lost its steady horde or simultaneous attacks")
	return held_population


func _preserve_health(actor: Node) -> void:
	var health := actor.get_node("HealthComponent") as HealthComponent
	health.max_health = FIXTURE_HEALTH
	health.current_health = FIXTURE_HEALTH

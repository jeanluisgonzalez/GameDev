class_name SurvivalRun
extends Node3D

const WORLD := preload("res://run/run_world.tscn")
const SKELETON := preload("res://actors/enemies/skeleton_minion/SkeletonMinion.tscn")
const MAGE := preload("res://actors/enemies/skeleton_mage.tscn")
const AETHER_ORB := preload("res://run/aether/aether_orb.tscn")
const RESONANCE_ORB := preload("res://run/aether/resonance_orb.tscn")
const SPAWN_LIMIT := 19.0
const SPAWN_DIRECTIONS := 16

@export_range(0.1, 15.0, 0.1, "or_greater") var spawn_interval: float = 2.0
@export_range(2.0, 16.0, 0.5) var spawn_distance: float = 8.0
## Sorted (active seconds, spawn rate multiplier) pairs.
@export var spawn_rate_stages := PackedVector2Array([
	Vector2(0, 1), Vector2(60, 1.5), Vector2(120, 2), Vector2(180, 3),
	Vector2(300, 5), Vector2(420, 8), Vector2(600, 12), Vector2(900, 15),
])
@export_range(1, 1000, 1, "or_greater") var active_enemy_limit: int = 150
@export var enemy_archetypes: Array[EnemyArchetype] = [
	EnemyArchetype.new(SKELETON, 80.0), EnemyArchetype.new(MAGE, 20.0),
]
@export var level_curve: AetherLevelCurve
@export var resonance_rules: GlobalResonanceRules = GlobalResonanceRules.new()
@export_range(1, 3, 1) var equipped_skill_limit: int = 3

var survival_time: float = 0.0
var defeated: int = 0
var progression: AetherProgression
var global_resonances: GlobalResonances
var _pending_resonance_rewards: int
var _spawn_left: float
var _last_second: int = -1
var _running: bool = false
var _restart_pending: bool = false
var _owns_modal_pause := false
var _rng: RandomNumberGenerator

var _world: Node3D
var _player: PlayerController
var _health: HealthComponent
var _enemies: Node3D
var _attacks: Node3D
var _orbs: Node3D
var _level_pulse: Tween
var _pickup_pulse: Tween
var _skills: Array[SkillRuntime] = []
var _reward_choices: Array[SkillRuntime] = []
var _resonance_choices: Array[int] = []
var _reward_buttons: Array[Button] = []

@onready var _health_label: Label = $HUD/Stats/Readout/Health
@onready var _time_label: Label = $HUD/Stats/Readout/Time
@onready var _defeated_label: Label = $HUD/Stats/Readout/Defeated
@onready var _dash_label: Label = $HUD/Stats/Readout/Dash
@onready var _level_text: Label = $HUD/Leveling/Readout/Level
@onready var _aether_text: Label = $HUD/Leveling/Readout/Aether
@onready var _aether_bar: ProgressBar = $HUD/Leveling/Progress
@onready var _level_notice: Label = $HUD/Leveling/Notice
@onready var _summary: ColorRect = $HUD/Summary
@onready var _summary_result: Label = $HUD/Summary/Center/Card/Content/Result
@onready var _restart_button: Button = $HUD/Summary/Center/Card/Content/Restart
@onready var _reward_menu: ColorRect = $HUD/Rewards
@onready var _reward_content: VBoxContainer = $HUD/Rewards/Center/Card/Content
@onready var _reward_remaining: Label = $HUD/Rewards/Center/Card/Content/Remaining
@onready var _reward_title: Label = $HUD/Rewards/Center/Card/Content/Title
@onready var _interface := BuildInterface.new()


func _ready() -> void:
	_restart_button.pressed.connect(request_restart)
	$HUD.add_child(_interface)
	_interface.mount_hud(_health_label, $HUD/Stats/Readout/Skills)
	_interface.toggle_requested.connect(_toggle_build_overview)
	$HUD/Controls.hide()
	for index in range(3):
		var button := Button.new()
		button.custom_minimum_size = Vector2(320.0, 58.0)
		_reward_content.add_child(button)
		button.pressed.connect(_choose_reward.bind(index))
		_reward_buttons.append(button)
	_start_run()


func _exit_tree() -> void:
	if _owns_modal_pause:
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	if not _running:
		return
	_player.update_slash_hold(_attacks)
	for skill in _skills:
		if skill.automatic and skill.can_activate():
			var direction := _nearest_enemy_direction(_player.global_position) if skill.requires_aim else Vector3.ZERO
			skill.activate(_attacks, _player.global_position, direction)
	_update_spawning(delta)
	survival_time += delta
	_update_dash()
	_interface.update_cooldowns()
	var elapsed := int(survival_time)
	if elapsed != _last_second:
		_last_second = elapsed
		_time_label.text = "SURVIVED  %s" % _format_time(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if _reward_menu.visible or get_tree().paused:
		return
	if event.is_action_pressed(&"restart_run"):
		request_restart()
	elif _running and event.is_action_pressed(&"dash"):
		if _player.try_dash(get_viewport().get_mouse_position()):
			_update_dash()
	elif _running and event is InputEventMouseButton and event.is_action_pressed(&"sword_attack"):
		_player.start_slash_hold(_attacks, event.position)


func _nearest_enemy_direction(origin: Vector3) -> Vector3:
	var closest := INF
	var direction := Vector3.ZERO
	for child in _enemies.get_children():
		var enemy := child as SkeletonMinion
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health_component.is_dead():
			continue
		var offset := (enemy.global_position - origin).slide(Vector3.UP)
		var distance := offset.length_squared()
		if distance < closest and not offset.is_zero_approx():
			direction = offset
			closest = distance
	return direction.normalized()


func request_restart() -> void:
	if _restart_pending:
		return
	_restart_pending = true
	_running = false
	_start_run.call_deferred()


func _start_run() -> void:
	_interface.hide()
	_close_rewards()
	if is_instance_valid(_world):
		remove_child(_world)
		_world.queue_free()

	survival_time = 0.0
	defeated = 0
	progression = AetherProgression.new(level_curve)
	global_resonances = GlobalResonances.new(resonance_rules)
	_pending_resonance_rewards = 0
	progression.level_gained.connect(_on_level_gained)
	_spawn_left = maxf(spawn_interval, 0.1)
	_last_second = 0
	_rng = RandomNumberGenerator.new()
	_rng.randomize()

	_world = WORLD.instantiate() as Node3D
	add_child(_world)
	_player = _world.get_node("Player") as PlayerController
	_skills.clear()
	for child in _player.get_children():
		var skill := child as SkillRuntime
		if skill != null:
			skill.global_resonances = global_resonances
			_skills.append(skill)
	_health = _player.get_node("HealthComponent") as HealthComponent
	_enemies = _world.get_node("Enemies") as Node3D
	_attacks = _world.get_node("Attacks") as Node3D
	_orbs = _world.get_node("AetherOrbs") as Node3D
	_health.health_changed.connect(_update_health)
	_health.died.connect(_end_run)

	_summary.hide()
	_summary_result.text = ""
	_update_health(_health.current_health, _health.max_health)
	_time_label.text = "SURVIVED  00:00"
	_defeated_label.text = "DEFEATED  0"
	if _level_pulse != null:
		_level_pulse.kill()
	if _pickup_pulse != null:
		_pickup_pulse.kill()
	_aether_bar.modulate = Color.WHITE
	_aether_text.modulate = Color.WHITE
	_level_notice.modulate.a = 0.0
	_update_leveling()
	_interface.set_skills(_skills)
	_update_dash()
	_restart_pending = false
	_running = true


func _spawn_rate_at(active_seconds: float) -> float:
	for index in range(spawn_rate_stages.size() - 1, -1, -1):
		var stage := spawn_rate_stages[index]
		if active_seconds >= stage.x:
			return maxf(stage.y, 0.0)
	return 1.0


func _update_spawning(delta: float) -> void:
	# Count in base-rate seconds so crossing a stage preserves partial spawn progress.
	_spawn_left -= delta * _spawn_rate_at(survival_time)
	if _spawn_left > 0.0:
		return
	var interval := maxf(spawn_interval, 0.1)
	var due := 1 + floori(-_spawn_left / interval)
	_spawn_left += due * interval
	var available := active_enemy_limit - _enemies.get_child_count()
	for index in range(mini(due, available)):
		_spawn_enemy()


func _spawn_enemy() -> void:
	var start_angle := _rng.randf_range(0.0, TAU)
	for index in range(SPAWN_DIRECTIONS):
		var angle := start_angle + TAU * index / SPAWN_DIRECTIONS
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * spawn_distance
		var location := _player.global_position + offset
		if absf(location.x) > SPAWN_LIMIT or absf(location.z) > SPAWN_LIMIT:
			continue

		var scene := _pick_enemy_scene()
		if scene == null:
			return
		var instance := scene.instantiate()
		var enemy := instance as SkeletonMinion
		if enemy == null:
			instance.free()
			push_warning("Enemy archetype must use the skeleton combat lifecycle.")
			return
		enemy.position = _enemies.to_local(location)
		enemy.target = _player
		enemy.attack_parent = _attacks
		var health := enemy.get_node("HealthComponent") as HealthComponent
		health.died.connect(_on_enemy_defeated.bind(enemy, enemy.aether_reward, enemy.resonance_drop_chance),
			CONNECT_ONE_SHOT)
		_enemies.add_child(enemy)
		return


func _pick_enemy_scene() -> PackedScene:
	var total := 0.0
	var fallback: PackedScene
	for archetype in enemy_archetypes:
		if archetype != null and archetype.scene != null and archetype.spawn_weight > 0.0:
			total += archetype.spawn_weight
			fallback = archetype.scene
	if fallback == null:
		return null
	var roll := _rng.randf() * total
	for archetype in enemy_archetypes:
		if archetype != null and archetype.scene != null and archetype.spawn_weight > 0.0:
			roll -= archetype.spawn_weight
			if roll < 0.0:
				return archetype.scene
	return fallback


func _on_enemy_defeated(enemy: Node3D, reward: int, drop_chance: float = 0.0) -> void:
	if not _running:
		return
	defeated += 1
	_defeated_label.text = "DEFEATED  %d" % defeated
	if reward > 0:
		_spawn_drop(AETHER_ORB, enemy.global_position, reward, _on_aether_absorbed)
	if drop_chance > 0.0 and global_resonances.rng.randf() < drop_chance:
		_spawn_drop(RESONANCE_ORB, enemy.global_position, 1, _on_resonance_absorbed)


func _spawn_drop(scene: PackedScene, location: Vector3, reward: int, on_absorbed: Callable) -> void:
	var orb := scene.instantiate() as AetherOrb
	orb.amount = reward
	orb.player = _player
	orb.position = _orbs.to_local(location)
	orb.absorbed.connect(on_absorbed)
	_orbs.add_child(orb)


func _on_resonance_absorbed(_amount: int) -> void:
	if _running:
		_pending_resonance_rewards += 1
		_open_rewards_if_idle.call_deferred()


func _open_rewards_if_idle() -> void:
	if not _reward_menu.visible and not _interface.visible:
		_present_rewards()


func _on_aether_absorbed(amount: int) -> void:
	if not _running:
		return
	var had_pending := progression.pending_rewards > 0
	progression.absorb(amount)
	_update_leveling()
	if not had_pending and progression.pending_rewards > 0:
		_open_rewards_if_idle.call_deferred()
	if _pickup_pulse != null:
		_pickup_pulse.kill()
	_aether_text.modulate = Color(1.4, 1.35, 1.15)
	_pickup_pulse = create_tween()
	_pickup_pulse.tween_property(_aether_text, "modulate", Color.WHITE, 0.24)


func _update_leveling() -> void:
	var requirement := progression.next_requirement()
	_level_text.text = "LEVEL %d" % progression.level
	_aether_text.text = "%d / %d AETHER" % [progression.current_aether, requirement] if requirement > 0 else "MAX LEVEL"
	_aether_bar.max_value = maxi(1, requirement)
	_aether_bar.value = progression.current_aether if requirement > 0 else 1


func _present_rewards() -> void:
	if not _running or _interface.visible:
		return
	_resonance_choices.clear()
	if _pending_resonance_rewards > 0:
		_resonance_choices = global_resonances.valid_choices()
		if not _resonance_choices.is_empty():
			_present_resonance_rewards()
			return
		_pending_resonance_rewards = 0
	if progression.pending_rewards == 0:
		_close_rewards()
		return
	_reward_choices = _eligible_skills()
	if _reward_choices.is_empty():
		progression.pending_rewards = 0
		_close_rewards()
		return
	_reward_choices.shuffle()
	_reward_choices.resize(mini(_reward_choices.size(), _reward_buttons.size()))
	_reward_remaining.text = "%d pending" % progression.pending_rewards
	_reward_title.text = "Choose a skill reward"
	for index in range(_reward_buttons.size()):
		var button := _reward_buttons[index]
		button.visible = index < _reward_choices.size()
		if button.visible:
			var skill := _reward_choices[index]
			var next := skill.level + 1
			var change := "Acquire %s · Lv 1" % skill.definition.title if skill.level == 0 else (
				"%s · Lv %d → %d" % [skill.definition.title, skill.level, next])
			button.text = "%s\n%s" % [
				change, skill.definition.describe_transition(skill.level, next),
			]
	_reward_menu.show()
	_sync_modal_pause()
	_reward_buttons[0].grab_focus()


func _present_resonance_rewards() -> void:
	_reward_choices.clear()
	_resonance_choices.shuffle()
	_resonance_choices.resize(mini(_resonance_choices.size(), _reward_buttons.size()))
	_reward_title.text = "Choose a global Resonance"
	_reward_remaining.text = "%d pending · %s" % [
		_pending_resonance_rewards, global_resonances.describe_acquired_count(),
	]
	var catalog := resonance_rules.catalog()
	for index in range(_reward_buttons.size()):
		var button := _reward_buttons[index]
		button.visible = index < _resonance_choices.size()
		if button.visible:
			var kind := _resonance_choices[index]
			var level := global_resonances.level_of(kind)
			var heading := "Acquire %s · Lv 1" % catalog[kind].title if level == 0 else (
				"%s · Lv %d → %d" % [catalog[kind].title, level, level + 1])
			var preview := resonance_rules.describe(kind, level + 1)
			if level > 0:
				preview = "%s\nNext  %s" % [resonance_rules.describe(kind, level), preview]
			button.text = "%s\n%s" % [heading, preview]
	_reward_menu.show()
	_sync_modal_pause()
	_reward_buttons[0].grab_focus()


func _choose_reward(index: int) -> void:
	if not _running or not _reward_menu.visible or index < 0:
		return
	get_viewport().set_input_as_handled()
	if not _resonance_choices.is_empty():
		if index < _resonance_choices.size() and global_resonances.select(_resonance_choices[index]):
			_pending_resonance_rewards -= 1
			_present_rewards()
		return
	if index >= _reward_choices.size():
		return
	var skill := _reward_choices[index]
	if not _eligible_skills().has(skill) or not progression.consume_pending_reward():
		return
	skill.level += 1
	_interface.set_skills(_skills)
	_present_rewards()


func _close_rewards() -> void:
	_reward_menu.hide()
	_reward_choices.clear()
	_resonance_choices.clear()
	_sync_modal_pause()


func _toggle_build_overview() -> void:
	if _interface.visible:
		_interface.hide()
		_present_rewards()
		_sync_modal_pause()
	elif _running and not _reward_menu.visible and not get_tree().paused:
		_interface.open(_player, _health, progression, _skills, global_resonances,
			_format_time(int(survival_time)), defeated)
		_sync_modal_pause()


func _sync_modal_pause() -> void:
	var modal_open := _reward_menu.visible or _interface.visible
	if modal_open and not get_tree().paused:
		_owns_modal_pause = true
		get_tree().paused = true
	elif not modal_open and _owns_modal_pause:
		_owns_modal_pause = false
		get_tree().paused = false


func _eligible_skills() -> Array[SkillRuntime]:
	var equipped := 0
	for skill in _skills:
		if skill.level > 0:
			equipped += 1
	var eligible: Array[SkillRuntime] = []
	for skill in _skills:
		if skill.level < skill.definition.maximum_level and (skill.level > 0 or equipped < equipped_skill_limit):
			eligible.append(skill)
	return eligible


func _on_level_gained(_level: int) -> void:
	if _level_pulse != null:
		_level_pulse.kill()
	_aether_bar.modulate = Color(1.4, 1.45, 1.65)
	_level_notice.modulate.a = 1.0
	_level_pulse = create_tween().set_parallel()
	_level_pulse.tween_property(_aether_bar, "modulate", Color.WHITE, 0.45)
	_level_pulse.tween_property(_level_notice, "modulate:a", 0.0, 0.35).set_delay(0.55)


func _update_health(current: float, maximum: float) -> void:
	_health_label.text = "HEALTH  %d / %d" % [ceili(current), ceili(maximum)]
	_interface.update_health(current, maximum)


func _update_dash() -> void:
	var recharge := _player.dash_recharge_time()
	_dash_label.text = "DODGE  %.1f s" % (ceilf(recharge * 10.0) / 10.0) if recharge > 0.0 else "DODGE  READY"


func _end_run() -> void:
	if not _running:
		return
	_running = false
	_interface.hide()
	_close_rewards()
	for skill in _skills:
		skill.cancel_echoes()
	for attack in _attacks.get_children():
		attack.queue_free()
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_orbs.queue_free()
	_world.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	_summary_result.text = "Survived %s\nEnemies defeated  %d" % [_format_time(int(survival_time)), defeated]
	_summary.show()
	_restart_button.grab_focus()


func _format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d" % [seconds / 60, seconds % 60]

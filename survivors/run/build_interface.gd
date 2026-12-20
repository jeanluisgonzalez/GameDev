class_name BuildInterface
extends ColorRect

signal toggle_requested

const INK := Color("#10171f")
const PANEL := Color("#19232c")
const GOLD := Color("#d6b985")
const PALE := Color("#e6edf2")
const MUTED := Color("#a9bcc8")

var skill_icons: Dictionary[SkillRuntime, PanelContainer] = {}
var _skill_strip := HBoxContainer.new()
var _health_bar := ProgressBar.new()
var _tabs := TabContainer.new()
var _sections: Array[VBoxContainer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.03, 0.04, 0.83)
	hide()

	var card := PanelContainer.new()
	add_child(card)
	card.anchor_left = 0.13
	card.anchor_right = 0.87
	card.anchor_top = 0.09
	card.anchor_bottom = 0.91
	card.add_theme_stylebox_override(&"panel", _style(INK, GOLD, 16))
	var skin := Theme.new()
	skin.default_font_size = 16
	skin.set_color(&"font_color", &"Label", PALE)
	skin.set_color(&"font_selected_color", &"TabContainer", GOLD)
	skin.set_color(&"font_unselected_color", &"TabContainer", MUTED)
	skin.set_stylebox(&"panel", &"TabContainer", _style(PANEL, PANEL, 14))
	skin.set_stylebox(&"tab_selected", &"TabContainer", _style(PANEL, GOLD, 8))
	skin.set_stylebox(&"tab_unselected", &"TabContainer", _style(INK, PANEL, 8))
	card.theme = skin

	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 12)
	card.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := _label("Character & Build", 25, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "Close  Esc"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: toggle_requested.emit())
	header.add_child(close)
	content.add_child(_tabs)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for section in ["Character", "Skills", "Resonances"]:
		var scroll := ScrollContainer.new()
		scroll.name = section
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override(&"separation", 7)
		scroll.add_child(rows)
		_sections.append(rows)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_TAB or (visible and event.keycode == KEY_ESCAPE):
		var was_open := visible
		toggle_requested.emit()
		if visible or was_open:
			get_viewport().set_input_as_handled()


func mount_hud(health_label: Label, previous_skills: Label) -> void:
	var readout := health_label.get_parent()
	readout.add_child(_health_bar)
	readout.move_child(_health_bar, health_label.get_index())
	_health_bar.custom_minimum_size = Vector2(166, 29)
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_bar.show_percentage = false
	_health_bar.add_theme_stylebox_override(&"background", _style(Color("#261d25"), Color("#593942"), 0))
	_health_bar.add_theme_stylebox_override(&"fill", _style(Color("#9d4c56"), Color("#d17a79"), 0))
	health_label.reparent(_health_bar, false)
	health_label.add_theme_font_size_override(&"font_size", 14)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.add_child(_skill_strip)
	_skill_strip.add_theme_constant_override(&"separation", 5)
	previous_skills.queue_free()


func update_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func set_skills(skills: Array[SkillRuntime]) -> void:
	for child in _skill_strip.get_children():
		_skill_strip.remove_child(child)
		child.queue_free()
	skill_icons.clear()
	for skill in skills:
		if skill.level == 0:
			continue
		var tile := PanelContainer.new()
		tile.add_theme_stylebox_override(&"panel", _style(PANEL, Color("#4d6271"), 4))
		tile.custom_minimum_size.x = 51
		tile.tooltip_text = skill.definition.title
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override(&"separation", 0)
		tile.add_child(stack)
		var glyph := _label(skill.definition.icon_glyph, 23, GOLD)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(glyph)
		var status := _label("", 10, PALE)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(status)
		var meter := ProgressBar.new()
		meter.max_value = 1
		meter.step = 0
		meter.show_percentage = false
		meter.custom_minimum_size.y = 4
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.add_theme_stylebox_override(&"background", _style(INK, INK, 0))
		meter.add_theme_stylebox_override(&"fill", _style(GOLD, GOLD, 0))
		stack.add_child(meter)
		_skill_strip.add_child(tile)
		skill_icons[skill] = tile
	update_cooldowns()


func update_cooldowns() -> void:
	for skill in skill_icons:
		var tile: PanelContainer = skill_icons[skill]
		var stack := tile.get_child(0)
		var status := stack.get_child(1) as Label
		var meter := stack.get_child(2) as ProgressBar
		var timer := skill.attack_cooldown
		var caption := "READY"
		var readiness := 1.0
		if skill.is_original_active():
			caption = "ACTIVE"
			readiness = 0.0
		elif not timer.is_stopped():
			caption = "%.1f s" % (ceilf(timer.time_left * 10.0) / 10.0)
			readiness = 1.0 - timer.time_left / timer.wait_time
		status.text = caption
		meter.value = readiness


func open(player: PlayerController, health: HealthComponent, progression: AetherProgression,
		skills: Array[SkillRuntime], build: GlobalResonances, elapsed: String, defeated: int) -> void:
	for section in _sections:
		for child in section.get_children():
			section.remove_child(child)
			child.queue_free()
	var character := _sections[0]
	_row(character, "Character level", str(progression.level))
	_row(character, "Health", "%s / %s" % [health.current_health, health.max_health])
	_row(character, "Movement speed", "%s m/s" % player.move_speed)
	_row(character, "Dodge distance", "%s m" % player.dash_distance)
	_row(character, "Dodge duration", "%s s" % player.dash_duration)
	_row(character, "Dodge cooldown", "%s s" % player.dash_cooldown)
	_row(character, "Time survived", elapsed)
	_row(character, "Enemies defeated", str(defeated))
	_row(character, "Total Aether collected", str(progression.total_aether))

	for skill in skills:
		if skill.level > 0:
			_add_skill(_sections[1], skill)
	var resonance := _sections[2]
	_row(resonance, "Resonance loadout", build.describe_acquired_count())
	var catalog := build.rules.catalog()
	for kind in range(catalog.size()):
		var level := build.level_of(kind)
		if level > 0:
			resonance.add_child(_label("%s · Lv %d" % [catalog[kind].title, level], 19, GOLD))
			var effect := _label(build.rules.describe(kind, level), 15, PALE)
			effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			resonance.add_child(effect)
			if level < catalog[kind].maximum_level:
				var next := _label("Lv %d  ·  %s" % [level + 1, build.rules.describe(kind, level + 1)], 14, MUTED)
				next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				resonance.add_child(next)
			else:
				resonance.add_child(_label("Max level", 14, MUTED))
	_tabs.current_tab = 0
	show()


func _add_skill(section: VBoxContainer, skill: SkillRuntime) -> void:
	var definition := skill.definition
	section.add_child(_label("%s  %s · Lv %d" % [definition.icon_glyph, definition.title, skill.level], 19, GOLD))
	var stats := skill.resolved_stats()
	var next := skill.resolved_stats(skill.original_activations + 1)
	for stat in stats:
		var label: String = SkillDefinition.STAT_LABELS[stat]
		if stat == SkillDefinition.Stat.COOLDOWN and definition.cooldown_policy == SkillDefinition.CooldownPolicy.ON_COMPLETION:
			label = "Cooldown after active phase"
		var value := definition._display_stat(stat, stats[stat])
		var base := definition.stat_at_level(stat, skill.level)
		if not is_equal_approx(stats[stat], base):
			value += "  (%s before Resonances)" % definition._display_stat(stat, base)
		elif not is_equal_approx(base, definition.stat_at_level(stat, 1)):
			value += "  (%s at Lv 1)" % definition._display_stat(stat, definition.stat_at_level(stat, 1))
		_row(section, label, value)
		if not is_equal_approx(next[stat], stats[stat]):
			_row(section, "Next activation " + label.to_lower(), definition._display_stat(stat, next[stat]))
	if skill.executor.has_method(&"describe_resolved_geometry"):
		var geometry: Dictionary[String, String] = skill.executor.call(&"describe_resolved_geometry", stats)
		for label in geometry:
			_row(section, label, geometry[label])
	section.add_child(HSeparator.new())


func _row(parent: VBoxContainer, label: String, value: String) -> void:
	var row := HBoxContainer.new()
	var key := _label(label, 15, MUTED)
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(key)
	var text := _label(value, 15, PALE)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(text)
	parent.add_child(row)


func _label(text: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _style(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style

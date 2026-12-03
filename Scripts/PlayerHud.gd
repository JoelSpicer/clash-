extends Control

@onready var background: Control = $Background
@onready var vbox: VBoxContainer = $Background/MarginContainer/VBoxContainer
@onready var name_label: Label = $Background/MarginContainer/VBoxContainer/NameLabel

@onready var hp_bar: TextureProgressBar = $Background/MarginContainer/VBoxContainer/HPBarHolder/HPBar
@onready var hp_ghost: TextureProgressBar = $Background/MarginContainer/VBoxContainer/HPBarHolder/HPGhost
@onready var hp_text: Label = $Background/MarginContainer/VBoxContainer/HPBarHolder/HPBar/HPLabel

@onready var sp_bar: TextureProgressBar = $Background/MarginContainer/VBoxContainer/SPBarHolder/SPBar
@onready var sp_ghost: TextureProgressBar = $Background/MarginContainer/VBoxContainer/SPBarHolder/SPGhost
@onready var sp_text: Label = $Background/MarginContainer/VBoxContainer/SPBarHolder/SPBar/SPLabel

@onready var status_container: HBoxContainer = $Background/MarginContainer/VBoxContainer/StatusContainer
@onready var portrait: TextureRect = get_node_or_null("Portrait") as TextureRect

var original_pos: Vector2 = Vector2.ZERO
var _is_player_2: bool = false
var _cached_character: CharacterData = null
var _hp_ghost_default_tint: Color = Color(1.0, 0.0, 0.0, 1.0)
var _sp_ghost_default_tint: Color = Color(1.0, 0.5, 0.0, 1.0)
var _stats_tween: Tween = null
var _hp_ghost_tween: Tween = null
var _sp_ghost_tween: Tween = null
var _preview_pulse_tween: Tween = null
var _portrait_tween: Tween = null
var _portrait_flash_tween: Tween = null
var _combo_label: Label = null
var _combo_tween: Tween = null
var _last_combo_count: int = 0
var _is_previewing: bool = false


func _ready() -> void:
	if portrait:
		original_pos = portrait.position

	if hp_ghost:
		_hp_ghost_default_tint = hp_ghost.tint_progress
		hp_ghost.max_value = hp_bar.max_value
		hp_ghost.value = hp_bar.value
	if sp_ghost:
		_sp_ghost_default_tint = sp_ghost.tint_progress
		sp_ghost.max_value = sp_bar.max_value
		sp_ghost.value = sp_bar.value


func setup(character: CharacterData) -> void:
	_cached_character = character
	var class_string: String = ClassFactory.class_enum_to_string(character.class_type)
	var is_boss: bool = false
	for eq: EquipmentData in character.equipment:
		if eq is BossModifierData:
			is_boss = true
			break

	if is_boss:
		name_label.text = "☠ BOSS: " + character.character_name + " (" + class_string + ")"
		name_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	else:
		name_label.text = character.character_name + " (" + class_string + ")"
		name_label.remove_theme_color_override("font_color")

	hp_bar.max_value = character.max_hp
	hp_bar.value = character.current_hp
	if hp_ghost:
		hp_ghost.max_value = character.max_hp
		hp_ghost.value = character.current_hp
	hp_text.text = str(character.current_hp) + "/" + str(character.max_hp)

	sp_bar.max_value = character.max_sp
	sp_bar.value = character.current_sp
	if sp_ghost:
		sp_ghost.max_value = character.max_sp
		sp_ghost.value = character.current_sp
	sp_text.text = str(character.current_sp) + "/" + str(character.max_sp)

	if portrait and character.portrait:
		portrait.texture = character.portrait
		portrait.self_modulate = Color(1.18, 0.72, 0.72, 1.0) if is_boss else Color.WHITE


func configure_visuals(is_player_2: bool) -> void:
	_is_player_2 = is_player_2
	scale = Vector2(1.0, 1.0)
	if portrait:
		portrait.visible = false
	var hud_width: float = 300.0
	var screen_margin: float = 20.0
	var gap: float = 15.0
	var offset: float = 150.0

	background.custom_minimum_size.x = hud_width
	background.size.x = hud_width

	if is_player_2:
		background.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		background.position.x = screen_margin - hud_width
		background.grow_horizontal = Control.GROW_DIRECTION_BEGIN

		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_container.alignment = BoxContainer.ALIGNMENT_END

		if hp_bar: hp_bar.fill_mode = TextureProgressBar.FILL_RIGHT_TO_LEFT
		if hp_ghost: hp_ghost.fill_mode = TextureProgressBar.FILL_RIGHT_TO_LEFT
		if sp_bar: sp_bar.fill_mode = TextureProgressBar.FILL_RIGHT_TO_LEFT
		if sp_ghost: sp_ghost.fill_mode = TextureProgressBar.FILL_RIGHT_TO_LEFT

		if portrait:
			portrait.scale.x = -1.0
			portrait.pivot_offset = portrait.size / 2.0
			portrait.position.x = background.position.x - portrait.size.x - gap + offset
	else:
		background.set_anchors_preset(Control.PRESET_TOP_LEFT)
		background.position.x = screen_margin
		background.grow_horizontal = Control.GROW_DIRECTION_END

		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		status_container.alignment = BoxContainer.ALIGNMENT_BEGIN

		if hp_bar: hp_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
		if hp_ghost: hp_ghost.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
		if sp_bar: sp_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
		if sp_ghost: sp_ghost.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT

		if portrait:
			portrait.scale.x = 1.0
			portrait.pivot_offset = portrait.size / 2.0
			portrait.position.x = background.position.x + hud_width + gap - offset

	if portrait:
		original_pos = portrait.position


func update_stats(character: CharacterData, opportunity: int, opening: int, bide_active: bool) -> void:
	_cached_character = character
	_stop_preview_pulse()
	if _is_previewing:
		_is_previewing = false
		if hp_ghost:
			hp_ghost.tint_progress = _hp_ghost_default_tint
		if sp_ghost:
			sp_ghost.tint_progress = _sp_ghost_default_tint

	hp_bar.max_value = character.max_hp
	if hp_ghost:
		hp_ghost.max_value = character.max_hp
	sp_bar.max_value = character.max_sp
	if sp_ghost:
		sp_ghost.max_value = character.max_sp

	hp_text.text = str(character.current_hp) + "/" + str(character.max_hp)
	hp_text.modulate = Color.WHITE
	sp_text.text = str(character.current_sp) + "/" + str(character.max_sp)
	sp_text.modulate = Color.WHITE

	if _stats_tween != null and _stats_tween.is_valid():
		_stats_tween.kill()
	if _hp_ghost_tween != null and _hp_ghost_tween.is_valid():
		_hp_ghost_tween.kill()
	if _sp_ghost_tween != null and _sp_ghost_tween.is_valid():
		_sp_ghost_tween.kill()

	_stats_tween = create_tween()
	_stats_tween.set_parallel(true)
	_stats_tween.tween_property(hp_bar, "value", character.current_hp, 0.2).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)

	if hp_ghost:
		if character.current_hp < hp_ghost.value:
			hp_ghost.tint_progress = Color(0.95, 0.95, 0.95, 1.0)
			_hp_ghost_tween = create_tween()
			_hp_ghost_tween.tween_interval(0.28)
			_hp_ghost_tween.tween_property(hp_ghost, "value", character.current_hp, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_hp_ghost_tween.tween_property(hp_ghost, "tint_progress", _hp_ghost_default_tint, 0.12)
		else:
			hp_ghost.value = character.current_hp
			hp_ghost.tint_progress = _hp_ghost_default_tint

	_stats_tween.tween_property(sp_bar, "value", character.current_sp, 0.2).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)

	if sp_ghost:
		if character.current_sp < sp_ghost.value:
			_sp_ghost_tween = create_tween()
			_sp_ghost_tween.tween_interval(0.4)
			_sp_ghost_tween.tween_property(sp_ghost, "value", character.current_sp, 0.6).set_trans(Tween.TRANS_SINE)
		else:
			sp_ghost.value = character.current_sp

	_update_status_icons(character, opportunity, opening, bide_active)
	_update_combo_badge(character.combo_action_count)


func _update_combo_badge(combo_count: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _combo_label == null:
		_combo_label = Label.new()
		_combo_label.name = "ComboBadge"
		_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_combo_label.add_theme_font_size_override("font_size", 22)
		_combo_label.add_theme_color_override("font_color", Color.WHITE)
		_combo_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_combo_label.add_theme_constant_override("outline_size", 5)
		_combo_label.visible = false
		add_child(_combo_label)

	if combo_count < 2:
		_last_combo_count = combo_count
		_combo_label.visible = false
		return

	_combo_label.text = "%d HIT!" % combo_count
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _is_player_2 else HORIZONTAL_ALIGNMENT_LEFT
	_combo_label.position = Vector2(
		background.position.x + (background.size.x - 110.0 if _is_player_2 else 8.0),
		background.position.y + background.size.y + 6.0
	)
	_combo_label.visible = true
	if combo_count != _last_combo_count:
		_last_combo_count = combo_count
		if _combo_tween != null and _combo_tween.is_valid():
			_combo_tween.kill()
		_combo_label.pivot_offset = Vector2(55.0, 14.0)
		_combo_label.scale = Vector2(1.32, 1.32)
		_combo_tween = create_tween()
		_combo_tween.tween_property(_combo_label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func show_cost_preview(sp_after: int, hp_after: int, sp_delta: int, hp_delta: int, is_rage: bool = false) -> void:
	if _cached_character == null:
		return

	_is_previewing = true
	_stop_preview_pulse()
	if _stats_tween != null and _stats_tween.is_valid():
		_stats_tween.kill()
	if _hp_ghost_tween != null and _hp_ghost_tween.is_valid():
		_hp_ghost_tween.kill()
	if _sp_ghost_tween != null and _sp_ghost_tween.is_valid():
		_sp_ghost_tween.kill()

	var cur_sp: int = _cached_character.current_sp
	var cur_hp: int = _cached_character.current_hp
	var sp_ghost_col: Color = _sp_ghost_default_tint
	var hp_ghost_col: Color = _hp_ghost_default_tint
	var pulse_sp: bool = false
	var pulse_hp: bool = false

	# SP bar & ghost preview
	if sp_delta < 0:
		# Reduction: bar drops to projected value, ghost shows the amount being spent
		sp_bar.value = sp_after
		if sp_ghost:
			sp_ghost.value = cur_sp
			sp_ghost_col = Color(1.0, 0.6, 0.15, 0.95)
			sp_ghost.tint_progress = sp_ghost_col
			pulse_sp = true
		sp_text.text = "%d→%d/%d" % [cur_sp, sp_after, _cached_character.max_sp]
		sp_text.modulate = Color(0.55, 0.9, 1.0)
	elif sp_delta > 0:
		# Increase: bar stays at current value, ghost extends forward in bright green
		sp_bar.value = cur_sp
		if sp_ghost:
			sp_ghost.value = sp_after
			sp_ghost_col = Color(0.32, 1.0, 0.52, 0.92)
			sp_ghost.tint_progress = sp_ghost_col
			pulse_sp = true
		sp_text.text = "%d→%d/%d" % [cur_sp, sp_after, _cached_character.max_sp]
		sp_text.modulate = Color(0.45, 1.0, 0.55)
	else:
		sp_bar.value = cur_sp
		if sp_ghost:
			sp_ghost.value = cur_sp
			sp_ghost.tint_progress = _sp_ghost_default_tint
		sp_text.text = str(cur_sp) + "/" + str(_cached_character.max_sp)
		sp_text.modulate = Color.WHITE

	# HP bar & ghost preview
	if hp_delta < 0:
		hp_bar.value = hp_after
		if hp_ghost:
			hp_ghost.value = cur_hp
			hp_ghost_col = Color(1.0, 0.22, 0.22, 0.95)
			hp_ghost.tint_progress = hp_ghost_col
			pulse_hp = true
		var tag: String = " [RAGE]" if is_rage else ""
		hp_text.text = "%d→%d/%d%s" % [cur_hp, hp_after, _cached_character.max_hp, tag]
		hp_text.modulate = Color(1.0, 0.42, 0.42)
	elif hp_delta > 0:
		hp_bar.value = cur_hp
		if hp_ghost:
			hp_ghost.value = hp_after
			hp_ghost_col = Color(0.32, 1.0, 0.52, 0.92)
			hp_ghost.tint_progress = hp_ghost_col
			pulse_hp = true
		hp_text.text = "%d→%d/%d" % [cur_hp, hp_after, _cached_character.max_hp]
		hp_text.modulate = Color(0.45, 1.0, 0.55)
	else:
		hp_bar.value = cur_hp
		if hp_ghost:
			hp_ghost.value = cur_hp
			hp_ghost.tint_progress = _hp_ghost_default_tint
		hp_text.text = str(cur_hp) + "/" + str(_cached_character.max_hp)
		hp_text.modulate = Color.WHITE

	# Gentle pulse on active preview ghost(s) so they clearly read as projected changes
	if pulse_sp or pulse_hp:
		_preview_pulse_tween = create_tween().set_loops()
		if pulse_sp and sp_ghost and pulse_hp and hp_ghost:
			var sp_dim: Color = Color(sp_ghost_col.r, sp_ghost_col.g, sp_ghost_col.b, 0.42)
			var hp_dim: Color = Color(hp_ghost_col.r, hp_ghost_col.g, hp_ghost_col.b, 0.42)
			_preview_pulse_tween.tween_property(sp_ghost, "tint_progress", sp_dim, 0.45).set_trans(Tween.TRANS_SINE)
			_preview_pulse_tween.parallel().tween_property(hp_ghost, "tint_progress", hp_dim, 0.45).set_trans(Tween.TRANS_SINE)
			_preview_pulse_tween.chain().tween_property(sp_ghost, "tint_progress", sp_ghost_col, 0.45).set_trans(Tween.TRANS_SINE)
			_preview_pulse_tween.parallel().tween_property(hp_ghost, "tint_progress", hp_ghost_col, 0.45).set_trans(Tween.TRANS_SINE)
		elif pulse_sp and sp_ghost:
			var sp_dim: Color = Color(sp_ghost_col.r, sp_ghost_col.g, sp_ghost_col.b, 0.42)
			_preview_pulse_tween.tween_property(sp_ghost, "tint_progress", sp_dim, 0.45).set_trans(Tween.TRANS_SINE)
			_preview_pulse_tween.tween_property(sp_ghost, "tint_progress", sp_ghost_col, 0.45).set_trans(Tween.TRANS_SINE)
		elif pulse_hp and hp_ghost:
			var hp_dim: Color = Color(hp_ghost_col.r, hp_ghost_col.g, hp_ghost_col.b, 0.42)
			_preview_pulse_tween.tween_property(hp_ghost, "tint_progress", hp_dim, 0.45).set_trans(Tween.TRANS_SINE)
			_preview_pulse_tween.tween_property(hp_ghost, "tint_progress", hp_ghost_col, 0.45).set_trans(Tween.TRANS_SINE)


func clear_cost_preview() -> void:
	if not _is_previewing:
		return
	_is_previewing = false
	_stop_preview_pulse()
	if _cached_character == null:
		return
	hp_bar.value = _cached_character.current_hp
	if hp_ghost:
		hp_ghost.value = _cached_character.current_hp
		hp_ghost.tint_progress = _hp_ghost_default_tint
	sp_bar.value = _cached_character.current_sp
	if sp_ghost:
		sp_ghost.value = _cached_character.current_sp
		sp_ghost.tint_progress = _sp_ghost_default_tint
	hp_text.text = str(_cached_character.current_hp) + "/" + str(_cached_character.max_hp)
	hp_text.modulate = Color.WHITE
	sp_text.text = str(_cached_character.current_sp) + "/" + str(_cached_character.max_sp)
	sp_text.modulate = Color.WHITE


func _stop_preview_pulse() -> void:
	if _preview_pulse_tween != null and _preview_pulse_tween.is_valid():
		_preview_pulse_tween.kill()
	_preview_pulse_tween = null


func _update_status_icons(character: CharacterData, opportunity: int, opening: int, bide_active: bool) -> void:
	for child: Node in status_container.get_children():
		child.queue_free()

	if bide_active or character.patient_bide_stacks > 0:
		var bide_stacks: int = character.patient_bide_stacks if character.patient_bide_stacks > 0 else 1
		_add_icon("Bide", "Bide: +%d Damage on next hit" % bide_stacks, Color(0.3, 1.0, 1.0))
	if opportunity > 0:
		_add_icon("Opportunity", "Opportunity: Next attack costs " + str(opportunity) + " less SP", Color.YELLOW)
	if opening > 0:
		_add_icon("Opening", "Opening Lvl " + str(opening) + ": Vulnerable to Counters", Color.ORANGE)

	for s_name: Variant in character.statuses:
		var s_str: String = str(s_name)
		_add_icon(s_str, s_str, Color.WHITE)


func _add_icon(icon_name: String, tooltip: String, tint: Color) -> void:
	var path: String = "res://Art/Icons/icon_" + icon_name + ".png"
	if ResourceLoader.exists(path):
		var icon: TextureRect = TextureRect.new()
		icon.texture = load(path) as Texture2D
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = tooltip
		status_container.add_child(icon)
		return

	var pill: PanelContainer = PanelContainer.new()
	pill.custom_minimum_size = Vector2(26, 24)
	pill.tooltip_text = tooltip
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	st.border_color = tint
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	pill.add_theme_stylebox_override("panel", st)

	var lbl: Label = Label.new()
	var lower: String = icon_name.to_lower()
	lbl.text = "🩸" if "injur" in lower else ("🔥" if "bide" in lower else ("⚡" if "opport" in lower else ("🎯" if "open" in lower else "✦")))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	status_container.add_child(pill)


func _reset_portrait_tweens() -> void:
	if _portrait_tween != null and _portrait_tween.is_valid():
		_portrait_tween.kill()
	if _portrait_flash_tween != null and _portrait_flash_tween.is_valid():
		_portrait_flash_tween.kill()
	if portrait:
		portrait.position = original_pos
		portrait.scale = Vector2(-1.0 if _is_player_2 else 1.0, 1.0)
		portrait.modulate = Color.WHITE


func play_attack_animation(direction: Vector2) -> void:
	if not portrait or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	_portrait_tween = create_tween()
	_portrait_tween.tween_property(portrait, "position", original_pos - (direction * 0.25), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(portrait, "position", original_pos + direction, 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(portrait, "position", original_pos, 0.22).set_delay(0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_hit_animation() -> void:
	if not portrait or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var knock_x: float = 24.0 if _is_player_2 else -24.0
	_portrait_flash_tween = create_tween()
	_portrait_flash_tween.tween_property(portrait, "modulate", Color(2.4, 2.4, 2.4, 1.0), 0.04)
	_portrait_flash_tween.tween_property(portrait, "modulate", Color.WHITE, 0.22)

	_portrait_tween = create_tween()
	_portrait_tween.tween_property(portrait, "position", original_pos + Vector2(knock_x, -4.0), 0.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(portrait, "position", original_pos + Vector2(-knock_x * 0.25, 2.0), 0.06)
	_portrait_tween.tween_property(portrait, "position", original_pos, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func play_dodge_animation() -> void:
	if not portrait or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var back_x: float = 34.0 if _is_player_2 else -34.0
	_portrait_tween = create_tween().set_parallel(true)
	_portrait_tween.tween_property(portrait, "position", original_pos + Vector2(back_x, 6.0), 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(portrait, "modulate:a", 0.45, 0.08)
	_portrait_tween.chain().tween_property(portrait, "position", original_pos, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_portrait_tween.parallel().tween_property(portrait, "modulate:a", 1.0, 0.22)


func play_parry_animation() -> void:
	if not portrait or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var fwd_x: float = -18.0 if _is_player_2 else 18.0
	var base_sx: float = -1.0 if _is_player_2 else 1.0
	_portrait_flash_tween = create_tween()
	_portrait_flash_tween.tween_property(portrait, "modulate", Color(1.9, 1.9, 1.9, 1.0), 0.05)
	_portrait_flash_tween.tween_property(portrait, "modulate", Color.WHITE, 0.18)

	_portrait_tween = create_tween().set_parallel(true)
	_portrait_tween.tween_property(portrait, "position", original_pos + Vector2(fwd_x, 0.0), 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(portrait, "scale", Vector2(base_sx * 1.12, 1.12), 0.06)
	_portrait_tween.chain().tween_property(portrait, "position", original_pos, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_portrait_tween.parallel().tween_property(portrait, "scale", Vector2(base_sx, 1.0), 0.20)

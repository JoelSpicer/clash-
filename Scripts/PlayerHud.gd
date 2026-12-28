extends Control


class BarPipOverlay extends Control:
	var segments: int = 1

	func set_segments(count: int) -> void:
		var clamped: int = clampi(count, 1, 20)
		if segments != clamped:
			segments = clamped
			queue_redraw()

	func _draw() -> void:
		if size.x <= 2.0 or size.y <= 2.0:
			return
		# Subtle top highlight sheen + 1px dark inner frame
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, 2.0), Color(1.0, 1.0, 1.0, 0.16), true)
		draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.02, 0.04, 0.08, 0.85), false, 1.5)
		if segments > 1:
			for i: int in range(1, segments):
				var x: float = size.x * float(i) / float(segments)
				draw_line(Vector2(x, 1.0), Vector2(x, size.y - 1.0), Color(0.02, 0.04, 0.08, 0.82), 2.0)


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
var _is_boss: bool = false
var _cached_character: CharacterData = null
var _hp_ghost_default_tint: Color = Color(1.0, 0.0, 0.0, 1.0)
var _sp_ghost_default_tint: Color = Color(1.0, 0.5, 0.0, 1.0)
var _stats_tween: Tween = null
var _hp_ghost_tween: Tween = null
var _sp_ghost_tween: Tween = null
var _preview_pulse_tween: Tween = null
var _hp_danger_tween: Tween = null
var _portrait_tween: Tween = null
var _portrait_flash_tween: Tween = null
var _combo_label: Label = null
var _combo_tween: Tween = null
var _last_combo_count: int = 0
var _is_previewing: bool = false

var _hp_pips: BarPipOverlay = null
var _sp_pips: BarPipOverlay = null
var _ki_holder: Control = null
var _ki_bar: ProgressBar = null
var _ki_pips: BarPipOverlay = null
var _ki_text: Label = null
var _hp_tag: Label = null
var _sp_tag: Label = null
var _header_row: HBoxContainer = null
var _role_pill: PanelContainer = null
var _role_lbl: Label = null
var _super_pill: PanelContainer = null
var _super_lbl: Label = null


func _ready() -> void:
	if portrait:
		original_pos = portrait.position

	if vbox:
		vbox.add_theme_constant_override("separation", 5)

	_build_header_row()
	_setup_bar_polish()

	if hp_ghost:
		_hp_ghost_default_tint = hp_ghost.tint_progress
		hp_ghost.max_value = hp_bar.max_value
		hp_ghost.value = hp_bar.value
	if sp_ghost:
		_sp_ghost_default_tint = sp_ghost.tint_progress
		sp_ghost.max_value = sp_bar.max_value
		sp_ghost.value = sp_bar.value

	_refresh_panel_style(0)


func _build_header_row() -> void:
	if vbox == null or name_label == null:
		return
	var idx: int = name_label.get_index()
	_header_row = HBoxContainer.new()
	_header_row.name = "HeaderRow"
	_header_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_header_row)
	vbox.move_child(_header_row, idx)

	name_label.reparent(_header_row)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.add_theme_font_size_override("font_size", 14)

	_super_pill = PanelContainer.new()
	_super_pill.visible = false
	_super_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_super_pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.FOIL_GOLD, UITheme.BG_ALT, 4, 6, 1))
	_super_lbl = Label.new()
	_super_lbl.text = "★ SUPER"
	_super_lbl.add_theme_font_size_override("font_size", 10)
	_super_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
	_super_pill.add_child(_super_lbl)
	_header_row.add_child(_super_pill)

	_role_pill = PanelContainer.new()
	_role_pill.visible = false
	_role_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_lbl = Label.new()
	_role_lbl.text = "OFFENCE"
	_role_lbl.add_theme_font_size_override("font_size", 10)
	_role_pill.add_child(_role_lbl)
	_header_row.add_child(_role_pill)


func _setup_bar_polish() -> void:
	var hp_holder: Control = hp_bar.get_parent() as Control
	var sp_holder: Control = sp_bar.get_parent() as Control

	if hp_holder:
		hp_holder.custom_minimum_size.y = 28.0
		if hp_ghost:
			hp_ghost.custom_minimum_size.y = 28.0
		hp_bar.custom_minimum_size.y = 28.0
		_hp_pips = BarPipOverlay.new()
		_hp_pips.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hp_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_pips.z_index = 1
		hp_holder.add_child(_hp_pips)

		_hp_tag = _create_bar_tag("HP", Color(0.75, 0.96, 0.82, 0.90))
		hp_holder.add_child(_hp_tag)

	if sp_holder:
		sp_holder.custom_minimum_size.y = 22.0
		if sp_ghost:
			sp_ghost.custom_minimum_size.y = 22.0
		sp_bar.custom_minimum_size.y = 22.0
		_sp_pips = BarPipOverlay.new()
		_sp_pips.set_anchors_preset(Control.PRESET_FULL_RECT)
		_sp_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sp_pips.z_index = 1
		sp_holder.add_child(_sp_pips)

		_sp_tag = _create_bar_tag("SP", Color(0.68, 0.90, 1.0, 0.90))
		sp_holder.add_child(_sp_tag)

	if hp_text:
		hp_text.z_index = 2
		hp_text.add_theme_font_size_override("font_size", 14)
	if sp_text:
		sp_text.z_index = 2
		sp_text.add_theme_font_size_override("font_size", 12)

	if vbox != null and sp_holder != null and _ki_holder == null:
		_ki_holder = Control.new()
		_ki_holder.name = "KiBarHolder"
		_ki_holder.custom_minimum_size = Vector2(0.0, 14.0)
		_ki_holder.visible = false
		vbox.add_child(_ki_holder)
		vbox.move_child(_ki_holder, sp_holder.get_index() + 1)

		_ki_bar = ProgressBar.new()
		_ki_bar.show_percentage = false
		_ki_bar.min_value = 0.0
		_ki_bar.max_value = float(CharacterData.MAX_KI)
		_ki_bar.value = 0.0
		_ki_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		var ki_bg: StyleBoxFlat = StyleBoxFlat.new()
		ki_bg.bg_color = Color(0.05, 0.08, 0.14, 0.92)
		ki_bg.set_corner_radius_all(3)
		_ki_bar.add_theme_stylebox_override("background", ki_bg)
		_ki_holder.add_child(_ki_bar)

		_ki_pips = BarPipOverlay.new()
		_ki_pips.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ki_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ki_pips.z_index = 1
		_ki_pips.set_segments(CharacterData.MAX_KI)
		_ki_holder.add_child(_ki_pips)

		_ki_text = Label.new()
		_ki_text.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ki_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ki_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_ki_text.z_index = 2
		_ki_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ki_text.add_theme_font_size_override("font_size", 9)
		_ki_text.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_ki_text.add_theme_constant_override("shadow_outline_size", 2)
		_ki_holder.add_child(_ki_text)


func _create_bar_tag(tag_text: String, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = tag_text
	lbl.z_index = 2
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 8.0
	lbl.offset_right = -8.0
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("shadow_outline_size", 2)
	return lbl


func setup(character: CharacterData) -> void:
	_cached_character = character
	var class_string: String = ClassFactory.class_enum_to_string(character.class_type)
	_is_boss = false
	for eq: EquipmentData in character.equipment:
		if eq is BossModifierData:
			_is_boss = true
			break

	if _is_boss:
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
	if _hp_pips:
		_hp_pips.set_segments(character.max_hp)

	sp_bar.max_value = character.max_sp
	sp_bar.value = character.current_sp
	if sp_ghost:
		sp_ghost.max_value = character.max_sp
		sp_ghost.value = character.current_sp
	if _sp_pips:
		_sp_pips.set_segments(character.max_sp)

	_update_bar_visual_state(character)
	_update_role_and_super(character)

	if portrait and character.portrait:
		portrait.texture = character.portrait
		portrait.self_modulate = Color(1.18, 0.72, 0.72, 1.0) if _is_boss else Color.WHITE


func configure_visuals(is_player_2: bool) -> void:
	_is_player_2 = is_player_2
	scale = Vector2(1.0, 1.0)
	if portrait:
		portrait.visible = false
	var hud_width: float = 320.0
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
		if _header_row and _role_pill and _super_pill:
			_header_row.move_child(_role_pill, 0)
			_header_row.move_child(_super_pill, 1)
			_header_row.move_child(name_label, 2)
		if _hp_tag:
			_hp_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if _sp_tag:
			_sp_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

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
		if _header_row and _role_pill and _super_pill:
			_header_row.move_child(name_label, 0)
			_header_row.move_child(_super_pill, 1)
			_header_row.move_child(_role_pill, 2)
		if _hp_tag:
			_hp_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if _sp_tag:
			_sp_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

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

	_refresh_panel_style(GameManager.get_attacker())
	if _cached_character != null:
		_update_role_and_super(_cached_character)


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
	if _hp_pips:
		_hp_pips.set_segments(character.max_hp)

	sp_bar.max_value = character.max_sp
	if sp_ghost:
		sp_ghost.max_value = character.max_sp
	if _sp_pips:
		_sp_pips.set_segments(character.max_sp)

	_update_bar_visual_state(character)
	_update_role_and_super(character)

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


func _update_bar_visual_state(character: CharacterData) -> void:
	if character == null:
		return
	var max_hp_f: float = float(maxi(1, character.max_hp))
	var ratio: float = float(character.current_hp) / max_hp_f
	var is_danger: bool = character.current_hp > 0 and ((character.max_hp >= 4 and character.current_hp <= 2) or ratio <= 0.25)

	if is_danger:
		hp_bar.tint_progress = Color(0.95, 0.22, 0.35, 1.0)
		_start_danger_pulse()
	elif ratio <= 0.50:
		_stop_danger_pulse()
		hp_bar.tint_progress = Color(0.96, 0.72, 0.18, 1.0)
	else:
		_stop_danger_pulse()
		hp_bar.tint_progress = Color(0.20, 0.85, 0.48, 1.0)

	hp_text.text = str(character.current_hp) + "/" + str(character.max_hp)
	hp_text.modulate = Color(1.0, 0.68, 0.72, 1.0) if is_danger else Color.WHITE

	sp_bar.tint_progress = Color(0.05, 0.72, 0.96, 1.0)
	if character.current_sp <= 0:
		sp_text.text = "0/%d · EMPTY" % character.max_sp
		sp_text.modulate = Color(1.0, 0.58, 0.45, 1.0)
	else:
		sp_text.text = str(character.current_sp) + "/" + str(character.max_sp)
		sp_text.modulate = Color.WHITE

	if _ki_holder != null and _ki_bar != null and _ki_text != null:
		var ki_on: bool = true if SettingsManager == null else SettingsManager.is_ki_dlc_enabled()
		var show_ki: bool = ki_on and (character.has_ascended_mechanic or character.current_ki > 0)
		_ki_holder.visible = show_ki
		if show_ki:
			_ki_bar.max_value = float(maxi(1, character.max_ki))
			_ki_bar.value = float(character.current_ki)
			if _ki_pips != null:
				_ki_pips.set_segments(maxi(1, character.max_ki))
			var ki_fill: StyleBoxFlat = StyleBoxFlat.new()
			ki_fill.set_corner_radius_all(3)
			if character.is_ascended():
				ki_fill.bg_color = Color(1.0, 0.85, 0.18, 1.0)
				_ki_text.text = "✦ ASCENDED  %d/%d KI" % [character.current_ki, character.max_ki]
				_ki_text.modulate = Color(0.10, 0.06, 0.0, 1.0)
			else:
				ki_fill.bg_color = Color(0.16, 0.86, 1.0, 1.0)
				_ki_text.text = "KI  %d/%d" % [character.current_ki, character.max_ki]
				_ki_text.modulate = Color.WHITE
			_ki_bar.add_theme_stylebox_override("fill", ki_fill)


func _start_danger_pulse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _hp_danger_tween != null and _hp_danger_tween.is_valid():
		return
	_hp_danger_tween = create_tween().set_loops()
	_hp_danger_tween.tween_property(hp_bar, "modulate:a", 0.68, 0.45).set_trans(Tween.TRANS_SINE)
	_hp_danger_tween.tween_property(hp_bar, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _stop_danger_pulse() -> void:
	if _hp_danger_tween != null and _hp_danger_tween.is_valid():
		_hp_danger_tween.kill()
	_hp_danger_tween = null
	if hp_bar:
		hp_bar.modulate.a = 1.0


func _update_role_and_super(character: CharacterData) -> void:
	var my_id: int = 2 if _is_player_2 else 1
	var attacker_id: int = GameManager.get_attacker()
	_refresh_panel_style(attacker_id)

	if _role_pill and _role_lbl:
		if attacker_id == 0:
			_role_pill.visible = false
		elif attacker_id == my_id:
			_role_pill.visible = true
			_role_lbl.text = "OFFENCE"
			_role_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
			_role_pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.OFFENCE_COL, UITheme.BG_ALT, 4, 6, 1))
		else:
			_role_pill.visible = true
			_role_lbl.text = "DEFENCE"
			_role_lbl.add_theme_color_override("font_color", UITheme.DEFENCE_COL)
			_role_pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.DEFENCE_COL, UITheme.BG_ALT, 4, 6, 1))

	if _super_pill and character != null:
		var st: MatchState = GameManager.state
		var wall_mom: int = GameManager.get_wall_momentum(my_id)
		var latched: bool = st.p2_super_unlocked if my_id == 2 else st.p1_super_unlocked
		var can_super: bool = (not character.has_used_super) and (not GameManager.is_super_disabled(my_id)) and (st.momentum == wall_mom or latched)
		_super_pill.visible = can_super


func _refresh_panel_style(attacker_id: int) -> void:
	if background == null:
		return
	var my_id: int = 2 if _is_player_2 else 1
	var border_col: Color = UITheme.BORDER_CYAN
	if _is_boss:
		border_col = UITheme.FOIL_GOLD
	elif attacker_id == my_id:
		border_col = UITheme.OFFENCE_COL
	elif attacker_id != 0:
		border_col = UITheme.DEFENCE_COL
	background.add_theme_stylebox_override("panel", UITheme.make_panel_style(border_col, UITheme.BG_PANEL, 10, 8))


func _update_combo_badge(combo_count: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _combo_label == null:
		_combo_label = Label.new()
		_combo_label.name = "ComboBadge"
		_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_combo_label.custom_minimum_size = Vector2(120.0, 28.0)
		_combo_label.size = Vector2(120.0, 28.0)
		_combo_label.z_index = 20
		_combo_label.add_theme_font_size_override("font_size", 22)
		_combo_label.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
		_combo_label.add_theme_color_override("font_outline_color", UITheme.BG_ALT)
		_combo_label.add_theme_constant_override("outline_size", 5)
		_combo_label.visible = false
		add_child(_combo_label)

	if combo_count < 2:
		_last_combo_count = combo_count
		_combo_label.visible = false
		return

	_combo_label.text = "%d HIT!" % combo_count
	# Place on the inner side facing the arena so it clears LogToggle (P1) and InspectButton (P2)
	var badge_x: float = (background.position.x + 8.0) if _is_player_2 else (background.position.x + background.size.x - 120.0)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _is_player_2 else HORIZONTAL_ALIGNMENT_RIGHT
	var badge_y: float = background.position.y + background.size.y + 6.0
	var p1_has_equip: bool = (not _is_player_2) and _cached_character != null and (not _cached_character.equipment.is_empty())
	if p1_has_equip:
		badge_y = maxf(badge_y, 195.0)
	_combo_label.position = Vector2(badge_x, badge_y)
	_combo_label.visible = true
	if combo_count != _last_combo_count:
		_last_combo_count = combo_count
		if _combo_tween != null and _combo_tween.is_valid():
			_combo_tween.kill()
		_combo_label.pivot_offset = Vector2(60.0, 14.0)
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

	if sp_delta < 0:
		sp_bar.value = sp_after
		if sp_ghost:
			sp_ghost.value = cur_sp
			sp_ghost_col = Color(1.0, 0.6, 0.15, 0.95)
			sp_ghost.tint_progress = sp_ghost_col
			pulse_sp = true
		sp_text.text = "%d→%d/%d" % [cur_sp, sp_after, _cached_character.max_sp]
		sp_text.modulate = Color(0.55, 0.9, 1.0)
	elif sp_delta > 0:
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
		if cur_sp <= 0:
			sp_text.text = "0/%d · EMPTY" % _cached_character.max_sp
			sp_text.modulate = Color(1.0, 0.58, 0.45, 1.0)
		else:
			sp_text.text = str(cur_sp) + "/" + str(_cached_character.max_sp)
			sp_text.modulate = Color.WHITE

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
	_update_bar_visual_state(_cached_character)


func _stop_preview_pulse() -> void:
	if _preview_pulse_tween != null and _preview_pulse_tween.is_valid():
		_preview_pulse_tween.kill()
	_preview_pulse_tween = null


func _update_status_icons(character: CharacterData, opportunity: int, opening: int, bide_active: bool) -> void:
	for child: Node in status_container.get_children():
		child.queue_free()

	if bide_active or character.patient_bide_stacks > 0:
		var bide_stacks: int = character.patient_bide_stacks if character.patient_bide_stacks > 0 else 1
		_add_icon("Bide", "BIDE +%d" % bide_stacks, "Bide: +%d Damage on next damaging Offence action" % bide_stacks, Color(0.3, 1.0, 1.0))
	if opportunity > 0:
		_add_icon("Opportunity", "OPP +%d" % opportunity, "Opportunity: Next action costs %d less SP & gains +%d Momentum" % [opportunity, opportunity], UITheme.FOIL_GOLD)
	if opening > 0:
		_add_icon("Opening", "OPEN %d" % opening, "Opening Lvl %d: Vulnerable to Counters" % opening, Color(1.0, 0.60, 0.20))
	if character.current_ki > 0 or character.has_ascended_mechanic:
		var ki_col: Color = UITheme.FOIL_GOLD if character.current_ki >= character.max_ki else Color(0.25, 0.92, 1.0)
		_add_icon("Ki", "KI %d/%d" % [character.current_ki, character.max_ki], "Ki: %d/%d (Spent on Discharge actions)" % [character.current_ki, character.max_ki], ki_col)
	if character.is_ascended():
		_add_icon("Ascended", "✦ ASCENDED", "Ascended Form: Actions cost -1 SP (min 0) and gain +1 Momentum", UITheme.FOIL_GOLD)
	if character.shadow_clone_active:
		_add_icon("Clone", "CLONE", "Shadow Clone: Absorbs 1 incoming damage, then vanishes. Enables Ambush.", Color(0.76, 0.42, 1.0))
	var my_trap: int = (GameManager.state.p2_active_trap if _is_player_2 else GameManager.state.p1_active_trap) if (GameManager != null and GameManager.state != null) else 0
	if my_trap != ActionData.TrapCondition.NONE:
		var t_lbl: String = ActionData.get_trap_condition_label(my_trap)
		_add_icon("Trap", "TRAP: %s" % t_lbl, "Trap Armed: Playing %s next clash deals 1 unblockable damage!" % t_lbl, Color(1.0, 0.36, 0.46))

	for s_name: Variant in character.statuses:
		var s_str: String = str(s_name)
		var stacks: int = int(character.statuses[s_name])
		var short_txt: String = s_str.to_upper() if stacks <= 1 else ("%s %d" % [s_str.to_upper(), stacks])
		var col: Color = Color(0.92, 0.42, 0.96) if "injur" in s_str.to_lower() else Color(0.60, 0.95, 0.45)
		_add_icon(s_str, short_txt, s_str, col)


func _add_icon(icon_name: String, short_label: String, tooltip: String, tint: Color) -> void:
	var pill: PanelContainer = PanelContainer.new()
	pill.tooltip_text = tooltip
	pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(tint, UITheme.BG_ALT, 4, 6, 2))

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)

	var path: String = "res://Art/Icons/icon_" + icon_name + ".png"
	if ResourceLoader.exists(path):
		var icon: TextureRect = TextureRect.new()
		icon.texture = load(path) as Texture2D
		icon.custom_minimum_size = Vector2(16, 16)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(icon)
	else:
		var sym: Label = Label.new()
		var lower: String = icon_name.to_lower()
		sym.text = "🩸" if "injur" in lower else ("🔥" if "bide" in lower else ("⚡" if "opport" in lower else ("🎯" if "open" in lower else "✦")))
		sym.add_theme_font_size_override("font_size", 11)
		sym.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(sym)

	var txt_lbl: Label = Label.new()
	txt_lbl.text = short_label
	txt_lbl.add_theme_font_size_override("font_size", 10)
	txt_lbl.add_theme_color_override("font_color", tint)
	txt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(txt_lbl)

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

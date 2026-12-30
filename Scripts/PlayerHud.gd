extends Control

const SF6WidgetsScript = preload("res://Scripts/UI/SF6Widgets.gd")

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
var _hp_ghost_tween: Tween = null
var _hp_tween: Tween = null
var _portrait_tween: Tween = null
var _portrait_flash_tween: Tween = null
var _combo_label: Label = null
var _combo_tween: Tween = null
var _last_combo_count: int = 0
var _is_previewing: bool = false

# SF6 Broadcast HUD nodes
var _sf6_root: Control = null
var _sf6_portrait: TextureRect = null
var _sf6_portrait_base_pos: Vector2 = Vector2.ZERO
var _sf6_info: VBoxContainer = null
var _sf6_hdr: HBoxContainer = null
var _sf6_name_lbl: Label = null
var _sf6_role_lbl: Label = null
var _sf6_super_lbl: Label = null
var _sf6_hp_lbl: Label = null
var _sf6_hp_bar: SF6WidgetsScript.SkewBar = null
var _sf6_sp_bar: SF6WidgetsScript.PipsBar = null
var _sf6_sp_wrap: HBoxContainer = null
var _sf6_ki_bar: SF6WidgetsScript.PipsBar = null
var _sf6_ki_wrap: HBoxContainer = null
var _sf6_status_row: HBoxContainer = null
var _sf6_danger_tween: Tween = null


func _ready() -> void:
	# Hide legacy rectangular background & portrait (kept alive for any @onready safety)
	if background != null:
		background.visible = false
	if portrait != null:
		portrait.visible = false
		original_pos = portrait.position
	_build_sf6_hud()


func _make_sf6_label(txt: String, sz: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	UITheme.apply_display_font(l, sz)
	return l


func _build_sf6_hud() -> void:
	if _sf6_root != null:
		_sf6_root.queue_free()
		_sf6_root = null

	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var port_sz: float = 84.0 if c else 112.0
	var bar_w: float = 310.0 if c else 410.0
	var hp_h: float = 18.0 if c else 24.0
	var sp_w: float = 210.0 if c else 270.0
	var sp_h: float = 10.0 if c else 14.0
	var name_sz: int = 19 if c else 24
	var role_sz: int = 11 if c else 14

	_sf6_root = Control.new()
	_sf6_root.name = "SF6FighterHUD"
	_sf6_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sf6_root)

	# Outer portrait
	_sf6_portrait = TextureRect.new()
	_sf6_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sf6_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sf6_portrait.flip_h = _is_player_2
	_sf6_portrait.size = Vector2(port_sz, port_sz)
	if _is_player_2:
		_sf6_portrait.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_sf6_portrait.offset_left = -(20.0 + port_sz)
		_sf6_portrait.offset_right = -20.0
		_sf6_portrait.offset_top = 0.0
		_sf6_portrait.offset_bottom = port_sz
	else:
		_sf6_portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_sf6_portrait.offset_left = 20.0
		_sf6_portrait.offset_right = 20.0 + port_sz
		_sf6_portrait.offset_top = 0.0
		_sf6_portrait.offset_bottom = port_sz
	_sf6_root.add_child(_sf6_portrait)

	# Info column
	_sf6_info = VBoxContainer.new()
	_sf6_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_info.add_theme_constant_override("separation", 4 if c else 6)
	if _is_player_2:
		_sf6_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_sf6_info.offset_left = -(26.0 + port_sz + bar_w)
		_sf6_info.offset_right = -(26.0 + port_sz)
		_sf6_info.offset_top = 4.0
		_sf6_info.offset_bottom = 4.0 + port_sz + 32.0
	else:
		_sf6_info.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_sf6_info.offset_left = 26.0 + port_sz
		_sf6_info.offset_right = 26.0 + port_sz + bar_w
		_sf6_info.offset_top = 4.0
		_sf6_info.offset_bottom = 4.0 + port_sz + 32.0
	_sf6_root.add_child(_sf6_info)

	# Header row
	_sf6_hdr = HBoxContainer.new()
	_sf6_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_hdr.add_theme_constant_override("separation", 6)
	_sf6_info.add_child(_sf6_hdr)

	_sf6_name_lbl = _make_sf6_label("FIGHTER", name_sz, UITheme.TEXT_PRIMARY)
	_sf6_name_lbl.clip_text = true
	_sf6_role_lbl = _make_sf6_label("", role_sz, UITheme.OFFENCE_COL)
	_sf6_super_lbl = _make_sf6_label("SUPER READY", role_sz, UITheme.FOIL_GOLD)
	_sf6_super_lbl.visible = false
	_sf6_hp_lbl = _make_sf6_label("0 / 0 HP", role_sz, UITheme.TEXT_PRIMARY)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _is_player_2:
		_sf6_hdr.add_child(_sf6_hp_lbl)
		_sf6_hdr.add_child(spacer)
		_sf6_hdr.add_child(_sf6_super_lbl)
		_sf6_hdr.add_child(_sf6_role_lbl)
		_sf6_hdr.add_child(_sf6_name_lbl)
	else:
		_sf6_hdr.add_child(_sf6_name_lbl)
		_sf6_hdr.add_child(_sf6_role_lbl)
		_sf6_hdr.add_child(_sf6_super_lbl)
		_sf6_hdr.add_child(spacer)
		_sf6_hdr.add_child(_sf6_hp_lbl)

	# Skewed HP Bar
	_sf6_hp_bar = SF6WidgetsScript.SkewBar.new()
	_sf6_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_hp_bar.custom_minimum_size = Vector2(bar_w, hp_h)
	_sf6_hp_bar.drain_from_left = _is_player_2
	_sf6_hp_bar.fill_color = Color("b26bff") if _is_player_2 else UITheme.accent()
	_sf6_info.add_child(_sf6_hp_bar)

	# Skewed SP Pips
	_sf6_sp_wrap = HBoxContainer.new()
	_sf6_sp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_sp_wrap.alignment = BoxContainer.ALIGNMENT_END if _is_player_2 else BoxContainer.ALIGNMENT_BEGIN
	_sf6_sp_bar = SF6WidgetsScript.PipsBar.new()
	_sf6_sp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_sp_bar.custom_minimum_size = Vector2(sp_w, sp_h)
	_sf6_sp_bar.align_right = _is_player_2
	_sf6_sp_bar.fill_color = UITheme.DEFENCE_COL
	_sf6_sp_wrap.add_child(_sf6_sp_bar)
	_sf6_info.add_child(_sf6_sp_wrap)

	# Ki Pips (visible only when fighter uses Ki)
	_sf6_ki_wrap = HBoxContainer.new()
	_sf6_ki_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_ki_wrap.visible = false
	_sf6_ki_wrap.alignment = BoxContainer.ALIGNMENT_END if _is_player_2 else BoxContainer.ALIGNMENT_BEGIN
	_sf6_ki_bar = SF6WidgetsScript.PipsBar.new()
	_sf6_ki_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_ki_bar.custom_minimum_size = Vector2(sp_w * 0.72, 7.0 if c else 9.0)
	_sf6_ki_bar.align_right = _is_player_2
	_sf6_ki_bar.count = CharacterData.MAX_KI
	_sf6_ki_bar.filled = 0
	_sf6_ki_bar.fill_color = UITheme.FOIL_GOLD
	_sf6_ki_wrap.add_child(_sf6_ki_bar)
	_sf6_info.add_child(_sf6_ki_wrap)

	# Status Pills Row
	_sf6_status_row = HBoxContainer.new()
	_sf6_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_status_row.add_theme_constant_override("separation", 4)
	_sf6_status_row.alignment = BoxContainer.ALIGNMENT_END if _is_player_2 else BoxContainer.ALIGNMENT_BEGIN
	_sf6_info.add_child(_sf6_status_row)

	_sf6_portrait_base_pos = _sf6_portrait.position


func setup(character: CharacterData) -> void:
	_cached_character = character
	var class_string: String = ClassFactory.class_enum_to_string(character.class_type)
	_is_boss = false
	for eq: EquipmentData in character.equipment:
		if eq is BossModifierData:
			_is_boss = true
			break

	if name_label != null:
		name_label.text = character.character_name + " (" + class_string + ")"
	if _sf6_name_lbl != null:
		if _is_boss:
			_sf6_name_lbl.text = "BOSS: " + character.character_name.to_upper()
			_sf6_name_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
		else:
			_sf6_name_lbl.text = character.character_name.to_upper()
			_sf6_name_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	if hp_bar != null:
		hp_bar.max_value = character.max_hp
		hp_bar.value = character.current_hp
	if sp_bar != null:
		sp_bar.max_value = character.max_sp
		sp_bar.value = character.current_sp

	if _sf6_hp_bar != null:
		var max_f: float = float(maxi(1, character.max_hp))
		_sf6_hp_bar.ratio = float(character.current_hp) / max_f
		_sf6_hp_bar.ghost_ratio = _sf6_hp_bar.ratio
		_sf6_hp_bar.preview_ratio = -1.0
	if _sf6_sp_bar != null:
		_sf6_sp_bar.count = maxi(1, character.max_sp)
		_sf6_sp_bar.filled = character.current_sp
		_sf6_sp_bar.preview_filled = -1

	if _sf6_portrait != null and character.portrait != null:
		_sf6_portrait.texture = character.portrait
		_sf6_portrait.self_modulate = Color(1.18, 0.72, 0.72, 1.0) if _is_boss else Color.WHITE

	_update_bar_visual_state(character)
	_update_role_and_super(character)


func configure_visuals(is_player_2: bool) -> void:
	_is_player_2 = is_player_2
	scale = Vector2.ONE
	if background != null:
		background.visible = false
	if portrait != null:
		portrait.visible = false
	_build_sf6_hud()
	if _cached_character != null:
		setup(_cached_character)
	call_deferred("_cache_portrait_base_pos")


func _cache_portrait_base_pos() -> void:
	if _sf6_portrait != null:
		_sf6_portrait_base_pos = _sf6_portrait.position


func update_stats(character: CharacterData, opportunity: int, opening: int, bide_active: bool) -> void:
	_cached_character = character
	_is_previewing = false

	if hp_bar != null:
		hp_bar.max_value = character.max_hp
		hp_bar.value = character.current_hp
	if sp_bar != null:
		sp_bar.max_value = character.max_sp
		sp_bar.value = character.current_sp

	if _sf6_hp_bar != null:
		var target_r: float = float(character.current_hp) / float(maxi(1, character.max_hp))
		if _hp_tween != null and _hp_tween.is_valid():
			_hp_tween.kill()
		if _hp_ghost_tween != null and _hp_ghost_tween.is_valid():
			_hp_ghost_tween.kill()

		if target_r < _sf6_hp_bar.ghost_ratio:
			_hp_tween = create_tween()
			_hp_tween.tween_property(_sf6_hp_bar, "ratio", target_r, 0.18).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)
			_hp_ghost_tween = create_tween()
			_hp_ghost_tween.tween_interval(0.28)
			_hp_ghost_tween.tween_property(_sf6_hp_bar, "ghost_ratio", target_r, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_sf6_hp_bar.ratio = target_r
			_sf6_hp_bar.ghost_ratio = target_r
		_sf6_hp_bar.preview_ratio = -1.0

	if _sf6_sp_bar != null:
		_sf6_sp_bar.count = maxi(1, character.max_sp)
		_sf6_sp_bar.filled = character.current_sp
		_sf6_sp_bar.preview_filled = -1

	_update_bar_visual_state(character)
	_update_role_and_super(character)
	_update_status_icons(character, opportunity, opening, bide_active)
	_update_combo_badge(character.combo_action_count)


func _update_bar_visual_state(character: CharacterData) -> void:
	if character == null:
		return
	var max_hp_f: float = float(maxi(1, character.max_hp))
	var ratio: float = float(character.current_hp) / max_hp_f
	var is_danger: bool = character.current_hp > 0 and ((character.max_hp >= 4 and character.current_hp <= 2) or ratio <= 0.25)

	if _sf6_hp_bar != null:
		if is_danger:
			_sf6_hp_bar.fill_color = UITheme.OFFENCE_COL
			_start_danger_pulse()
		elif _is_boss:
			_stop_danger_pulse()
			_sf6_hp_bar.fill_color = UITheme.FOIL_GOLD
		else:
			_stop_danger_pulse()
			_sf6_hp_bar.fill_color = Color("b26bff") if _is_player_2 else UITheme.accent()

	if _sf6_hp_lbl != null:
		_sf6_hp_lbl.text = "%d / %d HP" % [character.current_hp, character.max_hp]
		_sf6_hp_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL if is_danger else UITheme.TEXT_PRIMARY)

	if _sf6_ki_wrap != null and _sf6_ki_bar != null:
		var ki_on: bool = true if SettingsManager == null else SettingsManager.is_ki_dlc_enabled()
		var show_ki: bool = ki_on and (character.has_ascended_mechanic or character.current_ki > 0)
		_sf6_ki_wrap.visible = show_ki
		if show_ki:
			_sf6_ki_bar.count = maxi(1, character.max_ki)
			_sf6_ki_bar.filled = character.current_ki
			_sf6_ki_bar.fill_color = UITheme.FOIL_GOLD if character.is_ascended() else UITheme.DEFENCE_COL


func _start_danger_pulse() -> void:
	if DisplayServer.get_name() == "headless" or _sf6_hp_bar == null:
		return
	if _sf6_danger_tween != null and _sf6_danger_tween.is_valid():
		return
	_sf6_danger_tween = create_tween().set_loops()
	_sf6_danger_tween.tween_property(_sf6_hp_bar, "modulate:a", 0.65, 0.45).set_trans(Tween.TRANS_SINE)
	_sf6_danger_tween.tween_property(_sf6_hp_bar, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _stop_danger_pulse() -> void:
	if _sf6_danger_tween != null and _sf6_danger_tween.is_valid():
		_sf6_danger_tween.kill()
	_sf6_danger_tween = null
	if _sf6_hp_bar != null:
		_sf6_hp_bar.modulate.a = 1.0


func _update_role_and_super(character: CharacterData) -> void:
	var my_id: int = 2 if _is_player_2 else 1
	var attacker_id: int = GameManager.get_attacker()

	if _sf6_role_lbl != null:
		if attacker_id == 0:
			_sf6_role_lbl.text = ""
		elif attacker_id == my_id:
			_sf6_role_lbl.text = "DEFENCE  ·  " if false else ("OFFENCE  ·  " if _is_player_2 else "  ·  OFFENCE")
			_sf6_role_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
		else:
			_sf6_role_lbl.text = "DEFENCE  ·  " if _is_player_2 else "  ·  DEFENCE"
			_sf6_role_lbl.add_theme_color_override("font_color", UITheme.DEFENCE_COL)

	if _sf6_super_lbl != null and character != null:
		var st: MatchState = GameManager.state
		var wall_mom: int = GameManager.get_wall_momentum(my_id)
		var latched: bool = st.p2_super_unlocked if my_id == 2 else st.p1_super_unlocked
		var can_super: bool = (not character.has_used_super) and (not GameManager.is_super_disabled(my_id)) and (st.momentum == wall_mom or latched)
		_sf6_super_lbl.visible = can_super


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
		UITheme.apply_display_font(_combo_label, 22)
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
	if _sf6_info != null:
		var bx: float = _sf6_info.global_position.x + (0.0 if _is_player_2 else _sf6_info.size.x - 120.0)
		_combo_label.global_position = Vector2(bx, _sf6_info.global_position.y + 84.0)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _is_player_2 else HORIZONTAL_ALIGNMENT_RIGHT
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
	if _sf6_sp_bar != null:
		_sf6_sp_bar.preview_filled = sp_after if sp_delta < 0 else -1
	if _sf6_hp_bar != null:
		var max_f: float = float(maxi(1, _cached_character.max_hp))
		_sf6_hp_bar.preview_ratio = (float(hp_after) / max_f) if hp_delta < 0 else -1.0
	if _sf6_hp_lbl != null and hp_delta < 0:
		var tag: String = " [RAGE]" if is_rage else ""
		_sf6_hp_lbl.text = "%d→%d / %d HP%s" % [_cached_character.current_hp, hp_after, _cached_character.max_hp, tag]
		_sf6_hp_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL)


func clear_cost_preview() -> void:
	if not _is_previewing:
		return
	_is_previewing = false
	if _sf6_sp_bar != null:
		_sf6_sp_bar.preview_filled = -1
	if _sf6_hp_bar != null:
		_sf6_hp_bar.preview_ratio = -1.0
	if _cached_character != null:
		_update_bar_visual_state(_cached_character)


func _update_status_icons(character: CharacterData, opportunity: int, opening: int, bide_active: bool) -> void:
	if _sf6_status_row == null:
		return
	for child: Node in _sf6_status_row.get_children():
		child.queue_free()

	if bide_active or character.patient_bide_stacks > 0:
		var bide_stacks: int = character.patient_bide_stacks if character.patient_bide_stacks > 0 else 1
		_add_icon("Bide", "BIDE +%d" % bide_stacks, "Bide: +%d Damage on next damaging Offence action" % bide_stacks, Color(0.3, 1.0, 1.0))
	if opportunity > 0:
		_add_icon("Opportunity", "OPP +%d" % opportunity, "Opportunity: Next action costs %d less SP & gains +%d Momentum" % [opportunity, opportunity], UITheme.FOIL_GOLD)
	if opening > 0:
		_add_icon("Opening", "OPEN %d" % opening, "Opening Lvl %d: Vulnerable to Counters" % opening, Color(1.0, 0.60, 0.20))
	if character.is_ascended():
		_add_icon("Ascended", "ASCENDED", "Ascended Form: Actions cost -1 SP (min 0) and gain +1 Momentum", UITheme.FOIL_GOLD)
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
	pill.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(tint.r * 0.16, tint.g * 0.16, tint.b * 0.16, 0.95), tint, 1, 2, 5, 1))

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)

	var icon_tex: Texture2D = preload("res://Scripts/UI/IconRegistry.gd").get_status_icon(icon_name)
	if icon_tex != null:
		var icon: TextureRect = TextureRect.new()
		icon.texture = icon_tex
		icon.custom_minimum_size = Vector2(12, 12)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(icon)

	var txt_lbl: Label = Label.new()
	txt_lbl.text = short_label
	UITheme.apply_display_font(txt_lbl, 9)
	txt_lbl.add_theme_color_override("font_color", tint.lerp(Color.WHITE, 0.25))
	txt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(txt_lbl)

	_sf6_status_row.add_child(pill)


func _reset_portrait_tweens() -> void:
	if _portrait_tween != null and _portrait_tween.is_valid():
		_portrait_tween.kill()
	if _portrait_flash_tween != null and _portrait_flash_tween.is_valid():
		_portrait_flash_tween.kill()
	if _sf6_portrait != null:
		_sf6_portrait.position = _sf6_portrait_base_pos
		_sf6_portrait.scale = Vector2.ONE
		_sf6_portrait.modulate = Color.WHITE


func play_attack_animation(direction: Vector2) -> void:
	if _sf6_portrait == null or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var d: Vector2 = direction * 0.4
	_portrait_tween = create_tween()
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos - (d * 0.3), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos + d, 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos, 0.22).set_delay(0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_hit_animation() -> void:
	if _sf6_portrait == null or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var knock_x: float = 14.0 if _is_player_2 else -14.0
	_portrait_flash_tween = create_tween()
	_portrait_flash_tween.tween_property(_sf6_portrait, "modulate", Color(2.4, 2.4, 2.4, 1.0), 0.04)
	_portrait_flash_tween.tween_property(_sf6_portrait, "modulate", Color.WHITE, 0.22)

	_portrait_tween = create_tween()
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos + Vector2(knock_x, -3.0), 0.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos + Vector2(-knock_x * 0.25, 2.0), 0.06)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func play_dodge_animation() -> void:
	if _sf6_portrait == null or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var back_x: float = 20.0 if _is_player_2 else -20.0
	_portrait_tween = create_tween().set_parallel(true)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos + Vector2(back_x, 4.0), 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(_sf6_portrait, "modulate:a", 0.45, 0.08)
	_portrait_tween.chain().tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_portrait_tween.parallel().tween_property(_sf6_portrait, "modulate:a", 1.0, 0.22)


func play_parry_animation() -> void:
	if _sf6_portrait == null or DisplayServer.get_name() == "headless":
		return
	_reset_portrait_tweens()
	var fwd_x: float = -12.0 if _is_player_2 else 12.0
	_portrait_flash_tween = create_tween()
	_portrait_flash_tween.tween_property(_sf6_portrait, "modulate", Color(1.9, 1.9, 1.9, 1.0), 0.05)
	_portrait_flash_tween.tween_property(_sf6_portrait, "modulate", Color.WHITE, 0.18)

	_portrait_tween = create_tween().set_parallel(true)
	_portrait_tween.tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos + Vector2(fwd_x, 0.0), 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_portrait_tween.tween_property(_sf6_portrait, "scale", Vector2(1.10, 1.10), 0.06)
	_portrait_tween.chain().tween_property(_sf6_portrait, "position", _sf6_portrait_base_pos, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_portrait_tween.parallel().tween_property(_sf6_portrait, "scale", Vector2.ONE, 0.20)

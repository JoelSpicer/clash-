extends Control

const PRESETS_DIR: String = "res://Data/Presets/"
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const DIFFICULTY_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]
const AI_STYLE_OPTIONS: Array[String] = ["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"]
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

enum MatchMode { P1_VS_CPU = 0, CPU_VS_CPU = 1, LOCAL_2P = 2, ONLINE_1V1 = 3 }

@onready var margin_container: MarginContainer = $MarginContainer
@onready var main_hbox: HBoxContainer = $MarginContainer/HBoxContainer
@onready var p1_column: VBoxContainer = $MarginContainer/HBoxContainer/P1_Column
@onready var p1_option: OptionButton = $MarginContainer/HBoxContainer/P1_Column/ClassOption
@onready var p1_portrait: TextureRect = $MarginContainer/HBoxContainer/P1_Column/Portrait
@onready var p1_stats_label: Label = $MarginContainer/HBoxContainer/P1_Column/StatsLabel

@onready var p2_column: VBoxContainer = $MarginContainer/HBoxContainer/P2_Column
@onready var p2_option: OptionButton = $MarginContainer/HBoxContainer/P2_Column/ClassOption
@onready var p2_portrait: TextureRect = $MarginContainer/HBoxContainer/P2_Column/Portrait
@onready var p2_stats_label: Label = $MarginContainer/HBoxContainer/P2_Column/StatsLabel
@onready var p2_mode_btn: Button = $MarginContainer/HBoxContainer/P2_Column/P2_Mode_Button

@onready var vs_column: VBoxContainer = $MarginContainer/HBoxContainer/VS_Column
@onready var arena_option: OptionButton = $MarginContainer/HBoxContainer/VS_Column/ArenaOption
@onready var diff_label: Label = $MarginContainer/HBoxContainer/VS_Column/DiffLabel
@onready var difficulty_option: OptionButton = $MarginContainer/HBoxContainer/VS_Column/DifficultyOption
@onready var fight_btn: Button = $MarginContainer/HBoxContainer/VS_Column/QuickFightButton

var roster_entries: Array[Dictionary] = []
var preset_entries: Array[Dictionary] = []
var builder_btn: Button = null
var _p1_sprite_preview: FighterSpritePreview = null
var _p2_sprite_preview: FighterSpritePreview = null
var _ai_style_opt: OptionButton = null

var _match_mode: MatchMode = MatchMode.P1_VS_CPU
var _online_searching: bool = false
var _online_panel: VBoxContainer = null
var _room_input: LineEdit = null
var _gen_room_btn: Button = null
var _timer_toggle: CheckButton = null
var _bo3_toggle: CheckButton = null
var _local_server_toggle: CheckButton = null
var _online_status_lbl: Label = null
var _hazards_toggle: CheckButton = null


func _ready() -> void:
	_load_roster()
	_setup_match_options()
	_add_custom_builder_button()
	_setup_sprite_previews()
	_build_online_panel()
	_apply_responsive_layout()

	if NetworkManager != null and NetworkManager.pending_online_lobby:
		_match_mode = MatchMode.ONLINE_1V1
		NetworkManager.pending_online_lobby = false
	elif GameManager.p1_is_cpu:
		_match_mode = MatchMode.CPU_VS_CPU
	elif GameManager.p2_is_custom:
		_match_mode = MatchMode.LOCAL_2P
	else:
		_match_mode = MatchMode.P1_VS_CPU

	_populate_roster_dropdown(p2_option, roster_entries)
	if roster_entries.size() > 1:
		p2_option.selected = 1
	elif roster_entries.size() > 0:
		p2_option.selected = 0

	p1_option.item_selected.connect(func(_idx: int) -> void: _update_previews())
	p2_option.item_selected.connect(func(_idx: int) -> void: _update_previews())
	fight_btn.pressed.connect(_on_fight_pressed)
	p2_mode_btn.pressed.connect(_on_p2_mode_toggle)

	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	if NetworkManager != null and not NetworkManager.server_notice_received.is_connected(_on_server_notice_received):
		NetworkManager.server_notice_received.connect(_on_server_notice_received)

	_update_p2_mode_visuals()
	_update_previews()

	if NetworkManager != null and NetworkManager.last_server_notice != "" and _match_mode == MatchMode.ONLINE_1V1:
		_set_online_status(NetworkManager.last_server_notice, Color.SALMON)


func _exit_tree() -> void:
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)
	if NetworkManager != null and NetworkManager.server_notice_received.is_connected(_on_server_notice_received):
		NetworkManager.server_notice_received.disconnect(_on_server_notice_received)


func _apply_responsive_layout() -> void:
	var is_compact: bool = SettingsManager != null and SettingsManager.is_compact_ui()
	if margin_container != null:
		margin_container.add_theme_constant_override("margin_left", 20 if is_compact else 14)
		margin_container.add_theme_constant_override("margin_right", 20 if is_compact else 14)
		margin_container.add_theme_constant_override("margin_top", 12)
		margin_container.add_theme_constant_override("margin_bottom", 10)

	if main_hbox != null:
		main_hbox.add_theme_constant_override("separation", 16 if is_compact else 20)
		var col_cards: Array[Array] = [
			[p1_column, "P1 FIGHTER", UITheme.OFFENCE_COL, 1.05],
			[vs_column, "VERSUS CONFIG", UITheme.accent(), 0.90],
			[p2_column, "OPPONENT / ONLINE", UITheme.DEFENCE_COL, 1.05],
		]
		for spec: Array in col_cards:
			var col: Control = spec[0] as Control
			if col == null or col.get_parent() != main_hbox:
				continue
			var idx: int = col.get_index()
			var card: PanelContainer = PanelContainer.new()
			UITheme.apply_sf6_card(card, spec[2] as Color, 3, 2, 12, 10)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			card.size_flags_stretch_ratio = float(spec[3])
			card.clip_contents = true

			var vb: VBoxContainer = VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 6)
			card.add_child(vb)

			var hdr: Label = Label.new()
			hdr.text = str(spec[1])
			hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UITheme.apply_display_font(hdr, 14 if is_compact else 16)
			hdr.add_theme_color_override("font_color", spec[2] as Color)
			vb.add_child(hdr)

			var sep: ColorRect = ColorRect.new()
			sep.custom_minimum_size = Vector2(0, 1)
			sep.color = Color(1.0, 1.0, 1.0, 0.14)
			vb.add_child(sep)

			main_hbox.add_child(card)
			main_hbox.move_child(card, idx)
			col.reparent(vb)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if p1_column != null:
		p1_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p1_column.custom_minimum_size = Vector2(210.0, 0.0)
		p1_column.add_theme_constant_override("separation", 8)

	if p2_column != null:
		p2_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p2_column.custom_minimum_size = Vector2(210.0, 0.0)
		p2_column.add_theme_constant_override("separation", 8)

	if vs_column != null:
		vs_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vs_column.custom_minimum_size = Vector2(196.0, 0.0)
		vs_column.add_theme_constant_override("separation", 7)

	for opt: OptionButton in [p1_option, p2_option]:
		if opt != null:
			opt.fit_to_longest_item = false
			opt.clip_text = true
			opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			opt.custom_minimum_size = Vector2(180.0, 34.0)
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if p2_mode_btn != null:
		p2_mode_btn.clip_text = true
		p2_mode_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p2_mode_btn.custom_minimum_size = Vector2(180.0, 34.0)
		p2_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_sf6_button(p2_mode_btn, UITheme.DEFENCE_COL, 13)

	for lbl: Label in [p1_stats_label, p2_stats_label]:
		if lbl != null:
			lbl.custom_minimum_size = Vector2(180.0, 52.0)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	for opt_c: OptionButton in [arena_option, difficulty_option, _ai_style_opt]:
		if opt_c != null:
			opt_c.fit_to_longest_item = false
			opt_c.clip_text = true
			opt_c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			opt_c.custom_minimum_size = Vector2(180.0, 32.0)
			opt_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if fight_btn != null:
		fight_btn.custom_minimum_size = Vector2(180.0, 46.0 if is_compact else 52.0)
		fight_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_primary_cta(fight_btn, UITheme.accent(), 18 if is_compact else 20)

	if builder_btn != null:
		builder_btn.custom_minimum_size = Vector2(180.0, 34.0)
		builder_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_sf6_button(builder_btn, UITheme.get_color("border_subtle"), 13)


func _setup_sprite_previews() -> void:
	if p1_portrait != null and _p1_sprite_preview == null:
		_p1_sprite_preview = FighterSpritePreviewScript.new()
		_p1_sprite_preview.name = "P1SpritePreview"
		_p1_sprite_preview.custom_minimum_size = Vector2(180.0, 185.0)
		_p1_sprite_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_p1_sprite_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var p1_parent: Node = p1_portrait.get_parent()
		if p1_parent != null:
			p1_parent.add_child(_p1_sprite_preview)
			p1_parent.move_child(_p1_sprite_preview, p1_portrait.get_index())
			p1_portrait.visible = false

	if p2_portrait != null and _p2_sprite_preview == null:
		_p2_sprite_preview = FighterSpritePreviewScript.new()
		_p2_sprite_preview.name = "P2SpritePreview"
		_p2_sprite_preview.custom_minimum_size = Vector2(180.0, 185.0)
		_p2_sprite_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_p2_sprite_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var p2_parent: Node = p2_portrait.get_parent()
		if p2_parent != null:
			p2_parent.add_child(_p2_sprite_preview)
			p2_parent.move_child(_p2_sprite_preview, p2_portrait.get_index())
			p2_portrait.visible = false


func _build_online_panel() -> void:
	if p2_column == null or _online_panel != null:
		return
	_online_panel = VBoxContainer.new()
	_online_panel.name = "OnlineLobbyPanel"
	_online_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_online_panel.add_theme_constant_override("separation", 5)
	_online_panel.visible = false
	p2_column.add_child(_online_panel)

	var hdr: Label = Label.new()
	var ver_str: String = NetworkManager.PROTOCOL_VERSION if NetworkManager != null else "1.0.0"
	hdr.text = "ONLINE 1v1 · BETA v%s" % ver_str
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	_online_panel.add_child(hdr)

	var sub: Label = Label.new()
	var my_title: String = RunManager.meta_data.active_title if (RunManager != null and RunManager.meta_data != null and RunManager.meta_data.active_title != "") else "Challenger"
	sub.text = "Premade Presets  ·  Title: %s" % my_title
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	_online_panel.add_child(sub)

	var room_hb: HBoxContainer = HBoxContainer.new()
	room_hb.add_theme_constant_override("separation", 6)
	_online_panel.add_child(room_hb)

	_room_input = LineEdit.new()
	_room_input.name = "RoomCodeInput"
	_room_input.placeholder_text = "PUBLIC (OR 4-CHAR)"
	_room_input.max_length = 4
	_room_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_input.custom_minimum_size = Vector2(80, 28)
	_room_input.text = NetworkManager.pending_room_code if NetworkManager != null else ""
	room_hb.add_child(_room_input)

	_gen_room_btn = Button.new()
	_gen_room_btn.name = "GenRoomBtn"
	_gen_room_btn.text = "RANDOM"
	_gen_room_btn.custom_minimum_size = Vector2(72, 28)
	_gen_room_btn.add_theme_font_size_override("font_size", 11)
	_gen_room_btn.pressed.connect(func() -> void:
		if NetworkManager != null and _room_input != null:
			_room_input.text = NetworkManager.generate_room_code()
	)
	room_hb.add_child(_gen_room_btn)

	var copy_room_btn: Button = Button.new()
	copy_room_btn.text = "COPY"
	copy_room_btn.custom_minimum_size = Vector2(48, 28)
	copy_room_btn.add_theme_font_size_override("font_size", 11)
	copy_room_btn.pressed.connect(func() -> void:
		var code_txt: String = _room_input.text.strip_edges() if _room_input != null else ""
		if code_txt == "":
			_set_online_status("Enter or generate a 4-char room code first.", Color.KHAKI)
			return
		DisplayServer.clipboard_set(code_txt)
		AudioManager.play_sfx("ui_click")
		_set_online_status("Copied room code '%s' to clipboard!" % code_txt, UITheme.ACCENT_CYAN)
	)
	room_hb.add_child(copy_room_btn)

	_timer_toggle = CheckButton.new()
	_timer_toggle.text = "20s Turn Timer"
	_timer_toggle.custom_minimum_size = Vector2(0, 24)
	_timer_toggle.add_theme_font_size_override("font_size", 12)
	_timer_toggle.button_pressed = NetworkManager.turn_timer_enabled if NetworkManager != null else true
	_timer_toggle.toggled.connect(func(on: bool) -> void:
		if NetworkManager != null:
			NetworkManager.turn_timer_enabled = on
	)
	_online_panel.add_child(_timer_toggle)

	_bo3_toggle = CheckButton.new()
	_bo3_toggle.text = "Best of 3 Set"
	_bo3_toggle.custom_minimum_size = Vector2(0, 24)
	_bo3_toggle.add_theme_font_size_override("font_size", 12)
	_bo3_toggle.button_pressed = NetworkManager.bo3_enabled if NetworkManager != null else true
	_bo3_toggle.toggled.connect(func(on: bool) -> void:
		if NetworkManager != null:
			NetworkManager.bo3_enabled = on
	)
	_online_panel.add_child(_bo3_toggle)

	_local_server_toggle = CheckButton.new()
	_local_server_toggle.name = "LocalServerToggle"
	_local_server_toggle.text = "Local Server (localhost:8080)"
	_local_server_toggle.clip_text = true
	_local_server_toggle.custom_minimum_size = Vector2(0, 24)
	_local_server_toggle.add_theme_font_size_override("font_size", 11)
	_local_server_toggle.button_pressed = NetworkManager.use_local_server if NetworkManager != null else false
	_local_server_toggle.toggled.connect(func(on: bool) -> void:
		if NetworkManager != null:
			NetworkManager.use_local_server = on
			_set_online_status("Ready (" + NetworkManager.get_server_url() + ")", Color(0.8, 0.85, 0.92))
	)
	_online_panel.add_child(_local_server_toggle)

	_online_status_lbl = Label.new()
	_online_status_lbl.name = "OnlineStatusLabel"
	_online_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_online_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online_status_lbl.add_theme_font_size_override("font_size", 11)
	var url_s: String = NetworkManager.get_server_url() if NetworkManager != null else ""
	_set_online_status("Ready (" + url_s + ")", Color(0.8, 0.85, 0.92))
	_online_panel.add_child(_online_status_lbl)


func _set_online_status(msg: String, col: Color = Color.WHITE) -> void:
	if _online_status_lbl != null:
		_online_status_lbl.text = msg
		_online_status_lbl.modulate = col


func _add_custom_builder_button() -> void:
	if vs_column == null:
		return
	builder_btn = Button.new()
	builder_btn.name = "CustomFighterBuilderButton"
	builder_btn.text = "CUSTOM FIGHTERS"
	builder_btn.custom_minimum_size = Vector2(210, 42)
	builder_btn.add_theme_font_size_override("font_size", 15)
	builder_btn.pressed.connect(_on_builder_pressed)
	vs_column.add_child(builder_btn)


func _on_builder_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	SceneLoader.change_scene("res://Scenes/CustomFighterBuilder.tscn")


func _load_roster() -> void:
	roster_entries.clear()
	preset_entries.clear()

	# 1. Authored Premade Presets
	for p: PresetCharacter in ContentRegistry.get_enabled_presets(PRESETS_DIR):
		var entry: Dictionary = {
			"kind": "premade",
			"label": "%s [Premade]" % p.character_name,
			"origin_tag": "Premade",
			"preset": p,
			"path": p.resource_path,
		}
		roster_entries.append(entry)
		preset_entries.append(entry)

	# 2. Player-Created Custom Fighters (Class & Sandbox)
	for fdata: Dictionary in CustomFighterStoreScript.list_fighters():
		var is_sb: bool = bool(fdata.get("is_sandbox", false))
		var origin_tag: String = CustomFighterStoreScript.get_origin_tag(is_sb)
		roster_entries.append({
			"kind": "custom",
			"label": "%s [%s]" % [str(fdata.get("name", "Custom")), origin_tag],
			"origin_tag": origin_tag,
			"custom": fdata,
		})


func _populate_roster_dropdown(opt: OptionButton, entries: Array[Dictionary]) -> void:
	var prev_sel: int = opt.selected
	opt.clear()
	for entry: Dictionary in entries:
		opt.add_item(str(entry["label"]))
	if not entries.is_empty():
		opt.selected = clampi(prev_sel if prev_sel >= 0 else 0, 0, entries.size() - 1)


func _setup_match_options() -> void:
	arena_option.clear()
	for arena_name: String in ARENA_OPTIONS:
		arena_option.add_item(arena_name)
	arena_option.selected = 0

	difficulty_option.clear()
	for d_name: String in DIFFICULTY_LABELS:
		difficulty_option.add_item(d_name)
	difficulty_option.selected = clampi(int(GameManager.ai_difficulty), 0, DIFFICULTY_LABELS.size() - 1)
	difficulty_option.tooltip_text = BotDecisionMaker.get_difficulty_description(difficulty_option.selected as GameManager.Difficulty)
	if not difficulty_option.item_selected.is_connected(_on_difficulty_option_selected):
		difficulty_option.item_selected.connect(_on_difficulty_option_selected)

	if _ai_style_opt == null and vs_column != null and difficulty_option != null:
		_ai_style_opt = OptionButton.new()
		_ai_style_opt.name = "AIStyleOption"
		_ai_style_opt.fit_to_longest_item = false
		_ai_style_opt.clip_text = true
		_ai_style_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		for st_name: String in AI_STYLE_OPTIONS:
			_ai_style_opt.add_item("AI: %s" % st_name)
		_ai_style_opt.selected = maxi(0, AI_STYLE_OPTIONS.find(GameManager.selected_ai_personality))
		vs_column.add_child(_ai_style_opt)
		vs_column.move_child(_ai_style_opt, difficulty_option.get_index() + 1)

	if _hazards_toggle == null and vs_column != null and arena_option != null:
		_hazards_toggle = CheckButton.new()
		_hazards_toggle.name = "ArenaHazardsToggle"
		_hazards_toggle.text = "Arena Hazards"
		_hazards_toggle.add_theme_font_size_override("font_size", 12)
		_hazards_toggle.button_pressed = GameManager.quick_match_hazards_enabled
		_hazards_toggle.toggled.connect(func(on: bool) -> void:
			GameManager.quick_match_hazards_enabled = on
		)
		vs_column.add_child(_hazards_toggle)
		vs_column.move_child(_hazards_toggle, arena_option.get_index() + 1)
		arena_option.item_selected.connect(func(_idx: int) -> void: _update_hazard_tooltip())
		_update_hazard_tooltip()


func _update_hazard_tooltip() -> void:
	if _hazards_toggle == null or arena_option == null:
		return
	var sel: String = ARENA_OPTIONS[clampi(arena_option.selected, 0, ARENA_OPTIONS.size() - 1)]
	if sel == "Random":
		_hazards_toggle.tooltip_text = "Enable stage hazards (random arena effect)."
		return
	var info: Dictionary = GameManager.get_arena_hazard_info(sel)
	if info.is_empty():
		_hazards_toggle.tooltip_text = "Enable stage hazards."
	else:
		_hazards_toggle.tooltip_text = "%s: %s" % [str(info.get("name", "")), str(info.get("desc", ""))]


func _get_p1_entries() -> Array[Dictionary]:
	return preset_entries if _match_mode == MatchMode.ONLINE_1V1 else roster_entries


func _build_roster_fighter(idx: int, entries: Array[Dictionary]) -> CharacterData:
	if idx < 0 or idx >= entries.size():
		return null
	var entry: Dictionary = entries[idx]
	if str(entry["kind"]) == "custom":
		return CustomFighterStoreScript.build_character_data(entry["custom"] as Dictionary)
	return ClassFactory.create_from_preset(entry["preset"] as PresetCharacter, true)


func _update_previews() -> void:
	var p1_entries: Array[Dictionary] = _get_p1_entries()
	var p1_data: CharacterData = _build_roster_fighter(p1_option.selected, p1_entries)
	if p1_data != null and p1_option.selected >= 0 and p1_option.selected < p1_entries.size():
		if _p1_sprite_preview != null:
			_p1_sprite_preview.set_fighter(p1_data, false, &"idle")
		else:
			p1_portrait.texture = p1_data.portrait
			p1_portrait.flip_h = false
		p1_stats_label.text = _format_roster_summary(p1_entries[p1_option.selected], p1_data)

	if _match_mode != MatchMode.ONLINE_1V1:
		var p2_data: CharacterData = _build_roster_fighter(p2_option.selected, roster_entries)
		if p2_data != null and p2_option.selected >= 0 and p2_option.selected < roster_entries.size():
			if _p2_sprite_preview != null:
				_p2_sprite_preview.set_fighter(p2_data, true, &"idle")
			else:
				p2_portrait.texture = p2_data.portrait
				p2_portrait.flip_h = true
			p2_stats_label.text = _format_roster_summary(roster_entries[p2_option.selected], p2_data)


func _format_roster_summary(entry: Dictionary, char_data: CharacterData) -> String:
	var class_str: String = ClassFactory.class_enum_to_string(char_data.class_type)
	var origin: String = str(entry.get("origin_tag", "Premade"))
	var line1: String = "[%s]  %s\nHP: %d  |  SP: %d  |  %d Cards" % [
		origin, class_str, char_data.max_hp, char_data.max_sp, char_data.deck.size()
	]
	if str(entry["kind"]) == "custom":
		var fdata: Dictionary = entry["custom"] as Dictionary
		var tier_lbl: String = CustomFighterStoreScript.get_tier_label(str(fdata.get("point_tier", "veteran")))
		return line1 + "\nPoint Buy: " + tier_lbl
	var preset: PresetCharacter = entry["preset"] as PresetCharacter
	if preset.extra_skills.is_empty():
		return line1
	return line1 + "\nSignature: " + ", ".join(preset.extra_skills)


func _on_p2_mode_toggle() -> void:
	if _online_searching:
		return
	match _match_mode:
		MatchMode.P1_VS_CPU:
			_match_mode = MatchMode.LOCAL_2P
		MatchMode.LOCAL_2P:
			_match_mode = MatchMode.CPU_VS_CPU
		MatchMode.CPU_VS_CPU:
			_match_mode = MatchMode.ONLINE_1V1
		MatchMode.ONLINE_1V1:
			_match_mode = MatchMode.P1_VS_CPU

	GameManager.p1_is_cpu = (_match_mode == MatchMode.CPU_VS_CPU)
	GameManager.p2_is_custom = (_match_mode == MatchMode.LOCAL_2P)
	_update_p2_mode_visuals()
	_update_previews()


func _update_p2_mode_visuals() -> void:
	var is_online: bool = (_match_mode == MatchMode.ONLINE_1V1)
	var show_ai: bool = (_match_mode == MatchMode.P1_VS_CPU or _match_mode == MatchMode.CPU_VS_CPU)

	match _match_mode:
		MatchMode.CPU_VS_CPU:
			p2_mode_btn.text = "MODE: CPU vs CPU (SPECTATE)"
			p2_mode_btn.modulate = Color(0.55, 0.85, 1.0)
		MatchMode.LOCAL_2P:
			p2_mode_btn.text = "MODE: P1 vs P2 (LOCAL)"
			p2_mode_btn.modulate = Color(0.55, 1.0, 0.65)
		MatchMode.ONLINE_1V1:
			p2_mode_btn.text = "MODE: ONLINE 1v1"
			p2_mode_btn.modulate = Color(1.0, 0.88, 0.35)
		_:
			p2_mode_btn.text = "MODE: PLAYER vs CPU"
			p2_mode_btn.modulate = Color.WHITE

	_populate_roster_dropdown(p1_option, _get_p1_entries())

	if _online_panel != null:
		_online_panel.visible = is_online
	p2_option.visible = not is_online
	p2_stats_label.visible = not is_online
	if _p2_sprite_preview != null:
		_p2_sprite_preview.visible = not is_online
	elif p2_portrait != null:
		p2_portrait.visible = not is_online

	arena_option.visible = not is_online
	if builder_btn != null:
		builder_btn.visible = not is_online
	diff_label.visible = show_ai
	difficulty_option.visible = show_ai
	if _ai_style_opt != null:
		_ai_style_opt.visible = show_ai

	if is_online:
		fight_btn.text = "CANCEL SEARCH" if _online_searching else "FIND MATCH"
		fight_btn.disabled = preset_entries.is_empty()
	else:
		fight_btn.text = "FIGHT!"
		fight_btn.disabled = roster_entries.is_empty()


func _set_online_controls_enabled(enabled: bool) -> void:
	p1_option.disabled = not enabled
	p2_mode_btn.disabled = not enabled
	if _room_input != null: _room_input.editable = enabled
	if _gen_room_btn != null: _gen_room_btn.disabled = not enabled
	if _timer_toggle != null: _timer_toggle.disabled = not enabled
	if _bo3_toggle != null: _bo3_toggle.disabled = not enabled
	if _local_server_toggle != null: _local_server_toggle.disabled = not enabled


func _on_fight_pressed() -> void:
	if _match_mode == MatchMode.ONLINE_1V1:
		_handle_online_fight_pressed()
		return
	if roster_entries.is_empty() or fight_btn.disabled:
		return
	fight_btn.disabled = true

	RunManager.clear_active_run_state()
	TrialManager.clear_active_trial()
	TutorialManager.clear_active_tutorial()
	GameManager.rival_intro_override = ""

	GameManager.p1_is_cpu = (_match_mode == MatchMode.CPU_VS_CPU)
	GameManager.p2_is_custom = (_match_mode == MatchMode.LOCAL_2P)
	GameManager.ai_difficulty = difficulty_option.selected as GameManager.Difficulty

	var selected_env: String = ARENA_OPTIONS[arena_option.selected]
	if selected_env == "Random":
		selected_env = GameManager.ALL_ARENAS.pick_random()
	GameManager.apply_environment_rules(selected_env)
	if AudioManager.has_method("play_location_music"):
		AudioManager.play_location_music(selected_env)
		AudioManager.set_music_intensity(0.0, 0.0)

	var p1: CharacterData = _build_roster_fighter(p1_option.selected, roster_entries)
	var p2: CharacterData = _build_roster_fighter(p2_option.selected, roster_entries)
	if p1 == null or p2 == null:
		printerr("MenuQuick: Failed to build fighters.")
		fight_btn.disabled = false
		return

	if _ai_style_opt != null:
		var style_str: String = AI_STYLE_OPTIONS[clampi(_ai_style_opt.selected, 0, AI_STYLE_OPTIONS.size() - 1)]
		GameManager.selected_ai_personality = style_str
		var explicit_ai: AIBehavior = ClassFactory.create_ai_profile_by_name(style_str)
		if explicit_ai != null:
			p2.ai_profile = explicit_ai
			if GameManager.p1_is_cpu:
				p1.ai_profile = ClassFactory.create_ai_profile_by_name(style_str)

	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")


func _handle_online_fight_pressed() -> void:
	if _online_searching:
		if NetworkManager != null:
			NetworkManager.cancel_connection()
		_online_searching = false
		_set_online_controls_enabled(true)
		_update_p2_mode_visuals()
		_set_online_status("Search cancelled.", Color(0.8, 0.85, 0.92))
		return

	if preset_entries.is_empty():
		_set_online_status("No playable character presets found.", Color.SALMON)
		return

	if NetworkManager != null:
		NetworkManager.last_server_notice = ""
	_online_searching = true
	_set_online_controls_enabled(false)
	_update_p2_mode_visuals()
	_set_online_status("Connecting to " + NetworkManager.get_server_url() + "...", Color.KHAKI)

	var err: Error = NetworkManager.join_server()
	if err != OK:
		_online_searching = false
		_set_online_controls_enabled(true)
		_update_p2_mode_visuals()
		_set_online_status("Failed to start connection (Error " + str(err) + ").", Color.SALMON)


func _on_connected_to_server() -> void:
	if _match_mode != MatchMode.ONLINE_1V1 or not _online_searching:
		return
	NetworkManager.server_verify_protocol.rpc_id(1, NetworkManager.PROTOCOL_VERSION)
	var room_code: String = NetworkManager.sanitize_room_code(_room_input.text if _room_input != null else "")
	NetworkManager.pending_room_code = room_code
	var room_tag: String = ("Room " + room_code) if room_code != "" else "Public Queue"
	_set_online_status("Connected (%s)! Waiting for opponent..." % room_tag, Color.LIGHT_GREEN)

	var idx: int = clampi(p1_option.selected, 0, preset_entries.size() - 1)
	var my_char_path: String = str(preset_entries[idx].get("path", ""))
	NetworkManager.register_player_in_room.rpc_id(
		1, my_char_path, room_code, NetworkManager.turn_timer_enabled, NetworkManager.bo3_enabled
	)


func _on_server_notice_received(message: String, is_error: bool) -> void:
	if _match_mode == MatchMode.ONLINE_1V1:
		_set_online_status(message, Color(1.0, 0.45, 0.45) if is_error else Color(0.85, 0.9, 1.0))


func _on_connection_failed() -> void:
	if _match_mode != MatchMode.ONLINE_1V1:
		return
	NetworkManager.cancel_connection()
	_online_searching = false
	_set_online_controls_enabled(true)
	_update_p2_mode_visuals()
	_set_online_status("Connection failed: could not reach " + NetworkManager.get_server_url(), Color.SALMON)


func _on_server_disconnected() -> void:
	if _match_mode != MatchMode.ONLINE_1V1:
		return
	_online_searching = false
	_set_online_controls_enabled(true)
	_update_p2_mode_visuals()
	if NetworkManager != null and NetworkManager.last_server_notice != "":
		_set_online_status(NetworkManager.last_server_notice, Color.SALMON)
	else:
		_set_online_status("Disconnected from server. Click Find Match to retry.", Color.ORANGE)


func _on_difficulty_option_selected(idx: int) -> void:
	if difficulty_option != null:
		difficulty_option.tooltip_text = BotDecisionMaker.get_difficulty_description(idx as GameManager.Difficulty)

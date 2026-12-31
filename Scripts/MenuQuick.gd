extends Control

const PRESETS_DIR: String = "res://Data/Presets/"
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const DIFFICULTY_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]
const AI_STYLE_OPTIONS: Array[String] = ["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"]
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const SF6WidgetsScript = preload("res://Scripts/UI/SF6Widgets.gd")

enum MatchMode { P1_VS_CPU = 0, CPU_VS_CPU = 1, LOCAL_2P = 2, ONLINE_1V1 = 3 }

const CLASS_ACCENTS: Dictionary = {
	CharacterData.ClassType.HEAVY: Color("ff4d2e"),
	CharacterData.ClassType.PATIENT: Color("47b8ff"),
	CharacterData.ClassType.QUICK: Color("33f0a0"),
	CharacterData.ClassType.TECHNICAL: Color("a6b8ff"),
	CharacterData.ClassType.ASCENDANT: Color("ffd036"),
	CharacterData.ClassType.SHINOBI: Color("b26bff"),
	CharacterData.ClassType.DUELIST: Color("c8ff2e"),
}

# Legacy @onready refs kept alive for syncing & network callbacks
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

# --- SF6 CLASS-FIRST SELECTOR STATE ---
var _sf6_vs_root: Control = null
var _active_pick_side: int = 1
var _p1_class_key: int = 0   # ClassType int, or -1 for CUSTOM
var _p2_class_key: int = 1
var _p1_pick_btn: Button = null
var _p2_pick_btn: Button = null
var _p1_name_lbl: Label = null
var _p1_tier_lbl: Label = null
var _p1_hp_bar: SF6WidgetsScript.SkewBar = null
var _p1_sp_bar: SF6WidgetsScript.SkewBar = null
var _p1_meta_lbl: Label = null
var _p1_variant_row: HBoxContainer = null

var _p2_fighter_box: VBoxContainer = null
var _p2_name_lbl: Label = null
var _p2_tier_lbl: Label = null
var _p2_hp_bar: SF6WidgetsScript.SkewBar = null
var _p2_sp_bar: SF6WidgetsScript.SkewBar = null
var _p2_meta_lbl: Label = null
var _p2_variant_row: HBoxContainer = null
var _roster_strip_row: HBoxContainer = null
var _roster_tiles: Dictionary = {} # class_key (int or -1) -> Button


func _ready() -> void:
	clip_contents = true
	_load_roster()
	_setup_match_options()
	_add_custom_builder_button()
	_build_online_panel()
	_build_sf6_versus_select()

	if NetworkManager != null and NetworkManager.pending_online_lobby:
		_match_mode = MatchMode.ONLINE_1V1
		NetworkManager.pending_online_lobby = false
	elif GameManager.p1_is_cpu:
		_match_mode = MatchMode.CPU_VS_CPU
	elif GameManager.p2_is_custom:
		_match_mode = MatchMode.LOCAL_2P
	else:
		_match_mode = MatchMode.P1_VS_CPU

	var playable: Array[CharacterData.ClassType] = ClassFactory.get_playable_classes()
	if playable.size() > 0:
		_p1_class_key = int(playable[0])
	if playable.size() > 1:
		_p2_class_key = int(playable[1])
	elif playable.size() > 0:
		_p2_class_key = int(playable[0])

	_populate_roster_dropdown(p2_option, roster_entries)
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
	_select_class_for_side(1, _p1_class_key, false)
	_select_class_for_side(2, _p2_class_key, false)
	_rebuild_roster_strip()
	_refresh_pick_buttons()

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


func _make_lbl(txt: String, sz: int, col: Color, display: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", col)
	if display:
		UITheme.apply_display_font(l, sz)
	else:
		l.add_theme_font_size_override("font_size", sz)
	return l


func _build_sf6_versus_select() -> void:
	if margin_container != null:
		margin_container.visible = false
	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var strip_h: float = 96.0 if c else 112.0

	_sf6_vs_root = Control.new()
	_sf6_vs_root.name = "SF6VersusRoot"
	_sf6_vs_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sf6_vs_root)

	# --- TOP SPLIT STAGE ---
	var stage_hb: HBoxContainer = HBoxContainer.new()
	stage_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_hb.offset_left = 18.0
	stage_hb.offset_right = -18.0
	stage_hb.offset_top = 10.0
	stage_hb.offset_bottom = -(strip_h + 14.0)
	stage_hb.add_theme_constant_override("separation", 12)
	_sf6_vs_root.add_child(stage_hb)

	# P1 Card
	var p1_card: PanelContainer = PanelContainer.new()
	p1_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_sf6_card(p1_card, UITheme.OFFENCE_COL, 4, 2, 12, 10)
	p1_card.clip_contents = true
	stage_hb.add_child(p1_card)

	var p1_vb: VBoxContainer = VBoxContainer.new()
	p1_vb.add_theme_constant_override("separation", 6)
	p1_card.add_child(p1_vb)

	var p1_hdr: HBoxContainer = HBoxContainer.new()
	p1_hdr.add_theme_constant_override("separation", 8)
	p1_vb.add_child(p1_hdr)
	var p1_tag: Button = Button.new()
	p1_tag.text = "P1"
	p1_tag.focus_mode = Control.FOCUS_NONE
	UITheme.apply_sf6_button(p1_tag, UITheme.OFFENCE_COL, 12, 8, 2)
	p1_tag.pressed.connect(func() -> void: _set_active_pick_side(1))
	p1_hdr.add_child(p1_tag)
	_p1_name_lbl = _make_lbl("P1 FIGHTER", 20 if c else 24, UITheme.TEXT_PRIMARY, true)
	_p1_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_name_lbl.clip_text = true
	p1_hdr.add_child(_p1_name_lbl)
	_p1_tier_lbl = _make_lbl("ROOKIE", 12, UITheme.accent(), true)
	p1_hdr.add_child(_p1_tier_lbl)

	_p1_sprite_preview = FighterSpritePreviewScript.new()
	_p1_sprite_preview.name = "P1SpritePreview"
	_p1_sprite_preview.custom_minimum_size = Vector2(0, 140 if c else 160)
	_p1_sprite_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_sprite_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p1_vb.add_child(_p1_sprite_preview)

	var p1_bars: VBoxContainer = VBoxContainer.new()
	p1_bars.add_theme_constant_override("separation", 4)
	p1_vb.add_child(p1_bars)
	_p1_hp_bar = SF6WidgetsScript.SkewBar.new()
	_p1_hp_bar.custom_minimum_size = Vector2(0, 10)
	_p1_hp_bar.fill_color = UITheme.OFFENCE_COL
	p1_bars.add_child(_p1_hp_bar)
	_p1_sp_bar = SF6WidgetsScript.SkewBar.new()
	_p1_sp_bar.custom_minimum_size = Vector2(0, 8)
	_p1_sp_bar.fill_color = UITheme.DEFENCE_COL
	p1_bars.add_child(_p1_sp_bar)

	_p1_meta_lbl = _make_lbl("", 11, UITheme.TEXT_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_p1_meta_lbl.clip_text = true
	p1_vb.add_child(_p1_meta_lbl)

	_p1_variant_row = HBoxContainer.new()
	_p1_variant_row.name = "P1VariantPills"
	_p1_variant_row.add_theme_constant_override("separation", 6)
	p1_vb.add_child(_p1_variant_row)

	# Center Versus Config Card
	var mid_card: PanelContainer = PanelContainer.new()
	mid_card.custom_minimum_size = Vector2(232, 0)
	mid_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_sf6_card(mid_card, UITheme.accent(), 3, 2, 10, 8)
	stage_hb.add_child(mid_card)

	var mid_vb: VBoxContainer = VBoxContainer.new()
	mid_vb.add_theme_constant_override("separation", 6)
	mid_card.add_child(mid_vb)

	var pick_row: HBoxContainer = HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 6)
	mid_vb.add_child(pick_row)
	_p1_pick_btn = Button.new()
	_p1_pick_btn.text = "PICK P1"
	_p1_pick_btn.focus_mode = Control.FOCUS_NONE
	_p1_pick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_pick_btn.pressed.connect(func() -> void: _set_active_pick_side(1))
	pick_row.add_child(_p1_pick_btn)
	_p2_pick_btn = Button.new()
	_p2_pick_btn.text = "PICK P2"
	_p2_pick_btn.focus_mode = Control.FOCUS_NONE
	_p2_pick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_pick_btn.pressed.connect(func() -> void: _set_active_pick_side(2))
	pick_row.add_child(_p2_pick_btn)

	if p2_mode_btn != null:
		p2_mode_btn.reparent(mid_vb)
		p2_mode_btn.custom_minimum_size = Vector2(0, 32)
		p2_mode_btn.clip_text = true
		p2_mode_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.apply_sf6_button(p2_mode_btn, UITheme.DEFENCE_COL, 11, 6, 3)

	if arena_option != null:
		arena_option.reparent(mid_vb)
		arena_option.custom_minimum_size = Vector2(0, 30)
		arena_option.fit_to_longest_item = false
		arena_option.clip_text = true
	if _hazards_toggle != null:
		_hazards_toggle.reparent(mid_vb)
		_hazards_toggle.custom_minimum_size = Vector2(0, 24)
	if diff_label != null:
		diff_label.reparent(mid_vb)
		UITheme.apply_display_font(diff_label, 11)
		diff_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	if difficulty_option != null:
		difficulty_option.reparent(mid_vb)
		difficulty_option.custom_minimum_size = Vector2(0, 30)
		difficulty_option.fit_to_longest_item = false
		difficulty_option.clip_text = true
	if _ai_style_opt != null:
		_ai_style_opt.reparent(mid_vb)
		_ai_style_opt.custom_minimum_size = Vector2(0, 30)
		_ai_style_opt.fit_to_longest_item = false
		_ai_style_opt.clip_text = true

	var spc: Control = Control.new()
	spc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_vb.add_child(spc)

	if builder_btn != null:
		builder_btn.reparent(mid_vb)
		builder_btn.custom_minimum_size = Vector2(0, 30)
		UITheme.apply_sf6_button(builder_btn, UITheme.get_color("border_subtle"), 11, 6, 3)

	if fight_btn != null:
		fight_btn.reparent(mid_vb)
		fight_btn.custom_minimum_size = Vector2(0, 44)
		UITheme.apply_primary_cta(fight_btn, UITheme.accent(), 18)

	# P2 / Online Card
	var p2_card: PanelContainer = PanelContainer.new()
	p2_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_sf6_card(p2_card, UITheme.DEFENCE_COL, 4, 2, 12, 10)
	p2_card.clip_contents = true
	stage_hb.add_child(p2_card)

	var p2_outer_vb: VBoxContainer = VBoxContainer.new()
	p2_outer_vb.add_theme_constant_override("separation", 6)
	p2_card.add_child(p2_outer_vb)

	_p2_fighter_box = VBoxContainer.new()
	_p2_fighter_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_p2_fighter_box.add_theme_constant_override("separation", 6)
	p2_outer_vb.add_child(_p2_fighter_box)

	var p2_hdr: HBoxContainer = HBoxContainer.new()
	p2_hdr.add_theme_constant_override("separation", 8)
	_p2_fighter_box.add_child(p2_hdr)
	_p2_tier_lbl = _make_lbl("ROOKIE", 12, UITheme.DEFENCE_COL, true)
	p2_hdr.add_child(_p2_tier_lbl)
	_p2_name_lbl = _make_lbl("P2 FIGHTER", 20 if c else 24, UITheme.TEXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_p2_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_name_lbl.clip_text = true
	p2_hdr.add_child(_p2_name_lbl)
	var p2_tag: Button = Button.new()
	p2_tag.text = "P2"
	p2_tag.focus_mode = Control.FOCUS_NONE
	UITheme.apply_sf6_button(p2_tag, UITheme.DEFENCE_COL, 12, 8, 2)
	p2_tag.pressed.connect(func() -> void: _set_active_pick_side(2))
	p2_hdr.add_child(p2_tag)

	_p2_sprite_preview = FighterSpritePreviewScript.new()
	_p2_sprite_preview.name = "P2SpritePreview"
	_p2_sprite_preview.custom_minimum_size = Vector2(0, 140 if c else 160)
	_p2_sprite_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_sprite_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_p2_fighter_box.add_child(_p2_sprite_preview)

	var p2_bars: VBoxContainer = VBoxContainer.new()
	p2_bars.add_theme_constant_override("separation", 4)
	_p2_fighter_box.add_child(p2_bars)
	_p2_hp_bar = SF6WidgetsScript.SkewBar.new()
	_p2_hp_bar.custom_minimum_size = Vector2(0, 10)
	_p2_hp_bar.drain_from_left = true
	_p2_hp_bar.fill_color = Color("b26bff")
	p2_bars.add_child(_p2_hp_bar)
	_p2_sp_bar = SF6WidgetsScript.SkewBar.new()
	_p2_sp_bar.custom_minimum_size = Vector2(0, 8)
	_p2_sp_bar.drain_from_left = true
	_p2_sp_bar.fill_color = UITheme.DEFENCE_COL
	p2_bars.add_child(_p2_sp_bar)

	_p2_meta_lbl = _make_lbl("", 11, UITheme.TEXT_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_p2_meta_lbl.clip_text = true
	_p2_fighter_box.add_child(_p2_meta_lbl)

	_p2_variant_row = HBoxContainer.new()
	_p2_variant_row.name = "P2VariantPills"
	_p2_variant_row.add_theme_constant_override("separation", 6)
	_p2_fighter_box.add_child(_p2_variant_row)

	if _online_panel != null:
		_online_panel.reparent(p2_outer_vb)
		_online_panel.visible = false

	# --- BOTTOM CLASS ROSTER STRIP (7 Unique Portraits + CUSTOM) ---
	var strip_panel: PanelContainer = PanelContainer.new()
	strip_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip_panel.offset_left = 18.0
	strip_panel.offset_right = -18.0
	strip_panel.offset_top = -(strip_h + 6.0)
	strip_panel.offset_bottom = -6.0
	strip_panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.06, 0.075, 0.11, 0.92), Color(1.0, 1.0, 1.0, 0.12), 0, 0, 10, 6))
	_sf6_vs_root.add_child(strip_panel)

	_roster_strip_row = HBoxContainer.new()
	_roster_strip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_roster_strip_row.add_theme_constant_override("separation", 8)
	strip_panel.add_child(_roster_strip_row)


func _set_active_pick_side(side: int) -> void:
	if _match_mode == MatchMode.ONLINE_1V1:
		_active_pick_side = 1
	else:
		_active_pick_side = clampi(side, 1, 2)
	if AudioManager != null:
		AudioManager.play_sfx("ui_hover", 0.06)
	_refresh_pick_buttons()


func _refresh_pick_buttons() -> void:
	if _p1_pick_btn != null:
		UITheme.apply_sf6_tab(_p1_pick_btn, _active_pick_side == 1, UITheme.OFFENCE_COL, 12, 6, 3)
	if _p2_pick_btn != null:
		_p2_pick_btn.visible = (_match_mode != MatchMode.ONLINE_1V1)
		UITheme.apply_sf6_tab(_p2_pick_btn, _active_pick_side == 2, UITheme.DEFENCE_COL, 12, 6, 3)


func _is_veteran_preset(entry: Dictionary) -> bool:
	if str(entry.get("kind", "")) != "premade":
		return false
	var path_l: String = str(entry.get("path", "")).to_lower()
	if "lv6" in path_l or "veteran" in path_l:
		return true
	var p: PresetCharacter = entry.get("preset") as PresetCharacter
	return p != null and p.get("bonus_max_hp") != null and int(p.get("bonus_max_hp")) > 0


func _get_class_accent(ct_int: int) -> Color:
	if ct_int == -1:
		return UITheme.FOIL_GOLD
	return CLASS_ACCENTS.get(ct_int as CharacterData.ClassType, UITheme.accent()) as Color


func _get_variants_for_key(class_key: int, entries: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(entries.size()):
		var e: Dictionary = entries[i]
		var kind: String = str(e.get("kind", "premade"))
		if class_key == -1:
			if kind == "custom":
				out.append({ "roster_idx": i, "entry": e })
		else:
			if kind == "premade":
				var p: PresetCharacter = e.get("preset") as PresetCharacter
				if p != null and int(p.class_type) == class_key:
					out.append({ "roster_idx": i, "entry": e })
			elif kind == "custom":
				var fd: Dictionary = e.get("custom", {}) as Dictionary
				if int(fd.get("class_type", -99)) == class_key:
					out.append({ "roster_idx": i, "entry": e })
	# Sort premades Lv.1 before Lv.6, customs after
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ak: String = str((a["entry"] as Dictionary).get("kind", ""))
		var bk: String = str((b["entry"] as Dictionary).get("kind", ""))
		if ak != bk:
			return ak == "premade"
		return (not _is_veteran_preset(a["entry"] as Dictionary)) and _is_veteran_preset(b["entry"] as Dictionary)
	)
	return out


func _rebuild_roster_strip() -> void:
	if _roster_strip_row == null:
		return
	for ch: Node in _roster_strip_row.get_children():
		_roster_strip_row.remove_child(ch)
		ch.queue_free()
	_roster_tiles.clear()

	var is_online: bool = (_match_mode == MatchMode.ONLINE_1V1)
	var entries: Array[Dictionary] = _get_p1_entries()
	var keys: Array[int] = []
	for ct: CharacterData.ClassType in ClassFactory.get_playable_classes():
		keys.append(int(ct))
	if not is_online and not _get_variants_for_key(-1, entries).is_empty():
		keys.append(-1)

	for ck: int in keys:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 78)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER

		var p_img: TextureRect = TextureRect.new()
		p_img.custom_minimum_size = Vector2(48, 48)
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile_name: String = "CUSTOM"
		if ck >= 0:
			var ct_enum: CharacterData.ClassType = ck as CharacterData.ClassType
			tile_name = ClassFactory.class_enum_to_string(ct_enum).to_upper()
			var cdef: ClassDefinition = ClassFactory.class_registry.get(ct_enum) as ClassDefinition
			if cdef != null and cdef.portrait != null:
				p_img.texture = cdef.portrait
		bvb.add_child(p_img)
		bvb.add_child(_make_lbl(tile_name, 10, UITheme.TEXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		btn.add_child(bvb)

		var badge: Label = _make_lbl("", 9, UITheme.TEXT_PRIMARY, true)
		badge.name = "SideBadge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(5, 2)
		btn.add_child(badge)

		var cap_ck: int = ck
		btn.pressed.connect(func() -> void: _select_class_for_side(_active_pick_side, cap_ck, true))
		_roster_strip_row.add_child(btn)
		_roster_tiles[ck] = btn

	_refresh_roster_tile_highlights()


func _refresh_roster_tile_highlights() -> void:
	var is_online: bool = (_match_mode == MatchMode.ONLINE_1V1)
	for ck_var: Variant in _roster_tiles.keys():
		var ck: int = int(ck_var)
		var btn: Button = _roster_tiles[ck_var] as Button
		if not is_instance_valid(btn):
			continue
		var is_p1: bool = (ck == _p1_class_key)
		var is_p2: bool = (not is_online and ck == _p2_class_key)
		var bd_col: Color = Color(1.0, 1.0, 1.0, 0.12)
		var bg_col: Color = Color(0.08, 0.095, 0.14, 0.72)
		var b_bot: int = 0
		if is_p1 and is_p2:
			bd_col = UITheme.accent()
			bg_col = UITheme.get_color("surface_alt")
			b_bot = 4
		elif is_p1:
			bd_col = UITheme.OFFENCE_COL
			bg_col = UITheme.get_color("surface_alt")
			b_bot = 4
		elif is_p2:
			bd_col = UITheme.DEFENCE_COL
			bg_col = UITheme.get_color("surface_alt")
			b_bot = 4
		var st: StyleBoxFlat = UITheme.make_sf6_box(bg_col, bd_col, b_bot, 0, 4, 4)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		var badge: Label = btn.get_node_or_null("SideBadge") as Label
		if badge != null:
			if is_p1 and is_p2:
				badge.text = "P1·P2"
				badge.add_theme_color_override("font_color", UITheme.accent())
			elif is_p1:
				badge.text = "P1"
				badge.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
			elif is_p2:
				badge.text = "P2"
				badge.add_theme_color_override("font_color", UITheme.DEFENCE_COL)
			else:
				badge.text = ""


func _select_class_for_side(side: int, class_key: int, play_sfx: bool) -> void:
	var entries: Array[Dictionary] = _get_p1_entries() if side == 1 else roster_entries
	var variants: Array[Dictionary] = _get_variants_for_key(class_key, entries)
	if variants.is_empty():
		return
	if play_sfx and AudioManager != null:
		AudioManager.play_sfx("ui_click")
	if side == 1:
		_p1_class_key = class_key
		p1_option.selected = int(variants[0]["roster_idx"])
	else:
		_p2_class_key = class_key
		p2_option.selected = int(variants[0]["roster_idx"])
	_rebuild_variant_pills(side, variants, entries)
	_refresh_roster_tile_highlights()
	_update_previews()


func _rebuild_variant_pills(side: int, variants: Array[Dictionary], entries: Array[Dictionary]) -> void:
	var row: HBoxContainer = _p1_variant_row if side == 1 else _p2_variant_row
	if row == null:
		return
	for ch: Node in row.get_children():
		row.remove_child(ch)
		ch.queue_free()

	var cur_idx: int = p1_option.selected if side == 1 else p2_option.selected
	for v: Dictionary in variants:
		var r_idx: int = int(v["roster_idx"])
		var e: Dictionary = v["entry"] as Dictionary
		var is_vet: bool = _is_veteran_preset(e)
		var base_name: String = ""
		var tag_txt: String = ""
		if str(e.get("kind", "")) == "custom":
			base_name = str((e.get("custom", {}) as Dictionary).get("name", "Custom"))
			tag_txt = "CUSTOM"
		else:
			var p: PresetCharacter = e.get("preset") as PresetCharacter
			base_name = p.character_name if p != null else "Fighter"
			tag_txt = "VETERAN" if is_vet else "ROOKIE"

		var btn: Button = Button.new()
		btn.text = "%s · %s" % [base_name.to_upper(), tag_txt]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 30)
		btn.clip_text = true
		btn.focus_mode = Control.FOCUS_NONE
		var is_sel: bool = (r_idx == cur_idx)
		var acc: Color = UITheme.FOIL_GOLD if is_vet else (UITheme.OFFENCE_COL if side == 1 else UITheme.DEFENCE_COL)
		UITheme.apply_sf6_tab(btn, is_sel, acc, 10, 6, 3)

		var cap_idx: int = r_idx
		var cap_side: int = side
		btn.pressed.connect(func() -> void:
			if AudioManager != null:
				AudioManager.play_sfx("ui_click")
			if cap_side == 1:
				p1_option.selected = cap_idx
			else:
				p2_option.selected = cap_idx
			_rebuild_variant_pills(cap_side, variants, entries)
			_update_previews()
		)
		row.add_child(btn)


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
	UITheme.apply_display_font(hdr, 14)
	hdr.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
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
	_gen_room_btn.custom_minimum_size = Vector2(68, 28)
	_gen_room_btn.add_theme_font_size_override("font_size", 11)
	_gen_room_btn.pressed.connect(func() -> void:
		if NetworkManager != null and _room_input != null:
			_room_input.text = NetworkManager.generate_room_code()
	)
	room_hb.add_child(_gen_room_btn)

	var copy_room_btn: Button = Button.new()
	copy_room_btn.text = "COPY"
	copy_room_btn.custom_minimum_size = Vector2(46, 28)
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
	builder_btn.pressed.connect(_on_builder_pressed)
	vs_column.add_child(builder_btn)


func _on_builder_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	SceneLoader.change_scene("res://Scenes/CustomFighterBuilder.tscn")


func _load_roster() -> void:
	roster_entries.clear()
	preset_entries.clear()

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
		for st_name: String in AI_STYLE_OPTIONS:
			_ai_style_opt.add_item("AI: %s" % st_name)
		_ai_style_opt.selected = maxi(0, AI_STYLE_OPTIONS.find(GameManager.selected_ai_personality))
		vs_column.add_child(_ai_style_opt)
		vs_column.move_child(_ai_style_opt, difficulty_option.get_index() + 1)

	if _hazards_toggle == null and vs_column != null and arena_option != null:
		_hazards_toggle = CheckButton.new()
		_hazards_toggle.name = "ArenaHazardsToggle"
		_hazards_toggle.text = "Arena Hazards"
		_hazards_toggle.add_theme_font_size_override("font_size", 11)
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
	if p1_option.selected >= 0 and p1_option.selected < p1_entries.size():
		var e1: Dictionary = p1_entries[p1_option.selected]
		var d1: CharacterData = _build_roster_fighter(p1_option.selected, p1_entries)
		if d1 != null:
			var is_vet1: bool = _is_veteran_preset(e1)
			if _p1_sprite_preview != null:
				_p1_sprite_preview.set_fighter(d1, false, &"idle")
				_p1_sprite_preview.modulate = Color(1.0, 0.92, 0.72) if is_vet1 else Color.WHITE
			if _p1_name_lbl != null:
				_p1_name_lbl.text = d1.character_name.to_upper()
			if _p1_tier_lbl != null:
				_p1_tier_lbl.text = "VETERAN" if is_vet1 else ("CUSTOM" if str(e1.get("kind", "")) == "custom" else "ROOKIE")
				_p1_tier_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD if is_vet1 else UITheme.OFFENCE_COL)
			if _p1_hp_bar != null:
				_p1_hp_bar.ratio = clampf(float(d1.max_hp) / 7.0, 0.0, 1.0)
				_p1_hp_bar.ghost_ratio = _p1_hp_bar.ratio
			if _p1_sp_bar != null:
				_p1_sp_bar.ratio = clampf(float(d1.max_sp) / 6.0, 0.0, 1.0)
				_p1_sp_bar.ghost_ratio = _p1_sp_bar.ratio
			if _p1_meta_lbl != null:
				_p1_meta_lbl.text = "%s  ·  HP %d  ·  SP %d  ·  %d CARDS" % [
					ClassFactory.class_enum_to_string(d1.class_type).to_upper(), d1.max_hp, d1.max_sp, d1.deck.size()
				]

	if _match_mode != MatchMode.ONLINE_1V1 and p2_option.selected >= 0 and p2_option.selected < roster_entries.size():
		var e2: Dictionary = roster_entries[p2_option.selected]
		var d2: CharacterData = _build_roster_fighter(p2_option.selected, roster_entries)
		if d2 != null:
			var is_vet2: bool = _is_veteran_preset(e2)
			if _p2_sprite_preview != null:
				_p2_sprite_preview.set_fighter(d2, true, &"idle")
				_p2_sprite_preview.modulate = Color(1.0, 0.92, 0.72) if is_vet2 else Color.WHITE
			if _p2_name_lbl != null:
				_p2_name_lbl.text = d2.character_name.to_upper()
			if _p2_tier_lbl != null:
				_p2_tier_lbl.text = "VETERAN" if is_vet2 else ("CUSTOM" if str(e2.get("kind", "")) == "custom" else "ROOKIE")
				_p2_tier_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD if is_vet2 else UITheme.DEFENCE_COL)
			if _p2_hp_bar != null:
				_p2_hp_bar.ratio = clampf(float(d2.max_hp) / 7.0, 0.0, 1.0)
				_p2_hp_bar.ghost_ratio = _p2_hp_bar.ratio
			if _p2_sp_bar != null:
				_p2_sp_bar.ratio = clampf(float(d2.max_sp) / 6.0, 0.0, 1.0)
				_p2_sp_bar.ghost_ratio = _p2_sp_bar.ratio
			if _p2_meta_lbl != null:
				_p2_meta_lbl.text = "%s  ·  HP %d  ·  SP %d  ·  %d CARDS" % [
					ClassFactory.class_enum_to_string(d2.class_type).to_upper(), d2.max_hp, d2.max_sp, d2.deck.size()
				]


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
	_rebuild_roster_strip()
	_select_class_for_side(1, _p1_class_key, false)
	if _match_mode != MatchMode.ONLINE_1V1:
		_select_class_for_side(2, _p2_class_key, false)
	else:
		_active_pick_side = 1
	_refresh_pick_buttons()


func _update_p2_mode_visuals() -> void:
	var is_online: bool = (_match_mode == MatchMode.ONLINE_1V1)
	var show_ai: bool = (_match_mode == MatchMode.P1_VS_CPU or _match_mode == MatchMode.CPU_VS_CPU)

	match _match_mode:
		MatchMode.CPU_VS_CPU:
			p2_mode_btn.text = "MODE: CPU vs CPU"
		MatchMode.LOCAL_2P:
			p2_mode_btn.text = "MODE: P1 vs P2"
		MatchMode.ONLINE_1V1:
			p2_mode_btn.text = "MODE: ONLINE 1v1"
		_:
			p2_mode_btn.text = "MODE: P1 vs CPU"

	_populate_roster_dropdown(p1_option, _get_p1_entries())

	if _online_panel != null:
		_online_panel.visible = is_online
	if _p2_fighter_box != null:
		_p2_fighter_box.visible = not is_online
	if arena_option != null:
		arena_option.visible = not is_online
	if _hazards_toggle != null:
		_hazards_toggle.visible = not is_online
	if builder_btn != null:
		builder_btn.visible = not is_online
	if diff_label != null:
		diff_label.visible = show_ai
	if difficulty_option != null:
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

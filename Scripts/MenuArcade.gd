extends Control

const SF6WidgetsScript = preload("res://Scripts/UI/SF6Widgets.gd")

# --- LEGACY @ONREADY REFS (kept alive & reparented into SF6 layout) ---
@onready var class_list_root: VBoxContainer = $MarginContainer/VBoxContainer/HBoxContainer/ClassScroll/ClassList
@onready var info_label: RichTextLabel = $MarginContainer/VBoxContainer/HBoxContainer/P1_Column/InfoLabel
@onready var portrait_rect: TextureRect = $MarginContainer/VBoxContainer/HBoxContainer/P1_Column/P1_Portrait
@onready var tutorial_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/TutorialButton
@onready var sponsor_option: OptionButton = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/SponsorOption
@onready var sponsor_info_panel: PanelContainer = %SponsorInfoPanel
@onready var sponsor_icon: TextureRect = %SponsorInfoPanel/HBox/SponsorIcon
@onready var sponsor_name: Label = %SponsorInfoPanel/HBox/VBox/SponsorName
@onready var sponsor_desc: Label = %SponsorInfoPanel/HBox/VBox/SponsorDesc
@onready var difficulty_option: OptionButton = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/DifficultyOption
@onready var start_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/StartButton
@onready var delete_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/DeleteButton
@onready var name_input: LineEdit = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/NameInput

@export var base_classes: Array[ClassDefinition]

var available_sponsors: Array[SponsorData] = []
var selected_index: int = 0
var buttons: Array[Button] = []
var selected_save_file: String = ""
var preview_tween: Tween = null

# --- SF6 FIGHTER SELECT NODES ---
var _sf6_root: Control = null
var _sel_accent_line: ColorRect = null
var _sel_portrait: TextureRect = null
var _sel_name: Label = null
var _sel_sub: Label = null
var _sel_passive: Label = null
var _sel_hp_lbl: Label = null
var _sel_sp_lbl: Label = null
var _sel_spd_lbl: Label = null
var _sel_hp_bar: SF6WidgetsScript.SkewBar = null
var _sel_sp_bar: SF6WidgetsScript.SkewBar = null
var _sel_spd_bar: SF6WidgetsScript.SkewBar = null
var _roster_row: HBoxContainer = null
var _saves_row: HBoxContainer = null
var _saves_opt: OptionButton = null
var _save_files: Array[String] = []
var _roster_btns: Array[Button] = []
var _unlocked_indices: Array[int] = []
var _setup_overlay: ColorRect = null
var _setup_title: Label = null
var _open_setup_btn: Button = null
var _saved_runs_btn: Button = null
var _setup_sponsor_lbl: Label = null

const CLASS_META: Dictionary = {
	CharacterData.ClassType.HEAVY: { "sub": "PRESSURE BRUISER", "accent": Color("ff4d2e"), "passive": "Pay SP costs with HP using Rage." },
	CharacterData.ClassType.PATIENT: { "sub": "COUNTER SPECIALIST", "accent": Color("47b8ff"), "passive": "Clean Defence arms Bide (+1 Dmg)." },
	CharacterData.ClassType.QUICK: { "sub": "COMBO RUSHDOWN", "accent": Color("33f0a0"), "passive": "Refund +1 SP every 3rd combo hit." },
	CharacterData.ClassType.TECHNICAL: { "sub": "CONTROL TACTICIAN", "accent": Color("a6b8ff"), "passive": "Modify cards with Technique upgrades." },
	CharacterData.ClassType.ASCENDANT: { "sub": "KI CHARGER", "accent": Color("ffd036"), "passive": "At 3 Ki: -1 SP cost and +1 Momentum." },
	CharacterData.ClassType.SHINOBI: { "sub": "DECOY ASSASSIN", "accent": Color("b26bff"), "passive": "Clean Dodge spawns a 1-dmg decoy Clone." },
	CharacterData.ClassType.DUELIST: { "sub": "TRAP MASTER", "accent": Color("c8ff2e"), "passive": "Avoided Traps grant +1 SP (Mind Game)." },
}


func _ready() -> void:
	clip_contents = true
	_sync_dlc_classes()
	_setup_difficulty()
	_load_sponsors()
	_build_sf6_fighter_select()
	_generate_lists()

	if start_btn != null:
		start_btn.pressed.connect(_on_start_pressed)
	if tutorial_btn != null:
		tutorial_btn.pressed.connect(_on_tutorial_pressed)
	if delete_btn != null:
		delete_btn.pressed.connect(_on_delete_pressed)
		delete_btn.hide()

	if not _unlocked_indices.is_empty():
		_select_class(_unlocked_indices[0], false)


func _make_label(txt: String, sz: int, col: Color, display: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", col)
	if display:
		UITheme.apply_display_font(l, sz)
	else:
		l.add_theme_font_size_override("font_size", sz)
	return l


func _build_sf6_fighter_select() -> void:
	var legacy_margin: Control = get_node_or_null("MarginContainer") as Control
	if legacy_margin != null:
		legacy_margin.visible = false

	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()

	_sf6_root = Control.new()
	_sf6_root.name = "SF6FighterSelectRoot"
	_sf6_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sf6_root)

	# 1. Left vertical signature accent bar (exact mockup)
	_sel_accent_line = ColorRect.new()
	_sel_accent_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sel_accent_line.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_sel_accent_line.offset_left = 0.0
	_sel_accent_line.offset_right = 10.0 if c else 14.0
	_sel_accent_line.color = UITheme.accent()
	_sf6_root.add_child(_sel_accent_line)

	# 2. Hero portrait on the left (exact mockup proportions)
	_sel_portrait = TextureRect.new()
	_sel_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sel_portrait.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	var p_sz: float = 400.0 if c else 470.0
	_sel_portrait.offset_left = 48.0 if c else 56.0
	_sel_portrait.offset_right = _sel_portrait.offset_left + p_sz
	_sel_portrait.offset_top = -p_sz * 0.5 - (30.0 if c else 38.0)
	_sel_portrait.offset_bottom = p_sz * 0.5 - (30.0 if c else 38.0)
	_sel_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sel_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sf6_root.add_child(_sel_portrait)

	# 3. Pure Mockup Right Dossier (ONLY Name, Subtitle, Passive, 3 SkewBars, CTA)
	var bar_w: float = 340.0 if c else 420.0
	var bar_h: float = 14.0 if c else 18.0
	var info: VBoxContainer = VBoxContainer.new()
	info.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	info.offset_left = -(bar_w + 90.0)
	info.offset_right = -64.0
	info.offset_top = -175.0 if c else -210.0
	info.offset_bottom = 140.0
	info.add_theme_constant_override("separation", 8 if c else 12)
	_sf6_root.add_child(info)

	_sel_name = _make_label("", 46 if c else 60, UITheme.TEXT_PRIMARY, true)
	info.add_child(_sel_name)
	_sel_sub = _make_label("", 15 if c else 20, UITheme.accent(), true)
	info.add_child(_sel_sub)
	_sel_passive = _make_label("", 13 if c else 15, UITheme.TEXT_MUTED, false)
	_sel_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_sel_passive)

	# 3 SkewBar stat meters (HP / SP / SPEED)
	var stat_grid: VBoxContainer = VBoxContainer.new()
	stat_grid.add_theme_constant_override("separation", 6 if c else 9)
	info.add_child(stat_grid)

	_sel_hp_lbl = _make_label("HP", 11 if c else 13, UITheme.TEXT_PRIMARY, true)
	_sel_hp_bar = SF6WidgetsScript.SkewBar.new()
	_sel_hp_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	stat_grid.add_child(_sel_hp_lbl)
	stat_grid.add_child(_sel_hp_bar)

	_sel_sp_lbl = _make_label("SP", 11 if c else 13, UITheme.TEXT_PRIMARY, true)
	_sel_sp_bar = SF6WidgetsScript.SkewBar.new()
	_sel_sp_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	_sel_sp_bar.fill_color = UITheme.DEFENCE_COL
	stat_grid.add_child(_sel_sp_lbl)
	stat_grid.add_child(_sel_sp_bar)

	_sel_spd_lbl = _make_label("SPEED", 11 if c else 13, UITheme.TEXT_PRIMARY, true)
	_sel_spd_bar = SF6WidgetsScript.SkewBar.new()
	_sel_spd_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	_sel_spd_bar.fill_color = UITheme.FOIL_GOLD
	stat_grid.add_child(_sel_spd_lbl)
	stat_grid.add_child(_sel_spd_bar)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 8)
	info.add_child(cta_row)

	_open_setup_btn = Button.new()
	_open_setup_btn.name = "SelectFighterBtn"
	_open_setup_btn.text = "SELECT FIGHTER  →"
	_open_setup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open_setup_btn.custom_minimum_size = Vector2(0, 44 if c else 50)
	UITheme.apply_primary_cta(_open_setup_btn, UITheme.accent(), 17 if c else 19)
	_open_setup_btn.pressed.connect(func() -> void: _set_setup_overlay_open(true))
	cta_row.add_child(_open_setup_btn)

	_saved_runs_btn = Button.new()
	_saved_runs_btn.text = "SAVES"
	_saved_runs_btn.visible = false
	_saved_runs_btn.custom_minimum_size = Vector2(84, 44 if c else 50)
	UITheme.apply_sf6_button(_saved_runs_btn, UITheme.ACCENT_CYAN, 12, 8, 4)
	_saved_runs_btn.pressed.connect(func() -> void: _set_setup_overlay_open(true))
	cta_row.add_child(_saved_runs_btn)

	if tutorial_btn != null:
		tutorial_btn.reparent(cta_row)
		tutorial_btn.text = "BASICS"
		tutorial_btn.custom_minimum_size = Vector2(76, 44 if c else 50)
		UITheme.apply_sf6_button(tutorial_btn, UITheme.get_color("border_subtle"), 12, 8, 4)

	# 4. Bottom horizontal roster strip (exact mockup)
	var strip_h: float = 104.0 if c else 132.0
	var strip_panel: PanelContainer = PanelContainer.new()
	strip_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip_panel.offset_top = -(strip_h + 12.0)
	strip_panel.offset_bottom = -12.0
	strip_panel.offset_left = 40.0
	strip_panel.offset_right = -40.0
	strip_panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.06, 0.075, 0.11, 0.90), Color(1.0, 1.0, 1.0, 0.10), 0, 0, 12, 8))
	_sf6_root.add_child(strip_panel)

	_roster_row = HBoxContainer.new()
	_roster_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_roster_row.add_theme_constant_override("separation", 10 if c else 12)
	strip_panel.add_child(_roster_row)

	# 5. Step 2: Sleek Run Setup Modal Overlay (Name, Difficulty, Sponsor, Saves)
	_build_run_setup_overlay()


func _build_run_setup_overlay() -> void:
	_setup_overlay = ColorRect.new()
	_setup_overlay.name = "RunSetupOverlay"
	_setup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_setup_overlay.color = Color(0.02, 0.025, 0.04, 0.80)
	_setup_overlay.visible = false
	_setup_overlay.z_index = 40
	_sf6_root.add_child(_setup_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_setup_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(UITheme.get_color("surface"), UITheme.accent(), 2, 4, 22, 18))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	_setup_title = _make_label("RUN SETUP", 22, UITheme.accent(), true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_setup_title)

	var cfg_grid: GridContainer = GridContainer.new()
	cfg_grid.columns = 2
	cfg_grid.add_theme_constant_override("h_separation", 10)
	cfg_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(cfg_grid)

	if name_input != null:
		cfg_grid.add_child(_make_label("RUN NAME", 11, UITheme.TEXT_MUTED, true))
		name_input.reparent(cfg_grid)
		name_input.placeholder_text = "Unnamed"
		name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_input.custom_minimum_size = Vector2(240, 32)
	if difficulty_option != null:
		cfg_grid.add_child(_make_label("DIFFICULTY", 11, UITheme.TEXT_MUTED, true))
		difficulty_option.reparent(cfg_grid)
		difficulty_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		difficulty_option.custom_minimum_size = Vector2(240, 32)
	if sponsor_option != null:
		cfg_grid.add_child(_make_label("SPONSOR", 11, UITheme.TEXT_MUTED, true))
		sponsor_option.reparent(cfg_grid)
		sponsor_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sponsor_option.custom_minimum_size = Vector2(240, 32)

	_setup_sponsor_lbl = _make_label("No Sponsor selected.", 11, UITheme.TEXT_MUTED, false)
	_setup_sponsor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_setup_sponsor_lbl)

	_saves_row = HBoxContainer.new()
	_saves_row.add_theme_constant_override("separation", 6)
	_saves_row.visible = false
	vb.add_child(_saves_row)

	_saves_opt = OptionButton.new()
	_saves_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_saves_opt.custom_minimum_size = Vector2(0, 30)
	_saves_opt.item_selected.connect(_on_save_dropdown_selected)
	_saves_row.add_child(_saves_opt)

	if delete_btn != null:
		delete_btn.reparent(_saves_row)
		delete_btn.text = "DEL"
		delete_btn.custom_minimum_size = Vector2(56, 30)
		UITheme.apply_sf6_button(delete_btn, UITheme.OFFENCE_COL, 11, 6, 2)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var back_btn: Button = Button.new()
	back_btn.text = "← CHANGE FIGHTER"
	back_btn.custom_minimum_size = Vector2(160, 42)
	UITheme.apply_sf6_button(back_btn, UITheme.get_color("border_subtle"), 13, 10, 4)
	back_btn.pressed.connect(func() -> void: _set_setup_overlay_open(false))
	btn_row.add_child(back_btn)

	if start_btn != null:
		start_btn.reparent(btn_row)
		start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start_btn.custom_minimum_size = Vector2(0, 42)
		UITheme.apply_primary_cta(start_btn, UITheme.accent(), 17)


func _set_setup_overlay_open(open: bool) -> void:
	if _setup_overlay == null:
		return
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	if open and selected_index >= 0 and selected_index < base_classes.size() and _setup_title != null:
		_setup_title.text = "RUN SETUP  ·  %s" % base_classes[selected_index].class_named.to_upper()
	_setup_overlay.visible = open


func _unhandled_input(event: InputEvent) -> void:
	if _setup_overlay != null and _setup_overlay.visible:
		if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_set_setup_overlay_open(false)
			get_viewport().set_input_as_handled()


func _sync_dlc_classes() -> void:
	var anime_on: bool = true if SettingsManager == null else SettingsManager.is_anime_dlc_enabled()
	var dlc_defs: Array[Dictionary] = [
		{ "type": CharacterData.ClassType.ASCENDANT, "on": anime_on },
		{ "type": CharacterData.ClassType.SHINOBI, "on": anime_on },
		{ "type": CharacterData.ClassType.DUELIST, "on": anime_on },
	]
	for dd: Dictionary in dlc_defs:
		var ct: CharacterData.ClassType = dd["type"] as CharacterData.ClassType
		var is_on: bool = bool(dd["on"])
		var existing_idx: int = -1
		for i: int in range(base_classes.size()):
			if base_classes[i] != null and base_classes[i].class_type == ct:
				existing_idx = i
				break
		if is_on and existing_idx == -1:
			var res_c: ClassDefinition = ClassFactory.class_registry.get(ct) as ClassDefinition
			if res_c != null:
				base_classes.append(res_c)
		elif not is_on and existing_idx != -1:
			base_classes.remove_at(existing_idx)


func _generate_lists() -> void:
	if _roster_row == null:
		return
	for ch: Node in _roster_row.get_children():
		_roster_row.remove_child(ch)
		ch.queue_free()
	_roster_btns.clear()
	_unlocked_indices.clear()
	buttons.clear()

	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var tile_w: float = 104.0 if c else 128.0
	var tile_h: float = 76.0 if c else 98.0
	var img_sz: float = 48.0 if c else 64.0

	for i: int in range(base_classes.size()):
		var def: ClassDefinition = base_classes[i]
		if def == null:
			continue
		var is_unlocked: bool = (def.class_named == "Heavy") or ((def.class_type == CharacterData.ClassType.ASCENDANT or def.class_type == CharacterData.ClassType.SHINOBI or def.class_type == CharacterData.ClassType.DUELIST) and ClassFactory.is_class_enabled(def.class_type)) or (def.class_named in RunManager.meta_data.unlocked_classes)
		if not is_unlocked:
			continue
		_unlocked_indices.append(i)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(tile_w, tile_h)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.set_meta("id", i)
		btn.set_meta("is_save", false)

		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var p_img: TextureRect = TextureRect.new()
		p_img.texture = def.portrait
		p_img.custom_minimum_size = Vector2(img_sz, img_sz)
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.add_child(p_img)
		bvb.add_child(_make_label(def.class_named.to_upper(), 10 if c else 12, UITheme.TEXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		btn.add_child(bvb)

		var cap_i: int = i
		btn.mouse_entered.connect(func() -> void: _on_class_hover(cap_i, false))
		btn.mouse_exited.connect(_on_class_unhover)
		btn.pressed.connect(func() -> void: _select_class(cap_i, true))
		_roster_row.add_child(btn)
		_roster_btns.append(btn)
		buttons.append(btn)

	# Saved runs dropdown
	_save_files = RunManager.get_save_files()
	if _saves_row != null and _saves_opt != null:
		_saves_opt.clear()
		if _save_files.is_empty():
			_saves_row.visible = false
			if _saved_runs_btn != null:
				_saved_runs_btn.visible = false
		else:
			_saves_row.visible = true
			if _saved_runs_btn != null:
				_saved_runs_btn.visible = true
				_saved_runs_btn.text = "SAVES (%d)" % _save_files.size()
			_saves_opt.add_item("— Load Saved Run (%d) —" % _save_files.size())
			for sf: String in _save_files:
				_saves_opt.add_item(sf.replace(".tres", ""))


func _on_save_dropdown_selected(dd_idx: int) -> void:
	if dd_idx <= 0:
		_select_class(selected_index, false)
		return
	var sf_idx: int = dd_idx - 1
	if sf_idx < 0 or sf_idx >= _save_files.size():
		return
	var filename: String = _save_files[sf_idx]
	selected_save_file = filename
	if start_btn != null:
		start_btn.text = "LOAD RUN"
	if name_input != null:
		name_input.editable = false
		name_input.text = filename.replace(".tres", "")
	if sponsor_option != null:
		sponsor_option.disabled = true
	if delete_btn != null:
		delete_btn.show()

	var data: RunSaveData = RunManager.peek_save_file(selected_save_file)
	if data != null and data.player_data != null:
		if difficulty_option != null:
			difficulty_option.selected = data.difficulty
			difficulty_option.disabled = true
		_show_save_preview(selected_save_file)


func _on_class_hover(index: int, is_save: bool, text: String = "") -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_hover", 0.08)
	if is_save:
		_show_save_preview(text + ".tres")
	else:
		_update_preview_panel(index)


func _on_class_unhover() -> void:
	if selected_save_file != "":
		_show_save_preview(selected_save_file)
	else:
		_update_preview_panel(selected_index)


func _get_class_accent(ct: CharacterData.ClassType) -> Color:
	var meta: Dictionary = CLASS_META.get(ct, {})
	return meta.get("accent", UITheme.accent()) as Color


func _update_preview_panel(index: int) -> void:
	if index < 0 or index >= base_classes.size():
		return
	var data: ClassDefinition = base_classes[index]
	var acc: Color = _get_class_accent(data.class_type)
	var meta: Dictionary = CLASS_META.get(data.class_type, {})

	if _sel_portrait != null:
		_sel_portrait.texture = data.portrait
		if DisplayServer.get_name() != "headless":
			if preview_tween != null and preview_tween.is_valid():
				preview_tween.kill()
			_sel_portrait.modulate.a = 0.6
			preview_tween = create_tween()
			preview_tween.tween_property(_sel_portrait, "modulate:a", 1.0, 0.16)
	if _sel_name != null:
		_sel_name.text = data.class_named.to_upper()
	if _sel_sub != null:
		_sel_sub.text = str(meta.get("sub", "FIGHTER CLASS"))
		_sel_sub.add_theme_color_override("font_color", acc)
	if _sel_passive != null:
		_sel_passive.text = str(meta.get("passive", data.arcade_description.c_unescape()))
	if _sel_accent_line != null:
		_sel_accent_line.color = acc

	var hp_v: int = data.base_hp
	var sp_v: int = data.base_sp
	var spd_v: int = data.base_speed
	if _sel_hp_lbl != null: _sel_hp_lbl.text = "HP  %d / 6" % hp_v
	if _sel_hp_bar != null:
		_sel_hp_bar.ratio = clampf(float(hp_v) / 6.0, 0.0, 1.0)
		_sel_hp_bar.ghost_ratio = _sel_hp_bar.ratio
		_sel_hp_bar.fill_color = acc
	if _sel_sp_lbl != null: _sel_sp_lbl.text = "SP  %d / 5" % sp_v
	if _sel_sp_bar != null:
		_sel_sp_bar.ratio = clampf(float(sp_v) / 5.0, 0.0, 1.0)
		_sel_sp_bar.ghost_ratio = _sel_sp_bar.ratio
	if _sel_spd_lbl != null: _sel_spd_lbl.text = "SPEED  %d / 4" % spd_v
	if _sel_spd_bar != null:
		_sel_spd_bar.ratio = clampf(float(spd_v) / 4.0, 0.0, 1.0)
		_sel_spd_bar.ghost_ratio = _sel_spd_bar.ratio


func _show_save_preview(filename: String) -> void:
	var data: RunSaveData = RunManager.peek_save_file(filename)
	if data == null or data.player_data == null:
		return
	var p: CharacterData = data.player_data
	var acc: Color = _get_class_accent(p.class_type)
	if _sel_portrait != null and p.portrait != null:
		_sel_portrait.texture = p.portrait
	if _sel_name != null:
		_sel_name.text = data.run_name.to_upper()
	if _sel_sub != null:
		_sel_sub.text = "SAVED RUN · LEVEL %d · %s" % [data.current_level, _get_difficulty_name(data.difficulty).to_upper()]
		_sel_sub.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	if _sel_passive != null:
		_sel_passive.text = "Class: %s  ·  HP %d/%d  ·  SP %d/%d" % [ClassFactory.class_enum_to_string(p.class_type), p.current_hp, p.max_hp, p.current_sp, p.max_sp]
	if _sel_accent_line != null:
		_sel_accent_line.color = acc
	if _sel_hp_bar != null:
		_sel_hp_bar.ratio = float(p.current_hp) / float(maxi(1, p.max_hp))
		_sel_hp_bar.ghost_ratio = _sel_hp_bar.ratio
	if _sel_sp_bar != null:
		_sel_sp_bar.ratio = float(p.current_sp) / float(maxi(1, p.max_sp))
		_sel_sp_bar.ghost_ratio = _sel_sp_bar.ratio


func _select_class(index: int, play_sfx: bool = true) -> void:
	if play_sfx and AudioManager != null:
		AudioManager.play_sfx("ui_click")
	var was_save: bool = selected_save_file != ""
	selected_index = index
	selected_save_file = ""

	if _saves_opt != null and _saves_opt.selected != 0:
		_saves_opt.selected = 0
	if name_input != null:
		name_input.editable = true
		if was_save:
			name_input.text = ""
	if start_btn != null:
		start_btn.text = "START RUN"
	if sponsor_option != null:
		sponsor_option.disabled = false
	if difficulty_option != null:
		if difficulty_option.disabled:
			difficulty_option.selected = 2
		difficulty_option.disabled = false
		GameManager.ai_difficulty = difficulty_option.selected as GameManager.Difficulty
	if delete_btn != null:
		delete_btn.hide()

	for btn: Button in _roster_btns:
		var bid: int = int(btn.get_meta("id"))
		var active: bool = (bid == index)
		var b_acc: Color = _get_class_accent(base_classes[bid].class_type) if bid < base_classes.size() else UITheme.accent()
		var st: StyleBoxFlat = UITheme.make_sf6_box(UITheme.get_color("surface_alt") if active else Color(0.08, 0.095, 0.14, 0.72), b_acc if active else Color(1.0, 1.0, 1.0, 0.12), 4 if active else 0, 0, 6, 4)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)

	_update_preview_panel(index)


func _on_start_pressed() -> void:
	if start_btn.disabled:
		return
	start_btn.disabled = true
	AudioManager.play_sfx("ui_confirm")

	if selected_save_file != "":
		RunManager.load_run(selected_save_file)
	elif selected_index >= 0 and selected_index < base_classes.size():
		var run_name: String = name_input.text.strip_edges() if name_input != null else ""
		if run_name == "":
			run_name = "Unnamed"
		var sponsor_idx: int = sponsor_option.selected if sponsor_option != null else 0
		var chosen_sponsor: SponsorData = available_sponsors[sponsor_idx] if (sponsor_idx >= 0 and sponsor_idx < available_sponsors.size()) else null
		RunManager.start_new_run(base_classes[selected_index], run_name, chosen_sponsor)
	else:
		start_btn.disabled = false


func _on_difficulty_changed(index: int) -> void:
	GameManager.ai_difficulty = index as GameManager.Difficulty


func _get_difficulty_name(value: int) -> String:
	var keys: PackedStringArray = GameManager.Difficulty.keys()
	if value >= 0 and value < keys.size():
		return keys[value].capitalize()
	return "Unknown"


func _on_delete_pressed() -> void:
	if selected_save_file == "":
		return
	AudioManager.play_sfx("ui_click")
	RunManager.delete_save_file(selected_save_file)
	_generate_lists()
	if not _unlocked_indices.is_empty():
		_select_class(_unlocked_indices[0], false)


func _setup_difficulty() -> void:
	if difficulty_option == null:
		return
	difficulty_option.clear()
	difficulty_option.add_item("Very Easy")
	difficulty_option.add_item("Easy")
	difficulty_option.add_item("Medium")
	difficulty_option.add_item("Hard")
	difficulty_option.selected = 2
	GameManager.ai_difficulty = 2 as GameManager.Difficulty
	if not difficulty_option.item_selected.is_connected(_on_difficulty_changed):
		difficulty_option.item_selected.connect(_on_difficulty_changed)


func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	TutorialManager.setup_and_start_tutorial("basic")


func _load_sponsors() -> void:
	if sponsor_option == null:
		return
	sponsor_option.clear()
	available_sponsors.clear()
	sponsor_option.add_item("No Sponsor")
	available_sponsors.append(null)
	for res: Resource in ResourceCatalog.load_dir("res://Data/Sponsors/"):
		var sponsor: SponsorData = res as SponsorData
		if sponsor and ContentRegistry.is_modifier_enabled(sponsor):
			var is_default: bool = (sponsor.item_name == "CRASH Supplements" or sponsor.item_name == "SLAM Supplements" or sponsor.expansion_id == "ki_dlc")
			if sponsor.item_name in RunManager.meta_data.unlocked_sponsors or is_default:
				available_sponsors.append(sponsor)
				sponsor_option.add_item(sponsor.item_name)
	if not sponsor_option.item_selected.is_connected(_on_sponsor_selected):
		sponsor_option.item_selected.connect(_on_sponsor_selected)
	_on_sponsor_selected(sponsor_option.selected)


func _on_sponsor_selected(index: int) -> void:
	if _setup_sponsor_lbl == null:
		return
	var sponsor: SponsorData = available_sponsors[index] if (index >= 0 and index < available_sponsors.size()) else null
	if sponsor == null:
		_setup_sponsor_lbl.text = "No Sponsor selected."
	else:
		_setup_sponsor_lbl.text = sponsor.description

extends Control

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

# --- UI REFERENCES ---
@onready var class_list_root: VBoxContainer = $MarginContainer/VBoxContainer/HBoxContainer/ClassScroll/ClassList
@onready var info_label: RichTextLabel = $MarginContainer/VBoxContainer/HBoxContainer/P1_Column/InfoLabel
@onready var portrait_rect: TextureRect = $MarginContainer/VBoxContainer/HBoxContainer/P1_Column/P1_Portrait
@onready var tutorial_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/TutorialButton
@onready var sponsor_option: OptionButton = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/SponsorOption
@onready var sponsor_info_panel: PanelContainer = %SponsorInfoPanel
@onready var sponsor_icon: TextureRect = %SponsorInfoPanel/HBox/SponsorIcon
@onready var sponsor_name: Label = %SponsorInfoPanel/HBox/VBox/SponsorName
@onready var sponsor_desc: Label = %SponsorInfoPanel/HBox/VBox/SponsorDesc
var available_sponsors: Array[SponsorData] = []
# Settings
@onready var difficulty_option: OptionButton = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/DifficultyOption
@onready var start_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/StartButton
@onready var delete_btn: Button = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/DeleteButton
@onready var name_input: LineEdit = $MarginContainer/VBoxContainer/HBoxContainer/Settings_Column/NameInput

# --- DATA ---
@export var base_classes: Array[ClassDefinition]

# --- STATE ---
var selected_index: int = 0
var buttons: Array[Button] = []
var selected_save_file: String = "" 
var preview_tween: Tween
var _sprite_preview: FighterSpritePreview = null

func _ready() -> void:
	_apply_modern_panel_chrome()
	_sync_dlc_classes()
	_setup_difficulty()
	_load_sponsors()
	_generate_lists() 
	
	start_btn.pressed.connect(_on_start_pressed)
	
	if tutorial_btn:
		tutorial_btn.pressed.connect(_on_tutorial_pressed)
	
	if delete_btn:
		delete_btn.pressed.connect(_on_delete_pressed)
		delete_btn.hide() 
	
	_select_class(0, false)


func _make_dark_card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	s.border_color = Color(0.0, 0.76, 0.90, 0.72)
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", s)
	return p


func _apply_modern_panel_chrome() -> void:
	clip_contents = true
	var margin: MarginContainer = get_node_or_null("MarginContainer") as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_left", 28)
		margin.add_theme_constant_override("margin_right", 28)
		margin.add_theme_constant_override("margin_top", 56)
		margin.add_theme_constant_override("margin_bottom", 14)

	var legacy_title: Control = get_node_or_null("MarginContainer/VBoxContainer/TitleLabel") as Control
	if legacy_title != null:
		legacy_title.visible = false

	var hbox: HBoxContainer = get_node_or_null("MarginContainer/VBoxContainer/HBoxContainer") as HBoxContainer
	if hbox == null:
		return
	hbox.add_theme_constant_override("separation", 14)
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var vsep: Control = hbox.get_node_or_null("VSeparator2") as Control
	if vsep != null:
		vsep.visible = false

	var col_specs: Array[Array] = [
		["ClassScroll", "FIGHTER & SAVED RUNS", 1.05],
		["P1_Column", "FIGHTER DOSSIER", 1.15],
		["Settings_Column", "RUN CONFIGURATION", 0.95],
	]
	for spec: Array in col_specs:
		var node_name: String = str(spec[0])
		var hdr_text: String = str(spec[1])
		var ratio: float = float(spec[2])
		var col: Control = hbox.get_node_or_null(node_name) as Control
		if col == null:
			continue
		var idx: int = col.get_index()
		var card: PanelContainer = _make_dark_card()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.size_flags_stretch_ratio = ratio
		card.clip_contents = true

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var lbl: Label = Label.new()
		lbl.text = hdr_text
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
		vb.add_child(lbl)

		var sep: HSeparator = HSeparator.new()
		vb.add_child(sep)

		hbox.add_child(card)
		hbox.move_child(card, idx)
		col.reparent(vb)
		col.custom_minimum_size = Vector2.ZERO
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL

		if col is ScrollContainer:
			var sc: ScrollContainer = col as ScrollContainer
			sc.clip_contents = true
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	if class_list_root != null:
		class_list_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		class_list_root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if portrait_rect != null:
		portrait_rect.visible = false
		if _sprite_preview == null and portrait_rect.get_parent() != null:
			_sprite_preview = FighterSpritePreviewScript.new()
			_sprite_preview.name = "ArcadeSpritePreview"
			_sprite_preview.custom_minimum_size = Vector2(140, 150)
			_sprite_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			portrait_rect.get_parent().add_child(_sprite_preview)
			portrait_rect.get_parent().move_child(_sprite_preview, portrait_rect.get_index())

	if info_label != null:
		info_label.custom_minimum_size = Vector2(0, 80)
		info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if sponsor_info_panel != null:
		sponsor_info_panel.custom_minimum_size = Vector2(0, 74)
		sponsor_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sp_st: StyleBoxFlat = StyleBoxFlat.new()
		sp_st.bg_color = Color(0.10, 0.10, 0.10, 0.92)
		sp_st.border_color = Color(0.28, 0.28, 0.28, 1.0)
		sp_st.set_border_width_all(1)
		sp_st.set_corner_radius_all(4)
		sp_st.content_margin_left = 10
		sp_st.content_margin_right = 10
		sp_st.content_margin_top = 6
		sp_st.content_margin_bottom = 6
		sponsor_info_panel.add_theme_stylebox_override("panel", sp_st)
		var sp_hbox: Control = sponsor_info_panel.get_node_or_null("HBox") as Control
		if sp_hbox != null:
			sp_hbox.custom_minimum_size = Vector2(0, 60)
		var sp_vbox: Control = sponsor_info_panel.get_node_or_null("HBox/VBox") as Control
		if sp_vbox != null:
			sp_vbox.custom_minimum_size = Vector2(0, 56)
		if sponsor_icon != null:
			sponsor_icon.custom_minimum_size = Vector2(48, 48)
		if sponsor_desc != null:
			sponsor_desc.add_theme_font_size_override("font_size", 13)

	if difficulty_option != null and difficulty_option.get_parent() is VBoxContainer:
		var settings_vb: VBoxContainer = difficulty_option.get_parent() as VBoxContainer
		settings_vb.add_theme_constant_override("separation", 8)
		var legacy_diff_lbl: Control = settings_vb.get_node_or_null("DifficultyLabel") as Control
		if legacy_diff_lbl != null:
			legacy_diff_lbl.visible = false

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


# --- NEW: DYNAMIC SECTION GENERATION ---
func _generate_lists() -> void:
	# Clear the root
	for child in class_list_root.get_children(): child.queue_free()
	buttons.clear()
	
	# 1. CREATE NEW GAME GRID
	var class_grid: GridContainer = GridContainer.new()
	class_grid.columns = 2
	class_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_grid.add_theme_constant_override("h_separation", 8)
	class_grid.add_theme_constant_override("v_separation", 8)
	class_list_root.add_child(class_grid)
	
	for i in range(base_classes.size()):
		var def: ClassDefinition = base_classes[i]
		var is_unlocked: bool = (def.class_named == "Heavy") or ((def.class_type == CharacterData.ClassType.ASCENDANT or def.class_type == CharacterData.ClassType.SHINOBI or def.class_type == CharacterData.ClassType.DUELIST) and ClassFactory.is_class_enabled(def.class_type)) or (def.class_named in RunManager.meta_data.unlocked_classes)
		
		if is_unlocked:
			_create_button(class_grid, i, def.class_named, def.portrait, false)

	# 2. CREATE SAVE FILES SECTION
	var saves: Array[String] = RunManager.get_save_files()
	if saves.size() > 0:
		var header: Label = Label.new()
		header.text = "- SAVED RUNS -"
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_theme_color_override("font_color", Color.YELLOW)
		class_list_root.add_child(header)
		
		var save_vbox: VBoxContainer = VBoxContainer.new()
		save_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_vbox.add_theme_constant_override("separation", 8)
		class_list_root.add_child(save_vbox)
		
		for i in range(saves.size()):
			var filename: String = saves[i]
			var save_index: int = 100 + i 
			_create_button(save_vbox, save_index, filename.replace(".tres", ""), null, true)

func _create_button(parent_container: Control, index: int, text: String, icon: Texture2D, is_save: bool) -> void:
	var btn: Button = Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	btn.set_meta("id", index)
	btn.set_meta("is_save", is_save)
	
	if is_save:
		btn.custom_minimum_size = Vector2(0, 48) # Full-width bar for saves
		btn.modulate = Color(0.6, 0.8, 1.0) # Blue tint
	else:
		btn.icon = icon
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(110, 128) # Fits 2-up cleanly inside card
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.clip_text = true
	
	btn.mouse_entered.connect(func() -> void: _on_class_hover(index, is_save, text))
	btn.mouse_exited.connect(_on_class_unhover)
	btn.pressed.connect(func() -> void: _on_item_selected(index, text, is_save))
	
	parent_container.add_child(btn)
	buttons.append(btn)

# --- INTERACTION ---
func _on_class_hover(index: int, is_save: bool, text: String = "") -> void:
	AudioManager.play_sfx("ui_hover", 0.1)
	
	if is_save:
		_show_save_preview(text + ".tres")
	else:
		_update_preview_panel(index)

func _on_class_unhover() -> void:
	if selected_save_file != "":
		_show_save_preview(selected_save_file)
	else:
		_update_preview_panel(selected_index)

# --- THE "SLAM" AND "TYPEWRITER" ANIMATION ---
func _update_preview_panel(index: int) -> void:
	if index >= base_classes.size(): return
	var data: ClassDefinition = base_classes[index]
	
	if preview_tween and preview_tween.is_valid():
		preview_tween.kill()
		
	preview_tween = create_tween().set_parallel(true)
	
	# 2. ANIMATE FULL-BODY SPRITE (The Slam)
	if _sprite_preview != null:
		_sprite_preview.set_class_sprite(data.class_type, false, &"idle", data.portrait)
		_sprite_preview.modulate.a = 0.0
		_sprite_preview.scale = Vector2(1.08, 1.08)
		preview_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		preview_tween.tween_property(_sprite_preview, "modulate:a", 1.0, 0.2)
		preview_tween.tween_property(_sprite_preview, "scale", Vector2.ONE, 0.28)
	elif portrait_rect:
		portrait_rect.texture = data.portrait
	
	# 3. TYPEWRITER EFFECT FOR INFO
	info_label.text = data.arcade_description.c_unescape() if data.arcade_description != "" else "Info missing."
	info_label.visible_ratio = 0.0
	
	var type_time: float = minf(info_label.text.length() * 0.005, 0.5) 
	preview_tween.tween_property(info_label, "visible_ratio", 1.0, type_time).set_trans(Tween.TRANS_LINEAR)

# --- START RUN ---
func _on_start_pressed() -> void:
	if start_btn.disabled:
		return
	start_btn.disabled = true
	AudioManager.play_sfx("ui_confirm")
	
	if selected_save_file != "":
		RunManager.load_run(selected_save_file)
	else:
		if selected_index < base_classes.size():
			var run_name: String = name_input.text
			if run_name.strip_edges() == "": run_name = "Unnamed"
			
			var sponsor_idx: int = sponsor_option.selected
			var chosen_sponsor: SponsorData = null
			if sponsor_idx >= 0 and sponsor_idx < available_sponsors.size():
				chosen_sponsor = available_sponsors[sponsor_idx]
			RunManager.start_new_run(base_classes[selected_index], run_name, chosen_sponsor)
		else:
			start_btn.disabled = false

# --- SETTINGS HELPERS ---

func _on_difficulty_changed(index: int) -> void:
	GameManager.ai_difficulty = index as GameManager.Difficulty

# --- UPDATED INTERACTION LOGIC ---

func _select_class(index: int, play_sfx: bool = true) -> void:
	if play_sfx:
		AudioManager.play_sfx("ui_click")
	var was_save: bool = selected_save_file != ""
	selected_index = index
	selected_save_file = "" 
	
	name_input.editable = true
	if was_save:
		name_input.text = ""
	start_btn.text = "START RUN"
	
	sponsor_option.disabled = false
	_on_sponsor_selected(sponsor_option.selected)
	
	if difficulty_option.disabled:
		difficulty_option.selected = 2
	difficulty_option.disabled = false 
	GameManager.ai_difficulty = difficulty_option.selected as GameManager.Difficulty
	
	if delete_btn:
		delete_btn.hide()
	
	for btn: Button in buttons:
		if int(btn.get_meta("id")) == index and bool(btn.get_meta("is_save")) == false:
			btn.modulate = Color(1.2, 1.2, 1.2)
			btn.add_theme_color_override("font_color", Color.GREEN)
		else:
			btn.modulate = Color(1, 1, 1) if not bool(btn.get_meta("is_save")) else Color(0.6, 0.8, 1.0)
			btn.remove_theme_color_override("font_color")
			
	_update_preview_panel(index)

func _get_difficulty_name(value: int) -> String:
	var keys: PackedStringArray = GameManager.Difficulty.keys()
	if value >= 0 and value < keys.size(): return keys[value].capitalize()
	return "Unknown"

func _on_delete_pressed() -> void:
	if selected_save_file == "": return
	AudioManager.play_sfx("ui_click")
	RunManager.delete_save_file(selected_save_file)
	_generate_lists()
	_select_class(0, false)

func _show_save_preview(filename: String) -> void:
	var data: RunSaveData = RunManager.peek_save_file(filename)
	if data == null or data.player_data == null:
		info_label.text = "[color=red]Error reading save.[/color]"
		return
		
	if preview_tween and preview_tween.is_valid():
		preview_tween.kill()
		
	preview_tween = create_tween().set_parallel(true)
	var p_data: CharacterData = data.player_data
	
	# 2. ANIMATE PORTRAIT (The Slam)
	if _sprite_preview != null:
		_sprite_preview.set_fighter(p_data, false, &"idle")
		_sprite_preview.modulate.a = 0.0
		_sprite_preview.scale = Vector2(1.08, 1.08)
		preview_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		preview_tween.tween_property(_sprite_preview, "modulate:a", 1.0, 0.2)
		preview_tween.tween_property(_sprite_preview, "scale", Vector2.ONE, 0.28)
	elif portrait_rect and p_data.portrait:
		portrait_rect.texture = p_data.portrait
	
	# 3. BUILD TEXT
	var txt: String = "[center][b][font_size=24]" + data.run_name + "[/font_size][/b][/center]\n"
	txt += "[center][color=gray]Level " + str(data.current_level) + " - " + _get_difficulty_name(data.difficulty) + "[/color][/center]\n\n"
	txt += "[b]Class:[/b] " + ClassFactory.class_enum_to_string(p_data.class_type) + "\n"
	txt += "[b]HP:[/b] " + str(p_data.current_hp) + "/" + str(p_data.max_hp) + "   "
	txt += "[b]SP:[/b] " + str(p_data.current_sp) + "/" + str(p_data.max_sp) + "\n"
	
	# 4. TYPEWRITER EFFECT
	info_label.text = txt
	info_label.visible_ratio = 0.0 
	
	var type_time: float = minf(info_label.text.length() * 0.005, 0.5) 
	preview_tween.tween_property(info_label, "visible_ratio", 1.0, type_time).set_trans(Tween.TRANS_LINEAR)

func _setup_difficulty() -> void:
	difficulty_option.clear()
	difficulty_option.add_item("Very Easy")
	difficulty_option.add_item("Easy")
	difficulty_option.add_item("Medium")
	difficulty_option.add_item("Hard")
	
	difficulty_option.selected = 2 # Medium
	GameManager.ai_difficulty = 2 as GameManager.Difficulty
	
	if not difficulty_option.item_selected.is_connected(_on_difficulty_changed):
		difficulty_option.item_selected.connect(_on_difficulty_changed)

func _on_item_selected(index: int, text: String, is_save: bool) -> void:
	if not is_save:
		_select_class(index, true)
		return

	AudioManager.play_sfx("ui_click")
	
	for btn: Button in buttons:
		if int(btn.get_meta("id")) == index and bool(btn.get_meta("is_save")) == is_save:
			btn.modulate = Color(1.2, 1.2, 1.2)
			btn.add_theme_color_override("font_color", Color.GREEN)
		else:
			btn.modulate = Color(1, 1, 1) if not bool(btn.get_meta("is_save")) else Color(0.6, 0.8, 1.0)
			btn.remove_theme_color_override("font_color")

	selected_save_file = text + ".tres"
	start_btn.text = "LOAD RUN"
	name_input.editable = false
	name_input.text = text
	
	sponsor_option.disabled = true
	sponsor_info_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	
	var data: RunSaveData = RunManager.peek_save_file(selected_save_file)
	if data == null or data.player_data == null:
		info_label.text = "[color=red]Error reading save.[/color]"
		delete_btn.show()
		return
	data.player_data.character_name = data.run_name

	difficulty_option.selected = data.difficulty
	difficulty_option.disabled = true 
	
	_show_save_preview(selected_save_file)
	delete_btn.show()

func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	TutorialManager.setup_and_start_tutorial("basic")

func _load_sponsors() -> void:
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

# --- SPONSOR VISUALS ---
func _on_sponsor_selected(index: int) -> void:
	var sponsor: SponsorData = available_sponsors[index] if index >= 0 and index < available_sponsors.size() else null
	
	if sponsor == null:
		sponsor_info_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
		sponsor_info_panel.show()
		sponsor_name.text = "Sponsor"
		sponsor_desc.text = "Select a Sponsor to enhance your run"
	else:
		sponsor_info_panel.modulate = Color.WHITE
		sponsor_info_panel.show()
		sponsor_name.text = sponsor.item_name
		sponsor_desc.text = sponsor.description
		
		if sponsor.icon:
			sponsor_icon.texture = sponsor.icon
		else:
			sponsor_icon.texture = preload("res://Art/Icons/icon_Opportunity.png")

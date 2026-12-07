extends Control

const PRESETS_DIR: String = "res://Data/Presets/"
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const DIFFICULTY_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]
const AI_STYLE_OPTIONS: Array[String] = ["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"]
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

@onready var p1_option: OptionButton = $MarginContainer/HBoxContainer/P1_Column/ClassOption
@onready var p1_portrait: TextureRect = $MarginContainer/HBoxContainer/P1_Column/Portrait
@onready var p1_stats_label: Label = $MarginContainer/HBoxContainer/P1_Column/StatsLabel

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
var builder_btn: Button = null
var _p1_sprite_preview: FighterSpritePreview = null
var _p2_sprite_preview: FighterSpritePreview = null
var _ai_style_opt: OptionButton = null


func _ready() -> void:
	_load_roster()
	_populate_roster_dropdown(p1_option)
	_populate_roster_dropdown(p2_option)
	_setup_match_options()
	_add_custom_builder_button()

	if roster_entries.size() > 0:
		p1_option.selected = 0
		p2_option.selected = 1 if roster_entries.size() > 1 else 0
	else:
		fight_btn.disabled = true

	p1_option.item_selected.connect(func(_idx: int) -> void: _update_previews())
	p2_option.item_selected.connect(func(_idx: int) -> void: _update_previews())
	fight_btn.pressed.connect(_on_fight_pressed)
	p2_mode_btn.pressed.connect(_on_p2_mode_toggle)

	_update_p2_mode_visuals()
	_setup_sprite_previews()
	_update_previews()


func _setup_sprite_previews() -> void:
	if p1_portrait != null and _p1_sprite_preview == null:
		_p1_sprite_preview = FighterSpritePreviewScript.new()
		_p1_sprite_preview.name = "P1SpritePreview"
		_p1_sprite_preview.custom_minimum_size = Vector2(200, 210)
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
		_p2_sprite_preview.custom_minimum_size = Vector2(200, 210)
		_p2_sprite_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_p2_sprite_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var p2_parent: Node = p2_portrait.get_parent()
		if p2_parent != null:
			p2_parent.add_child(_p2_sprite_preview)
			p2_parent.move_child(_p2_sprite_preview, p2_portrait.get_index())
			p2_portrait.visible = false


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

	# 1. Authored Premade Presets
	for res: Resource in ResourceCatalog.load_dir(PRESETS_DIR):
		if res is PresetCharacter:
			var p: PresetCharacter = res as PresetCharacter
			roster_entries.append({
				"kind": "premade",
				"label": "%s [Premade]" % p.character_name,
				"origin_tag": "Premade",
				"preset": p,
			})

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


func _populate_roster_dropdown(opt: OptionButton) -> void:
	opt.clear()
	for entry: Dictionary in roster_entries:
		opt.add_item(str(entry["label"]))


func _setup_match_options() -> void:
	arena_option.clear()
	for arena_name: String in ARENA_OPTIONS:
		arena_option.add_item(arena_name)
	arena_option.selected = 0

	difficulty_option.clear()
	for d_name: String in DIFFICULTY_LABELS:
		difficulty_option.add_item(d_name)
	difficulty_option.selected = clampi(int(GameManager.ai_difficulty), 0, DIFFICULTY_LABELS.size() - 1)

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


func _build_roster_fighter(idx: int) -> CharacterData:
	if idx < 0 or idx >= roster_entries.size():
		return null
	var entry: Dictionary = roster_entries[idx]
	if str(entry["kind"]) == "custom":
		return CustomFighterStoreScript.build_character_data(entry["custom"] as Dictionary)
	return ClassFactory.create_from_preset(entry["preset"] as PresetCharacter, true)


func _update_previews() -> void:
	var p1_data: CharacterData = _build_roster_fighter(p1_option.selected)
	if p1_data != null and p1_option.selected >= 0 and p1_option.selected < roster_entries.size():
		if _p1_sprite_preview != null:
			_p1_sprite_preview.set_fighter(p1_data, false, &"idle")
		else:
			p1_portrait.texture = p1_data.portrait
			p1_portrait.flip_h = false
		p1_stats_label.text = _format_roster_summary(roster_entries[p1_option.selected], p1_data)

	var p2_data: CharacterData = _build_roster_fighter(p2_option.selected)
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
	# Cycle: Player vs CPU -> Local 2P -> CPU vs CPU (Spectate) -> Player vs CPU
	if not GameManager.p1_is_cpu and not GameManager.p2_is_custom:
		GameManager.p1_is_cpu = false
		GameManager.p2_is_custom = true
	elif GameManager.p2_is_custom:
		GameManager.p1_is_cpu = true
		GameManager.p2_is_custom = false
	else:
		GameManager.p1_is_cpu = false
		GameManager.p2_is_custom = false
	_update_p2_mode_visuals()


func _update_p2_mode_visuals() -> void:
	if GameManager.p1_is_cpu:
		p2_mode_btn.text = "MODE: CPU vs CPU (SPECTATE)"
		p2_mode_btn.modulate = Color(0.55, 0.85, 1.0)
		diff_label.visible = true
		difficulty_option.visible = true
		if _ai_style_opt != null: _ai_style_opt.visible = true
	elif GameManager.p2_is_custom:
		p2_mode_btn.text = "MODE: P1 vs P2 (LOCAL)"
		p2_mode_btn.modulate = Color(0.55, 1.0, 0.65)
		diff_label.visible = false
		difficulty_option.visible = false
		if _ai_style_opt != null: _ai_style_opt.visible = false
	else:
		p2_mode_btn.text = "MODE: PLAYER vs CPU"
		p2_mode_btn.modulate = Color.WHITE
		diff_label.visible = true
		difficulty_option.visible = true
		if _ai_style_opt != null: _ai_style_opt.visible = true


func _on_fight_pressed() -> void:
	if roster_entries.is_empty() or fight_btn.disabled:
		return
	fight_btn.disabled = true

	# 1. Clear any leftover Circuit/Trial/Tutorial state so modifiers never bleed in
	RunManager.clear_active_run_state()
	TrialManager.clear_active_trial()
	TutorialManager.clear_active_tutorial()
	GameManager.rival_intro_override = ""

	# 2. Apply CPU Difficulty
	GameManager.ai_difficulty = difficulty_option.selected as GameManager.Difficulty

	# 3. Apply Environment & Arena Music
	var selected_env: String = ARENA_OPTIONS[arena_option.selected]
	if selected_env == "Random":
		selected_env = GameManager.ALL_ARENAS.pick_random()
	GameManager.apply_environment_rules(selected_env)
	if AudioManager.has_method("play_location_music"):
		AudioManager.play_location_music(selected_env)
		AudioManager.set_music_intensity(0.0, 0.0)

	# 4. Build Selected Fighters (Premade or Custom)
	var p1: CharacterData = _build_roster_fighter(p1_option.selected)
	var p2: CharacterData = _build_roster_fighter(p2_option.selected)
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

	# 5. Launch VS Screen -> CombatArena
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")

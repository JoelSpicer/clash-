extends Control

const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const TrainingLabOverlayScript = preload("res://Scripts/Battle/TrainingLabOverlay.gd")
const SF6RosterSelectorScript = preload("res://Scripts/UI/SF6RosterSelector.gd")

const PRESETS_DIR: String = "res://Data/Presets/"

var _roster: Array[Dictionary] = []
var _p1_idx: int = 0
var _p2_idx: int = 1
var _pick_side: int = 1
var _pick_p1_btn: Button = null
var _pick_p2_btn: Button = null
var _selector: VBoxContainer = null
var _p1_name_lbl: Label = null
var _p2_name_lbl: Label = null
var _arena_opt: OptionButton = null
var _beh_opt: OptionButton = null
var _p1_sprite: FighterSpritePreview = null
var _p2_sprite: FighterSpritePreview = null


func _ready() -> void:
	clip_contents = true
	_load_roster()
	_build_ui()
	_refresh_previews()


func _load_roster() -> void:
	_roster.clear()
	for p: PresetCharacter in ContentRegistry.get_enabled_presets(PRESETS_DIR):
		_roster.append({
			"name": p.character_name,
			"label": "%s [Premade]" % p.character_name,
			"kind": "premade",
			"preset_path": p.resource_path,
			"class_type": int(p.class_type),
		})
	for fd: Dictionary in CustomFighterStoreScript.list_fighters():
		var tag: String = CustomFighterStoreScript.get_origin_tag(bool(fd.get("is_sandbox", false)))
		_roster.append({
			"name": str(fd.get("name", "Custom")),
			"label": "%s [%s]" % [str(fd.get("name", "Custom")), tag],
			"kind": "custom",
			"custom_id": str(fd.get("id", "")),
			"class_type": int(fd.get("class_type", int(CharacterData.ClassType.HEAVY))),
		})


func _make_card(border: Color = Color(1.0, 1.0, 1.0, 0.16)) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.get_color("surface")
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(root_vb)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_vb.add_child(body)

	# Left: Fighter Previews
	var left: PanelContainer = _make_card(Color(0.35, 0.85, 1.0, 0.9))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	body.add_child(left)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvb.add_theme_constant_override("separation", 8)
	left.add_child(lvb)

	var hdr: Label = Label.new()
	hdr.text = "TRAINING ROOM / LAB"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	lvb.add_child(hdr)

	var prev_hb: HBoxContainer = HBoxContainer.new()
	prev_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_hb.add_theme_constant_override("separation", 22)
	lvb.add_child(prev_hb)

	var p1_vb: VBoxContainer = VBoxContainer.new()
	p1_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_hb.add_child(p1_vb)
	_p1_sprite = FighterSpritePreviewScript.new()
	_p1_sprite.custom_minimum_size = Vector2(140, 150)
	p1_vb.add_child(_p1_sprite)
	_p1_name_lbl = Label.new()
	_p1_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_display_font(_p1_name_lbl, 11)
	_p1_name_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
	p1_vb.add_child(_p1_name_lbl)

	var vs_lbl: Label = Label.new()
	vs_lbl.text = "VS"
	UITheme.apply_display_font(vs_lbl, 22)
	vs_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
	prev_hb.add_child(vs_lbl)

	var p2_vb: VBoxContainer = VBoxContainer.new()
	p2_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_hb.add_child(p2_vb)
	_p2_sprite = FighterSpritePreviewScript.new()
	_p2_sprite.custom_minimum_size = Vector2(140, 150)
	p2_vb.add_child(_p2_sprite)
	_p2_name_lbl = Label.new()
	_p2_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_display_font(_p2_name_lbl, 11)
	_p2_name_lbl.add_theme_color_override("font_color", UITheme.DEFENCE_COL)
	p2_vb.add_child(_p2_name_lbl)

	var desc: Label = Label.new()
	desc.text = "Test combos, Guard Breaks, Parries, Wall Crushes, and Supers with live Dummy controls, HP/SP Auto-Refill, Momentum Pinning, and a real-time Clash Math Inspector."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	lvb.add_child(desc)

	# Right: Config
	var right: PanelContainer = _make_card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	body.add_child(right)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 5)
	right.add_child(rvb)

	var rhdr: Label = Label.new()
	rhdr.text = "LAB SETUP"
	rhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhdr.add_theme_font_size_override("font_size", 15)
	rvb.add_child(rhdr)
	rvb.add_child(HSeparator.new())

	var side_hb: HBoxContainer = HBoxContainer.new()
	side_hb.add_theme_constant_override("separation", 6)
	rvb.add_child(side_hb)

	_pick_p1_btn = Button.new()
	_pick_p1_btn.text = "YOUR FIGHTER"
	_pick_p1_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick_p1_btn.focus_mode = Control.FOCUS_NONE
	_pick_p1_btn.pressed.connect(func() -> void: _switch_pick_side(1))
	side_hb.add_child(_pick_p1_btn)

	_pick_p2_btn = Button.new()
	_pick_p2_btn.text = "TRAINING DUMMY"
	_pick_p2_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick_p2_btn.focus_mode = Control.FOCUS_NONE
	_pick_p2_btn.pressed.connect(func() -> void: _switch_pick_side(2))
	side_hb.add_child(_pick_p2_btn)

	if _roster.size() <= 1:
		_p2_idx = 0
	_selector = SF6RosterSelectorScript.new()
	rvb.add_child(_selector)
	_selector.setup(_roster, UITheme.OFFENCE_COL, _p1_idx)
	_selector.fighter_selected.connect(func(r_idx: int, _entry: Dictionary) -> void:
		if _pick_side == 1:
			_p1_idx = r_idx
		else:
			_p2_idx = r_idx
		_refresh_previews()
	)
	_refresh_side_tabs()

	_arena_opt = _add_picker(rvb, "ARENA")
	for a: String in GameManager.ALL_ARENAS:
		_arena_opt.add_item(a)
	var dojo_i: int = GameManager.ALL_ARENAS.find("Dojo")
	if dojo_i >= 0:
		_arena_opt.selected = dojo_i

	_beh_opt = _add_picker(rvb, "INITIAL DUMMY BEHAVIOR")
	for pair: Array in TrainingLabOverlayScript.DUMMY_BEHAVIORS:
		_beh_opt.add_item(str(pair[1]))

	var spc: Control = Control.new()
	spc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(spc)

	var go_btn: Button = Button.new()
	go_btn.text = "ENTER TRAINING LAB"
	go_btn.custom_minimum_size = Vector2(0, 42)
	UITheme.apply_primary_cta(go_btn, UITheme.accent(), 15)
	go_btn.pressed.connect(_on_enter_lab)
	rvb.add_child(go_btn)


func _switch_pick_side(side: int) -> void:
	_pick_side = clampi(side, 1, 2)
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	_refresh_side_tabs()
	if _selector != null:
		_selector.setup(_roster, UITheme.OFFENCE_COL if _pick_side == 1 else UITheme.DEFENCE_COL, _p1_idx if _pick_side == 1 else _p2_idx)


func _refresh_side_tabs() -> void:
	if _pick_p1_btn != null:
		UITheme.apply_sf6_tab(_pick_p1_btn, _pick_side == 1, UITheme.OFFENCE_COL, 11, 6, 3)
	if _pick_p2_btn != null:
		UITheme.apply_sf6_tab(_pick_p2_btn, _pick_side == 2, UITheme.DEFENCE_COL, 11, 6, 3)


func _add_picker(parent: VBoxContainer, lbl_text: String) -> OptionButton:
	var l: Label = Label.new()
	l.text = lbl_text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	parent.add_child(l)
	var opt: OptionButton = OptionButton.new()
	opt.custom_minimum_size = Vector2(140, 28)
	opt.fit_to_longest_item = false
	opt.clip_text = true
	opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(opt)
	return opt


func _build_slot(idx: int) -> CharacterData:
	if _roster.is_empty():
		return ClassFactory.create_character(CharacterData.ClassType.HEAVY, "Fighter", true)
	var slot: Dictionary = _roster[clampi(idx, 0, _roster.size() - 1)]
	return BossRushStore.build_fighter_from_slot(slot)


func _refresh_previews() -> void:
	if _p1_sprite != null and not _roster.is_empty():
		var e1: Dictionary = _roster[clampi(_p1_idx, 0, _roster.size() - 1)]
		var f1: CharacterData = _build_slot(_p1_idx)
		if f1 != null:
			_p1_sprite.set_fighter(f1, false, &"idle")
			_p1_sprite.modulate = Color(1.0, 0.92, 0.72) if SF6RosterSelectorScript.is_veteran_entry(e1) else Color.WHITE
		if _p1_name_lbl != null:
			_p1_name_lbl.text = SF6RosterSelectorScript.format_entry_short(e1)
	if _p2_sprite != null and not _roster.is_empty():
		var e2: Dictionary = _roster[clampi(_p2_idx, 0, _roster.size() - 1)]
		var f2: CharacterData = _build_slot(_p2_idx)
		if f2 != null:
			_p2_sprite.set_fighter(f2, true, &"idle")
			_p2_sprite.modulate = Color(1.0, 0.92, 0.72) if SF6RosterSelectorScript.is_veteran_entry(e2) else Color.WHITE
		if _p2_name_lbl != null:
			_p2_name_lbl.text = SF6RosterSelectorScript.format_entry_short(e2)


func _on_enter_lab() -> void:
	var p1: CharacterData = _build_slot(_p1_idx)
	var p2: CharacterData = _build_slot(_p2_idx)
	if p1 == null or p2 == null:
		return
	var env_name: String = GameManager.ALL_ARENAS[clampi(_arena_opt.selected, 0, GameManager.ALL_ARENAS.size() - 1)]
	var beh_key: String = str(TrainingLabOverlayScript.DUMMY_BEHAVIORS[clampi(_beh_opt.selected, 0, TrainingLabOverlayScript.DUMMY_BEHAVIORS.size() - 1)][0])

	RunManager.clear_active_run_state()
	TrialManager.clear_active_trial()
	TutorialManager.clear_active_tutorial()
	RunManager.is_training_mode = true
	RunManager.training_config = {
		"dummy_behavior": beh_key,
		"auto_refill_hp": true,
		"auto_refill_sp": true,
		"pinned_momentum": -1,
	}

	GameManager.apply_environment_rules(env_name)
	AudioManager.play_location_music(env_name)
	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	GameManager.p1_is_cpu = false
	GameManager.p2_is_custom = false
	GameManager.ai_difficulty = GameManager.Difficulty.MEDIUM
	AudioManager.play_sfx("ui_confirm")
	SceneLoader.change_scene("res://Scenes/CombatArena.tscn")

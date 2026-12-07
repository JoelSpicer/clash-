extends Control

const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const TrainingLabOverlayScript = preload("res://Scripts/Battle/TrainingLabOverlay.gd")

const PRESETS_DIR: String = "res://Data/Presets/"

var _roster: Array[Dictionary] = []
var _p1_opt: OptionButton = null
var _p2_opt: OptionButton = null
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
	for res: Resource in ResourceCatalog.load_dir(PRESETS_DIR):
		if res is PresetCharacter:
			var p: PresetCharacter = res as PresetCharacter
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


func _make_card(border: Color = Color(0.267, 0.267, 0.267, 1.0)) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.067, 0.067, 0.067, 0.96)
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
	margin.add_theme_constant_override("margin_top", 46)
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

	_p1_sprite = FighterSpritePreviewScript.new()
	_p1_sprite.custom_minimum_size = Vector2(140, 150)
	prev_hb.add_child(_p1_sprite)

	var vs_lbl: Label = Label.new()
	vs_lbl.text = "VS"
	vs_lbl.add_theme_font_size_override("font_size", 22)
	vs_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	prev_hb.add_child(vs_lbl)

	_p2_sprite = FighterSpritePreviewScript.new()
	_p2_sprite.custom_minimum_size = Vector2(140, 150)
	prev_hb.add_child(_p2_sprite)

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

	_p1_opt = _add_picker(rvb, "YOUR FIGHTER")
	_p2_opt = _add_picker(rvb, "TRAINING DUMMY")
	for entry: Dictionary in _roster:
		_p1_opt.add_item(str(entry["label"]))
		_p2_opt.add_item(str(entry["label"]))
	if _roster.size() > 1:
		_p2_opt.selected = 1
	_p1_opt.item_selected.connect(func(_i: int) -> void: _refresh_previews())
	_p2_opt.item_selected.connect(func(_i: int) -> void: _refresh_previews())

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
	go_btn.custom_minimum_size = Vector2(0, 38)
	go_btn.add_theme_font_size_override("font_size", 15)
	go_btn.pressed.connect(_on_enter_lab)
	rvb.add_child(go_btn)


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
	if _p1_sprite != null:
		var f1: CharacterData = _build_slot(_p1_opt.selected)
		if f1 != null:
			_p1_sprite.set_fighter(f1, false, &"idle")
	if _p2_sprite != null:
		var f2: CharacterData = _build_slot(_p2_opt.selected)
		if f2 != null:
			_p2_sprite.set_fighter(f2, true, &"idle")


func _on_enter_lab() -> void:
	var p1: CharacterData = _build_slot(_p1_opt.selected)
	var p2: CharacterData = _build_slot(_p2_opt.selected)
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

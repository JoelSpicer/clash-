extends Control

const SealedDraftStoreScript = preload("res://Scripts/Meta/SealedDraftStore.gd")
const DeckStatsBarScript = preload("res://Scripts/UI/DeckStatsBar.gd")
const CARD_DISPLAY_SCENE: PackedScene = preload("res://Scenes/CardDisplay.tscn")

const CLASS_LABELS: Array[String] = ["Heavy", "Patient", "Quick", "Technical"]
const DIFF_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]

var _draft: Dictionary = {}
var _root_vb: VBoxContainer = null
var _body_holder: Control = null
var _mode_opt: OptionButton = null
var _p1_cls_opt: OptionButton = null
var _p2_cls_opt: OptionButton = null
var _arena_opt: OptionButton = null
var _diff_opt: OptionButton = null


func _ready() -> void:
	clip_contents = true
	_draft = SealedDraftStoreScript.load_draft()
	_build_shell()
	_refresh_view()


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
	p.clip_contents = true
	return p


func _build_shell() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	_root_vb = VBoxContainer.new()
	_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(_root_vb)


func _refresh_view() -> void:
	if _body_holder != null:
		_body_holder.queue_free()
		_body_holder = null

	if not bool(_draft.get("active", false)):
		_build_setup_view()
	elif str(_draft.get("phase", "cards")) != "ready":
		_build_draft_view()
	else:
		_build_ready_view()


func _build_setup_view() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	_root_vb.add_child(hb)
	_body_holder = hb

	var left: PanelContainer = _make_card(Color(0.35, 0.85, 1.0, 0.9))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(left)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvb.add_theme_constant_override("separation", 10)
	left.add_child(lvb)

	var hdr: Label = Label.new()
	hdr.text = "SEALED DRAFT SHOWDOWN"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	lvb.add_child(hdr)

	var desc: Label = Label.new()
	desc.text = "Draft an 8-card fighter from scratch (1 of 3 random actions × 8 rounds, plus 1 Equipment)!\n\n• 1P 5-Bout Ladder: Take your drafted deck through 5 escalating bouts.\n• 2P Couch Draft: Alternate picks with Player 2, then clash immediately."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	lvb.add_child(desc)

	var right: PanelContainer = _make_card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(right)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	right.add_child(rvb)

	var rhdr: Label = Label.new()
	rhdr.text = "DRAFT SETUP"
	rhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhdr.add_theme_font_size_override("font_size", 14)
	rvb.add_child(rhdr)
	rvb.add_child(HSeparator.new())

	_mode_opt = _add_opt(rvb, "DRAFT FORMAT")
	_mode_opt.add_item("1P Sealed Gauntlet (5 Bouts)")
	_mode_opt.add_item("2P Local Couch Draft Duel")

	_p1_cls_opt = _add_opt(rvb, "P1 CLASS")
	_p2_cls_opt = _add_opt(rvb, "P2 CLASS (FOR 2P DRAFT)")
	for cl: String in CLASS_LABELS:
		_p1_cls_opt.add_item(cl)
		_p2_cls_opt.add_item(cl)
	_p2_cls_opt.selected = 2

	_arena_opt = _add_opt(rvb, "ARENA")
	for a: String in GameManager.ARENA_OPTIONS:
		_arena_opt.add_item(a)

	_diff_opt = _add_opt(rvb, "CPU DIFFICULTY (1P)")
	for d: String in DIFF_LABELS:
		_diff_opt.add_item(d)
	_diff_opt.selected = int(GameManager.Difficulty.MEDIUM)

	var spc: Control = Control.new()
	spc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(spc)

	var start_btn: Button = Button.new()
	start_btn.text = "BEGIN SEALED DRAFT"
	start_btn.custom_minimum_size = Vector2(0, 40)
	start_btn.pressed.connect(_on_begin_draft)
	rvb.add_child(start_btn)


func _add_opt(parent: VBoxContainer, lbl_txt: String) -> OptionButton:
	var l: Label = Label.new()
	l.text = lbl_txt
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


func _on_begin_draft() -> void:
	var mode: String = "2p_duel" if _mode_opt.selected == 1 else "1p_gauntlet"
	var p1c: CharacterData.ClassType = _p1_cls_opt.selected as CharacterData.ClassType
	var p2c: CharacterData.ClassType = _p2_cls_opt.selected as CharacterData.ClassType
	var arena_s: String = GameManager.ARENA_OPTIONS[clampi(_arena_opt.selected, 0, GameManager.ARENA_OPTIONS.size() - 1)]
	_draft = SealedDraftStoreScript.create_draft(mode, p1c, p2c, arena_s, _diff_opt.selected)
	AudioManager.play_sfx("ui_confirm")
	_refresh_view()


func _build_draft_view() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	_root_vb.add_child(vb)
	_body_holder = vb

	var side: int = int(_draft.get("turn_side", 1))
	var phase: String = str(_draft.get("phase", "cards"))
	var picked: Array = _draft.get("p1_cards" if side == 1 else "p2_cards", []) as Array

	var top_bar: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_bar)
	var hdr: Label = Label.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.text = "P%d DRAFTING — %s" % [side, ("CHOOSE EQUIPMENT" if phase == "equipment" else "PICK CARD %d / 8" % (picked.size() + 1))]
	hdr.add_theme_font_size_override("font_size", 17)
	hdr.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0) if side == 1 else Color(1.0, 0.65, 0.55))
	top_bar.add_child(hdr)

	var reset_btn: Button = Button.new()
	reset_btn.text = "CANCEL DRAFT"
	reset_btn.custom_minimum_size = Vector2(130, 30)
	reset_btn.pressed.connect(func() -> void:
		SealedDraftStoreScript.clear_draft()
		_draft = { "active": false }
		_refresh_view()
	)
	top_bar.add_child(reset_btn)

	# Live DeckStatsBar for current drafting side
	var cur_cards: Array[ActionData] = []
	for cn_v: Variant in picked:
		var a: ActionData = ClassFactory.find_action_resource(str(cn_v))
		if a != null:
			cur_cards.append(a)
	var bar: DeckStatsBar = DeckStatsBarScript.new()
	bar.update_from_cards(cur_cards)
	vb.add_child(bar)

	var offers_hb: HBoxContainer = HBoxContainer.new()
	offers_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offers_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	offers_hb.add_theme_constant_override("separation", 12)
	vb.add_child(offers_hb)

	var offers: Array = SealedDraftStoreScript.get_current_offers(_draft)
	for i: int in range(offers.size()):
		var offer_str: String = str(offers[i])
		var card: PanelContainer = _make_card(Color(0.42, 0.72, 0.95, 0.9))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		offers_hb.add_child(card)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		if phase == "cards":
			var act: ActionData = ClassFactory.find_action_resource(offer_str)
			if act != null:
				var disp: Control = CARD_DISPLAY_SCENE.instantiate() as Control
				disp.custom_minimum_size = Vector2(190, 250)
				disp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				disp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cvb.add_child(disp)
				disp.call("set_card_data", act)
				disp.scale = Vector2(0.85, 0.85)
		else:
			var eq: EquipmentData = load(offer_str) as EquipmentData if ResourceLoader.exists(offer_str) else null
			var nm: Label = Label.new()
			nm.text = eq.item_name if eq != null else "Gear"
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.add_theme_font_size_override("font_size", 18)
			cvb.add_child(nm)
			var ds: Label = Label.new()
			ds.text = eq.description if eq != null else ""
			ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cvb.add_child(ds)

		var pick_btn: Button = Button.new()
		pick_btn.text = "PICK THIS"
		pick_btn.custom_minimum_size = Vector2(0, 36)
		var cap_i: int = i
		pick_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			_draft = SealedDraftStoreScript.pick_offer(_draft, cap_i)
			_refresh_view()
		)
		cvb.add_child(pick_btn)


func _build_ready_view() -> void:
	var card: PanelContainer = _make_card(Color(1.0, 0.85, 0.35, 0.9))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_child(card)
	_body_holder = card

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var mode: String = str(_draft.get("mode", "1p_gauntlet"))
	var ended: bool = bool(_draft.get("ended", false))
	var won: bool = bool(_draft.get("won_run", false))
	var bout: int = int(_draft.get("bout", 1))
	var max_b: int = int(_draft.get("max_bouts", 5))

	var hdr: Label = Label.new()
	if ended:
		hdr.text = "★ SEALED DRAFT CHAMPION! ★" if won else "SEALED DRAFT ENDED (BOUT %d / %d)" % [bout, max_b]
	elif mode == "2p_duel":
		hdr.text = "2P SEALED DRAFT COMPLETE — READY TO CLASH!"
	else:
		hdr.text = "SEALED GAUNTLET — BOUT %d / %d" % [bout, max_b]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	vb.add_child(hdr)

	var p1_cards: Array[ActionData] = []
	for cn_v: Variant in (_draft.get("p1_cards", []) as Array):
		var a: ActionData = ClassFactory.find_action_resource(str(cn_v))
		if a != null:
			p1_cards.append(a)
	var bar: DeckStatsBar = DeckStatsBarScript.new()
	bar.update_from_cards(p1_cards)
	vb.add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	if not ended:
		var fight_btn: Button = Button.new()
		fight_btn.text = "START CLASH!" if mode == "2p_duel" else "FIGHT BOUT %d / %d" % [bout, max_b]
		fight_btn.custom_minimum_size = Vector2(240, 44)
		fight_btn.pressed.connect(_launch_sealed_bout)
		hb.add_child(fight_btn)

	var new_btn: Button = Button.new()
	new_btn.text = "NEW SEALED DRAFT"
	new_btn.custom_minimum_size = Vector2(200, 44)
	new_btn.pressed.connect(func() -> void:
		SealedDraftStoreScript.clear_draft()
		_draft = { "active": false }
		_refresh_view()
	)
	hb.add_child(new_btn)


func _launch_sealed_bout() -> void:
	var p1: CharacterData = SealedDraftStoreScript.build_drafted_fighter(_draft, 1)
	if p1 == null:
		return
	var mode: String = str(_draft.get("mode", "1p_gauntlet"))
	var p2: CharacterData = null
	if mode == "2p_duel":
		p2 = SealedDraftStoreScript.build_drafted_fighter(_draft, 2)
	else:
		var bout: int = int(_draft.get("bout", 1))
		var enemy_ct: CharacterData.ClassType = ((bout + 1) % 4) as CharacterData.ClassType
		p2 = ClassFactory.create_leveled_fighter(enemy_ct, clampi(bout, 1, 5), false, "Sealed Challenger #%d" % bout)

	if p2 == null:
		return

	RunManager.clear_active_run_state()
	TrialManager.clear_active_trial()
	TutorialManager.clear_active_tutorial()
	RunManager.is_sealed_mode = true

	var env_name: String = str(_draft.get("arena", "Random"))
	if env_name == "Random":
		env_name = GameManager.ALL_ARENAS.pick_random()
	GameManager.apply_environment_rules(env_name)
	AudioManager.play_location_music(env_name)

	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	GameManager.p1_is_cpu = false
	GameManager.p2_is_custom = (mode == "2p_duel")
	GameManager.ai_difficulty = int(_draft.get("difficulty", int(GameManager.Difficulty.MEDIUM))) as GameManager.Difficulty
	AudioManager.play_sfx("ui_confirm")
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")

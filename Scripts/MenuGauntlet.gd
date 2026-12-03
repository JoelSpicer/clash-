extends Control

const CLASS_ORDER: Array[CharacterData.ClassType] = [
	CharacterData.ClassType.HEAVY,
	CharacterData.ClassType.PATIENT,
	CharacterData.ClassType.QUICK,
	CharacterData.ClassType.TECHNICAL,
]

var _store: Dictionary = {}
var _selected_class: CharacterData.ClassType = CharacterData.ClassType.HEAVY
var _difficulty: int = GameManager.Difficulty.MEDIUM
var _pending_draft_card: String = ""

var _body_container: VBoxContainer = null
var _stats_lbl: Label = null


func _ready() -> void:
	_store = GauntletStore.load_store()
	_build_shell()
	_refresh_view()


func _build_shell() -> void:
	clip_contents = true

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 64)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 12)
	margin.add_child(root_vb)

	var hdr_panel: PanelContainer = _make_panel()
	hdr_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_panel.clip_contents = true
	root_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr_hb)

	var title: Label = Label.new()
	title.text = "IRON GAUNTLET"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color.WHITE)
	hdr_hb.add_child(title)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	hdr_hb.add_child(_stats_lbl)

	var body_panel: PanelContainer = _make_panel()
	body_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_panel.clip_contents = true
	root_vb.add_child(body_panel)

	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.clip_contents = true
	body_panel.add_child(body_scroll)

	_body_container = VBoxContainer.new()
	_body_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_body_container.add_theme_constant_override("separation", 14)
	body_scroll.add_child(_body_container)


func _refresh_view() -> void:
	for c: Node in _body_container.get_children():
		c.queue_free()

	_stats_lbl.text = "BEST STREAK: %d  ·  TOTAL WINS: %d" % [
		int(_store.get("best_streak", 0)),
		int(_store.get("total_bouts_won", 0)),
	]

	var run: Dictionary = _store.get("active_run", {})
	if run.is_empty():
		_build_new_run_view()
	elif bool(run.get("needs_pitstop", false)):
		_build_pitstop_view(run)
	else:
		_build_active_run_view(run)


func _build_new_run_view() -> void:
	var desc: Label = Label.new()
	desc.text = "Start at Lv.1 with an 8-card hand. Every 3rd bout features an escalating Boss Mod.\nHeal, upgrade stats, or swap cards at the pitstop between bouts. How far can you climb?"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	_body_container.add_child(desc)

	var cls_row: HBoxContainer = HBoxContainer.new()
	cls_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cls_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cls_row.add_theme_constant_override("separation", 10)
	_body_container.add_child(cls_row)

	for ct: CharacterData.ClassType in CLASS_ORDER:
		var b: Button = Button.new()
		var cname: String = ClassFactory.class_enum_to_string(ct)
		b.text = ("> " + cname + " <") if ct == _selected_class else cname
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		var captured_ct: CharacterData.ClassType = ct
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_selected_class = captured_ct
			_refresh_view()
		)
		cls_row.add_child(b)

	var diff_row: HBoxContainer = HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 10)
	_body_container.add_child(diff_row)

	for pair: Array in [
		["EASY", GameManager.Difficulty.EASY],
		["MEDIUM", GameManager.Difficulty.MEDIUM],
		["HARD", GameManager.Difficulty.HARD],
		["VERY HARD", GameManager.Difficulty.VERY_HARD],
	]:
		var db: Button = Button.new()
		var dval: int = int(pair[1])
		db.text = ("[%s]" % str(pair[0])) if _difficulty == dval else str(pair[0])
		db.custom_minimum_size = Vector2(120, 38)
		db.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_difficulty = dval
			_refresh_view()
		)
		diff_row.add_child(db)

	var start_btn: Button = Button.new()
	start_btn.text = "ENTER THE GAUNTLET (BOUT 1)"
	start_btn.custom_minimum_size = Vector2(300, 48)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(_on_start_new_run)
	_body_container.add_child(start_btn)


func _build_active_run_view(run: Dictionary) -> void:
	var bout_num: int = int(run.get("streak", 0)) + 1
	var ct: CharacterData.ClassType = int(run.get("class_type", 0)) as CharacterData.ClassType
	var boss_tag: String = "  [BOSS BOUT]" if GauntletStore.is_boss_bout(bout_num) else ""

	var hdr: Label = Label.new()
	hdr.text = "ACTIVE RUN: %s  ·  BOUT %d%s" % [ClassFactory.class_enum_to_string(ct).to_upper(), bout_num, boss_tag]
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 20)
	_body_container.add_child(hdr)

	var stat: Label = Label.new()
	stat.text = "HP: %d / %d   ·   SP: %d   ·   Current Streak: %d" % [
		int(run.get("current_hp", 5)),
		int(run.get("max_hp", 5)),
		int(run.get("max_sp", 4)),
		int(run.get("streak", 0)),
	]
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	_body_container.add_child(stat)

	var deck_lbl: Label = Label.new()
	var names: Array = run.get("deck_names", [])
	var joined: Array[String] = []
	for n: Variant in names:
		joined.append(str(n))
	deck_lbl.text = "HAND (%d/8): %s" % [joined.size(), " · ".join(joined)]
	deck_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deck_lbl.add_theme_font_size_override("font_size", 14)
	deck_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	_body_container.add_child(deck_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	_body_container.add_child(btn_row)

	var fight_btn: Button = Button.new()
	fight_btn.text = "FIGHT BOUT %d" % bout_num
	fight_btn.custom_minimum_size = Vector2(220, 48)
	fight_btn.pressed.connect(_launch_next_bout)
	btn_row.add_child(fight_btn)

	var abandon_btn: Button = Button.new()
	abandon_btn.text = "ABANDON RUN"
	abandon_btn.custom_minimum_size = Vector2(160, 48)
	abandon_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back")
		_store = GauntletStore.record_run_defeat(_store)
		_refresh_view()
	)
	btn_row.add_child(abandon_btn)


func _build_pitstop_view(run: Dictionary) -> void:
	var hdr: Label = Label.new()
	hdr.text = "BOUT %d CLEARED! — PITSTOP RECOVERY" % int(run.get("streak", 0))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 20)
	_body_container.add_child(hdr)

	var stat: Label = Label.new()
	stat.text = "HP: %d / %d  ·  SP: %d  —  Choose 1 Pitstop Bonus:" % [
		int(run.get("current_hp", 5)),
		int(run.get("max_hp", 5)),
		int(run.get("max_sp", 4)),
	]
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	_body_container.add_child(stat)

	if _pending_draft_card != "":
		var swap_lbl: Label = Label.new()
		swap_lbl.text = "Select a card in your 8-card hand to replace with '%s':" % _pending_draft_card
		swap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		swap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body_container.add_child(swap_lbl)

		var grid: GridContainer = GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		_body_container.add_child(grid)

		var deck_names: Array = run.get("deck_names", [])
		for i: int in range(deck_names.size()):
			var b: Button = Button.new()
			b.text = str(deck_names[i])
			b.custom_minimum_size = Vector2(0, 40)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			var idx_cap: int = i
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm")
				_store = GauntletStore.apply_pitstop_choice(_store, "draft_card", _pending_draft_card, idx_cap)
				_pending_draft_card = ""
				_refresh_view()
			)
			grid.add_child(b)
		return

	var base_row: HBoxContainer = HBoxContainer.new()
	base_row.alignment = BoxContainer.ALIGNMENT_CENTER
	base_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_row.add_theme_constant_override("separation", 10)
	_body_container.add_child(base_row)

	for opt: Array in [
		["HEAL +3 HP", "heal"],
		["+1 MAX HP & +2 HP", "stat_hp"],
		["+1 MAX SP & +1 HP", "stat_sp"],
	]:
		var b: Button = Button.new()
		b.text = str(opt[0])
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ctype: String = str(opt[1])
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			_store = GauntletStore.apply_pitstop_choice(_store, ctype)
			_refresh_view()
		)
		base_row.add_child(b)

	var draft_cards: Array = run.get("pitstop_cards", [])
	if not draft_cards.is_empty():
		var or_lbl: Label = Label.new()
		or_lbl.text = "— OR DRAFT AN ACTION CARD —"
		or_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		or_lbl.add_theme_font_size_override("font_size", 14)
		or_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
		_body_container.add_child(or_lbl)

		var card_row: HBoxContainer = HBoxContainer.new()
		card_row.alignment = BoxContainer.ALIGNMENT_CENTER
		card_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_row.add_theme_constant_override("separation", 10)
		_body_container.add_child(card_row)

		for cn_var: Variant in draft_cards:
			var cname: String = str(cn_var)
			var card_res: ActionData = ClassFactory.find_action_resource(cname)
			var cb: Button = Button.new()
			cb.text = cname + ("\n" + card_res.description if card_res else "")
			cb.custom_minimum_size = Vector2(0, 88)
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click")
				var deck_names: Array = run.get("deck_names", [])
				if deck_names.size() < ClassFactory.HAND_LIMIT:
					_store = GauntletStore.apply_pitstop_choice(_store, "draft_card", cname)
					_refresh_view()
				else:
					_pending_draft_card = cname
					_refresh_view()
			)
			card_row.add_child(cb)


func _on_start_new_run() -> void:
	AudioManager.play_sfx("ui_confirm")
	_store["active_run"] = GauntletStore.create_new_run(_selected_class, _difficulty)
	GauntletStore.save_store(_store)
	_launch_next_bout()


func _launch_next_bout() -> void:
	var run: Dictionary = _store.get("active_run", {})
	if run.is_empty():
		return
	var bout_num: int = int(run.get("streak", 0)) + 1
	var diff: int = int(run.get("difficulty", GameManager.Difficulty.MEDIUM))
	var p1: CharacterData = GauntletStore.build_player_from_run(run)
	var p2: CharacterData = GauntletStore.build_opponent_for_bout(bout_num, diff)

	RunManager.clear_active_run_state()
	RunManager.is_gauntlet_mode = true
	RunManager.gauntlet_state = _store
	RunManager.maintain_hp_enabled = true

	var envs: Array[String] = ["Ring", "Dojo", "Street"]
	GameManager.apply_environment_rules(envs[(bout_num - 1) % envs.size()])
	GameManager.ai_difficulty = diff as GameManager.Difficulty
	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	GameManager.p2_is_custom = false
	GameManager.rival_intro_override = ""
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")


func _make_panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.067, 0.067, 0.067, 0.96)
	s.border_color = Color(0.267, 0.267, 0.267, 1.0)
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", s)
	return p

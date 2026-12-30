extends Control

const _LEGACY_REMOVED: bool = true

var _store: Dictionary = {}
var _config: Dictionary = {}
var _selected_class: CharacterData.ClassType = CharacterData.ClassType.HEAVY
var _body_vb: VBoxContainer = null
var _streak_lbl: Label = null


func _ready() -> void:
	_store = DailyChallengeStore.load_store()
	_config = DailyChallengeStore.get_daily_config()
	_build_shell()
	_refresh_view()


func _build_shell() -> void:
	clip_contents = true
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	margin.add_child(root_vb)

	var hdr_panel: PanelContainer = _make_panel()
	root_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_panel.add_child(hdr_hb)

	var title: Label = Label.new()
	title.text = "DAILY CHALLENGE  ·  %s" % str(_config.get("date", ""))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color.WHITE)
	hdr_hb.add_child(title)

	_streak_lbl = Label.new()
	_streak_lbl.add_theme_font_size_override("font_size", 16)
	_streak_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	hdr_hb.add_child(_streak_lbl)

	var body_panel: PanelContainer = _make_panel()
	body_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body_panel)

	_body_vb = VBoxContainer.new()
	_body_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 14)
	body_panel.add_child(_body_vb)


func _refresh_view() -> void:
	for c: Node in _body_vb.get_children():
		c.queue_free()

	var date_key: String = str(_config.get("date", ""))
	var cleared_today: bool = date_key in (_store.get("completed_dates", []) as Array)
	_streak_lbl.text = "DAILY STREAK: %d  ·  STATUS: %s" % [
		int(_store.get("daily_streak", 0)),
		"CLEARED ✓" if cleared_today else "OPEN (+%dT)" % DailyChallengeStore.FIRST_CLEAR_TOKENS,
	]

	var mut: Dictionary = _config.get("mutator", {})
	var mut_title: Label = Label.new()
	mut_title.text = "MUTATOR: %s  ·  ARENA: %s  ·  SEED #%d" % [
		str(mut.get("name", "")),
		str(_config.get("arena", "Dojo")).to_upper(),
		int(_config.get("seed", 0)),
	]
	mut_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mut_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mut_title.add_theme_font_size_override("font_size", 20)
	_body_vb.add_child(mut_title)

	var mut_desc: Label = Label.new()
	mut_desc.text = str(mut.get("desc", ""))
	mut_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mut_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mut_desc.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	_body_vb.add_child(mut_desc)

	# 5-Bout Ladder Preview
	var att: Dictionary = _store.get("active_attempt", {})
	var has_today_attempt: bool = not att.is_empty() and str(att.get("date", "")) == date_key
	var cur_bout: int = int(att.get("bout_index", 0)) if has_today_attempt else -1

	var ladder_hb: HBoxContainer = HBoxContainer.new()
	ladder_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	ladder_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ladder_hb.add_theme_constant_override("separation", 8)
	_body_vb.add_child(ladder_hb)

	for b_var: Variant in (_config.get("bouts", []) as Array):
		var b: Dictionary = b_var as Dictionary
		var idx: int = int(b.get("bout", 1)) - 1
		var slot_p: PanelContainer = _make_panel()
		slot_p.custom_minimum_size = Vector2(0, 68)
		slot_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st: StyleBoxFlat = slot_p.get_theme_stylebox("panel") as StyleBoxFlat
		if st and idx == cur_bout:
			st.border_color = Color.WHITE
			st.bg_color = Color(0.16, 0.16, 0.16, 0.98)
		elif st and cur_bout > idx:
			st.border_color = Color(0.55, 0.55, 0.55, 0.9)
		var slbl: Label = Label.new()
		var mark: String = " ✓" if (cur_bout > idx or cleared_today) else (" ◀" if idx == cur_bout else "")
		var boss_s: String = " [BOSS]" if bool(b.get("is_boss", false)) else ""
		slbl.text = "BOUT %d%s\nLv.%d %s%s" % [idx + 1, mark, int(b.get("level", 1)), str(b.get("class_name", "")), boss_s]
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slbl.add_theme_font_size_override("font_size", 12)
		slot_p.add_child(slbl)
		ladder_hb.add_child(slot_p)

	if not has_today_attempt:
		var cls_row: HBoxContainer = HBoxContainer.new()
		cls_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cls_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cls_row.add_theme_constant_override("separation", 8)
		_body_vb.add_child(cls_row)

		for ct: CharacterData.ClassType in ClassFactory.get_playable_classes():
			var cb: Button = Button.new()
			var cname: String = ClassFactory.class_enum_to_string(ct)
			cb.text = ("> " + cname + " <") if ct == _selected_class else cname
			cb.custom_minimum_size = Vector2(0, 42)
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.clip_text = true
			var ct_cap: CharacterData.ClassType = ct
			cb.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click")
				_selected_class = ct_cap
				_refresh_view()
			)
			cls_row.add_child(cb)

		var start_btn: Button = Button.new()
		start_btn.text = "REPLAY TODAY'S CHALLENGE" if cleared_today else "START DAILY CHALLENGE"
		start_btn.custom_minimum_size = Vector2(300, 50)
		start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		start_btn.pressed.connect(_on_start_daily)
		_body_vb.add_child(start_btn)
	else:
		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_row.add_theme_constant_override("separation", 14)
		_body_vb.add_child(btn_row)

		var cont_btn: Button = Button.new()
		cont_btn.text = "FIGHT BOUT %d / 5" % (cur_bout + 1)
		cont_btn.custom_minimum_size = Vector2(220, 48)
		cont_btn.pressed.connect(_launch_current_bout)
		btn_row.add_child(cont_btn)

		var reset_btn: Button = Button.new()
		reset_btn.text = "RESTART LADDER"
		reset_btn.custom_minimum_size = Vector2(180, 48)
		reset_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_back")
			_store = DailyChallengeStore.record_attempt_loss(_store)
			_refresh_view()
		)
		btn_row.add_child(reset_btn)


func _on_start_daily() -> void:
	AudioManager.play_sfx("ui_confirm")
	_store = DailyChallengeStore.start_attempt(_store, str(_config.get("date", "")), _selected_class)
	_launch_current_bout()


func _launch_current_bout() -> void:
	var att: Dictionary = _store.get("active_attempt", {})
	if att.is_empty():
		return
	var bout_idx: int = int(att.get("bout_index", 0))
	var ct: CharacterData.ClassType = int(att.get("class_type", 0)) as CharacterData.ClassType
	var p1: CharacterData = ClassFactory.create_leveled_fighter(ct, bout_idx + 1, false, "Daily Challenger")
	var p2: CharacterData = DailyChallengeStore.build_opponent_for_bout(_config, bout_idx)

	var mut: Dictionary = _config.get("mutator", {})
	RunManager.clear_active_run_state()
	RunManager.is_daily_mode = true
	RunManager.daily_state = _store
	RunManager.active_daily_mutator = str(mut.get("id", ""))

	GameManager.apply_environment_rules(str(_config.get("arena", "Dojo")))
	GameManager.ai_difficulty = GameManager.Difficulty.MEDIUM
	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	GameManager.p2_is_custom = false
	GameManager.rival_intro_override = ""
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")


func _make_panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.get_color("surface")
	s.border_color = UITheme.get_color("border_subtle")
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	return p

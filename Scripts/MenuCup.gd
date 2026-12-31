extends Control

const CupBracketStoreScript = preload("res://Scripts/Meta/CupBracketStore.gd")
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const SF6RosterSelectorScript = preload("res://Scripts/UI/SF6RosterSelector.gd")

const PRESETS_DIR: String = "res://Data/Presets/"
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const DIFF_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]
const ROUND_NAMES: Array[String] = ["QUARTERFINALS", "SEMIFINALS", "GRAND FINAL"]

var _roster: Array[Dictionary] = []
var _bracket: Dictionary = {}
var _root_vb: VBoxContainer = null
var _setup_container: Control = null
var _bracket_container: Control = null

var _seed_slot_btns: Array[Button] = []
var _seed_roster_indices: Array[int] = []
var _active_seed_idx: int = 0
var _cup_selector: VBoxContainer = null
var _seed_human_btns: Array[Button] = []
var _arena_opt: OptionButton = null
var _diff_opt: OptionButton = null
var _status_lbl: Label = null


func _ready() -> void:
	clip_contents = true
	_load_roster()
	_bracket = CupBracketStoreScript.load_bracket()
	_build_shell()
	_refresh_view()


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
		var is_sb: bool = bool(fd.get("is_sandbox", false))
		var tag: String = CustomFighterStoreScript.get_origin_tag(is_sb)
		_roster.append({
			"name": str(fd.get("name", "Custom")),
			"label": "%s [%s]" % [str(fd.get("name", "Custom")), tag],
			"kind": "custom",
			"custom_id": str(fd.get("id", "")),
			"class_type": int(fd.get("class_type", int(CharacterData.ClassType.HEAVY))),
		})


func _make_card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.get_color("surface")
	s.border_color = UITheme.get_color("border_subtle")
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_shell() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	_root_vb = VBoxContainer.new()
	_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_theme_constant_override("separation", 6)
	margin.add_child(_root_vb)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	_root_vb.add_child(_status_lbl)


func _refresh_view() -> void:
	if _setup_container != null:
		_setup_container.queue_free()
		_setup_container = null
	if _bracket_container != null:
		_bracket_container.queue_free()
		_bracket_container = null

	if _bracket.is_empty() or not bool(_bracket.get("active", false)):
		_build_setup_view()
	else:
		_build_bracket_view()


func _build_setup_view() -> void:
	_status_lbl.text = "Configure 8 fighters (Premade or Custom). Play your own bouts & Spectate or Fast-Sim CPU bouts!"
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	_root_vb.add_child(body)
	_setup_container = body

	# Left: 8-seed grid card
	var left_card: PanelContainer = _make_card()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 1.65
	left_card.clip_contents = true
	body.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 8)
	left_card.add_child(lvb)

	var lhdr: Label = Label.new()
	lhdr.text = "8-FIGHTER BRACKET SEEDS"
	lhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lhdr.add_theme_font_size_override("font_size", 14)
	lhdr.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	lvb.add_child(lhdr)
	lvb.add_child(HSeparator.new())

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	lvb.add_child(grid)

	_seed_slot_btns.clear()
	_seed_roster_indices.clear()
	_seed_human_btns.clear()
	for i: int in range(8):
		var init_r: int = (i % _roster.size()) if not _roster.is_empty() else 0
		_seed_roster_indices.append(init_r)

		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		grid.add_child(row)

		var slbl: Label = Label.new()
		slbl.text = "#%d" % (i + 1)
		slbl.custom_minimum_size = Vector2(24, 0)
		UITheme.apply_display_font(slbl, 12)
		slbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD if i == 0 else UITheme.TEXT_MUTED)
		row.add_child(slbl)

		var slot_btn: Button = Button.new()
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.custom_minimum_size = Vector2(0, 30)
		slot_btn.clip_text = true
		slot_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot_btn.focus_mode = Control.FOCUS_NONE
		var cap_si: int = i
		slot_btn.pressed.connect(func() -> void: _select_cup_seed(cap_si))
		row.add_child(slot_btn)
		_seed_slot_btns.append(slot_btn)

		var hbtn: Button = Button.new()
		hbtn.toggle_mode = true
		hbtn.button_pressed = (i == 0)
		hbtn.custom_minimum_size = Vector2(64, 30)
		hbtn.text = "HUMAN" if i == 0 else "CPU"
		hbtn.modulate = Color(0.55, 1.0, 0.65) if i == 0 else Color(0.8, 0.8, 0.85)
		var cap_btn: Button = hbtn
		hbtn.toggled.connect(func(pressed: bool) -> void:
			cap_btn.text = "HUMAN" if pressed else "CPU"
			cap_btn.modulate = Color(0.55, 1.0, 0.65) if pressed else Color(0.8, 0.8, 0.85)
		)
		row.add_child(hbtn)
		_seed_human_btns.append(hbtn)

	_cup_selector = SF6RosterSelectorScript.new()
	lvb.add_child(_cup_selector)
	_cup_selector.setup(_roster, UITheme.accent(), _seed_roster_indices[0] if not _seed_roster_indices.is_empty() else 0)
	_cup_selector.fighter_selected.connect(func(r_idx: int, _entry: Dictionary) -> void:
		if _active_seed_idx >= 0 and _active_seed_idx < _seed_roster_indices.size():
			_seed_roster_indices[_active_seed_idx] = r_idx
			_refresh_seed_slot_labels()
	)
	_refresh_seed_slot_labels()

	# Right: Cup settings & start card
	var right_card: PanelContainer = _make_card()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_card.size_flags_stretch_ratio = 0.85
	right_card.clip_contents = true
	body.add_child(right_card)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rvb.add_theme_constant_override("separation", 5)
	right_card.add_child(rvb)

	var rhdr: Label = Label.new()
	rhdr.text = "CUP SETTINGS"
	rhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhdr.add_theme_font_size_override("font_size", 14)
	rhdr.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	rvb.add_child(rhdr)
	rvb.add_child(HSeparator.new())

	var arena_lbl: Label = Label.new()
	arena_lbl.text = "Arena:"
	rvb.add_child(arena_lbl)
	_arena_opt = OptionButton.new()
	for a: String in ARENA_OPTIONS:
		_arena_opt.add_item(a)
	rvb.add_child(_arena_opt)

	var diff_lbl: Label = Label.new()
	diff_lbl.text = "CPU Difficulty / AI:"
	rvb.add_child(diff_lbl)
	_diff_opt = OptionButton.new()
	_diff_opt.fit_to_longest_item = false
	_diff_opt.clip_text = true
	for dl: String in DIFF_LABELS:
		_diff_opt.add_item(dl)
	_diff_opt.selected = clampi(int(GameManager.ai_difficulty), 0, DIFF_LABELS.size() - 1)
	rvb.add_child(_diff_opt)

	var ai_opt: OptionButton = OptionButton.new()
	ai_opt.fit_to_longest_item = false
	ai_opt.clip_text = true
	for st_n: String in ["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"]:
		ai_opt.add_item("AI Style: %s" % st_n)
	ai_opt.selected = clampi(["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"].find(GameManager.selected_ai_personality), 0, 5)
	ai_opt.item_selected.connect(func(idx: int) -> void:
		var styles: Array[String] = ["Auto", "Balanced", "Aggressive", "Defensive", "Trickster", "Adaptive"]
		GameManager.selected_ai_personality = styles[clampi(idx, 0, styles.size() - 1)]
	)
	rvb.add_child(ai_opt)

	var rand_btn: Button = Button.new()
	rand_btn.text = "SHUFFLE SEEDS"
	rand_btn.custom_minimum_size = Vector2(0, 30)
	rand_btn.pressed.connect(_on_shuffle_seeds)
	rvb.add_child(rand_btn)

	var all_cpu_btn: Button = Button.new()
	all_cpu_btn.text = "ALL CPU (SPECTATE CUP)"
	all_cpu_btn.custom_minimum_size = Vector2(0, 30)
	all_cpu_btn.pressed.connect(func() -> void:
		for b: Button in _seed_human_btns:
			b.button_pressed = false
	)
	rvb.add_child(all_cpu_btn)

	var start_btn: Button = Button.new()
	start_btn.text = "START 8-FIGHTER CUP"
	start_btn.custom_minimum_size = Vector2(0, 52)
	start_btn.add_theme_font_size_override("font_size", 16)
	start_btn.pressed.connect(_on_start_cup)
	rvb.add_child(start_btn)


func _select_cup_seed(seed_idx: int) -> void:
	_active_seed_idx = clampi(seed_idx, 0, 7)
	if AudioManager != null:
		AudioManager.play_sfx("ui_hover", 0.06)
	_refresh_seed_slot_labels()
	if _cup_selector != null and _active_seed_idx < _seed_roster_indices.size():
		_cup_selector.select_roster_index(_seed_roster_indices[_active_seed_idx], false)


func _refresh_seed_slot_labels() -> void:
	for i: int in range(_seed_slot_btns.size()):
		var btn: Button = _seed_slot_btns[i]
		if i < _seed_roster_indices.size() and not _roster.is_empty():
			var r_idx: int = clampi(_seed_roster_indices[i], 0, _roster.size() - 1)
			btn.text = " " + SF6RosterSelectorScript.format_entry_short(_roster[r_idx])
		UITheme.apply_sf6_tab(btn, i == _active_seed_idx, UITheme.accent(), 10, 6, 2)


func _on_shuffle_seeds() -> void:
	if _roster.is_empty():
		return
	var idxs: Array[int] = []
	for i: int in range(_roster.size()):
		idxs.append(i)
	idxs.shuffle()
	for s: int in range(_seed_roster_indices.size()):
		_seed_roster_indices[s] = idxs[s % idxs.size()]
	_refresh_seed_slot_labels()
	if _cup_selector != null and _active_seed_idx < _seed_roster_indices.size():
		_cup_selector.select_roster_index(_seed_roster_indices[_active_seed_idx], false)
	AudioManager.play_sfx("ui_click")


func _on_start_cup() -> void:
	if _roster.is_empty():
		return
	var participants: Array[Dictionary] = []
	for i: int in range(8):
		var r_idx: int = clampi(_seed_roster_indices[i], 0, _roster.size() - 1)
		var slot: Dictionary = (_roster[r_idx] as Dictionary).duplicate(true)
		slot["is_human"] = _seed_human_btns[i].button_pressed
		participants.append(slot)

	var arena_str: String = ARENA_OPTIONS[_arena_opt.selected]
	var diff_i: int = _diff_opt.selected
	_bracket = CupBracketStoreScript.create_bracket(participants, arena_str, diff_i)
	CupBracketStoreScript.save_bracket(_bracket)
	AudioManager.play_sfx("ui_confirm")
	_refresh_view()


func _build_bracket_view() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	_root_vb.add_child(vb)
	_bracket_container = vb

	var champ_idx: int = int(_bracket.get("champion_idx", -1))
	var next_m: Dictionary = CupBracketStoreScript.get_next_pending_match(_bracket)
	var parts: Array = _bracket.get("participants", []) as Array

	if champ_idx >= 0 and champ_idx < parts.size():
		_status_lbl.text = "★ CUP COMPLETE! CHAMPION: %s ★" % str((parts[champ_idx] as Dictionary).get("name", "?")).to_upper()
	elif not next_m.is_empty():
		var r_name: String = ROUND_NAMES[clampi(int(next_m["round"]), 0, 2)]
		var p1n: String = str((parts[int(next_m["p1_idx"])] as Dictionary).get("name", "?"))
		var p2n: String = str((parts[int(next_m["p2_idx"])] as Dictionary).get("name", "?"))
		_status_lbl.text = "NEXT BOUT (%s):  %s  vs  %s" % [r_name, p1n, p2n]

	# 4-Column Bracket Display (QF | SF | FINAL | CHAMPION)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	vb.add_child(cols)

	var rounds: Array = _bracket.get("rounds", []) as Array
	for r: int in range(rounds.size()):
		var col_card: PanelContainer = _make_card()
		col_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col_card.clip_contents = true
		cols.add_child(col_card)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 10)
		col_card.add_child(cvb)

		var chdr: Label = Label.new()
		chdr.text = ROUND_NAMES[clampi(r, 0, 2)]
		chdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chdr.add_theme_font_size_override("font_size", 13)
		chdr.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
		cvb.add_child(chdr)
		cvb.add_child(HSeparator.new())

		var matches: Array = rounds[r] as Array
		for m: int in range(matches.size()):
			var md: Dictionary = matches[m] as Dictionary
			var is_next: bool = (not next_m.is_empty() and int(next_m["round"]) == r and int(next_m["match"]) == m)
			cvb.add_child(_build_match_box(md, parts, is_next))

	# 4th column: Champion pedestal
	var champ_card: PanelContainer = _make_card()
	champ_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	champ_card.clip_contents = true
	cols.add_child(champ_card)

	var ch_vb: VBoxContainer = VBoxContainer.new()
	ch_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_vb.add_theme_constant_override("separation", 8)
	champ_card.add_child(ch_vb)

	var ch_hdr: Label = Label.new()
	ch_hdr.text = "CUP CHAMPION"
	ch_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_hdr.add_theme_font_size_override("font_size", 14)
	ch_hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	ch_vb.add_child(ch_hdr)
	ch_vb.add_child(HSeparator.new())

	if champ_idx >= 0 and champ_idx < parts.size():
		var cslot: Dictionary = parts[champ_idx] as Dictionary
		var cchar: CharacterData = CupBracketStoreScript.build_participant_fighter(cslot)
		var sp: FighterSpritePreview = FighterSpritePreviewScript.new()
		sp.custom_minimum_size = Vector2(150, 165)
		sp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sp.set_fighter(cchar, false, &"buff")
		ch_vb.add_child(sp)

		var cname: Label = Label.new()
		cname.text = str(cslot.get("name", "Champion")).to_upper()
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cname.add_theme_font_size_override("font_size", 18)
		cname.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
		ch_vb.add_child(cname)
	else:
		var tbd: Label = Label.new()
		tbd.text = "TBD\n\nWin 3 straight bouts\nto claim the Cup!"
		tbd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tbd.add_theme_font_size_override("font_size", 13)
		tbd.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		ch_vb.add_child(tbd)

	# Bottom action bar
	var action_hb: HBoxContainer = HBoxContainer.new()
	action_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	action_hb.add_theme_constant_override("separation", 12)
	vb.add_child(action_hb)

	if not next_m.is_empty():
		var p1_slot: Dictionary = parts[int(next_m["p1_idx"])] as Dictionary
		var p2_slot: Dictionary = parts[int(next_m["p2_idx"])] as Dictionary
		var has_human: bool = bool(p1_slot.get("is_human", false)) or bool(p2_slot.get("is_human", false))

		var launch_btn: Button = Button.new()
		launch_btn.text = "PLAY NEXT MATCH" if has_human else "SPECTATE NEXT MATCH"
		launch_btn.custom_minimum_size = Vector2(220, 44)
		launch_btn.pressed.connect(func() -> void: _launch_cup_match(next_m))
		action_hb.add_child(launch_btn)

		if not has_human:
			var sim_btn: Button = Button.new()
			sim_btn.text = "FAST-SIM MATCH"
			sim_btn.custom_minimum_size = Vector2(160, 44)
			sim_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click")
				CupBracketStoreScript.fast_sim_match(_bracket, int(next_m["round"]), int(next_m["match"]))
				_refresh_view()
			)
			action_hb.add_child(sim_btn)

			var sim_all_btn: Button = Button.new()
			sim_all_btn.text = "FAST-SIM TO NEXT HUMAN"
			sim_all_btn.custom_minimum_size = Vector2(210, 44)
			sim_all_btn.pressed.connect(_on_fast_sim_to_human)
			action_hb.add_child(sim_all_btn)

	var reset_btn: Button = Button.new()
	reset_btn.text = "NEW CUP / RESET"
	reset_btn.custom_minimum_size = Vector2(160, 44)
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back")
		CupBracketStoreScript.clear_bracket()
		_bracket = {}
		_refresh_view()
	)
	action_hb.add_child(reset_btn)


func _build_match_box(md: Dictionary, parts: Array, is_next: bool) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.13, 0.16, 0.98) if is_next else Color(0.09, 0.09, 0.10, 0.95)
	st.border_color = Color(1.0, 0.85, 0.35, 1.0) if is_next else Color(0.28, 0.28, 0.32, 1.0)
	st.set_border_width_all(2 if is_next else 1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", st)

	var mvb: VBoxContainer = VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 2)
	box.add_child(mvb)

	var i1: int = int(md.get("p1_idx", -1))
	var i2: int = int(md.get("p2_idx", -1))
	var wi: int = int(md.get("winner_idx", -1))

	for idx_val: int in [i1, i2]:
		var lbl: Label = Label.new()
		lbl.clip_text = true
		lbl.add_theme_font_size_override("font_size", 12)
		if idx_val >= 0 and idx_val < parts.size():
			var sl: Dictionary = parts[idx_val] as Dictionary
			var tag: String = " [P]" if bool(sl.get("is_human", false)) else ""
			var prefix: String = "★ " if wi == idx_val else ""
			lbl.text = prefix + str(sl.get("name", "?")) + tag
			if wi == idx_val:
				lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
			elif wi >= 0:
				lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
			else:
				lbl.add_theme_color_override("font_color", Color.WHITE)
		else:
			lbl.text = "— TBD —"
			lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
		mvb.add_child(lbl)

	return box


func _on_fast_sim_to_human() -> void:
	AudioManager.play_sfx("ui_confirm")
	var parts: Array = _bracket.get("participants", []) as Array
	var guard: int = 0
	while guard < 8:
		guard += 1
		var nm: Dictionary = CupBracketStoreScript.get_next_pending_match(_bracket)
		if nm.is_empty():
			break
		var s1: Dictionary = parts[int(nm["p1_idx"])] as Dictionary
		var s2: Dictionary = parts[int(nm["p2_idx"])] as Dictionary
		if bool(s1.get("is_human", false)) or bool(s2.get("is_human", false)):
			break
		CupBracketStoreScript.fast_sim_match(_bracket, int(nm["round"]), int(nm["match"]))
	_refresh_view()


func _launch_cup_match(next_m: Dictionary) -> void:
	var parts: Array = _bracket.get("participants", []) as Array
	var p1_slot: Dictionary = parts[int(next_m["p1_idx"])] as Dictionary
	var p2_slot: Dictionary = parts[int(next_m["p2_idx"])] as Dictionary

	_bracket["active_match"] = { "round": int(next_m["round"]), "match": int(next_m["match"]) }
	CupBracketStoreScript.save_bracket(_bracket)

	RunManager.clear_active_run_state()
	TrialManager.clear_active_trial()
	TutorialManager.clear_active_tutorial()
	RunManager.is_cup_mode = true
	GameManager.rival_intro_override = ""
	GameManager.ai_difficulty = int(_bracket.get("difficulty", int(GameManager.Difficulty.MEDIUM))) as GameManager.Difficulty

	var p1_human: bool = bool(p1_slot.get("is_human", false))
	var p2_human: bool = bool(p2_slot.get("is_human", false))
	GameManager.p1_is_cpu = not p1_human
	GameManager.p2_is_custom = p2_human

	var env_name: String = str(_bracket.get("arena", "Random"))
	if env_name == "Random":
		env_name = GameManager.ALL_ARENAS.pick_random()
	GameManager.apply_environment_rules(env_name)
	AudioManager.play_location_music(env_name)

	var cup_p1: CharacterData = CupBracketStoreScript.build_participant_fighter(p1_slot)
	var cup_p2: CharacterData = CupBracketStoreScript.build_participant_fighter(p2_slot)
	var cup_ai: AIBehavior = ClassFactory.create_ai_profile_by_name(GameManager.selected_ai_personality)
	if cup_ai != null:
		if cup_p1 != null and not p1_human:
			cup_p1.ai_profile = ClassFactory.create_ai_profile_by_name(GameManager.selected_ai_personality)
		if cup_p2 != null and not p2_human:
			cup_p2.ai_profile = ClassFactory.create_ai_profile_by_name(GameManager.selected_ai_personality)
	GameManager.next_match_p1_data = cup_p1
	GameManager.next_match_p2_data = cup_p2
	AudioManager.play_sfx("ui_confirm")
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")

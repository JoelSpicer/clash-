extends Control

const AchievementCatalogScript = preload("res://Scripts/Data/AchievementCatalog.gd")
const AchievementManagerScript = preload("res://Scripts/Meta/AchievementManager.gd")
const MatchTelemetryScript = preload("res://Scripts/Meta/MatchTelemetry.gd")

var _header_label: RichTextLabel = null
var _tabs: TabContainer = null
var _stats_grid: GridContainer = null
var _history_vbox: VBoxContainer = null
var _ach_vbox: VBoxContainer = null
var _title_option: OptionButton = null
var _unlocked_titles: Array[String] = []


func _ready() -> void:
	_build_ui()
	_refresh_all()


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(main_vbox)

	var header_panel: PanelContainer = _make_panel(UITheme.get_color("surface"), UITheme.accent())
	main_vbox.add_child(header_panel)

	_header_label = RichTextLabel.new()
	_header_label.bbcode_enabled = true
	_header_label.fit_content = true
	_header_label.scroll_active = false
	_header_label.add_theme_font_size_override("normal_font_size", 16)
	header_panel.add_child(_header_label)

	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_stylebox_override("panel", UITheme.make_sf6_box(UITheme.get_color("surface"), UITheme.get_color("border_subtle"), 2, 3, 8, 8))
	_tabs.add_theme_stylebox_override("tab_selected", UITheme.make_sf6_tab_style(true, UITheme.accent(), 14, 6))
	_tabs.add_theme_stylebox_override("tab_unselected", UITheme.make_sf6_tab_style(false, UITheme.accent(), 14, 6))
	_tabs.add_theme_stylebox_override("tab_hovered", UITheme.make_sf6_tab_style(true, UITheme.accent(), 14, 6))
	_tabs.add_theme_color_override("font_selected_color", UITheme.accent())
	_tabs.add_theme_color_override("font_unselected_color", UITheme.TEXT_MUTED)
	_tabs.add_theme_color_override("font_hovered_color", UITheme.TEXT_PRIMARY)
	main_vbox.add_child(_tabs)

	# --- TAB 1: CAREER STATS ---
	var stats_tab: ScrollContainer = ScrollContainer.new()
	stats_tab.name = "Career Stats"
	stats_tab.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(stats_tab)

	var stats_pad: MarginContainer = MarginContainer.new()
	stats_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_pad.add_theme_constant_override("margin_left", 16)
	stats_pad.add_theme_constant_override("margin_right", 16)
	stats_pad.add_theme_constant_override("margin_top", 16)
	stats_pad.add_theme_constant_override("margin_bottom", 16)
	stats_tab.add_child(stats_pad)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 3
	_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.add_theme_constant_override("h_separation", 14)
	_stats_grid.add_theme_constant_override("v_separation", 14)
	stats_pad.add_child(_stats_grid)

	# --- TAB 2: MATCH HISTORY ---
	var hist_tab: ScrollContainer = ScrollContainer.new()
	hist_tab.name = "Match History"
	hist_tab.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(hist_tab)

	var hist_pad: MarginContainer = MarginContainer.new()
	hist_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_pad.add_theme_constant_override("margin_left", 16)
	hist_pad.add_theme_constant_override("margin_right", 16)
	hist_pad.add_theme_constant_override("margin_top", 14)
	hist_pad.add_theme_constant_override("margin_bottom", 14)
	hist_tab.add_child(hist_pad)

	_history_vbox = VBoxContainer.new()
	_history_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_vbox.add_theme_constant_override("separation", 8)
	hist_pad.add_child(_history_vbox)

	# --- TAB 3: ACHIEVEMENTS & TITLES ---
	var ach_root: VBoxContainer = VBoxContainer.new()
	ach_root.name = "Achievements & Titles"
	ach_root.add_theme_constant_override("separation", 10)
	_tabs.add_child(ach_root)

	var title_bar: PanelContainer = _make_panel(UITheme.get_color("surface"), UITheme.get_color("border_subtle"))
	ach_root.add_child(title_bar)

	var title_hbox: HBoxContainer = HBoxContainer.new()
	title_hbox.add_theme_constant_override("separation", 14)
	title_bar.add_child(title_hbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "EQUIPPED VS TITLE:"
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_hbox.add_child(title_lbl)

	_title_option = OptionButton.new()
	_title_option.custom_minimum_size = Vector2(240, 34)
	_title_option.item_selected.connect(_on_title_selected)
	title_hbox.add_child(_title_option)

	var title_hint: Label = Label.new()
	title_hint.text = "Displayed on the VS Screen across all game modes!"
	title_hint.add_theme_font_size_override("font_size", 13)
	title_hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	title_hbox.add_child(title_hint)

	var ach_scroll: ScrollContainer = ScrollContainer.new()
	ach_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ach_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ach_root.add_child(ach_scroll)

	var ach_pad: MarginContainer = MarginContainer.new()
	ach_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_pad.add_theme_constant_override("margin_left", 14)
	ach_pad.add_theme_constant_override("margin_right", 14)
	ach_pad.add_theme_constant_override("margin_top", 8)
	ach_pad.add_theme_constant_override("margin_bottom", 14)
	ach_scroll.add_child(ach_pad)

	_ach_vbox = VBoxContainer.new()
	_ach_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ach_vbox.add_theme_constant_override("separation", 8)
	ach_pad.add_child(_ach_vbox)

	# --- TAB 4: FIGHT TAPES ---
	var tape_tab: ScrollContainer = ScrollContainer.new()
	tape_tab.name = "Fight Tapes"
	tape_tab.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(tape_tab)

	var tape_pad: MarginContainer = MarginContainer.new()
	tape_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tape_pad.add_theme_constant_override("margin_left", 16)
	tape_pad.add_theme_constant_override("margin_right", 16)
	tape_pad.add_theme_constant_override("margin_top", 14)
	tape_pad.add_theme_constant_override("margin_bottom", 14)
	tape_tab.add_child(tape_pad)

	var tape_vbox: VBoxContainer = VBoxContainer.new()
	tape_vbox.name = "FightTapesVBox"
	tape_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tape_vbox.add_theme_constant_override("separation", 8)
	tape_pad.add_child(tape_vbox)
	_populate_fight_tapes(tape_vbox)

	# --- TAB 5: HALL OF FAME (PAST CIRCUIT RUNS) ---
	var hof_tab: ScrollContainer = ScrollContainer.new()
	hof_tab.name = "Hall of Fame"
	hof_tab.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(hof_tab)

	var hof_pad: MarginContainer = MarginContainer.new()
	hof_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hof_pad.add_theme_constant_override("margin_left", 16)
	hof_pad.add_theme_constant_override("margin_right", 16)
	hof_pad.add_theme_constant_override("margin_top", 14)
	hof_pad.add_theme_constant_override("margin_bottom", 14)
	hof_tab.add_child(hof_pad)

	var hof_vbox: VBoxContainer = VBoxContainer.new()
	hof_vbox.name = "HallOfFameVBox"
	hof_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hof_vbox.add_theme_constant_override("separation", 8)
	hof_pad.add_child(hof_vbox)
	_populate_hall_of_fame(hof_vbox)

	# --- TAB 6: COLLECTION & MILESTONES ---
	var col_tab: ScrollContainer = ScrollContainer.new()
	col_tab.name = "Collection"
	col_tab.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(col_tab)

	var col_pad: MarginContainer = MarginContainer.new()
	col_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_pad.add_theme_constant_override("margin_left", 16)
	col_pad.add_theme_constant_override("margin_right", 16)
	col_pad.add_theme_constant_override("margin_top", 14)
	col_pad.add_theme_constant_override("margin_bottom", 14)
	col_tab.add_child(col_pad)

	var col_vbox: VBoxContainer = VBoxContainer.new()
	col_vbox.name = "CollectionMilestonesVBox"
	col_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_vbox.add_theme_constant_override("separation", 10)
	col_pad.add_child(col_vbox)
	_populate_collection_milestones(col_vbox)


func _populate_collection_milestones(vbox: VBoxContainer) -> void:
	for c: Node in vbox.get_children():
		c.queue_free()
	var store: Dictionary = CardCollectionStore.load_store()
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var total_cards: int = maxi(1, all_actions.size())
	var owned_count: int = (store.get("owned_cards", []) as Array).size()
	var foil_count: int = (store.get("foil_cards", []) as Array).size()
	var dust: int = int(store.get("dust", 0))
	var free_p: int = int(store.get("free_packs", 0))
	var claimed: Array = store.get("claimed_milestones", []) as Array
	var pct: int = roundi(100.0 * float(owned_count) / float(total_cards))

	var summary: PanelContainer = _make_panel(UITheme.BG_PANEL, UITheme.BORDER_CYAN)
	vbox.add_child(summary)
	var sum_lbl: Label = Label.new()
	sum_lbl.text = "COLLECTION: %d / %d (%d%%)   ·   ✦ FOILS: %d / %d   ·   DUST: %d   ·   FREE PACKS: %d" % [
		owned_count, total_cards, pct, foil_count, total_cards, dust, free_p
	]
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.add_theme_font_size_override("font_size", 15)
	sum_lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	summary.add_child(sum_lbl)

	for m: Dictionary in CardCollectionStore.MILESTONES:
		var mid: String = str(m.get("id", ""))
		var is_done: bool = claimed.has(mid)
		var kind: String = str(m.get("kind", "owned_pct"))
		var target_val: int = int(m.get("target", 1))
		var cur_val: int = pct if kind == "owned_pct" else foil_count
		var unit: String = "%" if kind == "owned_pct" else " Foils"

		var card: PanelContainer = _make_panel(
			UITheme.BG_PANEL,
			UITheme.FOIL_GOLD if is_done else UITheme.BORDER_CYAN
		)
		vbox.add_child(card)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var title_lbl: Label = Label.new()
		title_lbl.text = "%s  —  Title: \"%s\"  (+%d Free Pack%s)" % [
			str(m.get("label", mid)),
			str(m.get("title", "")),
			int(m.get("packs", 1)),
			"s" if int(m.get("packs", 1)) != 1 else ""
		]
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD if is_done else UITheme.TEXT_PRIMARY)
		info.add_child(title_lbl)

		var bar: ProgressBar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 12)
		bar.max_value = float(target_val)
		bar.value = float(mini(cur_val, target_val))
		bar.show_percentage = false
		bar.modulate = UITheme.FOIL_GOLD if is_done else UITheme.ACCENT_CYAN
		info.add_child(bar)

		var badge: Label = Label.new()
		badge.text = "UNLOCKED ✓" if is_done else "%d / %d%s" % [mini(cur_val, target_val), target_val, unit]
		badge.custom_minimum_size = Vector2(120, 0)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 14)
		badge.add_theme_color_override("font_color", UITheme.FOIL_GOLD if is_done else UITheme.TEXT_MUTED)
		hb.add_child(badge)


func _populate_hall_of_fame(vbox: VBoxContainer) -> void:
	for c: Node in vbox.get_children():
		c.queue_free()
	var runs: Array[Dictionary] = CircuitHistoryStore.load_runs()
	if runs.is_empty():
		var empty: Label = Label.new()
		empty.text = "No finished Circuit runs recorded yet. Complete or fall in a Circuit League to enshrine your build!"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		vbox.add_child(empty)
		return
	for entry: Dictionary in runs:
		var won: bool = bool(entry.get("won", false))
		var row: PanelContainer = _make_panel(
			Color(0.08, 0.09, 0.08, 0.96) if won else Color(0.09, 0.08, 0.08, 0.95),
			Color(1.0, 0.85, 0.35, 0.85) if won else Color(0.45, 0.30, 0.30, 0.9)
		)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(row)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row.add_child(hb)

		var badge: String = "★ CHAMPION" if won else "FALLEN"
		var sp_str: String = (" · Sponsor: %s" % str(entry.get("sponsor", ""))) if str(entry.get("sponsor", "")) != "" else ""
		var info: Label = Label.new()
		info.text = "[%s] %s (%s) · League %d · HP %d / SP %d%s" % [
			badge,
			str(entry.get("character_name", "Challenger")),
			str(entry.get("class_name", "Heavy")),
			int(entry.get("leagues_won", 0)),
			int(entry.get("max_hp", 5)),
			int(entry.get("max_sp", 4)),
			sp_str,
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		info.add_theme_font_size_override("font_size", 13)
		hb.add_child(info)

		var clone_btn: Button = Button.new()
		clone_btn.text = "CLONE TO CUSTOM"
		clone_btn.custom_minimum_size = Vector2(150, 32)
		var cap_entry: Dictionary = entry.duplicate(true)
		clone_btn.pressed.connect(func() -> void:
			var saved: Dictionary = CircuitHistoryStore.clone_run_to_custom_fighter(cap_entry)
			if not saved.is_empty():
				AudioManager.play_sfx("ui_confirm")
				clone_btn.text = "CLONED!"
				clone_btn.disabled = true
			else:
				AudioManager.play_sfx("error")
		)
		hb.add_child(clone_btn)


func _populate_fight_tapes(vbox: VBoxContainer) -> void:
	for c: Node in vbox.get_children():
		c.queue_free()

	# Import TAPE1: share code bar
	var imp_panel: PanelContainer = _make_panel(Color(0.08, 0.08, 0.11, 0.96), Color(0.35, 0.55, 0.78, 0.9))
	imp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(imp_panel)
	var imp_hb: HBoxContainer = HBoxContainer.new()
	imp_hb.add_theme_constant_override("separation", 8)
	imp_panel.add_child(imp_hb)

	var imp_input: LineEdit = LineEdit.new()
	imp_input.placeholder_text = "Paste a TAPE1:... replay code here to watch a friend's match"
	imp_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_hb.add_child(imp_input)

	var imp_status: Label = Label.new()
	imp_status.add_theme_font_size_override("font_size", 12)
	imp_status.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	imp_hb.add_child(imp_status)

	var imp_btn: Button = Button.new()
	imp_btn.text = "WATCH CODE"
	imp_btn.custom_minimum_size = Vector2(124, 34)
	imp_btn.pressed.connect(func() -> void:
		var raw: String = imp_input.text.strip_edges()
		if raw == "":
			raw = DisplayServer.clipboard_get().strip_edges()
			imp_input.text = raw
		var dec: Dictionary = FightTapeStore.decode_tape_code(raw)
		if bool(dec.get("ok", false)):
			imp_status.text = ""
			AudioManager.play_sfx("ui_confirm")
			FightTapeViewer.open_in(self, dec["tape"] as Dictionary)
		else:
			AudioManager.play_sfx("error")
			imp_status.text = str(dec.get("error", "Invalid code"))
	)
	imp_hb.add_child(imp_btn)

	var tapes: Array[Dictionary] = FightTapeStore.load_tapes()
	if tapes.is_empty():
		var empty: Label = Label.new()
		empty.text = "No Fight Tapes recorded yet. Finish a match to save its replay, or paste a TAPE1: code above!"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		vbox.add_child(empty)
		return
	for tape: Dictionary in tapes:
		var row: PanelContainer = _make_panel(Color(0.09, 0.09, 0.09, 0.95), Color(0.32, 0.32, 0.32, 1.0))
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(row)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row.add_child(hb)

		var p1n: String = str(tape.get("p1_name", "P1"))
		var p2n: String = str(tape.get("p2_name", "P2"))
		var wid: int = int(tape.get("winner_id", 0))
		var win_str: String = p1n if wid == 1 else (p2n if wid == 2 else "Draw")
		var c_count: int = (tape.get("clashes", []) as Array).size()

		var info: Label = Label.new()
		info.text = "%s vs %s  ·  %s  ·  %d Clashes  ·  Winner: %s" % [p1n, p2n, str(tape.get("env", "Dojo")), c_count, win_str]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 14)
		hb.add_child(info)

		var copy_btn: Button = Button.new()
		copy_btn.text = "COPY CODE"
		copy_btn.custom_minimum_size = Vector2(110, 34)
		var tape_for_copy: Dictionary = tape.duplicate(true)
		copy_btn.pressed.connect(func() -> void:
			var code: String = FightTapeStore.encode_tape_code(tape_for_copy)
			if code != "":
				DisplayServer.clipboard_set(code)
				AudioManager.play_sfx("ui_confirm")
				copy_btn.text = "COPIED!"
		)
		hb.add_child(copy_btn)

		var watch_btn: Button = Button.new()
		watch_btn.text = "WATCH TAPE"
		watch_btn.custom_minimum_size = Vector2(124, 34)
		var tape_copy: Dictionary = tape.duplicate(true)
		watch_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			FightTapeViewer.open_in(self, tape_copy)
		)
		hb.add_child(watch_btn)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Pausemenu.visible or _tabs == null:
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_1:
		_tabs.current_tab = 0
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_2:
		_tabs.current_tab = 1
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_3:
		_tabs.current_tab = 2
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_4:
		_tabs.current_tab = 3
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_5 and _tabs.get_tab_count() > 4:
		_tabs.current_tab = 4
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_6 and _tabs.get_tab_count() > 5:
		_tabs.current_tab = 5
		get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	var meta: GlobalSaveData = RunManager.meta_data
	if meta == null:
		return

	var all_ach: Array[Dictionary] = AchievementCatalogScript.get_all()
	var unlocked_cnt: int = meta.unlocked_achievements.size()
	var trials_cnt: int = meta.completed_trials.size()
	var total_trials: int = TrialManager.get_all_trials().size()
	var active_t: String = meta.active_title
	var title_disp: String = "[color=#ffd966]« %s »[/color]" % active_t.to_upper() if active_t != "" else "[color=#99aabb]No Title Equipped[/color]"

	_header_label.text = (
		"[center][b]%s[/b]    |    Tokens: [color=#66e0ff][b]%dT[/b][/color]"
		+ "    |    Achievements: [color=#ffd966][b]%d / %d[/b][/color]"
		+ "    |    Dojo Trials: [color=#73ff8c][b]%d / %d[/b][/color][/center]"
	) % [title_disp, meta.circuit_tokens, unlocked_cnt, all_ach.size(), trials_cnt, total_trials]

	_populate_stats(meta)
	_populate_history(meta)
	_populate_achievements(meta)


func _populate_stats(meta: GlobalSaveData) -> void:
	for c: Node in _stats_grid.get_children():
		c.queue_free()

	var cs: Dictionary = meta.career_stats
	var matches: int = int(cs.get("matches", 0))
	var wins: int = int(cs.get("wins", 0))
	var losses: int = int(cs.get("losses", 0))
	var wr: float = (100.0 * float(wins) / float(matches)) if matches > 0 else 0.0
	var cards_map: Dictionary = cs.get("cards_played", {}) as Dictionary if cs.get("cards_played") is Dictionary else {}
	var wbc: Dictionary = cs.get("wins_by_class", {}) as Dictionary if cs.get("wins_by_class") is Dictionary else {}

	var fav_class: String = "—"
	var fav_wins: int = 0
	for k: Variant in wbc.keys():
		if int(wbc[k]) > fav_wins:
			fav_wins = int(wbc[k])
			fav_class = "%s (%dW)" % [str(k), fav_wins]

	var tiles: Array[Dictionary] = [
		{ "k": "CAREER RECORD", "v": "%dW - %dL (%.1f%%)" % [wins, losses, wr], "c": Color.WHITE },
		{ "k": "HIGHEST LEAGUE", "v": "League %d (%d Won)" % [int(cs.get("highest_league", 0)), int(cs.get("leagues_won", 0))], "c": Color.WHITE },
		{ "k": "FAVORITE CLASS", "v": fav_class, "c": Color.WHITE },
		{ "k": "TOTAL CLASHES", "v": "%d  (Max Combo: %d)" % [int(cs.get("clashes", 0)), int(cs.get("max_combo", 0))], "c": Color.WHITE },
		{ "k": "DAMAGE DEALT / TAKEN", "v": "%d  /  %d" % [int(cs.get("damage_dealt", 0)), int(cs.get("damage_taken", 0))], "c": Color.WHITE },
		{ "k": "MOST-PLAYED CARD", "v": MatchTelemetryScript.get_top_card(cards_map), "c": Color.WHITE },
		{ "k": "PARRIES / DODGES", "v": "%d  /  %d" % [int(cs.get("parries", 0)), int(cs.get("dodges", 0))], "c": Color.WHITE },
		{ "k": "REVERSALS / GUARD BREAKS", "v": "%d  /  %d" % [int(cs.get("reversals", 0)), int(cs.get("guard_breaks", 0))], "c": Color.WHITE },
		{ "k": "WALL CRUSHES (INFL / SUFF)", "v": "%d  /  %d" % [int(cs.get("wall_crushes_inflicted", 0)), int(cs.get("wall_crushes_suffered", 0))], "c": Color.WHITE },
		{ "k": "SUPERS / FINISHES", "v": "%d  /  %d" % [int(cs.get("supers_used", 0)), int(cs.get("super_finishes", 0))], "c": Color.WHITE },
		{ "k": "FLAWLESS WINS", "v": str(int(cs.get("flawless_wins", 0))), "c": Color.WHITE },
		{ "k": "RIVALS / 2-TRAIT BOSSES", "v": "%d  /  %d" % [int(cs.get("rival_wins", 0)), int(cs.get("double_boss_wins", 0))], "c": Color.WHITE },
		{ "k": "IRON GAUNTLET BEST", "v": "%d Streak (%d Wins)" % [int(GauntletStore.load_store().get("best_streak", 0)), int(GauntletStore.load_store().get("total_bouts_won", 0))], "c": Color.WHITE },
		{ "k": "DAILY CHALLENGE STREAK", "v": "%d Current (%d Best)" % [int(DailyChallengeStore.load_store().get("daily_streak", 0)), int(DailyChallengeStore.load_store().get("best_daily_streak", 0))], "c": Color.WHITE },
		{ "k": "BOSS RUSH / CUP TROPHIES", "v": "%d Bosses Best  ·  %d Cups" % [int(BossRushStore.load_store().get("best_streak", 0)), int(cs.get("cup_wins", 0))], "c": Color(1.0, 0.86, 0.35) },
	]

	for tile: Dictionary in tiles:
		var p: PanelContainer = _make_panel(Color(0.09, 0.09, 0.09, 0.95), Color(0.28, 0.28, 0.28, 1.0))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		p.add_child(vb)

		var kl: Label = Label.new()
		kl.text = str(tile["k"])
		kl.add_theme_font_size_override("font_size", 12)
		kl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		vb.add_child(kl)

		var vl: Label = Label.new()
		vl.text = str(tile["v"])
		vl.add_theme_font_size_override("font_size", 20)
		vl.add_theme_color_override("font_color", tile["c"] as Color)
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(vl)

		_stats_grid.add_child(p)


func _populate_history(meta: GlobalSaveData) -> void:
	for c: Node in _history_vbox.get_children():
		c.queue_free()

	var rivalries: Array[Dictionary] = MatchTelemetryScript.build_rivalry_ledger(meta.match_history)
	if not rivalries.is_empty():
		var riv_panel: PanelContainer = _make_panel(Color(0.08, 0.08, 0.11, 0.96), Color(1.0, 0.78, 0.30, 0.85))
		riv_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_history_vbox.add_child(riv_panel)
		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 4)
		riv_panel.add_child(rvb)

		var rhdr: Label = Label.new()
		rhdr.text = "HEAD-TO-HEAD RIVALRY LEDGER (TOP OPPONENTS)"
		rhdr.add_theme_font_size_override("font_size", 13)
		rhdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		rvb.add_child(rhdr)

		var rchips: Array[String] = []
		for i: int in range(mini(6, rivalries.size())):
			var r: Dictionary = rivalries[i]
			rchips.append("[b]%s[/b]: %dW-%dL (%.0f%%)" % [
				str(r["opponent"]), int(r["wins"]), int(r["losses"]), float(r["win_rate"])
			])
		var rlbl: RichTextLabel = RichTextLabel.new()
		rlbl.bbcode_enabled = true
		rlbl.fit_content = true
		rlbl.scroll_active = false
		rlbl.add_theme_font_size_override("normal_font_size", 13)
		rlbl.text = "   ·   ".join(rchips)
		rvb.add_child(rlbl)

	if meta.match_history.is_empty():
		var empty: Label = Label.new()
		empty.text = "No matches recorded yet. Fight in The Circuit, Quick Match, or Online to build your Match History!"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", Color(0.7, 0.75, 0.82))
		_history_vbox.add_child(empty)
		return

	for entry: Dictionary in meta.match_history:
		var is_win: bool = (str(entry.get("result", "")) == "WIN")
		var border_col: Color = Color(0.75, 0.75, 0.75, 0.9) if is_win else Color(0.3, 0.3, 0.3, 0.9)
		var row: PanelContainer = _make_panel(Color(0.09, 0.09, 0.09, 0.95), border_col)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		row.add_child(hb)

		var res_lbl: Label = Label.new()
		res_lbl.text = "WIN" if is_win else "LOSS"
		res_lbl.custom_minimum_size = Vector2(56, 0)
		res_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		res_lbl.add_theme_font_size_override("font_size", 16)
		res_lbl.add_theme_color_override("font_color", Color.WHITE if is_win else Color(0.62, 0.62, 0.62))
		hb.add_child(res_lbl)

		var info: RichTextLabel = RichTextLabel.new()
		info.bbcode_enabled = true
		info.fit_content = true
		info.scroll_active = false
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("normal_font_size", 14)

		var mode_s: String = str(entry.get("mode", "Match"))
		var league_n: int = int(entry.get("league", 0))
		if league_n > 0:
			mode_s += " L%d" % league_n
		info.text = "[b]%s[/b] (%s)  vs  [b]%s[/b] (%s)   [color=#88bbff][%s][/color]\n[color=#bbbbcc]Clashes: %d  ·  Dmg: %d / -%d  ·  Parries: %d  ·  Top: %s[/color]" % [
			str(entry.get("fighter", "P1")),
			str(entry.get("fighter_class", "")),
			str(entry.get("opponent", "P2")),
			str(entry.get("opponent_class", "")),
			mode_s,
			int(entry.get("clashes", 0)),
			int(entry.get("damage_dealt", 0)),
			int(entry.get("damage_taken", 0)),
			int(entry.get("parries", 0)),
			str(entry.get("top_card", "—")),
		]
		hb.add_child(info)

		var ts: Label = Label.new()
		ts.text = str(entry.get("timestamp", ""))
		ts.add_theme_font_size_override("font_size", 12)
		ts.add_theme_color_override("font_color", Color(0.6, 0.66, 0.74))
		hb.add_child(ts)

		_history_vbox.add_child(row)


func _populate_achievements(meta: GlobalSaveData) -> void:
	# 1. Populate Title Selector
	_title_option.clear()
	_unlocked_titles.clear()
	_title_option.add_item("None")
	_unlocked_titles.append("")

	var selected_idx: int = 0
	for t: String in AchievementCatalogScript.get_unlocked_titles(meta):
		_unlocked_titles.append(t)
		_title_option.add_item("« %s »" % t)
		if t == meta.active_title:
			selected_idx = _unlocked_titles.size() - 1
	_title_option.selected = selected_idx

	# 2. Populate Achievement Cards grouped by Category
	for c: Node in _ach_vbox.get_children():
		c.queue_free()

	var categories: Array[String] = [
		AchievementCatalogScript.CATEGORY_COMBAT,
		AchievementCatalogScript.CATEGORY_CIRCUIT,
		AchievementCatalogScript.CATEGORY_CHALLENGES,
		AchievementCatalogScript.CATEGORY_COLLECTION,
	]
	var all_ach: Array[Dictionary] = AchievementCatalogScript.get_all()

	for cat: String in categories:
		var cat_lbl: Label = Label.new()
		cat_lbl.text = cat.to_upper()
		cat_lbl.add_theme_font_size_override("font_size", 15)
		cat_lbl.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
		_ach_vbox.add_child(cat_lbl)

		for ach: Dictionary in all_ach:
			if str(ach.get("category", "")) != cat:
				continue
			var prog: Dictionary = AchievementManagerScript.get_progress(ach, meta)
			var unlocked: bool = bool(prog["unlocked"])
			var cur: int = int(prog["current"])
			var tgt: int = int(prog["target"])

			var card: PanelContainer = _make_panel(
				Color(0.14, 0.14, 0.14, 0.96) if unlocked else Color(0.08, 0.08, 0.08, 0.92),
				Color(0.85, 0.85, 0.85, 0.95) if unlocked else Color(0.28, 0.28, 0.28, 0.85)
			)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 14)
			card.add_child(hb)

			var left_vb: VBoxContainer = VBoxContainer.new()
			left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left_vb.add_theme_constant_override("separation", 3)
			hb.add_child(left_vb)

			var name_lbl: Label = Label.new()
			name_lbl.text = ("%s  %s" % ["[✓]" if unlocked else "[  ]", str(ach.get("name", ""))])
			name_lbl.add_theme_font_size_override("font_size", 16)
			name_lbl.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.75, 0.75, 0.75))
			left_vb.add_child(name_lbl)

			var desc_lbl: Label = Label.new()
			desc_lbl.text = str(ach.get("description", ""))
			desc_lbl.add_theme_font_size_override("font_size", 13)
			desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
			left_vb.add_child(desc_lbl)

			var right_vb: VBoxContainer = VBoxContainer.new()
			right_vb.custom_minimum_size = Vector2(210, 0)
			right_vb.add_theme_constant_override("separation", 4)
			hb.add_child(right_vb)

			var rew_parts: Array[String] = ["+%dT" % int(ach.get("token_reward", 0))]
			var title_rew: String = str(ach.get("title_reward", ""))
			if title_rew != "":
				rew_parts.append("«%s»" % title_rew)
			var rew_lbl: Label = Label.new()
			rew_lbl.text = " · ".join(rew_parts)
			rew_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			rew_lbl.add_theme_font_size_override("font_size", 13)
			rew_lbl.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.75, 0.75, 0.75))
			right_vb.add_child(rew_lbl)

			var pbar: ProgressBar = ProgressBar.new()
			pbar.min_value = 0
			pbar.max_value = tgt
			pbar.value = cur
			pbar.custom_minimum_size = Vector2(200, 18)
			pbar.show_percentage = false
			right_vb.add_child(pbar)

			var plbl: Label = Label.new()
			plbl.text = "UNLOCKED" if unlocked else ("%d / %d" % [cur, tgt])
			plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			plbl.add_theme_font_size_override("font_size", 11)
			plbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65) if unlocked else Color(0.7, 0.78, 0.88))
			right_vb.add_child(plbl)

			_ach_vbox.add_child(card)


func _on_title_selected(idx: int) -> void:
	if idx < 0 or idx >= _unlocked_titles.size():
		return
	AudioManager.play_sfx("ui_click")
	RunManager.set_active_title(_unlocked_titles[idx])
	_refresh_all()


func _make_panel(bg: Color, border: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	return p

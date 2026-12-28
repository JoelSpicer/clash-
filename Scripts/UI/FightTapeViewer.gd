class_name FightTapeViewer
extends Control

const FightTapeStageScript = preload("res://Scripts/UI/FightTapeStage.gd")
const FightTapeGraphScript = preload("res://Scripts/UI/FightTapeGraph.gd")

var _tape: Dictionary = {}
var _clashes: Array = []
var _current_idx: int = 0
var _total_mom: int = 8
var _is_playing: bool = false
var _reel_speed: float = 1.0
var _play_epoch: int = 0
var _reel_tween: Tween = null

var _header_lbl: Label = null
var _clash_counter_lbl: Label = null
var _p1_info_lbl: Label = null
var _p2_info_lbl: Label = null
var _p1_hp_bar: ProgressBar = null
var _p2_hp_bar: ProgressBar = null
var _mom_hbox: HBoxContainer = null
var _stage: FightTapeStageScript = null
var _graph: FightTapeGraphScript = null
var _breakdown_rtl: RichTextLabel = null
var _compubox_rtl: RichTextLabel = null
var _play_btn: Button = null
var _speed_btn: Button = null
var _tp_btn: Button = null
var _prev_btn: Button = null
var _next_btn: Button = null
var _moments_scroll: ScrollContainer = null
var _moments_hb: HBoxContainer = null


static func open_in(parent: Node, tape: Dictionary, auto_play_reel: bool = false) -> FightTapeViewer:
	var viewer: FightTapeViewer = FightTapeViewer.new()
	viewer.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewer.z_index = 120
	parent.add_child(viewer)
	viewer.load_tape(tape, auto_play_reel)
	return viewer


func _ready() -> void:
	_build_ui()


func _exit_tree() -> void:
	_pause_reel()
	if _stage != null:
		_stage.stop_playback()


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		match kev.keycode:
			KEY_ESCAPE:
				AudioManager.play_sfx("ui_back")
				get_viewport().set_input_as_handled()
				queue_free()
			KEY_SPACE:
				_toggle_play()
				get_viewport().set_input_as_handled()
			KEY_LEFT:
				_pause_reel()
				_select_clash(_current_idx - 1, true)
				get_viewport().set_input_as_handled()
			KEY_RIGHT:
				_pause_reel()
				_select_clash(_current_idx + 1, true)
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.015, 0.02, 0.045, 0.88)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 620)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 18, 14))
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	panel.add_child(root_vb)

	# 1. Top bar
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(top_hb)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.add_theme_font_size_override("font_size", 19)
	_header_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_hb.add_child(_header_lbl)

	var copy_btn: Button = Button.new()
	copy_btn.text = "COPY TAPE CODE"
	copy_btn.custom_minimum_size = Vector2(148, 32)
	copy_btn.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.BORDER_CYAN, UITheme.BG_BTN, 10, 4))
	copy_btn.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.ACCENT_CYAN, UITheme.BG_BTN_HOVER, 10, 4))
	copy_btn.pressed.connect(func() -> void:
		var code: String = FightTapeStore.encode_tape_code(_tape)
		if code != "":
			DisplayServer.clipboard_set(code)
			AudioManager.play_sfx("ui_confirm")
			copy_btn.text = "COPIED!"
			var tw: Tween = create_tween()
			tw.tween_interval(1.4)
			tw.tween_callback(func() -> void:
				if is_instance_valid(copy_btn):
					copy_btn.text = "COPY TAPE CODE"
			)
	)
	top_hb.add_child(copy_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(90, 32)
	close_btn.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.OFFENCE_COL, UITheme.BG_BTN, 10, 4))
	close_btn.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.OFFENCE_COL, UITheme.BG_BTN_HOVER, 10, 4))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back")
		queue_free()
	)
	top_hb.add_child(close_btn)

	# 2. Fighter HP / SP strip + compact Momentum track
	var stats_hb: HBoxContainer = HBoxContainer.new()
	stats_hb.add_theme_constant_override("separation", 18)
	root_vb.add_child(stats_hb)

	var p1_vb: VBoxContainer = VBoxContainer.new()
	p1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_vb.add_theme_constant_override("separation", 3)
	stats_hb.add_child(p1_vb)
	_p1_info_lbl = Label.new()
	_p1_info_lbl.add_theme_font_size_override("font_size", 13)
	_p1_info_lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	p1_vb.add_child(_p1_info_lbl)
	_p1_hp_bar = _make_hp_bar(UITheme.ACCENT_CYAN, false)
	p1_vb.add_child(_p1_hp_bar)

	var p2_vb: VBoxContainer = VBoxContainer.new()
	p2_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_vb.add_theme_constant_override("separation", 3)
	stats_hb.add_child(p2_vb)
	_p2_info_lbl = Label.new()
	_p2_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_info_lbl.add_theme_font_size_override("font_size", 13)
	_p2_info_lbl.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
	p2_vb.add_child(_p2_info_lbl)
	_p2_hp_bar = _make_hp_bar(UITheme.OFFENCE_COL, true)
	p2_vb.add_child(_p2_hp_bar)

	_mom_hbox = HBoxContainer.new()
	_mom_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_mom_hbox.add_theme_constant_override("separation", 5)
	root_vb.add_child(_mom_hbox)

	# 3. Animated Mini-Stage
	_stage = FightTapeStageScript.new() as FightTapeStageScript
	_stage.custom_minimum_size = Vector2(0, 206)
	root_vb.add_child(_stage)

	# 4. Transport Controls
	var ctrl_hb: HBoxContainer = HBoxContainer.new()
	ctrl_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_hb.add_theme_constant_override("separation", 6)
	root_vb.add_child(ctrl_hb)

	_play_btn = Button.new()
	_play_btn.text = "▶ PLAY REEL"
	_play_btn.custom_minimum_size = Vector2(126, 32)
	_play_btn.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.FOIL_GOLD, UITheme.BG_BTN, 10, 4))
	_play_btn.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.FOIL_GOLD, UITheme.BG_BTN_HOVER, 10, 4))
	_play_btn.pressed.connect(_toggle_play)
	ctrl_hb.add_child(_play_btn)

	var first_btn: Button = _make_transport_btn("⏮", 44)
	first_btn.pressed.connect(func() -> void:
		_pause_reel()
		_select_clash(0, true)
	)
	ctrl_hb.add_child(first_btn)

	_prev_btn = _make_transport_btn("◀ PREV", 82)
	_prev_btn.pressed.connect(func() -> void:
		_pause_reel()
		_select_clash(_current_idx - 1, true)
	)
	ctrl_hb.add_child(_prev_btn)

	_next_btn = _make_transport_btn("NEXT ▶", 82)
	_next_btn.pressed.connect(func() -> void:
		_pause_reel()
		_select_clash(_current_idx + 1, true)
	)
	ctrl_hb.add_child(_next_btn)

	var last_btn: Button = _make_transport_btn("⏭", 44)
	last_btn.pressed.connect(func() -> void:
		_pause_reel()
		_select_clash(_clashes.size() - 1, true)
	)
	ctrl_hb.add_child(last_btn)

	_speed_btn = _make_transport_btn("REEL: 1.0×", 104)
	_speed_btn.pressed.connect(_on_cycle_reel_speed)
	ctrl_hb.add_child(_speed_btn)

	_tp_btn = _make_transport_btn("★ KEY TURN", 108)
	_tp_btn.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
	_tp_btn.pressed.connect(func() -> void:
		_pause_reel()
		var tp_num: int = int(_tape.get("turning_point_clash", 1))
		_select_clash(maxi(0, tp_num - 1), true)
	)
	ctrl_hb.add_child(_tp_btn)

	_clash_counter_lbl = Label.new()
	_clash_counter_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clash_counter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clash_counter_lbl.add_theme_font_size_override("font_size", 13)
	_clash_counter_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	ctrl_hb.add_child(_clash_counter_lbl)

	# 4b. Key Moments Jump Bar
	_moments_scroll = ScrollContainer.new()
	_moments_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_moments_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_moments_scroll.custom_minimum_size = Vector2(0, 30)
	_moments_scroll.visible = false
	root_vb.add_child(_moments_scroll)

	_moments_hb = HBoxContainer.new()
	_moments_hb.add_theme_constant_override("separation", 6)
	_moments_scroll.add_child(_moments_hb)

	# 5. Clickable Momentum Swing Graph
	_graph = FightTapeGraphScript.new() as FightTapeGraphScript
	_graph.custom_minimum_size = Vector2(0, 82)
	_graph.clash_selected.connect(func(idx: int) -> void:
		_pause_reel()
		_select_clash(idx, true)
	)
	root_vb.add_child(_graph)

	# 6. Bottom 2-Column Breakdown Desk
	var desk_hb: HBoxContainer = HBoxContainer.new()
	desk_hb.add_theme_constant_override("separation", 10)
	desk_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desk_hb.custom_minimum_size = Vector2(0, 130)
	root_vb.add_child(desk_hb)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.35
	left_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_ALT, 12, 8))
	desk_hb.add_child(left_panel)

	_breakdown_rtl = RichTextLabel.new()
	_breakdown_rtl.bbcode_enabled = true
	_breakdown_rtl.scroll_active = true
	_breakdown_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_breakdown_rtl.add_theme_font_size_override("normal_font_size", 13)
	left_panel.add_child(_breakdown_rtl)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_ALT, 12, 8))
	desk_hb.add_child(right_panel)

	_compubox_rtl = RichTextLabel.new()
	_compubox_rtl.bbcode_enabled = true
	_compubox_rtl.scroll_active = true
	_compubox_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_compubox_rtl.add_theme_font_size_override("normal_font_size", 13)
	right_panel.add_child(_compubox_rtl)


func _make_hp_bar(fill_col: Color, end_to_begin: bool) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.show_percentage = false
	if end_to_begin:
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	var bg_st: StyleBoxFlat = StyleBoxFlat.new()
	bg_st.bg_color = Color(0.08, 0.10, 0.16, 1.0)
	bg_st.set_corner_radius_all(2)
	var fill_st: StyleBoxFlat = StyleBoxFlat.new()
	fill_st.bg_color = fill_col
	fill_st.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg_st)
	bar.add_theme_stylebox_override("fill", fill_st)
	return bar


func _make_transport_btn(label_text: String, min_w: float) -> Button:
	var b: Button = Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(min_w, 32)
	b.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.BORDER_CYAN, UITheme.BG_BTN, 8, 4))
	b.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.ACCENT_CYAN, UITheme.BG_BTN_HOVER, 8, 4))
	return b


func load_tape(tape: Dictionary, auto_play_reel: bool = false) -> void:
	_pause_reel()
	_tape = tape
	_clashes = tape.get("clashes", []) as Array
	_total_mom = maxi(2, int(tape.get("total_mom", 8)))
	_current_idx = 0

	var p1n: String = str(tape.get("p1_name", "P1"))
	var p2n: String = str(tape.get("p2_name", "P2"))
	var env: String = str(tape.get("env", "Dojo")).to_upper()
	var wid: int = int(tape.get("winner_id", 0))
	var win_str: String = (p1n if wid == 1 else (p2n if wid == 2 else "DRAW")) + " WINS"
	_header_lbl.text = "FIGHT BREAKDOWN: %s vs %s  ·  %s  ·  %s" % [p1n, p2n, env, win_str]

	_p1_hp_bar.max_value = float(maxi(1, int(tape.get("p1_max_hp", 5))))
	_p2_hp_bar.max_value = float(maxi(1, int(tape.get("p2_max_hp", 5))))

	if _stage != null:
		_stage.setup_tape(tape)
	if _graph != null:
		_graph.set_tape(tape, 0)
	_populate_compubox(tape)
	_populate_key_moments(tape)

	var has_clashes: bool = not _clashes.is_empty()
	_play_btn.disabled = not has_clashes
	_tp_btn.disabled = not has_clashes

	if not has_clashes:
		_clash_counter_lbl.text = "No clashes recorded."
		_breakdown_rtl.text = "[color=#7f9ec0]No clash telemetry in this tape.[/color]"
		_prev_btn.disabled = true
		_next_btn.disabled = true
		return

	if auto_play_reel:
		_start_reel()
	else:
		_select_clash(0, false)


func _populate_compubox(tape: Dictionary) -> void:
	if _compubox_rtl == null:
		return
	var cb: Dictionary = FightTapeStore.compute_compubox_stats(tape)
	var p1n: String = str(tape.get("p1_name", "P1"))
	var p2n: String = str(tape.get("p2_name", "P2"))
	var lines: Array[String] = [
		"[b][color=#facc15]COMPU-CLASH SPLITS[/color][/b]  ·  %d Clashes" % int(cb["total_clashes"]),
		"[color=#00dcf9][b]%s[/b][/color]  vs  [color=#f22e73][b]%s[/b][/color]" % [p1n, p2n],
		"Damage Dealt:  [color=#00dcf9][b]%d[/b][/color]  |  [color=#f22e73][b]%d[/b][/color]   (Clean Hits: %d / %d)" % [
			int(cb["p1_damage"]), int(cb["p2_damage"]), int(cb["p1_sig_strikes"]), int(cb["p2_sig_strikes"])
		],
		"Ring Control:  [color=#00dcf9][b]%d%%[/b][/color]  |  [color=#f22e73][b]%d%%[/b][/color]" % [
			int(cb["p1_ring_control_pct"]), int(cb["p2_ring_control_pct"])
		],
		"Def Stop Rate:  [color=#00dcf9][b]%d%%[/b][/color] (%d/%d)  |  [color=#f22e73][b]%d%%[/b][/color] (%d/%d)" % [
			int(cb["p1_def_stop_pct"]), int(cb["p1_def_stops"]), int(cb["p1_def_attempts"]),
			int(cb["p2_def_stop_pct"]), int(cb["p2_def_stops"]), int(cb["p2_def_attempts"])
		],
		"Counters (Parry/Dodge/Rev):  [b]%d[/b]  |  [b]%d[/b]" % [int(cb["p1_counters"]), int(cb["p2_counters"])],
		"Guard Breaks: [b]%d[/b] / [b]%d[/b]   ·   Wall Crushes: [b]%d[/b] / [b]%d[/b]" % [
			int(cb["p1_guard_breaks"]), int(cb["p2_guard_breaks"]),
			int(cb["p1_wall_crushes"]), int(cb["p2_wall_crushes"])
		],
		"Best Unanswered Run:  [color=#00dcf9][b]%d[/b][/color]  |  [color=#f22e73][b]%d[/b][/color] clashes" % [
			int(cb["p1_best_run"]), int(cb["p2_best_run"])
		],
	]
	_compubox_rtl.text = "\n".join(lines)


func _populate_key_moments(tape: Dictionary) -> void:
	if _moments_hb == null or _moments_scroll == null:
		return
	for ch: Node in _moments_hb.get_children():
		ch.queue_free()

	var lbl: Label = Label.new()
	lbl.text = "KEY MOMENTS:"
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_moments_hb.add_child(lbl)

	var wid: int = int(tape.get("winner_id", 0))
	var tp_clash: int = int(tape.get("turning_point_clash", 0))
	var chip_count: int = 0
	for i: int in range(_clashes.size()):
		if chip_count >= 10:
			break
		var c: Dictionary = _clashes[i] as Dictionary
		var c_num: int = int(c.get("clash", i + 1))
		var tags_raw: Array = c.get("tags", []) as Array
		var tag_set: Dictionary = {}
		for t: Variant in tags_raw:
			tag_set[str(t).to_upper()] = true

		var is_ko: bool = (i == _clashes.size() - 1 and (wid == 1 or wid == 2))
		var is_tp: bool = (c_num == tp_clash and tp_clash > 0)
		var badge: String = ""
		var accent: Color = UITheme.BORDER_CYAN
		if is_ko:
			badge = "KO"
			accent = Color(0.95, 0.28, 0.45, 1.0)
		elif is_tp:
			badge = "★ KEY TURN"
			accent = UITheme.FOIL_GOLD
		elif tag_set.has("SUPER"):
			badge = "SUPER"
			accent = Color(0.95, 0.72, 0.18, 1.0)
		elif tag_set.has("WALL CRUSH"):
			badge = "WALL CRUSH"
			accent = Color(0.95, 0.42, 0.22, 1.0)
		elif tag_set.has("GUARD BREAK"):
			badge = "GUARD BREAK"
			accent = Color(0.95, 0.55, 0.20, 1.0)
		elif tag_set.has("PARRY"):
			badge = "PARRY"
			accent = UITheme.ACCENT_CYAN
		elif tag_set.has("DISCHARGE"):
			badge = "DISCHARGE"
			accent = Color(1.0, 0.86, 0.22, 1.0)
		elif tag_set.has("ASCENDED"):
			badge = "ASCENDED"
			accent = UITheme.FOIL_GOLD
		elif tag_set.has("AMBUSH"):
			badge = "AMBUSH"
			accent = Color(0.82, 0.48, 1.0, 1.0)
		else:
			continue

		var chip: Button = Button.new()
		chip.text = "#%d %s" % [c_num, badge]
		chip.custom_minimum_size = Vector2(0, 26)
		chip.add_theme_font_size_override("font_size", 11)
		chip.add_theme_color_override("font_color", accent)
		chip.add_theme_stylebox_override("normal", UITheme.make_button_style(accent, UITheme.BG_BTN, 8, 2))
		chip.add_theme_stylebox_override("hover", UITheme.make_button_style(accent, UITheme.BG_BTN_HOVER, 8, 2))
		var target_idx: int = i
		chip.pressed.connect(func() -> void:
			_pause_reel()
			_select_clash(target_idx, true)
		)
		_moments_hb.add_child(chip)
		chip_count += 1

	_moments_scroll.visible = (chip_count > 0)


func _select_clash(idx: int, animate_stage: bool = true) -> float:
	if _clashes.is_empty():
		return 0.0
	_current_idx = clampi(idx, 0, _clashes.size() - 1)
	var c: Dictionary = _clashes[_current_idx] as Dictionary
	var c_num: int = int(c.get("clash", _current_idx + 1))
	var is_tp: bool = (c_num == int(_tape.get("turning_point_clash", 0)))

	_clash_counter_lbl.text = "CLASH %d / %d%s" % [c_num, _clashes.size(), "  [★ TURNING POINT]" if is_tp else ""]
	_p1_info_lbl.text = "%s (%s)  —  HP %d/%d · SP %d/%d" % [
		str(_tape.get("p1_name", "P1")),
		str(_tape.get("p1_class", "")),
		int(c.get("p1_hp", 0)), int(_tape.get("p1_max_hp", 5)),
		int(c.get("p1_sp", 0)), int(_tape.get("p1_max_sp", 4)),
	]
	_p2_info_lbl.text = "HP %d/%d · SP %d/%d  —  %s (%s)" % [
		int(c.get("p2_hp", 0)), int(_tape.get("p2_max_hp", 5)),
		int(c.get("p2_sp", 0)), int(_tape.get("p2_max_sp", 4)),
		str(_tape.get("p2_name", "P2")),
		str(_tape.get("p2_class", "")),
	]
	_p1_hp_bar.value = float(int(c.get("p1_hp", 0)))
	_p2_hp_bar.value = float(int(c.get("p2_hp", 0)))

	_render_momentum(int(c.get("post_mom", 0)))
	if _graph != null:
		_graph.set_selected_clash(_current_idx)

	var bd: Dictionary = FightTapeStore.build_clash_breakdown(_tape, _current_idx)
	var headline: String = str(c.get("headline", "CLASH"))
	var tags: Array = c.get("tags", []) as Array
	var tag_strs: Array[String] = []
	for t: Variant in tags:
		tag_strs.append("[ %s ]" % str(t))
	var tag_line: String = "  ".join(tag_strs) if not tag_strs.is_empty() else ""
	var acc_hex: String = (bd.get("accent", UITheme.ACCENT_CYAN) as Color).to_html(false)
	var bd_lines: Array[String] = [
		"[b][color=#%s]%s[/color][/b]%s" % [acc_hex, headline, ("  [color=#facc15]%s[/color]" % tag_line) if tag_line != "" else ""],
		"[color=#e5f0fc]%s[/color]" % str(bd.get("summary", "")),
		"[color=#facc15][b]COUNTERPLAY:[/b][/color] [color=#cbd5e1]%s[/color]" % str(bd.get("counterplay", "")),
	]
	_breakdown_rtl.text = "\n".join(bd_lines)

	_prev_btn.disabled = (_current_idx <= 0)
	_next_btn.disabled = (_current_idx >= _clashes.size() - 1)

	var choreo: Dictionary = FightTapeStore.infer_clash_choreography(c, _total_mom)
	var wid: int = int(_tape.get("winner_id", 0))
	var is_final_ko: bool = (_current_idx == _clashes.size() - 1 and (wid == 1 or wid == 2))
	var dur: float = 0.0
	if _stage != null:
		if animate_stage:
			dur = _stage.play_clash(c, choreo, _reel_speed, is_final_ko, wid)
		else:
			_stage.snap_to_clash(c)
	return dur


func _toggle_play() -> void:
	if _clashes.is_empty():
		return
	if _is_playing:
		_pause_reel()
		AudioManager.play_sfx("ui_click")
	else:
		AudioManager.play_sfx("ui_confirm")
		_start_reel()


func _start_reel() -> void:
	if _clashes.is_empty():
		return
	_play_epoch += 1
	var epoch: int = _play_epoch
	_is_playing = true
	if _play_btn != null:
		_play_btn.text = "⏸ PAUSE"
	var start_idx: int = 0 if _current_idx >= _clashes.size() - 1 else _current_idx
	var dur: float = _select_clash(start_idx, true)
	_schedule_next_reel_step(epoch, dur)


func _schedule_next_reel_step(epoch: int, clash_dur: float) -> void:
	if _reel_tween != null and _reel_tween.is_valid():
		_reel_tween.kill()
	if not _is_playing or epoch != _play_epoch or DisplayServer.get_name() == "headless":
		return
	var gap: float = 0.22 / maxf(0.5, _reel_speed)
	_reel_tween = create_tween()
	_reel_tween.tween_interval(maxf(0.15, clash_dur) + gap)
	_reel_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if not _is_playing or epoch != _play_epoch:
			return
		if _current_idx < _clashes.size() - 1:
			var next_dur: float = _select_clash(_current_idx + 1, true)
			_schedule_next_reel_step(epoch, next_dur)
		else:
			_pause_reel()
	)


func _pause_reel() -> void:
	_play_epoch += 1
	_is_playing = false
	if _reel_tween != null and _reel_tween.is_valid():
		_reel_tween.kill()
		_reel_tween = null
	if _play_btn != null:
		_play_btn.text = "▶ PLAY REEL"


func _on_cycle_reel_speed() -> void:
	_reel_speed = SettingsManager.get_next_combat_speed(_reel_speed)
	AudioManager.play_sfx("ui_click")
	if _speed_btn != null:
		_speed_btn.text = "REEL: %.1f×" % _reel_speed


func _render_momentum(mom_val: int) -> void:
	for c: Node in _mom_hbox.get_children():
		c.queue_free()
	var half: int = int(_total_mom / 2.0)
	for i: int in range(1, _total_mom + 1):
		var slot: Panel = Panel.new()
		slot.custom_minimum_size = Vector2(36, 10)
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.set_corner_radius_all(2)
		if i == mom_val:
			st.bg_color = Color.WHITE
		elif i <= half:
			st.bg_color = Color(0.0, 0.42, 0.56, 0.55)
		else:
			st.bg_color = Color(0.56, 0.14, 0.30, 0.55)
		slot.add_theme_stylebox_override("panel", st)
		_mom_hbox.add_child(slot)
		if i == half:
			var sep: VSeparator = VSeparator.new()
			_mom_hbox.add_child(sep)

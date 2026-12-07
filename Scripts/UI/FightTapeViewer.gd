class_name FightTapeViewer
extends Control

var _tape: Dictionary = {}
var _clashes: Array = []
var _current_idx: int = 0

var _header_lbl: Label = null
var _clash_counter_lbl: Label = null
var _p1_info_lbl: Label = null
var _p2_info_lbl: Label = null
var _p1_hp_bar: ProgressBar = null
var _p2_hp_bar: ProgressBar = null
var _mom_hbox: HBoxContainer = null
var _p1_card_lbl: Label = null
var _p2_card_lbl: Label = null
var _headline_lbl: Label = null
var _tags_lbl: Label = null
var _scrubber_hbox: HBoxContainer = null
var _prev_btn: Button = null
var _next_btn: Button = null


static func open_in(parent: Node, tape: Dictionary) -> FightTapeViewer:
	var viewer: FightTapeViewer = FightTapeViewer.new()
	viewer.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewer.z_index = 120
	parent.add_child(viewer)
	viewer.load_tape(tape)
	return viewer


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.84)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 520)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.067, 0.067, 0.067, 0.98)
	style.border_color = Color(0.75, 0.75, 0.75, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	panel.add_child(root_vb)

	# Top bar
	var top_hb: HBoxContainer = HBoxContainer.new()
	root_vb.add_child(top_hb)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.add_theme_font_size_override("font_size", 22)
	_header_lbl.add_theme_color_override("font_color", Color.WHITE)
	top_hb.add_child(_header_lbl)

	var copy_btn: Button = Button.new()
	copy_btn.text = "COPY TAPE CODE"
	copy_btn.custom_minimum_size = Vector2(150, 36)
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
	close_btn.custom_minimum_size = Vector2(100, 36)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back")
		queue_free()
	)
	top_hb.add_child(close_btn)

	# Fighter HP / SP row
	var stats_hb: HBoxContainer = HBoxContainer.new()
	stats_hb.add_theme_constant_override("separation", 24)
	root_vb.add_child(stats_hb)

	var p1_vb: VBoxContainer = VBoxContainer.new()
	p1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_hb.add_child(p1_vb)
	_p1_info_lbl = Label.new()
	_p1_info_lbl.add_theme_font_size_override("font_size", 15)
	p1_vb.add_child(_p1_info_lbl)
	_p1_hp_bar = ProgressBar.new()
	_p1_hp_bar.custom_minimum_size = Vector2(0, 18)
	_p1_hp_bar.show_percentage = false
	p1_vb.add_child(_p1_hp_bar)

	var p2_vb: VBoxContainer = VBoxContainer.new()
	p2_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_hb.add_child(p2_vb)
	_p2_info_lbl = Label.new()
	_p2_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_info_lbl.add_theme_font_size_override("font_size", 15)
	p2_vb.add_child(_p2_info_lbl)
	_p2_hp_bar = ProgressBar.new()
	_p2_hp_bar.custom_minimum_size = Vector2(0, 18)
	_p2_hp_bar.show_percentage = false
	_p2_hp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	p2_vb.add_child(_p2_hp_bar)

	# Momentum Track visualization
	_mom_hbox = HBoxContainer.new()
	_mom_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_mom_hbox.add_theme_constant_override("separation", 6)
	root_vb.add_child(_mom_hbox)

	# Clash Detail Box
	var clash_panel: PanelContainer = PanelContainer.new()
	clash_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cstyle: StyleBoxFlat = StyleBoxFlat.new()
	cstyle.bg_color = Color(0.10, 0.10, 0.10, 0.96)
	cstyle.border_color = Color(0.32, 0.32, 0.32, 1.0)
	cstyle.set_border_width_all(1)
	cstyle.set_corner_radius_all(4)
	cstyle.content_margin_left = 18
	cstyle.content_margin_right = 18
	cstyle.content_margin_top = 14
	cstyle.content_margin_bottom = 14
	clash_panel.add_theme_stylebox_override("panel", cstyle)
	root_vb.add_child(clash_panel)

	var clash_vb: VBoxContainer = VBoxContainer.new()
	clash_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	clash_vb.add_theme_constant_override("separation", 10)
	clash_panel.add_child(clash_vb)

	_clash_counter_lbl = Label.new()
	_clash_counter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clash_counter_lbl.add_theme_font_size_override("font_size", 15)
	_clash_counter_lbl.add_theme_color_override("font_color", Color(0.76, 0.76, 0.76))
	clash_vb.add_child(_clash_counter_lbl)

	var cards_hb: HBoxContainer = HBoxContainer.new()
	cards_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_hb.add_theme_constant_override("separation", 24)
	clash_vb.add_child(cards_hb)

	_p1_card_lbl = Label.new()
	_p1_card_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p1_card_lbl.add_theme_font_size_override("font_size", 22)
	cards_hb.add_child(_p1_card_lbl)

	var vs_sep: Label = Label.new()
	vs_sep.text = "VS"
	vs_sep.add_theme_font_size_override("font_size", 18)
	vs_sep.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	cards_hb.add_child(vs_sep)

	_p2_card_lbl = Label.new()
	_p2_card_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_p2_card_lbl.add_theme_font_size_override("font_size", 22)
	cards_hb.add_child(_p2_card_lbl)

	_headline_lbl = Label.new()
	_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_headline_lbl.add_theme_font_size_override("font_size", 20)
	_headline_lbl.add_theme_color_override("font_color", Color.WHITE)
	clash_vb.add_child(_headline_lbl)

	_tags_lbl = Label.new()
	_tags_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tags_lbl.add_theme_font_size_override("font_size", 14)
	_tags_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	clash_vb.add_child(_tags_lbl)

	# Timeline Scrubber
	var scrub_scroll: ScrollContainer = ScrollContainer.new()
	scrub_scroll.custom_minimum_size = Vector2(0, 42)
	scrub_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scrub_scroll)

	_scrubber_hbox = HBoxContainer.new()
	_scrubber_hbox.add_theme_constant_override("separation", 6)
	scrub_scroll.add_child(_scrubber_hbox)

	# Step controls
	var ctrl_hb: HBoxContainer = HBoxContainer.new()
	ctrl_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(ctrl_hb)

	var first_btn: Button = Button.new()
	first_btn.text = "⏮ FIRST"
	first_btn.custom_minimum_size = Vector2(100, 38)
	first_btn.pressed.connect(func() -> void: _select_clash(0))
	ctrl_hb.add_child(first_btn)

	_prev_btn = Button.new()
	_prev_btn.text = "◀ PREV"
	_prev_btn.custom_minimum_size = Vector2(110, 38)
	_prev_btn.pressed.connect(func() -> void: _select_clash(_current_idx - 1))
	ctrl_hb.add_child(_prev_btn)

	_next_btn = Button.new()
	_next_btn.text = "NEXT ▶"
	_next_btn.custom_minimum_size = Vector2(110, 38)
	_next_btn.pressed.connect(func() -> void: _select_clash(_current_idx + 1))
	ctrl_hb.add_child(_next_btn)

	var last_btn: Button = Button.new()
	last_btn.text = "LAST ⏭"
	last_btn.custom_minimum_size = Vector2(100, 38)
	last_btn.pressed.connect(func() -> void: _select_clash(_clashes.size() - 1))
	ctrl_hb.add_child(last_btn)


func load_tape(tape: Dictionary) -> void:
	_tape = tape
	_clashes = tape.get("clashes", [])
	_current_idx = 0

	var p1n: String = str(tape.get("p1_name", "P1"))
	var p2n: String = str(tape.get("p2_name", "P2"))
	var env: String = str(tape.get("env", "Dojo")).to_upper()
	var wid: int = int(tape.get("winner_id", 0))
	var win_str: String = (p1n if wid == 1 else (p2n if wid == 2 else "DRAW")) + " WINS"
	_header_lbl.text = "FIGHT TAPE: %s vs %s  ·  %s  ·  %s" % [p1n, p2n, env, win_str]

	_p1_hp_bar.max_value = float(maxi(1, int(tape.get("p1_max_hp", 5))))
	_p2_hp_bar.max_value = float(maxi(1, int(tape.get("p2_max_hp", 5))))

	_rebuild_scrubber()
	if _clashes.is_empty():
		_clash_counter_lbl.text = "No clashes recorded."
		_p1_card_lbl.text = ""
		_p2_card_lbl.text = ""
		_headline_lbl.text = ""
		_tags_lbl.text = ""
	else:
		_select_clash(0)


func _rebuild_scrubber() -> void:
	for c: Node in _scrubber_hbox.get_children():
		c.queue_free()
	var tp: int = int(_tape.get("turning_point_clash", 0))
	for i: int in range(_clashes.size()):
		var btn: Button = Button.new()
		var c_num: int = i + 1
		btn.text = ("★%d" % c_num) if c_num == tp else str(c_num)
		btn.custom_minimum_size = Vector2(44, 34)
		var idx_capture: int = i
		btn.pressed.connect(func() -> void: _select_clash(idx_capture))
		_scrubber_hbox.add_child(btn)


func _select_clash(idx: int) -> void:
	if _clashes.is_empty():
		return
	_current_idx = clampi(idx, 0, _clashes.size() - 1)
	var c: Dictionary = _clashes[_current_idx] as Dictionary
	var c_num: int = int(c.get("clash", _current_idx + 1))
	var is_tp: bool = (c_num == int(_tape.get("turning_point_clash", 0)))

	_clash_counter_lbl.text = "CLASH %d / %d%s" % [c_num, _clashes.size(), "   [★ TURNING POINT]" if is_tp else ""]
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

	var p1_dmg: int = int(c.get("p1_dmg", 0))
	var p2_dmg: int = int(c.get("p2_dmg", 0))
	_p1_card_lbl.text = str(c.get("p1_card", "-")) + ((" (-%d HP)" % p1_dmg) if p1_dmg > 0 else "")
	_p2_card_lbl.text = str(c.get("p2_card", "-")) + ((" (-%d HP)" % p2_dmg) if p2_dmg > 0 else "")
	_headline_lbl.text = str(c.get("headline", ""))

	var tags: Array = c.get("tags", [])
	var tag_strs: Array[String] = []
	for t: Variant in tags:
		tag_strs.append("[ %s ]" % str(t))
	_tags_lbl.text = "  ".join(tag_strs) if not tag_strs.is_empty() else "Momentum: %d → %d" % [int(c.get("pre_mom", 0)), int(c.get("post_mom", 0))]

	_render_momentum(int(c.get("post_mom", 0)))
	_prev_btn.disabled = (_current_idx <= 0)
	_next_btn.disabled = (_current_idx >= _clashes.size() - 1)


func _render_momentum(mom_val: int) -> void:
	for c: Node in _mom_hbox.get_children():
		c.queue_free()
	var total: int = maxi(2, int(_tape.get("total_mom", 8)))
	var half: int = int(total / 2.0)
	for i: int in range(1, total + 1):
		var slot: Panel = Panel.new()
		slot.custom_minimum_size = Vector2(36, 14)
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.set_corner_radius_all(2)
		st.bg_color = Color.WHITE if i == mom_val else Color(0.22, 0.22, 0.22, 1.0)
		slot.add_theme_stylebox_override("panel", st)
		_mom_hbox.add_child(slot)
		if i == half:
			var sep: VSeparator = VSeparator.new()
			_mom_hbox.add_child(sep)

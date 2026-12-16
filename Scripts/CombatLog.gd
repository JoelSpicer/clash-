extends PanelContainer

const UIThemeScript = preload("res://Scripts/UI/UITheme.gd")

const P1_COLOR: String = "#ff8899"
const P2_COLOR: String = "#66d9ff"
const OFFENCE_HEX: String = "#f22e73"
const DEFENCE_HEX: String = "#00bcf2"
const HOVER_COLOR: Color = Color(0.08, 0.16, 0.28, 0.45)
const MAX_ACTIVE_ROWS: int = 36

var scroll_container: ScrollContainer = null
var log_list: VBoxContainer = null
var tooltip_popup: PanelContainer = null
var left_card_preview: Control = null
var right_card_preview: Control = null
var archive_label: RichTextLabel = null
var card_scene: PackedScene = preload("res://Scenes/CardDisplay.tscn")

var _clash_count_lbl: Label = null
var _compact_btn: Button = null
var _clash_number: int = 0
var _compact_mode: bool = false


func _ready() -> void:
	for child: Node in get_children():
		child.queue_free()

	add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(UIThemeScript.BORDER_CYAN, UIThemeScript.BG_PANEL, 10, 10))

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 6)
	add_child(root_vbox)

	# Header bar: FIGHT LOG + Clash Counter + Compact Toggle
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header)

	var title_lbl: Label = Label.new()
	title_lbl.text = "FIGHT LOG"
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
	header.add_child(title_lbl)

	_clash_count_lbl = Label.new()
	_clash_count_lbl.text = "0 CLASHES"
	_clash_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clash_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clash_count_lbl.add_theme_font_size_override("font_size", 11)
	_clash_count_lbl.add_theme_color_override("font_color", UIThemeScript.TEXT_MUTED)
	header.add_child(_clash_count_lbl)

	_compact_btn = Button.new()
	_compact_btn.text = "COMPACT"
	_compact_btn.toggle_mode = true
	_compact_btn.custom_minimum_size = Vector2(78, 24)
	_compact_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_compact_btn.add_theme_font_size_override("font_size", 11)
	_compact_btn.add_theme_stylebox_override("normal", UIThemeScript.make_button_style(UIThemeScript.BORDER_CYAN, UIThemeScript.BG_BTN, 8, 2))
	_compact_btn.add_theme_stylebox_override("hover", UIThemeScript.make_button_style(UIThemeScript.ACCENT_CYAN, UIThemeScript.BG_BTN_HOVER, 8, 2))
	_compact_btn.add_theme_stylebox_override("pressed", UIThemeScript.make_button_style(UIThemeScript.FOIL_GOLD, UIThemeScript.BG_BTN_HOVER, 8, 2))
	_compact_btn.toggled.connect(_on_compact_toggled)
	header.add_child(_compact_btn)

	var sep: HSeparator = HSeparator.new()
	sep.modulate = Color(0.0, 0.76, 0.90, 0.35)
	root_vbox.add_child(sep)

	# Scrollable log list
	scroll_container = ScrollContainer.new()
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll_container)

	log_list = VBoxContainer.new()
	log_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_list.add_theme_constant_override("separation", 4)
	scroll_container.add_child(log_list)

	archive_label = RichTextLabel.new()
	archive_label.bbcode_enabled = true
	archive_label.fit_content = true
	archive_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	archive_label.add_theme_font_size_override("normal_font_size", 12)
	log_list.add_child(archive_label)

	_create_tooltip_popup()
	visibility_changed.connect(_on_visibility_changed)


func _create_tooltip_popup() -> void:
	tooltip_popup = PanelContainer.new()
	tooltip_popup.visible = false
	tooltip_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_popup.set_as_top_level(true)
	tooltip_popup.z_index = 100
	tooltip_popup.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(UIThemeScript.ACCENT_CYAN, UIThemeScript.BG_ALT, 10, 10))

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	tooltip_popup.add_child(hbox)

	left_card_preview = _build_preview_slot(hbox, "P1", Color(1.0, 0.53, 0.60, 1.0))

	var vs_lbl: Label = Label.new()
	vs_lbl.text = "VS"
	vs_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vs_lbl.add_theme_font_size_override("font_size", 16)
	vs_lbl.add_theme_color_override("font_color", UIThemeScript.FOIL_GOLD)
	hbox.add_child(vs_lbl)

	right_card_preview = _build_preview_slot(hbox, "P2", Color(0.40, 0.85, 1.0, 1.0))

	add_child(tooltip_popup)


func _build_preview_slot(parent_hbox: HBoxContainer, side_label: String, side_color: Color) -> Control:
	var slot_vbox: VBoxContainer = VBoxContainer.new()
	slot_vbox.add_theme_constant_override("separation", 4)
	parent_hbox.add_child(slot_vbox)

	var lbl: Label = Label.new()
	lbl.text = side_label
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", side_color)
	slot_vbox.add_child(lbl)

	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(140, 196)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_vbox.add_child(holder)

	var card_inst: Control = card_scene.instantiate() as Control
	card_inst.custom_minimum_size = Vector2(200, 280)
	card_inst.scale = Vector2(0.7, 0.7)
	card_inst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(card_inst)
	return card_inst


# --- PUBLIC FUNCTIONS ---

func add_log(text: String) -> void:
	var row: MarginContainer = MarginContainer.new()
	row.add_theme_constant_override("margin_left", 6)
	row.add_theme_constant_override("margin_right", 4)
	row.set_meta("log_kind", "detail")
	row.visible = not _compact_mode

	var label: RichTextLabel = _create_rich_label(text, true, 12)
	row.add_child(label)

	log_list.add_child(row)
	_archive_old_logs()
	_auto_scroll()


func add_clash_log(winner_id: int, p1_card: ActionData, p2_card: ActionData) -> void:
	_clash_number += 1
	_sync_clash_counter()

	var border_col: Color = Color(0.95, 0.45, 0.55, 0.65) if winner_id == 1 else (Color(0.30, 0.78, 0.98, 0.65) if winner_id == 2 else UIThemeScript.BORDER_CYAN)
	var win_text: String = "P1 INITIATIVE" if winner_id == 1 else ("P2 INITIATIVE" if winner_id == 2 else "CLASH")
	var win_col: String = P1_COLOR if winner_id == 1 else (P2_COLOR if winner_id == 2 else "#55e68a")

	var row: PanelContainer = PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.set_meta("log_kind", "clash")
	row.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(border_col, UIThemeScript.BG_ALT, 8, 5))

	var content: MarginContainer = MarginContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var p1_card_txt: String = _format_card_badge(p1_card)
	var p2_card_txt: String = _format_card_badge(p2_card)
	var txt: String = (
		"[color=#ffd966][b]#%d[/b][/color] [color=%s][b]%s[/b][/color]   [color=#6b8299](hover)[/color]\n" % [_clash_number, win_col, win_text]
		+ "[color=%s]P1[/color] %s  [color=#6b8299]vs[/color]  [color=%s]P2[/color] %s" % [P1_COLOR, p1_card_txt, P2_COLOR, p2_card_txt]
	)
	var label: RichTextLabel = _create_rich_label(txt, false, 12)
	content.add_child(label)
	row.add_child(content)

	var btn: Button = Button.new()
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.flat = true

	var style_hover: StyleBoxFlat = StyleBoxFlat.new()
	style_hover.bg_color = HOVER_COLOR
	btn.add_theme_stylebox_override("hover", style_hover)
	btn.add_theme_stylebox_override("pressed", style_hover)
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("ui_hover", 0.2)
		_on_row_hovered(btn, p1_card, p2_card)
	)
	btn.pressed.connect(func() -> void: AudioManager.play_sfx("ui_click"))
	btn.mouse_exited.connect(_on_row_exited)

	row.add_child(btn)
	log_list.add_child(row)
	_archive_old_logs()
	_auto_scroll()


func add_round_summary(p1_diff: Dictionary, p2_diff: Dictionary, mom_val: int) -> void:
	var row: PanelContainer = PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.set_meta("log_kind", "summary")
	row.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.24, 0.36, 0.50, 0.55), Color(0.028, 0.040, 0.075, 0.94), 8, 5))

	var p1_text: String = _format_diff("P1", p1_diff, P1_COLOR)
	var p2_text: String = _format_diff("P2", p2_diff, P2_COLOR)
	var mom_text: String = _format_momentum_status(mom_val)
	var pills: Array[String] = _collect_tactical_pills(mom_val)

	var line1: String = p1_text + "   " + p2_text
	var line2: String = mom_text
	if not pills.is_empty():
		line2 += "  ·  " + "  ".join(pills)

	var label: RichTextLabel = _create_rich_label(line1 + "\n" + line2, false, 12)
	row.add_child(label)

	log_list.add_child(row)
	_archive_old_logs()
	_auto_scroll()


func clear_log() -> void:
	hide_tooltip()
	_clash_number = 0
	_sync_clash_counter()
	for child: Node in log_list.get_children():
		if child != archive_label:
			child.queue_free()

	if archive_label:
		archive_label.text = ""


func hide_tooltip() -> void:
	if tooltip_popup:
		tooltip_popup.visible = false


func get_log_text() -> String:
	var full_log_string: String = ""
	for child: Node in log_list.get_children():
		var label: RichTextLabel = _find_richtext_recursive(child)
		if label:
			full_log_string += label.text + "\n"
	return full_log_string


# --- HELPERS ---

func _sync_clash_counter() -> void:
	if _clash_count_lbl == null:
		return
	var word: String = "CLASH" if _clash_number == 1 else "CLASHES"
	_clash_count_lbl.text = "%d %s" % [_clash_number, word]


func _on_compact_toggled(toggled_on: bool) -> void:
	_compact_mode = toggled_on
	if _compact_btn:
		_compact_btn.text = "FULL" if _compact_mode else "COMPACT"
	if archive_label:
		archive_label.visible = not _compact_mode
	for child: Node in log_list.get_children():
		if child is CanvasItem and str(child.get_meta("log_kind", "")) == "detail":
			(child as CanvasItem).visible = not _compact_mode
	_auto_scroll()


func _format_card_badge(card: ActionData) -> String:
	if card == null:
		return "[color=#8a9bb0]None[/color]"
	var col: String = OFFENCE_HEX if card.type == ActionData.Type.OFFENCE else DEFENCE_HEX
	var extra: String = ""
	if card.is_super:
		extra += " [color=#fab81a][SUPER][/color]"
	elif card.repeat_count > 1:
		extra += " [color=#ffd966]×%d[/color]" % card.repeat_count
	return "[color=%s][b]%s[/b][/color]%s" % [col, card.display_name, extra]


func _format_momentum_status(mom_val: int) -> String:
	var total: int = GameManager.TOTAL_MOMENTUM_SLOTS
	if mom_val <= 0:
		return "[color=#ffd966]MOM 0/%d (NEUTRAL)[/color]" % total
	if mom_val >= total:
		return "[color=#ff5566][b]MOM %d/%d (P1 WALL!)[/b][/color]" % [mom_val, total]
	if mom_val <= 1:
		return "[color=#66d9ff][b]MOM 1/%d (P2 WALL!)[/b][/color]" % total
	if mom_val <= GameManager.MOMENTUM_P1_MAX:
		return "[color=%s]MOM %d/%d (P1 ADV)[/color]" % [P1_COLOR, mom_val, total]
	return "[color=%s]MOM %d/%d (P2 ADV)[/color]" % [P2_COLOR, mom_val, total]


func _collect_tactical_pills(mom_val: int) -> Array[String]:
	var pills: Array[String] = []
	var attacker: int = GameManager.get_attacker()
	var p1: CharacterData = GameManager.p1_data
	var p2: CharacterData = GameManager.p2_data
	var st: MatchState = GameManager.state

	if p1 != null:
		if attacker == 1 and p1.combo_action_count > 1:
			pills.append("[color=%s][b]P1 COMBO ×%d[/b][/color]" % [P1_COLOR, p1.combo_action_count])
		if p1.patient_bide_stacks > 0 or p1.patient_buff_active:
			var b1: int = p1.patient_bide_stacks if p1.patient_bide_stacks > 0 else 1
			pills.append("[color=#fab81a]P1 BIDE +%d[/color]" % b1)
		if st != null and st.p1_opportunity_stat > 0:
			pills.append("[color=#00dcf9]P1 OPP +%d[/color]" % st.p1_opportunity_stat)
		if st != null and st.p1_opening_stat > 0:
			pills.append("[color=#ff9944]P1 OPEN %d[/color]" % st.p1_opening_stat)
		if p1.statuses.has("Injured"):
			pills.append("[color=#e070ff]P1 INJURED[/color]")
		if p1.statuses.has("Poison"):
			pills.append("[color=#e070ff]P1 POISON %d[/color]" % int(p1.statuses["Poison"]))
		if st != null and not p1.has_used_super and (mom_val == GameManager.get_wall_momentum(1) or st.p1_super_unlocked):
			pills.append("[color=#fab81a][b]P1 SUPER READY[/b][/color]")

	if p2 != null:
		if attacker == 2 and p2.combo_action_count > 1:
			pills.append("[color=%s][b]P2 COMBO ×%d[/b][/color]" % [P2_COLOR, p2.combo_action_count])
		if p2.patient_bide_stacks > 0 or p2.patient_buff_active:
			var b2: int = p2.patient_bide_stacks if p2.patient_bide_stacks > 0 else 1
			pills.append("[color=#fab81a]P2 BIDE +%d[/color]" % b2)
		if st != null and st.p2_opportunity_stat > 0:
			pills.append("[color=#00dcf9]P2 OPP +%d[/color]" % st.p2_opportunity_stat)
		if st != null and st.p2_opening_stat > 0:
			pills.append("[color=#ff9944]P2 OPEN %d[/color]" % st.p2_opening_stat)
		if p2.statuses.has("Injured"):
			pills.append("[color=#e070ff]P2 INJURED[/color]")
		if p2.statuses.has("Poison"):
			pills.append("[color=#e070ff]P2 POISON %d[/color]" % int(p2.statuses["Poison"]))
		if st != null and not p2.has_used_super and (mom_val == GameManager.get_wall_momentum(2) or st.p2_super_unlocked):
			pills.append("[color=#fab81a][b]P2 SUPER READY[/b][/color]")

	return pills


func _create_rich_label(text: String, format_raw: bool = true, font_size: int = 12) -> RichTextLabel:
	var l: RichTextLabel = RichTextLabel.new()
	l.bbcode_enabled = true
	l.text = _format_text(text) if format_raw else text
	l.fit_content = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_font_size_override("bold_font_size", font_size)
	l.add_theme_font_size_override("italics_font_size", font_size)
	return l


func _format_text(raw: String) -> String:
	var clean: String = raw.strip_edges()
	var is_event: bool = clean.begins_with(">>")
	if is_event:
		clean = clean.substr(2).strip_edges()

	var low: String = clean.to_lower()
	var txt: String = clean.replace("P1", "[color=" + P1_COLOR + "]P1[/color]").replace("P2", "[color=" + P2_COLOR + "]P2[/color]")

	if "wall crush" in low or "fatal" in low or "knockout" in low or "wins the match" in low or "rage!" in low:
		return "[color=#ff5566]• " + txt + "[/color]"
	if "bide" in low or "parry" in low or "parried" in low or "ultimate art" in low or "super" in low:
		return "[color=#fab81a]• " + txt + "[/color]"
	if "guard break" in low or "tiring" in low:
		return "[color=#ff9944]• " + txt + "[/color]"
	if "reversal" in low or "dodge" in low or "opportunity" in low or "opening" in low:
		return "[color=#00dcf9]• " + txt + "[/color]"
	if "retaliate" in low or "injur" in low or "poison" in low or "gained status" in low:
		return "[color=#e070ff]• " + txt + "[/color]"
	if "flow!" in low or "relentless" in low or "heal" in low or "recover" in low or "cured" in low:
		return "[color=#55e68a]• " + txt + "[/color]"
	if "hazard" in low:
		return "[color=#ffaa33]• " + txt + "[/color]"
	if "blocked" in low or "out of sp" in low or "fails" in low or "nullified" in low:
		return "[color=#8a9bb0]• " + txt + "[/color]"
	if is_event:
		return "[color=#a6bad0]• " + txt + "[/color]"
	return txt


func _auto_scroll() -> void:
	if not visible or not is_inside_tree():
		return

	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return

	if scroll_container and scroll_container.get_v_scroll_bar():
		scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)


# --- INTERACTIVITY ---

func _on_row_hovered(_btn: Button, c1: ActionData, c2: ActionData) -> void:
	if left_card_preview and left_card_preview.has_method("set_card_data"):
		left_card_preview.call("set_card_data", c1)
	if right_card_preview and right_card_preview.has_method("set_card_data"):
		right_card_preview.call("set_card_data", c2)

	tooltip_popup.visible = true
	tooltip_popup.reset_size()
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var vp_size: Vector2 = get_viewport_rect().size
	var pop_size: Vector2 = tooltip_popup.size
	var clamped_x: float = clampf(mouse_pos.x + 16.0, 8.0, maxf(8.0, vp_size.x - pop_size.x - 8.0))
	var clamped_y: float = clampf(mouse_pos.y + 16.0, 8.0, maxf(8.0, vp_size.y - pop_size.y - 8.0))
	tooltip_popup.global_position = Vector2(clamped_x, clamped_y)


func _on_row_exited() -> void:
	hide_tooltip()


func _format_diff(player_label: String, diff: Dictionary, name_color: String) -> String:
	var s: String = "[color=" + name_color + "][b]" + player_label + ":[/b][/color] "
	var changes: Array[String] = []

	var hp_delta: int = int(diff.get("hp", 0))
	var sp_delta: int = int(diff.get("sp", 0))

	if hp_delta != 0:
		var c: String = "#ff5c77" if hp_delta < 0 else "#55e68a"
		var sign_str: String = "+" if hp_delta > 0 else ""
		changes.append("[color=" + c + "]" + sign_str + str(hp_delta) + " HP[/color]")

	if sp_delta != 0:
		var c: String = "#66d9ff" if sp_delta < 0 else "#55e68a"
		var sign_str: String = "+" if sp_delta > 0 else ""
		changes.append("[color=" + c + "]" + sign_str + str(sp_delta) + " SP[/color]")

	if changes.is_empty():
		return s + "[color=#6b8299]—[/color]"

	return s + " ".join(changes)


func _on_visibility_changed() -> void:
	if visible:
		_auto_scroll()


func _find_richtext_recursive(node: Node) -> RichTextLabel:
	if node is RichTextLabel:
		return node as RichTextLabel

	for child: Node in node.get_children():
		var found: RichTextLabel = _find_richtext_recursive(child)
		if found:
			return found

	return null


func _archive_old_logs() -> void:
	while log_list.get_child_count() > MAX_ACTIVE_ROWS + 1:
		hide_tooltip()
		var oldest_row: Node = log_list.get_child(1)
		var label: RichTextLabel = _find_richtext_recursive(oldest_row)
		if label:
			archive_label.text += label.text + "\n"
		log_list.remove_child(oldest_row)
		oldest_row.queue_free()

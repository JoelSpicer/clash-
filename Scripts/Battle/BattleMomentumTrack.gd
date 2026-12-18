extends Node
class_name BattleMomentumTrack

var _host: CanvasLayer
var _slot_grid: HBoxContainer
var _status_label: Label
var _stage_ctrl: Node
var _inspect_popup: Control
var _env_popup: Control

var momentum_slots: Array[Panel] = []
var _momentum_tweens: Dictionary = {}
var _wall_pulse_tween: Tween = null
var _momentum_preview_slot: int = 0

var _hazard_badge_panel: PanelContainer = null
var _hazard_badge_lbl: Label = null

var _breadcrumb_panel: PanelContainer = null
var _breadcrumb_label: RichTextLabel = null
var _breadcrumb_explain_panel: PanelContainer = null
var _breadcrumb_explain_label: RichTextLabel = null
var _recent_clashes: Array[String] = []
var _recent_clash_entries: Array[Dictionary] = []
var _clash_counter: int = 0


func setup(
	host: CanvasLayer,
	slot_grid: HBoxContainer,
	status_label: Label,
	stage_ctrl: Node,
	inspect_popup: Control,
	env_popup: Control
) -> void:
	_host = host
	_slot_grid = slot_grid
	_status_label = status_label
	_stage_ctrl = stage_ctrl
	_inspect_popup = inspect_popup
	_env_popup = env_popup


func reset_breadcrumbs() -> void:
	_recent_clashes.clear()
	_recent_clash_entries.clear()
	_clash_counter = 0
	if _breadcrumb_panel != null:
		_breadcrumb_panel.visible = false
	if _breadcrumb_explain_panel != null:
		_breadcrumb_explain_panel.visible = false


func set_breadcrumb_hidden(hidden: bool) -> void:
	if _breadcrumb_panel != null:
		_breadcrumb_panel.visible = (not hidden) and (not _recent_clashes.is_empty())
	if hidden and _breadcrumb_explain_panel != null:
		_breadcrumb_explain_panel.visible = false


func build_breadcrumb_pill() -> void:
	if DisplayServer.get_name() == "headless" or _host == null:
		return
	_breadcrumb_panel = PanelContainer.new()
	_breadcrumb_panel.name = "ClashBreadcrumbPill"
	_breadcrumb_panel.anchor_left = 0.5
	_breadcrumb_panel.anchor_right = 0.5
	_breadcrumb_panel.anchor_top = 0.0
	_breadcrumb_panel.anchor_bottom = 0.0
	_breadcrumb_panel.offset_left = -205.0
	_breadcrumb_panel.offset_right = 205.0
	_breadcrumb_panel.offset_top = 86.0
	_breadcrumb_panel.offset_bottom = 110.0
	_breadcrumb_panel.clip_contents = true
	_breadcrumb_panel.z_index = 0
	_breadcrumb_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_breadcrumb_panel.visible = false

	var st: StyleBoxFlat = UITheme.make_pill_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 10, 8, 2)
	_breadcrumb_panel.add_theme_stylebox_override("panel", st)
	_host.add_child(_breadcrumb_panel)
	if _inspect_popup != null:
		_inspect_popup.z_index = 80
	if _env_popup != null:
		_env_popup.z_index = 80

	_breadcrumb_label = RichTextLabel.new()
	_breadcrumb_label.bbcode_enabled = true
	_breadcrumb_label.fit_content = true
	_breadcrumb_label.scroll_active = false
	_breadcrumb_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_breadcrumb_label.meta_underlined = false
	_breadcrumb_label.add_theme_font_size_override("normal_font_size", 10)
	_breadcrumb_label.meta_clicked.connect(_on_breadcrumb_meta_clicked)
	_breadcrumb_panel.add_child(_breadcrumb_label)

	_breadcrumb_explain_panel = PanelContainer.new()
	_breadcrumb_explain_panel.name = "ClashRuleExplainPanel"
	_breadcrumb_explain_panel.anchor_left = 0.5
	_breadcrumb_explain_panel.anchor_right = 0.5
	_breadcrumb_explain_panel.anchor_top = 0.0
	_breadcrumb_explain_panel.anchor_bottom = 0.0
	_breadcrumb_explain_panel.offset_left = -310.0
	_breadcrumb_explain_panel.offset_right = 310.0
	_breadcrumb_explain_panel.offset_top = 116.0
	_breadcrumb_explain_panel.offset_bottom = 172.0
	_breadcrumb_explain_panel.visible = false
	_breadcrumb_explain_panel.z_index = 65
	var est: StyleBoxFlat = UITheme.make_panel_style(UITheme.ACCENT_CYAN, UITheme.BG_PANEL, 12, 6)
	_breadcrumb_explain_panel.add_theme_stylebox_override("panel", est)
	_host.add_child(_breadcrumb_explain_panel)

	_breadcrumb_explain_label = RichTextLabel.new()
	_breadcrumb_explain_label.bbcode_enabled = true
	_breadcrumb_explain_label.fit_content = true
	_breadcrumb_explain_label.scroll_active = false
	_breadcrumb_explain_label.add_theme_font_size_override("normal_font_size", 12)
	_breadcrumb_explain_panel.add_child(_breadcrumb_explain_label)
	_breadcrumb_explain_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_breadcrumb_explain_panel.visible = false
	)


func _on_breadcrumb_meta_clicked(meta: Variant) -> void:
	var idx: int = int(str(meta))
	if idx < 0 or idx >= _recent_clash_entries.size() or _breadcrumb_explain_panel == null:
		return
	var entry: Dictionary = _recent_clash_entries[idx]
	_breadcrumb_explain_label.text = MatchTelemetry.explain_clash_rule(entry) + "  [color=#777777](click to dismiss)[/color]"
	_breadcrumb_explain_panel.visible = true


func on_clash_resolved(winner_id: int, p1_card: ActionData, p2_card: ActionData, results: Dictionary) -> void:
	if _breadcrumb_panel == null or _breadcrumb_label == null:
		return
	if _breadcrumb_explain_panel != null:
		_breadcrumb_explain_panel.visible = false
	_clash_counter += 1
	var p1_name: String = p1_card.display_name if p1_card != null else "?"
	var p2_name: String = p2_card.display_name if p2_card != null else "?"
	var c1: String = "#7fd8ff" if winner_id == 1 else "#99aabb"
	var c2: String = "#ff8888" if winner_id == 2 else "#bb9999"
	var entry: Dictionary = {
		"clash": _clash_counter,
		"p1_card": p1_name,
		"p2_card": p2_name,
		"p1_dmg_taken": int(results.get("p1_dmg", 0)),
		"p2_dmg_taken": int(results.get("p2_dmg", 0)),
		"momentum": GameManager.state.momentum,
		"events": results.get("events", []) if results.has("events") else [],
	}
	_recent_clash_entries.append(entry)
	while _recent_clash_entries.size() > 3:
		_recent_clash_entries.pop_front()

	_recent_clashes.clear()
	for i: int in range(_recent_clash_entries.size()):
		var e: Dictionary = _recent_clash_entries[i]
		var n1: String = str(e["p1_card"])
		var n2: String = str(e["p2_card"])
		if n1.length() > 9:
			n1 = n1.substr(0, 8) + "…"
		if n2.length() > 9:
			n2 = n2.substr(0, 8) + "…"
		var chip: String = "[url=%d][color=#777777]#%d[/color] [color=%s]%s[/color]/[color=%s]%s[/color][/url]" % [
			i, int(e["clash"]), c1, n1, c2, n2
		]
		_recent_clashes.append(chip)
	_breadcrumb_label.text = "[center]" + " [color=#555555]›[/color] ".join(_recent_clashes) + "[/center]"
	var popup_open: bool = (_inspect_popup != null and _inspect_popup.visible) or (_env_popup != null and _env_popup.visible)
	_breadcrumb_panel.visible = not popup_open


func build_hazard_badge() -> void:
	if DisplayServer.get_name() == "headless" or _host == null:
		return
	var haz: Dictionary = GameManager.get_active_arena_hazard()
	if haz.is_empty():
		return
	if _hazard_badge_panel == null:
		_hazard_badge_panel = PanelContainer.new()
		_hazard_badge_panel.name = "ArenaHazardBadge"
		_hazard_badge_panel.anchor_left = 0.5
		_hazard_badge_panel.anchor_right = 0.5
		_hazard_badge_panel.anchor_top = 0.0
		_hazard_badge_panel.anchor_bottom = 0.0
		_hazard_badge_panel.offset_left = -220.0
		_hazard_badge_panel.offset_right = 220.0
		_hazard_badge_panel.offset_top = 56.0
		_hazard_badge_panel.offset_bottom = 78.0
		_hazard_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hazard_badge_panel.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.FOIL_GOLD, UITheme.BG_PANEL, 8, 10, 2))
		_host.add_child(_hazard_badge_panel)

		_hazard_badge_lbl = Label.new()
		_hazard_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hazard_badge_lbl.add_theme_font_size_override("font_size", 11)
		_hazard_badge_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
		_hazard_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hazard_badge_panel.add_child(_hazard_badge_lbl)
	_hazard_badge_lbl.text = "⚡ %s: %s" % [str(haz.get("name", "")), str(haz.get("desc", ""))]
	_hazard_badge_panel.visible = true


func show_momentum_preview(target_slot: int, is_warning: bool) -> void:
	clear_momentum_preview()
	var idx: int = target_slot - 1
	if idx < 0 or idx >= momentum_slots.size():
		return
	_momentum_preview_slot = target_slot
	var slot: Panel = momentum_slots[idx]
	var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	var col: Color = Color(1.0, 0.25, 0.25) if is_warning else Color(1.0, 0.88, 0.25)
	style.border_width_top = 3
	style.border_width_bottom = 3
	if target_slot != 1:
		style.border_width_left = 3
	if target_slot != GameManager.TOTAL_MOMENTUM_SLOTS:
		style.border_width_right = 3
	style.border_color = col
	slot.queue_redraw()


func clear_momentum_preview() -> void:
	if _momentum_preview_slot <= 0:
		return
	var idx: int = _momentum_preview_slot - 1
	_momentum_preview_slot = 0
	if idx < 0 or idx >= momentum_slots.size():
		return
	var slot: Panel = momentum_slots[idx]
	var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	style.border_width_top = 0
	style.border_width_bottom = 0
	style.border_width_left = 4 if (idx + 1) == 1 else 0
	style.border_width_right = 4 if (idx + 1) == GameManager.TOTAL_MOMENTUM_SLOTS else 0
	if (idx + 1) == 1:
		style.border_color = Color.CYAN
	elif (idx + 1) == GameManager.TOTAL_MOMENTUM_SLOTS:
		style.border_color = Color.RED
	slot.queue_redraw()


func update_momentum(val: int) -> void:
	clear_momentum_preview()
	if _stage_ctrl:
		_stage_ctrl.call("update_momentum_positions", val, true)
	if momentum_slots.is_empty():
		build_momentum_track()

	var text: String = "NEUTRAL: " + GameManager.current_environment_name.to_upper()
	if val > 0 and val <= GameManager.MOMENTUM_P1_MAX:
		text = "P1 ADVANTAGE"
	elif val > GameManager.MOMENTUM_P1_MAX:
		text = "P2 ADVANTAGE"
	if _status_label:
		_status_label.text = text

	if _wall_pulse_tween != null and _wall_pulse_tween.is_valid():
		_wall_pulse_tween.kill()
		_wall_pulse_tween = null

	for i: int in range(momentum_slots.size()):
		var slot: Panel = momentum_slots[i]
		var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
		if style == null:
			continue
		var slot_num: int = i + 1

		var prev_tw: Tween = _momentum_tweens.get(i) as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()

		slot.modulate = Color.WHITE
		if val == 0:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.22) if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.22)
			style.shadow_size = 0
			slot.scale = Vector2.ONE
		elif slot_num == val:
			var active_col: Color = UITheme.ACCENT_CYAN if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.OFFENCE_COL
			style.bg_color = active_col
			style.bg_color.a = 1.0
			style.shadow_color = Color(active_col.r, active_col.g, active_col.b, 0.55)
			style.shadow_size = 6
			slot.pivot_offset = slot.size / 2.0
			slot.scale = Vector2(1.35, 1.35)
			var tween: Tween = create_tween()
			tween.tween_property(slot, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_momentum_tweens[i] = tween
		else:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.30) if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.30)
			style.shadow_size = 0
			slot.scale = Vector2.ONE

		slot.queue_redraw()

	if DisplayServer.get_name() != "headless" and val > 0 and momentum_slots.size() >= 2:
		var wall_slot: Panel = null
		if val <= 2:
			wall_slot = momentum_slots[0]
		elif val >= GameManager.TOTAL_MOMENTUM_SLOTS - 1:
			wall_slot = momentum_slots[momentum_slots.size() - 1]
		if wall_slot != null:
			wall_slot.pivot_offset = wall_slot.size / 2.0
			_wall_pulse_tween = create_tween().set_loops()
			_wall_pulse_tween.tween_property(wall_slot, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.38).set_trans(Tween.TRANS_SINE)
			_wall_pulse_tween.tween_property(wall_slot, "modulate", Color(0.72, 0.72, 0.72, 1.0), 0.38).set_trans(Tween.TRANS_SINE)


func build_momentum_track() -> void:
	for child: Node in _slot_grid.get_children():
		child.queue_free()
	momentum_slots.clear()
	_momentum_tweens.clear()

	var slot_w: float = 24.0 if GameManager.TOTAL_MOMENTUM_SLOTS >= 12 else 30.0
	for i: int in range(1, GameManager.TOTAL_MOMENTUM_SLOTS + 1):
		var slot: Panel = Panel.new()
		slot.custom_minimum_size = Vector2(slot_w, 15)

		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(2)

		if i <= GameManager.MOMENTUM_P1_MAX:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.30)
			if i == 1:
				style.border_width_left = 4
				style.border_color = UITheme.ACCENT_CYAN
		else:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.30)
			if i == GameManager.TOTAL_MOMENTUM_SLOTS:
				style.border_width_right = 4
				style.border_color = UITheme.OFFENCE_COL

		slot.add_theme_stylebox_override("panel", style)
		if SettingsManager != null and SettingsManager.is_colorblind_markers():
			var mk: Label = Label.new()
			mk.set_anchors_preset(Control.PRESET_FULL_RECT)
			mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mk.add_theme_font_size_override("font_size", 9)
			mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if i == 1:
				mk.text = "◄"
			elif i == GameManager.TOTAL_MOMENTUM_SLOTS:
				mk.text = "►"
			else:
				mk.text = "▲" if i <= GameManager.MOMENTUM_P1_MAX else "●"
			slot.add_child(mk)
		_slot_grid.add_child(slot)
		momentum_slots.append(slot)

		if i == floori(float(GameManager.TOTAL_MOMENTUM_SLOTS) / 2.0):
			var div: VSeparator = VSeparator.new()
			_slot_grid.add_child(div)

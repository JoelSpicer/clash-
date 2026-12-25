extends Node

signal p1_takeover_requested

var _ui_root: CanvasLayer = null
var _spectator_bar: PanelContainer = null
var _spectator_speed_btn: Button = null
var _online_timer_panel: PanelContainer = null
var _online_timer_bar: ProgressBar = null
var _online_timer_lbl: Label = null
var _bo3_pill: Label = null


func setup(p_ui_root: CanvasLayer) -> void:
	_ui_root = p_ui_root


func set_spectator_mode(active: bool, lock_cb: Callable) -> void:
	if _ui_root == null or DisplayServer.get_name() == "headless":
		return
	var bottom_bar: Control = _ui_root.get_node_or_null("MainLayout/BottomBar") as Control
	if active:
		if lock_cb.is_valid():
			lock_cb.call()
		if bottom_bar != null:
			bottom_bar.visible = false
		if _spectator_bar == null:
			_spectator_bar = PanelContainer.new()
			_spectator_bar.name = "SpectatorBar"
			_spectator_bar.anchor_left = 0.5
			_spectator_bar.anchor_right = 0.5
			_spectator_bar.anchor_top = 1.0
			_spectator_bar.anchor_bottom = 1.0
			_spectator_bar.offset_left = -310.0
			_spectator_bar.offset_right = 310.0
			_spectator_bar.offset_top = -62.0
			_spectator_bar.offset_bottom = -14.0
			var st: StyleBoxFlat = UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 14, 6)
			_spectator_bar.add_theme_stylebox_override("panel", st)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 14)
			_spectator_bar.add_child(hb)

			var lbl: Label = Label.new()
			lbl.text = "👁 SPECTATING: CPU vs CPU"
			lbl.add_theme_font_size_override("font_size", 14)
			lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
			hb.add_child(lbl)

			_spectator_speed_btn = Button.new()
			_spectator_speed_btn.custom_minimum_size = Vector2(130, 30)
			_spectator_speed_btn.text = "SPEED: %.1f×" % SettingsManager.get_combat_speed()
			_spectator_speed_btn.pressed.connect(func() -> void:
				var cur: float = SettingsManager.get_combat_speed()
				var nxt: float = SettingsManager.get_next_combat_speed(cur)
				SettingsManager.update_combat_speed(nxt)
				AudioManager.play_sfx("ui_click")
				if _spectator_speed_btn:
					_spectator_speed_btn.text = "SPEED: %.1f×" % nxt
			)
			hb.add_child(_spectator_speed_btn)

			var takeover_btn: Button = Button.new()
			takeover_btn.custom_minimum_size = Vector2(128, 30)
			takeover_btn.text = "TAKE OVER P1"
			takeover_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm")
				GameManager.p1_is_cpu = false
				set_spectator_mode(false, lock_cb)
				p1_takeover_requested.emit()
			)
			hb.add_child(takeover_btn)

			_ui_root.add_child(_spectator_bar)
		else:
			if _spectator_speed_btn:
				_spectator_speed_btn.text = "SPEED: %.1f×" % SettingsManager.get_combat_speed()
		_spectator_bar.visible = true
	else:
		if _spectator_bar != null:
			_spectator_bar.visible = false
		if bottom_bar != null:
			bottom_bar.visible = true


func ensure_online_strip_built() -> void:
	if _ui_root == null or DisplayServer.get_name() == "headless":
		return
	if _online_timer_panel != null:
		return
	_online_timer_panel = PanelContainer.new()
	_online_timer_panel.name = "OnlineTurnTimerPanel"
	_online_timer_panel.anchor_left = 0.5
	_online_timer_panel.anchor_right = 0.5
	_online_timer_panel.anchor_top = 0.0
	_online_timer_panel.anchor_bottom = 0.0
	_online_timer_panel.offset_left = -150.0
	_online_timer_panel.offset_right = 150.0
	_online_timer_panel.offset_top = 116.0
	_online_timer_panel.offset_bottom = 140.0
	_online_timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_timer_panel.visible = false

	var st: StyleBoxFlat = UITheme.make_pill_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 6, 8, 2)
	_online_timer_panel.add_theme_stylebox_override("panel", st)
	_ui_root.add_child(_online_timer_panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_online_timer_panel.add_child(hb)

	_online_timer_lbl = Label.new()
	_online_timer_lbl.text = "20s"
	_online_timer_lbl.custom_minimum_size = Vector2(36, 0)
	_online_timer_lbl.add_theme_font_size_override("font_size", 12)
	hb.add_child(_online_timer_lbl)

	_online_timer_bar = ProgressBar.new()
	_online_timer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_timer_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_online_timer_bar.custom_minimum_size = Vector2(0, 10)
	_online_timer_bar.show_percentage = false
	_online_timer_bar.max_value = 20.0
	_online_timer_bar.value = 20.0
	hb.add_child(_online_timer_bar)

	_bo3_pill = Label.new()
	_bo3_pill.name = "OnlineBo3Pill"
	_bo3_pill.anchor_left = 0.5
	_bo3_pill.anchor_right = 0.5
	_bo3_pill.anchor_top = 0.0
	_bo3_pill.anchor_bottom = 0.0
	_bo3_pill.offset_left = -140.0
	_bo3_pill.offset_right = 140.0
	_bo3_pill.offset_top = 114.0
	_bo3_pill.offset_bottom = 132.0
	_bo3_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bo3_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bo3_pill.add_theme_font_size_override("font_size", 11)
	_bo3_pill.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_bo3_pill.visible = false
	_ui_root.add_child(_bo3_pill)


func refresh_bo3_pill(is_online: bool) -> void:
	if _bo3_pill == null:
		return
	_bo3_pill.visible = is_online and NetworkManager.bo3_enabled
	if _bo3_pill.visible:
		_bo3_pill.text = "BO3 SET  ·  P1 %d – %d P2" % [
			int(NetworkManager.bo3_scores.get(1, 0)), int(NetworkManager.bo3_scores.get(2, 0))
		]
	if _online_timer_panel != null:
		_online_timer_panel.offset_top = 136.0 if _bo3_pill.visible else 116.0
		_online_timer_panel.offset_bottom = 160.0 if _bo3_pill.visible else 140.0


func update_turn_timer(remaining: float, max_time: float, show_bar: bool) -> void:
	if _online_timer_panel == null:
		return
	_online_timer_panel.visible = show_bar
	if not show_bar:
		return
	_online_timer_bar.max_value = maxf(1.0, max_time)
	_online_timer_bar.value = clampf(remaining, 0.0, max_time)
	_online_timer_lbl.text = "%ds" % ceili(maxf(0.0, remaining))
	var col: Color = Color(0.45, 0.92, 1.0)
	if remaining <= 4.0:
		col = Color(1.0, 0.35, 0.35)
	elif remaining <= 8.0:
		col = Color(1.0, 0.80, 0.30)
	_online_timer_bar.modulate = col
	_online_timer_lbl.add_theme_color_override("font_color", col)

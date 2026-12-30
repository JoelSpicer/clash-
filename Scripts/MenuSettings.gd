extends Control

@onready var master_slider: HSlider = $CenterContainer/VBoxContainer/MasterSlider
@onready var music_slider: HSlider = $CenterContainer/VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $CenterContainer/VBoxContainer/SFXSlider

@onready var brightness_slider: HSlider = $CenterContainer/VBoxContainer/BrightnessSlider
@onready var contrast_slider: HSlider = $CenterContainer/VBoxContainer/ContrastSlider
@onready var fullscreen_toggle: CheckButton = $CenterContainer/VBoxContainer/FullscreenToggle

@onready var token_label: Label = $CenterContainer/VBoxContainer/TokenLabel
@onready var reset_tokens_btn: Button = $CenterContainer/VBoxContainer/ResetTokensBtn
@onready var add_tokens_btn: Button = $CenterContainer/VBoxContainer/AddTokensBtn
@onready var minus_tokens_btn: Button = $CenterContainer/VBoxContainer/MinusTokensBtn
@onready var wipe_save_btn: Button = $CenterContainer/VBoxContainer/WipeSaveBtn
@onready var reset_tutorials_btn: Button = $CenterContainer/VBoxContainer/ResetTutorialsBtn
@onready var reset_trials_btn: Button = $CenterContainer/VBoxContainer/ResetTrialsBtn


func _ready() -> void:
	if master_slider:
		_setup_audio_slider(master_slider, "Master")
	if music_slider:
		_setup_audio_slider(music_slider, "Music")
	if sfx_slider:
		_setup_audio_slider(sfx_slider, "SFX")

	if brightness_slider:
		var saved_bright: float = SettingsManager.get_saved_visual("brightness", GlobalCinematics.user_brightness)
		_setup_visual_slider(brightness_slider, "Brightness", -0.5, 0.5, saved_bright)
	if contrast_slider:
		var saved_contrast: float = SettingsManager.get_saved_visual("contrast", GlobalCinematics.user_contrast)
		_setup_visual_slider(contrast_slider, "Contrast", 0.5, 1.5, saved_contrast)
	if fullscreen_toggle:
		fullscreen_toggle.set_pressed_no_signal(bool(SettingsManager.settings_data.video.get("fullscreen", false)))
		fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)

	if token_label and RunManager.meta_data:
		_update_token_display()

	if reset_tokens_btn:
		reset_tokens_btn.pressed.connect(_on_reset_tokens_pressed)
	if add_tokens_btn:
		add_tokens_btn.pressed.connect(_on_add_tokens_pressed)
	if minus_tokens_btn:
		minus_tokens_btn.pressed.connect(_on_minus_tokens_pressed)
	if wipe_save_btn:
		wipe_save_btn.pressed.connect(_on_wipe_save_pressed)
	if reset_tutorials_btn:
		reset_tutorials_btn.pressed.connect(_on_reset_tutorials_pressed)
	if reset_trials_btn:
		reset_trials_btn.pressed.connect(_on_reset_trials_pressed)

	_setup_combat_speed_and_dev_drawer()


var _speed_btn: Button = null
var _dev_toggle_btn: Button = null
var _dev_panel: PanelContainer = null
var _dev_expanded: bool = false
var _backup_modal: CanvasLayer = null
var _credits_modal: CanvasLayer = null
var _wipe_confirm_dialog: ConfirmationDialog = null
var _backup_status_lbl: Label = null
var _backup_input: LineEdit = null


func _make_dark_card(min_width: float = 300.0) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = UITheme.get_color("surface")
	st.border_color = UITheme.get_color("border_subtle")
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", st)
	return panel


func _make_card_section(title_text: String, min_width: float) -> Dictionary:
	var card: PanelContainer = _make_dark_card(min_width)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	card.add_child(content)

	var hdr: Label = Label.new()
	hdr.text = title_text
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(0.90, 0.90, 0.90))
	content.add_child(hdr)
	content.add_child(HSeparator.new())
	return {"card": card, "vbox": content}


func _setup_combat_speed_and_dev_drawer() -> void:
	clip_contents = true
	var center: CenterContainer = get_node_or_null("CenterContainer") as CenterContainer
	var vb: VBoxContainer = get_node_or_null("CenterContainer/VBoxContainer") as VBoxContainer
	if center == null or vb == null:
		return

	center.offset_left = 24.0
	center.offset_right = -24.0
	center.offset_top = 14.0
	center.offset_bottom = -8.0

	var side_hb: HBoxContainer = HBoxContainer.new()
	side_hb.name = "SettingsColumns"
	side_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	side_hb.add_theme_constant_override("separation", 20)
	center.add_child(side_hb)

	# Column 1: Audio
	var audio_sec: Dictionary = _make_card_section("AUDIO", 300.0)
	var audio_card: PanelContainer = audio_sec["card"] as PanelContainer
	audio_card.name = "AudioSettingsPanel"
	var audio_vb: VBoxContainer = audio_sec["vbox"] as VBoxContainer
	side_hb.add_child(audio_card)

	var audio_nodes: Array[Control] = [
		vb.get_node_or_null("Label2") as Control, master_slider,
		vb.get_node_or_null("Label3") as Control, music_slider,
		vb.get_node_or_null("Label4") as Control, sfx_slider,
	]
	for n: Control in audio_nodes:
		if n != null:
			n.reparent(audio_vb)

	audio_vb.add_child(HSeparator.new())
	var juk_hdr: Label = Label.new()
	juk_hdr.text = "SOUNDTRACK JUKEBOX"
	juk_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	juk_hdr.add_theme_font_size_override("font_size", 13)
	juk_hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	audio_vb.add_child(juk_hdr)

	var juk_hb: HBoxContainer = HBoxContainer.new()
	juk_hb.add_theme_constant_override("separation", 6)
	audio_vb.add_child(juk_hb)

	var tracks: Array[String] = ["Auto", "Ring", "Cage", "Colosseum", "Dojo", "Street", "Subway", "Rooftop", "Menus"]
	var juk_opt: OptionButton = OptionButton.new()
	juk_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	juk_opt.custom_minimum_size = Vector2(120, 28)
	juk_opt.fit_to_longest_item = false
	juk_opt.clip_text = true
	for track_name: String in tracks:
		juk_opt.add_item("Theme: %s" % track_name)
	juk_opt.selected = maxi(0, tracks.find(SettingsManager.get_pinned_battle_music()))
	juk_opt.item_selected.connect(func(idx: int) -> void:
		SettingsManager.update_pinned_battle_music(tracks[clampi(idx, 0, tracks.size() - 1)])
	)
	juk_hb.add_child(juk_opt)

	var prev_btn: Button = Button.new()
	prev_btn.text = "▶ PREVIEW"
	prev_btn.custom_minimum_size = Vector2(88, 28)
	prev_btn.add_theme_font_size_override("font_size", 11)
	prev_btn.pressed.connect(func() -> void:
		var sel: String = tracks[clampi(juk_opt.selected, 0, tracks.size() - 1)]
		if sel == "Auto" or sel == "Menus":
			AudioManager.play_music("menu_theme", 0.4)
		else:
			AudioManager.play_location_music(sel)
	)
	juk_hb.add_child(prev_btn)

	# Column 2: Video & Gameplay
	var video_sec: Dictionary = _make_card_section("VIDEO & GAMEPLAY", 310.0)
	var video_card: PanelContainer = video_sec["card"] as PanelContainer
	video_card.name = "VideoGameplayPanel"
	var video_vb: VBoxContainer = video_sec["vbox"] as VBoxContainer
	video_vb.add_theme_constant_override("separation", 3)
	side_hb.add_child(video_card)

	var video_nodes: Array[Control] = [
		vb.get_node_or_null("Label5") as Control, brightness_slider,
		vb.get_node_or_null("Label6") as Control, contrast_slider,
	]
	for n: Control in video_nodes:
		if n != null:
			n.reparent(video_vb)
	if fullscreen_toggle != null:
		fullscreen_toggle.visible = false

	var disp_hb: HBoxContainer = HBoxContainer.new()
	disp_hb.name = "DesktopVideoRow"
	disp_hb.visible = not OS.has_feature("web")
	disp_hb.add_theme_constant_override("separation", 4)
	video_vb.add_child(disp_hb)

	var win_opt: OptionButton = OptionButton.new()
	win_opt.name = "WindowModeOption"
	win_opt.custom_minimum_size = Vector2(0, 26)
	win_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_opt.add_theme_font_size_override("font_size", 11)
	var win_modes: Array[String] = ["Windowed", "Borderless", "Fullscreen"]
	for wm: String in win_modes:
		win_opt.add_item(wm)
	var cur_wm: String = str(SettingsManager.settings_data.video.get("window_mode", "Windowed"))
	win_opt.selected = maxi(0, win_modes.find(cur_wm))
	win_opt.visible = not OS.has_feature("web")
	win_opt.item_selected.connect(func(idx: int) -> void:
		SettingsManager.update_window_mode(win_modes[clampi(idx, 0, win_modes.size() - 1)])
	)
	disp_hb.add_child(win_opt)

	var vsync_btn: CheckButton = CheckButton.new()
	vsync_btn.name = "VSyncToggle"
	vsync_btn.text = "VSync"
	vsync_btn.custom_minimum_size = Vector2(0, 26)
	vsync_btn.add_theme_font_size_override("font_size", 11)
	vsync_btn.button_pressed = bool(SettingsManager.settings_data.video.get("vsync", true))
	vsync_btn.visible = not OS.has_feature("web")
	vsync_btn.toggled.connect(func(on: bool) -> void:
		SettingsManager.update_vsync(on)
	)
	disp_hb.add_child(vsync_btn)

	var fps_btn: Button = Button.new()
	fps_btn.name = "FPSCapBtn"
	fps_btn.custom_minimum_size = Vector2(68, 26)
	fps_btn.add_theme_font_size_override("font_size", 11)
	var fmt_fps: Callable = func(c: int) -> String:
		return "FPS: Max" if c <= 0 else "FPS: %d" % c
	fps_btn.text = fmt_fps.call(int(SettingsManager.settings_data.video.get("fps_cap", 0)))
	fps_btn.visible = not OS.has_feature("web")
	fps_btn.pressed.connect(func() -> void:
		var cur_c: int = int(SettingsManager.settings_data.video.get("fps_cap", 0))
		var next_c: int = 60 if cur_c == 0 else (120 if cur_c == 60 else 0)
		SettingsManager.update_fps_cap(next_c)
		fps_btn.text = fmt_fps.call(next_c)
		AudioManager.play_sfx("ui_click")
	)
	disp_hb.add_child(fps_btn)

	_speed_btn = Button.new()
	_speed_btn.name = "CombatSpeedBtn"
	_speed_btn.text = "COMBAT SPEED: %.1f×" % SettingsManager.get_combat_speed()
	_speed_btn.pressed.connect(_on_cycle_combat_speed)
	video_vb.add_child(_speed_btn)

	var ui_scale_btn: Button = Button.new()
	ui_scale_btn.name = "UIScaleBtn"
	var fmt_scale: Callable = func(m: String) -> String:
		if m == "pc": return "UI SCALE: COMPACT (PC)"
		if m == "mobile": return "UI SCALE: LARGE (MOBILE)"
		return "UI SCALE: AUTO (%s)" % ("PC" if SettingsManager.is_compact_ui() else "MOBILE")
	ui_scale_btn.text = fmt_scale.call(SettingsManager.get_ui_scale_mode())
	ui_scale_btn.pressed.connect(func() -> void:
		var next_m: String = SettingsManager.get_next_ui_scale_mode(SettingsManager.get_ui_scale_mode())
		SettingsManager.update_ui_scale_mode(next_m)
		ui_scale_btn.text = fmt_scale.call(next_m)
		AudioManager.play_sfx("ui_click")
	)
	video_vb.add_child(ui_scale_btn)

	var anime_dlc_cb: CheckButton = CheckButton.new()
	anime_dlc_cb.name = "AnimeDlcToggle"
	anime_dlc_cb.text = "Anime Expansion DLC (Ascendant, Shinobi & Duelist)"
	anime_dlc_cb.custom_minimum_size = Vector2(0, 24)
	anime_dlc_cb.add_theme_font_size_override("font_size", 11)
	anime_dlc_cb.button_pressed = SettingsManager.is_anime_dlc_enabled()
	anime_dlc_cb.toggled.connect(func(on: bool) -> void:
		SettingsManager.update_anime_dlc_enabled(on)
		AudioManager.play_sfx("ui_click")
	)
	video_vb.add_child(anime_dlc_cb)

	video_vb.add_child(HSeparator.new())
	var acc_hdr: Label = Label.new()
	acc_hdr.text = "ACCESSIBILITY"
	acc_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acc_hdr.add_theme_font_size_override("font_size", 13)
	acc_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	video_vb.add_child(acc_hdr)

	for acc_pair: Array in [
		["reduce_motion", "Reduce Screen Shake & Flash"],
		["high_contrast_text", "High-Contrast Card Text"],
		["colorblind_markers", "Colorblind Momentum Markers"],
	]:
		var cb: CheckButton = CheckButton.new()
		var akey: String = str(acc_pair[0])
		cb.text = str(acc_pair[1])
		cb.custom_minimum_size = Vector2(0, 24)
		cb.add_theme_font_size_override("font_size", 12)
		cb.button_pressed = bool(SettingsManager.settings_data.accessibility.get(akey, false))
		cb.toggled.connect(func(on: bool) -> void:
			SettingsManager.update_accessibility(akey, on)
		)
		video_vb.add_child(cb)

	var util_hb: HBoxContainer = HBoxContainer.new()
	util_hb.name = "UtilityRow"
	util_hb.add_theme_constant_override("separation", 6)
	video_vb.add_child(util_hb)

	var backup_btn: Button = Button.new()
	backup_btn.name = "SaveBackupBtn"
	backup_btn.text = "SAVE BACKUP"
	backup_btn.custom_minimum_size = Vector2(0, 26)
	backup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	backup_btn.add_theme_font_size_override("font_size", 11)
	backup_btn.pressed.connect(_open_backup_modal)
	util_hb.add_child(backup_btn)

	var credits_btn: Button = Button.new()
	credits_btn.name = "ControlsCreditsBtn"
	credits_btn.text = "CONTROLS & CREDITS"
	credits_btn.custom_minimum_size = Vector2(0, 26)
	credits_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_btn.add_theme_font_size_override("font_size", 11)
	credits_btn.pressed.connect(_open_credits_modal)
	util_hb.add_child(credits_btn)

	var is_dev: bool = _is_dev_mode()
	_dev_toggle_btn = Button.new()
	_dev_toggle_btn.name = "DevToolsToggleBtn"
	_dev_toggle_btn.text = "DEVELOPER TOOLS ▸"
	_dev_toggle_btn.custom_minimum_size = Vector2(0, 26)
	_dev_toggle_btn.add_theme_font_size_override("font_size", 11)
	_dev_toggle_btn.visible = is_dev
	_dev_toggle_btn.pressed.connect(_on_toggle_dev_tools)
	video_vb.add_child(_dev_toggle_btn)

	# Column 3: Collapsible Developer Tools
	var dev_sec: Dictionary = _make_card_section("DEVELOPER TOOLS", 270.0)
	_dev_panel = dev_sec["card"] as PanelContainer
	_dev_panel.name = "DevToolsSidePanel"
	var dev_vb: VBoxContainer = dev_sec["vbox"] as VBoxContainer
	dev_vb.add_theme_constant_override("separation", 4)
	side_hb.add_child(_dev_panel)

	if token_label != null:
		token_label.reparent(dev_vb)
		token_label.visible = true

	var tok_row: HBoxContainer = HBoxContainer.new()
	tok_row.add_theme_constant_override("separation", 6)
	dev_vb.add_child(tok_row)
	for tb: Button in [add_tokens_btn, minus_tokens_btn]:
		if tb != null:
			tb.reparent(tok_row)
			tb.visible = true
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size = Vector2(0, 30)
			tb.add_theme_font_size_override("font_size", 12)

	var dev_nodes: Array[Control] = [
		reset_tokens_btn, reset_tutorials_btn, reset_trials_btn, wipe_save_btn,
	]
	for n: Control in dev_nodes:
		if n != null:
			n.reparent(dev_vb)
			n.visible = true
			if n is Button:
				var btn: Button = n as Button
				btn.custom_minimum_size = Vector2(0, 26)
				btn.add_theme_font_size_override("font_size", 11)

	var dev_cards_toggle: CheckButton = CheckButton.new()
	dev_cards_toggle.name = "DevUnlockAllCardsToggle"
	dev_cards_toggle.text = "Dev: Unlock All Cards"
	dev_cards_toggle.custom_minimum_size = Vector2(0, 26)
	dev_cards_toggle.add_theme_font_size_override("font_size", 11)
	dev_cards_toggle.button_pressed = CardCollectionStore.is_dev_unlock_all_active()
	dev_cards_toggle.toggled.connect(func(on: bool) -> void:
		CardCollectionStore.set_dev_unlock_all(on)
	)
	dev_vb.add_child(dev_cards_toggle)

	# Hide now-empty legacy single-column container
	vb.visible = false

	_apply_dev_visibility()


func _on_cycle_combat_speed() -> void:
	var cur: float = SettingsManager.get_combat_speed()
	var next_spd: float = SettingsManager.get_next_combat_speed(cur)
	SettingsManager.update_combat_speed(next_spd)
	AudioManager.play_sfx("ui_click")
	if _speed_btn:
		_speed_btn.text = "COMBAT SPEED: %.1f×" % next_spd


func _is_dev_mode() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor")


func _on_toggle_dev_tools() -> void:
	if not _is_dev_mode():
		return
	_dev_expanded = not _dev_expanded
	AudioManager.play_sfx("ui_click")
	_apply_dev_visibility()


func _apply_dev_visibility() -> void:
	var is_dev: bool = _is_dev_mode()
	if _dev_toggle_btn:
		_dev_toggle_btn.visible = is_dev
		_dev_toggle_btn.text = "DEVELOPER TOOLS ◂" if _dev_expanded else "DEVELOPER TOOLS ▸"
	if _dev_panel:
		_dev_panel.visible = is_dev and _dev_expanded


func _open_backup_modal() -> void:
	AudioManager.play_sfx("ui_click")
	if _backup_modal != null:
		_backup_modal.visible = true
		if _backup_status_lbl:
			_backup_status_lbl.text = "Export a code to back up progress, or paste one to restore."
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "SaveBackupModal"
	layer.layer = 120
	add_child(layer)
	_backup_modal = layer

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var sec: Dictionary = _make_card_section("SAVE BACKUP & PROGRESS RESET", 500.0)
	var card: PanelContainer = sec["card"] as PanelContainer
	var vb: VBoxContainer = sec["vbox"] as VBoxContainer
	center.add_child(card)

	var desc: Label = Label.new()
	desc.text = "Browser saves live in local storage. Copy a backup code to keep your unlocks, tokens, fighters, and Hall of Fame safe."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	vb.add_child(desc)

	_backup_input = LineEdit.new()
	_backup_input.placeholder_text = "CLASH_SAVE1:..."
	_backup_input.custom_minimum_size = Vector2(0, 32)
	vb.add_child(_backup_input)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	var copy_btn: Button = Button.new()
	copy_btn.text = "EXPORT & COPY CODE"
	copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_btn.pressed.connect(func() -> void:
		var code: String = SaveBackupStore.export_backup_code()
		_backup_input.text = code
		DisplayServer.clipboard_set(code)
		AudioManager.play_sfx("ui_confirm")
		if _backup_status_lbl:
			_backup_status_lbl.text = "Backup code copied to clipboard (%d chars)." % code.length()
	)
	row.add_child(copy_btn)

	var imp_btn: Button = Button.new()
	imp_btn.text = "RESTORE CODE"
	imp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_btn.pressed.connect(func() -> void:
		var res: Dictionary = SaveBackupStore.import_backup_code(_backup_input.text)
		if bool(res.get("ok", false)):
			AudioManager.play_sfx("ui_confirm")
			_update_token_display()
			if _backup_status_lbl:
				_backup_status_lbl.text = "Save restored successfully!"
		else:
			AudioManager.play_sfx("error")
			if _backup_status_lbl:
				_backup_status_lbl.text = "Restore failed: " + str(res.get("error", "Invalid code"))
	)
	row.add_child(imp_btn)

	_backup_status_lbl = Label.new()
	_backup_status_lbl.text = "Export a code to back up progress, or paste one to restore."
	_backup_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_backup_status_lbl.add_theme_font_size_override("font_size", 12)
	_backup_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	vb.add_child(_backup_status_lbl)

	vb.add_child(HSeparator.new())
	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	vb.add_child(bot_row)

	var wipe_btn: Button = Button.new()
	wipe_btn.text = "RESET ALL PROGRESS..."
	wipe_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wipe_btn.add_theme_color_override("font_color", Color(1.0, 0.48, 0.48))
	wipe_btn.pressed.connect(_on_wipe_save_pressed)
	bot_row.add_child(wipe_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(110, 0)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		layer.visible = false
	)
	bot_row.add_child(close_btn)


func _open_credits_modal() -> void:
	AudioManager.play_sfx("ui_click")
	if _credits_modal != null:
		_credits_modal.visible = true
		return
	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "ControlsCreditsModal"
	layer.layer = 120
	add_child(layer)
	_credits_modal = layer

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var sec: Dictionary = _make_card_section("CONTROLS & CREDITS  ·  v%s" % ver, 520.0)
	var card: PanelContainer = sec["card"] as PanelContainer
	var vb: VBoxContainer = sec["vbox"] as VBoxContainer
	center.add_child(card)

	var body: Label = Label.new()
	body.text = (
		"CONTROLS\n"
		+ "• Mouse / Touch: Select cards, navigate menus, inspect fighters\n"
		+ "• Keys 1–8: Quick-select hand cards in combat\n"
		+ "• Tab / I: Toggle Fighter Inspect panel\n"
		+ "• Space / Enter: Confirm selection · Esc: Pause / Back\n"
		+ "• Hub Navigation: A / D or Left / Right Arrows · 1–5 Profile Tabs\n\n"
		+ "CREDITS & THIRD-PARTY LICENSES\n"
		+ "• CLASH v%s — Tactical Card Fighter\n"
		+ "• Built with Godot Engine 4.7 (MIT License — godotengine.org)\n"
		+ "• Music: Ovani Audio HipHop Vol. 3 & OvaniPlugin"
	) % ver
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 12)
	vb.add_child(body)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		layer.visible = false
	)
	vb.add_child(close_btn)


func _setup_audio_slider(slider: HSlider, bus_name: String) -> void:
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05

	if SettingsManager.has_method("get_saved_volume"):
		slider.value = SettingsManager.get_saved_volume(bus_name)
	else:
		var bus_idx: int = AudioServer.get_bus_index(bus_name)
		slider.value = db_to_linear(AudioServer.get_bus_volume_db(bus_idx))

	if not slider.value_changed.is_connected(_on_audio_changed):
		slider.value_changed.connect(_on_audio_changed.bind(bus_name))


func _setup_visual_slider(slider: HSlider, type: String, min_v: float, max_v: float, start_val: float) -> void:
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = 0.05
	slider.value = start_val

	if not slider.value_changed.is_connected(_on_visual_changed):
		slider.value_changed.connect(_on_visual_changed.bind(type))


func _update_token_display() -> void:
	if token_label and RunManager.meta_data:
		token_label.text = "Circuit Tokens: " + str(RunManager.meta_data.circuit_tokens)


func _on_reset_tokens_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.circuit_tokens = 0
		RunManager._save_global_data()
		_update_token_display()
		DebugLog.log("DEBUG: Circuit Tokens reset to 0.")


func _on_add_tokens_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.circuit_tokens += 1
		RunManager._save_global_data()
		_update_token_display()
		DebugLog.log("DEBUG: Added 1 Circuit Token.")


func _on_minus_tokens_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.circuit_tokens = maxi(0, RunManager.meta_data.circuit_tokens - 1)
		RunManager._save_global_data()
		_update_token_display()
		DebugLog.log("DEBUG: Removed 1 Circuit Token.")


func _on_wipe_save_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if _wipe_confirm_dialog == null:
		_wipe_confirm_dialog = ConfirmationDialog.new()
		_wipe_confirm_dialog.title = "Confirm Progress Reset"
		_wipe_confirm_dialog.dialog_text = "Reset ALL progress, tokens, unlocks, custom fighters, and Hall of Fame?\nAudio & video settings will be kept."
		_wipe_confirm_dialog.ok_button_text = "RESET EVERYTHING"
		_wipe_confirm_dialog.confirmed.connect(func() -> void:
			SaveBackupStore.wipe_all_progress()
			_update_token_display()
			if _backup_status_lbl:
				_backup_status_lbl.text = "All progress wiped. Settings preserved."
		)
		add_child(_wipe_confirm_dialog)
	_wipe_confirm_dialog.popup_centered()


func _on_audio_changed(value: float, bus_name: String) -> void:
	if SettingsManager.has_method("update_volume"):
		SettingsManager.update_volume(bus_name, value)
	else:
		var bus_idx: int = AudioServer.get_bus_index(bus_name)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))
		AudioServer.set_bus_mute(bus_idx, value < 0.05)


func _on_visual_changed(value: float, type: String) -> void:
	if type == "Brightness":
		SettingsManager.update_visual("brightness", value)
	elif type == "Contrast":
		SettingsManager.update_visual("contrast", value)


func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsManager.update_fullscreen(enabled)


func _on_reset_tutorials_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.seen_menu_tutorials.clear()
		if RunManager.has_method("_save_global_data"):
			RunManager._save_global_data()
		DebugLog.log("DEBUG: All menu tutorials have been reset!")


func _on_reset_trials_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.completed_trials.clear()
		if RunManager.has_method("_save_global_data"):
			RunManager._save_global_data()
		DebugLog.log("DEBUG: All Dojo Trials progress has been reset!")

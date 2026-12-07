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


func _make_dark_card(min_width: float = 300.0) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.067, 0.067, 0.067, 0.96)
	st.border_color = Color(0.267, 0.267, 0.267, 1.0)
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
	center.offset_top = 42.0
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

	var tracks: Array[String] = ["Auto", "Ring", "Dojo", "Street", "Menus"]
	var juk_opt: OptionButton = OptionButton.new()
	juk_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	juk_opt.custom_minimum_size = Vector2(120, 28)
	juk_opt.fit_to_longest_item = false
	juk_opt.clip_text = true
	for tr: String in tracks:
		juk_opt.add_item("Theme: %s" % tr)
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
	side_hb.add_child(video_card)

	var video_nodes: Array[Control] = [
		vb.get_node_or_null("Label5") as Control, brightness_slider,
		vb.get_node_or_null("Label6") as Control, contrast_slider,
		fullscreen_toggle,
	]
	for n: Control in video_nodes:
		if n != null:
			n.reparent(video_vb)

	_speed_btn = Button.new()
	_speed_btn.name = "CombatSpeedBtn"
	_speed_btn.text = "COMBAT SPEED: %.1f×" % SettingsManager.get_combat_speed()
	_speed_btn.pressed.connect(_on_cycle_combat_speed)
	video_vb.add_child(_speed_btn)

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

	_dev_toggle_btn = Button.new()
	_dev_toggle_btn.name = "DevToolsToggleBtn"
	_dev_toggle_btn.text = "DEVELOPER TOOLS ▸"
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
				btn.custom_minimum_size = Vector2(0, 30)
				btn.add_theme_font_size_override("font_size", 12)

	# Hide now-empty legacy single-column container
	vb.visible = false

	_apply_dev_visibility()


func _on_cycle_combat_speed() -> void:
	var cur: float = SettingsManager.get_combat_speed()
	var next_spd: float = 1.5 if cur < 1.25 else (2.0 if cur < 1.75 else 1.0)
	SettingsManager.update_combat_speed(next_spd)
	AudioManager.play_sfx("ui_click")
	if _speed_btn:
		_speed_btn.text = "COMBAT SPEED: %.1f×" % next_spd


func _on_toggle_dev_tools() -> void:
	_dev_expanded = not _dev_expanded
	AudioManager.play_sfx("ui_click")
	_apply_dev_visibility()


func _apply_dev_visibility() -> void:
	if _dev_toggle_btn:
		_dev_toggle_btn.text = "DEVELOPER TOOLS ◂" if _dev_expanded else "DEVELOPER TOOLS ▸"
	if _dev_panel:
		_dev_panel.visible = _dev_expanded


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
		print("DEBUG: Circuit Tokens reset to 0.")


func _on_add_tokens_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.circuit_tokens += 1
		RunManager._save_global_data()
		_update_token_display()
		print("DEBUG: Added 1 Circuit Token.")


func _on_minus_tokens_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.circuit_tokens = maxi(0, RunManager.meta_data.circuit_tokens - 1)
		RunManager._save_global_data()
		_update_token_display()
		print("DEBUG: Removed 1 Circuit Token.")


func _on_wipe_save_pressed() -> void:
	if RunManager.has_method("wipe_global_save"):
		RunManager.wipe_global_save()
		_update_token_display()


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
		print("DEBUG: All menu tutorials have been reset!")


func _on_reset_trials_pressed() -> void:
	if RunManager.meta_data:
		RunManager.meta_data.completed_trials.clear()
		if RunManager.has_method("_save_global_data"):
			RunManager._save_global_data()
		print("DEBUG: All Dojo Trials progress has been reset!")

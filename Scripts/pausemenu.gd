extends CanvasLayer

const BLOCKED_SCENES: Array[String] = [
	"MainMenu",
	"GameOverScreen",
	"SplashScreen",
	"VsScreen",
	"LeagueVictoryScreen",
]


var _master_slider: HSlider = null
var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _slider_labels: Dictionary = {}
var _speed_btn: Button = null


func _ready() -> void:
	visible = false
	_build_quick_settings()


func _build_quick_settings() -> void:
	var vb: VBoxContainer = get_node_or_null("CenterContainer/VBoxContainer") as VBoxContainer
	if vb == null:
		return
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(320, 0)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "QuickSettingsPanel"
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	st.border_color = Color(0.0, 0.76, 0.90, 0.72)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", st)

	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	panel.add_child(inner)

	_master_slider = _add_volume_row(inner, "Master", "Master")
	_music_slider = _add_volume_row(inner, "Music", "Music")
	_sfx_slider = _add_volume_row(inner, "SFX", "SFX")

	_speed_btn = Button.new()
	_speed_btn.pressed.connect(_on_cycle_combat_speed)
	inner.add_child(_speed_btn)

	var ctrl_lbl: Label = Label.new()
	ctrl_lbl.text = "Keys: 1–8 Cards · I Inspect · Space Confirm · Esc Pause"
	ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_lbl.add_theme_font_size_override("font_size", 11)
	ctrl_lbl.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
	inner.add_child(ctrl_lbl)

	vb.add_child(panel)
	vb.move_child(panel, 1)
	_sync_quick_settings()


func _add_volume_row(parent: VBoxContainer, label_text: String, bus_name: String) -> HSlider:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(64, 0)
	lbl.add_theme_font_size_override("font_size", 14)
	hb.add_child(lbl)

	var sl: HSlider = HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.custom_minimum_size = Vector2(150, 24)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sl)

	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(38, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	hb.add_child(val_lbl)
	_slider_labels[bus_name] = val_lbl

	var cap_bus: String = bus_name
	sl.value_changed.connect(func(v: float) -> void:
		SettingsManager.update_volume(cap_bus, v)
		val_lbl.text = _format_volume_pct(v)
	)
	parent.add_child(hb)
	return sl


func _format_volume_pct(v: float) -> String:
	return "OFF" if v < 0.05 else "%d%%" % roundi(v * 100.0)


func _sync_quick_settings() -> void:
	if _master_slider:
		var m_val: float = SettingsManager.get_saved_volume("Master")
		_master_slider.set_value_no_signal(m_val)
		if _slider_labels.has("Master"):
			(_slider_labels["Master"] as Label).text = _format_volume_pct(m_val)
	if _music_slider:
		var mu_val: float = SettingsManager.get_saved_volume("Music")
		_music_slider.set_value_no_signal(mu_val)
		if _slider_labels.has("Music"):
			(_slider_labels["Music"] as Label).text = _format_volume_pct(mu_val)
	if _sfx_slider:
		var s_val: float = SettingsManager.get_saved_volume("SFX")
		_sfx_slider.set_value_no_signal(s_val)
		if _slider_labels.has("SFX"):
			(_slider_labels["SFX"] as Label).text = _format_volume_pct(s_val)
	if _speed_btn:
		_speed_btn.text = "COMBAT SPEED: %.1f×" % SettingsManager.get_combat_speed()


func _on_cycle_combat_speed() -> void:
	var cur: float = SettingsManager.get_combat_speed()
	var next_spd: float = SettingsManager.get_next_combat_speed(cur)
	SettingsManager.update_combat_speed(next_spd)
	AudioManager.play_sfx("ui_click")
	_sync_quick_settings()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if SceneLoader.overlay and SceneLoader.overlay.visible:
		return

	var current_scene: Node = get_tree().current_scene
	if current_scene == null:
		return

	if current_scene.name in BLOCKED_SCENES:
		return

	# Let CarouselHub dismiss its tutorial popup on Esc instead of opening PauseMenu
	if current_scene.has_method("is_tutorial_popup_visible") and bool(current_scene.call("is_tutorial_popup_visible")):
		return

	# Close in-combat Help Compendium overlay cleanly on Esc before opening PauseMenu
	if not visible:
		var help_layer: Node = current_scene.find_child("HelpCompendiumLayer", true, false)
		if help_layer != null:
			help_layer.queue_free()
			get_viewport().set_input_as_handled()
			return

	# Do not open PauseMenu over an active GameOverScreen overlay or paused TutorialLayer prompt
	if not visible and _has_blocking_overlay(current_scene):
		return

	_toggle_pause()
	get_viewport().set_input_as_handled()


func _has_blocking_overlay(root: Node) -> bool:
	var go_node: Node = root.find_child("GameOverScreen", true, false)
	if go_node is CanvasItem and (go_node as CanvasItem).visible:
		return true
	var tut_layer: Node = root.find_child("TutorialLayer", true, false)
	if tut_layer is CanvasLayer and (tut_layer as CanvasLayer).visible:
		return true
	return false


func _is_online_match() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0


func _toggle_pause() -> void:
	var new_state: bool = not visible
	visible = new_state
	if new_state:
		_sync_quick_settings()
		FocusHelper.grab_first_focusable(self)

	# Never freeze the SceneTree during an active online match
	if _is_online_match():
		get_tree().paused = false
	else:
		get_tree().paused = new_state


func _on_resume_pressed() -> void:
	_toggle_pause()


func _on_main_menu_pressed() -> void:
	visible = false
	get_tree().paused = false

	if multiplayer.has_multiplayer_peer():
		NetworkManager.cancel_connection()

	var was_sparring: bool = RunManager.is_sparring_test
	var saved_draft: Dictionary = RunManager.sparring_draft_data.duplicate(true) if was_sparring else {}
	TutorialManager.clear_active_tutorial()
	TrialManager.clear_active_trial()
	RunManager.clear_active_run_state()
	AudioManager.reset_audio_state()
	GlobalCinematics.reset_visuals()

	GameManager.bump_match_epoch()
	GameManager.next_match_p1_data = null
	GameManager.next_match_p2_data = null
	GameManager.p1_data = null
	GameManager.p2_data = null
	GameManager.editing_player_index = 1
	GameManager.p1_is_cpu = false
	GameManager.p2_is_custom = false

	if was_sparring:
		RunManager.sparring_draft_data = saved_draft
		SceneLoader.change_scene("res://Scenes/CustomFighterBuilder.tscn")
	else:
		SceneLoader.change_scene("res://Scenes/MainMenu.tscn")

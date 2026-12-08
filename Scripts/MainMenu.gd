extends Control

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

@onready var title_label: Control = $TitleLabel
@onready var start_button: BaseButton = $VBoxContainer/StartButton
@onready var quit_button: BaseButton = $VBoxContainer/QuitButton

# --- BACKGROUND VARS ---
@onready var layers: Array[TextureRect] = [$BackgroundContainer/Layer1, $BackgroundContainer/Layer2]
var bg_list: Array[Texture2D] = []
var current_layer_idx: int = 0
var active_bg_index: int = 0

@onready var bg_container: Control = $BackgroundContainer

# --- PARALLAX SETTINGS ---
var max_parallax: float = 20.0
var parallax_smoothness: float = 4.0
var base_bg_pos: Vector2 = Vector2.ZERO

var _menu_card: PanelContainer = null
var _subtitle_box: VBoxContainer = null
var _credits_layer: CanvasLayer = null


func _ready() -> void:
	# 1. SETUP CYBER-DOJO BACKDROP & FLANKING FIGHTERS
	_setup_cyber_backdrop()
	_setup_flanking_fighters()
	_setup_top_status_bar()
	_setup_title_subtitle()

	# 2. SETUP UI BUTTONS & ACTION CARD
	start_button.text = "PLAY  ·  ENTER HUB"
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	if OS.has_feature("web") and quit_button:
		quit_button.visible = false
	var btn_compendium: Control = find_child("CompendiumButton") as Control
	if btn_compendium != null:
		btn_compendium.visible = false

	_setup_center_action_card()
	_setup_quick_resume_controls()
	_setup_version_and_credits()

	AudioManager.play_music("menu_theme")

	# 3. RUN TITLE ANIMATION & BACKGROUND SLIDESHOW
	_play_crash_intro()
	_init_slideshow()

	await get_tree().process_frame
	if not is_inside_tree():
		return
	var screen_size: Vector2 = get_viewport_rect().size
	if bg_container:
		bg_container.pivot_offset = screen_size / 2.0
		bg_container.scale = Vector2(1.05, 1.05)
		base_bg_pos = bg_container.position


func _process(delta: float) -> void:
	if bg_container:
		var screen_size: Vector2 = get_viewport_rect().size
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		var center: Vector2 = screen_size / 2.0
		var offset_x: float = (mouse_pos.x - center.x) / maxf(1.0, center.x)
		var offset_y: float = (mouse_pos.y - center.y) / maxf(1.0, center.y)
		var mouse_offset: Vector2 = Vector2(offset_x, offset_y)
		var target_pos: Vector2 = base_bg_pos - (mouse_offset * max_parallax)
		bg_container.position = bg_container.position.lerp(target_pos, delta * parallax_smoothness)


func _setup_cyber_backdrop() -> void:
	var scrim: ColorRect = ColorRect.new()
	scrim.name = "CyberScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.022, 0.048, 0.72)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	if bg_container != null:
		move_child(scrim, bg_container.get_index() + 1)


func _setup_flanking_fighters() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var preset_paths: Array[String] = ResourceCatalog.list_paths("res://Data/Presets")
	var p1_data: CharacterData = null
	var p2_data: CharacterData = null
	if preset_paths.size() >= 2:
		preset_paths.shuffle()
		var pr1: PresetCharacter = load(preset_paths[0]) as PresetCharacter
		var pr2: PresetCharacter = load(preset_paths[1]) as PresetCharacter
		if pr1 != null:
			p1_data = ClassFactory.create_from_preset(pr1, false)
		if pr2 != null:
			p2_data = ClassFactory.create_from_preset(pr2, false)
	if p1_data == null:
		p1_data = ClassFactory.create_character(CharacterData.ClassType.HEAVY, "Bastion", false)
	if p2_data == null:
		p2_data = ClassFactory.create_character(CharacterData.ClassType.QUICK, "Volt", false)

	var left_sp: FighterSpritePreview = FighterSpritePreviewScript.new()
	left_sp.name = "LeftFlankFighter"
	left_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_sp.anchor_left = 0.03
	left_sp.anchor_right = 0.27
	left_sp.anchor_top = 0.24
	left_sp.anchor_bottom = 0.84
	left_sp.modulate = Color(0.88, 0.94, 1.0, 0.85)
	add_child(left_sp)
	if title_label != null:
		move_child(left_sp, title_label.get_index())
	left_sp.set_fighter(p1_data, false, &"idle")

	var right_sp: FighterSpritePreview = FighterSpritePreviewScript.new()
	right_sp.name = "RightFlankFighter"
	right_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_sp.anchor_left = 0.73
	right_sp.anchor_right = 0.97
	right_sp.anchor_top = 0.24
	right_sp.anchor_bottom = 0.84
	right_sp.modulate = Color(0.88, 0.94, 1.0, 0.85)
	add_child(right_sp)
	if title_label != null:
		move_child(right_sp, title_label.get_index())
	right_sp.set_fighter(p2_data, true, &"idle")


func _setup_top_status_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.name = "TopStatusBar"
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = -360.0
	bar.offset_top = 14.0
	bar.offset_right = 360.0
	bar.offset_bottom = 52.0
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_ALT, 14, 6))
	add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	bar.add_child(hb)

	var title_txt: String = "CHALLENGER"
	var tokens: int = 0
	if RunManager != null and RunManager.meta_data != null:
		if RunManager.meta_data.active_title != "":
			title_txt = RunManager.meta_data.active_title.to_upper()
		tokens = RunManager.meta_data.circuit_tokens

	var cc_store: Dictionary = CardCollectionStore.load_store()
	var total_cards: int = CardCollectionStore.get_all_actions().size()
	var owned_cards: int = total_cards if CardCollectionStore.is_dev_unlock_all_active() else (cc_store.get("owned_cards", []) as Array).size()
	var free_packs: int = int(cc_store.get("free_packs", 0))

	var t_lbl: Label = Label.new()
	t_lbl.text = "TITLE: %s" % title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	hb.add_child(t_lbl)

	var tok_lbl: Label = Label.new()
	tok_lbl.text = "TOKENS: %dT" % tokens
	tok_lbl.add_theme_font_size_override("font_size", 12)
	tok_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
	hb.add_child(tok_lbl)

	var col_lbl: Label = Label.new()
	col_lbl.text = "CARDS: %d/%d" % [owned_cards, total_cards]
	col_lbl.add_theme_font_size_override("font_size", 12)
	col_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	hb.add_child(col_lbl)

	if free_packs > 0:
		var pack_btn: Button = Button.new()
		pack_btn.name = "TopFreePacksBtn"
		pack_btn.text = "OPEN PACKS (%d!)" % free_packs
		pack_btn.custom_minimum_size = Vector2(138, 24)
		pack_btn.add_theme_font_size_override("font_size", 11)
		pack_btn.modulate = Color(1.0, 0.90, 0.45)
		pack_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			RunManager.return_to_carousel_slide = 5
			RunManager.return_to_subtab = "packs"
			SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		)
		hb.add_child(pack_btn)


func _setup_title_subtitle() -> void:
	_subtitle_box = VBoxContainer.new()
	_subtitle_box.name = "TitleSubtitleBox"
	_subtitle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_box.anchor_left = 0.5
	_subtitle_box.anchor_right = 0.5
	_subtitle_box.anchor_top = 0.5
	_subtitle_box.anchor_bottom = 0.5
	_subtitle_box.offset_left = -220.0
	_subtitle_box.offset_top = 44.0
	_subtitle_box.offset_right = 220.0
	_subtitle_box.offset_bottom = 76.0
	_subtitle_box.add_theme_constant_override("separation", 4)
	add_child(_subtitle_box)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "TACTICAL  CARD  FIGHTER"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	_subtitle_box.add_child(sub_lbl)

	var line: ColorRect = ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = UITheme.BORDER_CYAN
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_box.add_child(line)


func _setup_center_action_card() -> void:
	var vb: VBoxContainer = $VBoxContainer as VBoxContainer
	if vb == null:
		return

	_menu_card = PanelContainer.new()
	_menu_card.name = "MainMenuActionCard"
	_menu_card.anchor_left = 0.5
	_menu_card.anchor_right = 0.5
	_menu_card.anchor_top = 0.5
	_menu_card.anchor_bottom = 0.5
	_menu_card.offset_left = -180.0
	_menu_card.offset_top = 92.0
	_menu_card.offset_right = 180.0
	_menu_card.offset_bottom = 290.0
	_menu_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 16, 12))
	add_child(_menu_card)

	vb.reparent(_menu_card)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 7)

	if start_button is Button:
		var sb: Button = start_button as Button
		sb.custom_minimum_size = Vector2(0, 42)
		sb.add_theme_font_size_override("font_size", 18)
		sb.modulate = Color(0.75, 0.96, 1.0)

	var sec_row: HBoxContainer = HBoxContainer.new()
	sec_row.name = "QuickShortcutsRow"
	sec_row.add_theme_constant_override("separation", 8)
	vb.add_child(sec_row)
	if quit_button != null:
		vb.move_child(sec_row, quit_button.get_index())

	var quick_btn: Button = Button.new()
	quick_btn.text = "QUICK MATCH"
	quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_btn.custom_minimum_size = Vector2(0, 32)
	quick_btn.add_theme_font_size_override("font_size", 13)
	quick_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		RunManager.return_to_carousel_slide = 1
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	)
	sec_row.add_child(quick_btn)

	var set_btn: Button = Button.new()
	set_btn.text = "SETTINGS"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0, 32)
	set_btn.add_theme_font_size_override("font_size", 13)
	set_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		RunManager.return_to_carousel_slide = 7
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	)
	sec_row.add_child(set_btn)

	if quit_button is Button:
		var qb: Button = quit_button as Button
		qb.custom_minimum_size = Vector2(0, 30)
		qb.add_theme_font_size_override("font_size", 13)


func _init_slideshow() -> void:
	if GameManager.environment_backgrounds.size() > 0:
		bg_list.assign(GameManager.environment_backgrounds.values())
		bg_list.shuffle()
		layers[0].texture = bg_list[0]
		_animate_pan_zoom(layers[0])
		get_tree().create_timer(7.0).timeout.connect(_cycle_background)


func _cycle_background() -> void:
	if not is_inside_tree() or bg_list.is_empty():
		return
	active_bg_index = (active_bg_index + 1) % bg_list.size()
	var next_texture: Texture2D = bg_list[active_bg_index]
	var front_layer: TextureRect = layers[1 - current_layer_idx]
	var back_layer: TextureRect = layers[current_layer_idx]

	front_layer.texture = next_texture
	front_layer.modulate.a = 0.0
	front_layer.show()
	_animate_pan_zoom(front_layer)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(front_layer, "modulate:a", 1.0, 1.5)
	tween.tween_property(back_layer, "modulate:a", 0.0, 1.5)
	current_layer_idx = 1 - current_layer_idx
	tween.chain().tween_callback(func() -> void:
		if is_inside_tree():
			get_tree().create_timer(5.0).timeout.connect(_cycle_background)
	)


func _animate_pan_zoom(layer: TextureRect) -> void:
	layer.pivot_offset = layer.size / 2
	layer.scale = Vector2(1.05, 1.05)
	layer.rotation_degrees = 0
	var target_scale: Vector2 = Vector2(1.15, 1.15)
	var target_rot: float = randf_range(-2.0, 2.0)
	var pan_x: float = randf_range(-20.0, 20.0)
	var pan_y: float = randf_range(-20.0, 20.0)
	var start_pos: Vector2 = layer.position

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(layer, "scale", target_scale, 9.0)
	tween.tween_property(layer, "rotation_degrees", target_rot, 9.0)
	tween.tween_property(layer, "position", start_pos + Vector2(pan_x, pan_y), 90.0)


func _play_crash_intro() -> void:
	var reduce_motion: bool = SettingsManager != null and SettingsManager.is_reduce_motion()
	var reveal_target: Control = _menu_card if _menu_card != null else ($VBoxContainer as Control)

	if reduce_motion:
		title_label.modulate.a = 0.0
		if _subtitle_box != null:
			_subtitle_box.modulate.a = 0.0
		if reveal_target != null:
			reveal_target.modulate.a = 0.0
		var rtw: Tween = create_tween()
		rtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		rtw.set_parallel(true)
		rtw.tween_property(title_label, "modulate:a", 1.0, 0.25)
		if _subtitle_box != null:
			rtw.tween_property(_subtitle_box, "modulate:a", 1.0, 0.25)
		if reveal_target != null:
			rtw.tween_property(reveal_target, "modulate:a", 1.0, 0.25)
		rtw.chain().tween_callback(func() -> void:
			if is_instance_valid(start_button):
				start_button.grab_focus()
		)
		return

	var final_pos: Vector2 = title_label.position
	var start_pos: Vector2 = final_pos - Vector2(0, 800)

	title_label.position = start_pos
	title_label.modulate.a = 0.0
	title_label.scale = Vector2(3.0, 3.0)
	if _subtitle_box != null:
		_subtitle_box.modulate.a = 0.0
	if reveal_target != null:
		reveal_target.modulate.a = 0.0

	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.set_parallel(true)
	tween.tween_property(title_label, "position", final_pos, 0.35)
	tween.tween_property(title_label, "scale", Vector2(1.0, 1.0), 0.35)
	tween.tween_property(title_label, "modulate:a", 1.0, 0.1)

	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		AudioManager.play_sfx("hit_heavy")
		_shake_screen(22.0, 0.45)
		_trigger_camera_flash()
		_trigger_dust_slam()
	)
	tween.set_parallel(true)
	if _subtitle_box != null:
		tween.tween_property(_subtitle_box, "modulate:a", 1.0, 0.35)
	if reveal_target != null:
		tween.tween_property(reveal_target, "modulate:a", 1.0, 0.45)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(start_button):
			start_button.grab_focus()
	)


func _setup_quick_resume_controls() -> void:
	var vb: VBoxContainer = (_menu_card.get_node_or_null("VBoxContainer") if _menu_card != null else get_node_or_null("VBoxContainer")) as VBoxContainer
	if vb == null:
		return

	var saves: Array[String] = RunSaveManager.get_save_files()
	if not saves.is_empty():
		var latest_file: String = saves[0]
		var latest_ts: String = ""
		var latest_label: String = latest_file.get_basename()
		for sf: String in saves:
			var sd: RunSaveData = RunSaveManager.load_run_data(sf)
			if sd != null and sd.timestamp >= latest_ts:
				latest_ts = sd.timestamp
				latest_file = sf
				latest_label = sd.run_name if sd.run_name != "" else sf.get_basename()

		var resume_btn: Button = Button.new()
		resume_btn.name = "QuickResumeBtn"
		resume_btn.text = "RESUME: " + latest_label.to_upper()
		resume_btn.custom_minimum_size = Vector2(0, 32)
		resume_btn.add_theme_font_size_override("font_size", 13)
		var cap_file: String = latest_file
		resume_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			RunManager.load_run(cap_file)
		)
		vb.add_child(resume_btn)
		vb.move_child(resume_btn, start_button.get_index() + 1)
	else:
		var gstore: Dictionary = GauntletStore.load_store()
		var grun: Dictionary = gstore.get("active_run", {})
		if not grun.is_empty():
			var bout_num: int = int(grun.get("streak", 0)) + 1
			var resume_g: Button = Button.new()
			resume_g.name = "QuickResumeBtn"
			resume_g.text = "RESUME GAUNTLET (BOUT %d)" % bout_num
			resume_g.custom_minimum_size = Vector2(0, 32)
			resume_g.add_theme_font_size_override("font_size", 13)
			resume_g.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm")
				RunManager.return_to_carousel_slide = 3
				RunManager.return_to_subtab = "gauntlet"
				SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
			)
			vb.add_child(resume_g)
			vb.move_child(resume_g, start_button.get_index() + 1)

	# Daily Challenge pill cleanly anchored bottom-left (no overlap with bottom-right Version/Credits)
	var dstore: Dictionary = DailyChallengeStore.load_store()
	var dcfg: Dictionary = DailyChallengeStore.get_daily_config()
	var date_key: String = str(dcfg.get("date", ""))
	var cleared_today: bool = date_key in (dstore.get("completed_dates", []) as Array)
	var daily_btn: Button = Button.new()
	daily_btn.name = "DailyQuickBtn"
	daily_btn.text = "DAILY CHALLENGE: %s" % ("CLEARED ✓" if cleared_today else "OPEN (+%dT)" % DailyChallengeStore.FIRST_CLEAR_TOKENS)
	daily_btn.anchor_left = 0.0
	daily_btn.anchor_right = 0.0
	daily_btn.anchor_top = 1.0
	daily_btn.anchor_bottom = 1.0
	daily_btn.offset_left = 18.0
	daily_btn.offset_top = -48.0
	daily_btn.offset_right = 290.0
	daily_btn.offset_bottom = -14.0
	daily_btn.add_theme_font_size_override("font_size", 12)
	daily_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		RunManager.return_to_carousel_slide = 3
		RunManager.return_to_subtab = "daily"
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	)
	add_child(daily_btn)


func _trigger_camera_flash() -> void:
	var flash: ColorRect = ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var f_tween: Tween = create_tween()
	f_tween.tween_property(flash, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	f_tween.tween_callback(flash.queue_free)


func _shake_screen(intensity: float, duration: float) -> void:
	var original_pos: Vector2 = self.position
	var shake_tween: Tween = create_tween()
	shake_tween.tween_method(func(val: float) -> void:
		var offset: Vector2 = Vector2(randf_range(-val, val), randf_range(-val, val))
		self.position = original_pos + offset
	, intensity, 0.0, duration)


func _trigger_dust_slam() -> void:
	var particles: CPUParticles2D = CPUParticles2D.new()
	add_child(particles)
	particles.position = title_label.position + Vector2(title_label.size.x / 2, title_label.size.y * 0.8)
	particles.amount = 30
	particles.explosiveness = 1.0
	particles.one_shot = true
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 200.0
	particles.initial_velocity_max = 400.0
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 8.0
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.4, 0.9, 1.0, 0.6))
	grad.set_color(1, Color(0.4, 0.9, 1.0, 0.0))
	particles.color_ramp = grad
	particles.emitting = true
	var p_tw: Tween = particles.create_tween()
	p_tw.tween_interval(1.0)
	p_tw.tween_callback(particles.queue_free)


func _on_start_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if not RunManager.meta_data:
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		return
	if not RunManager.meta_data.seen_menu_tutorials.has("intro_begin"):
		RunManager.meta_data.seen_menu_tutorials["intro_begin"] = true
		RunManager._save_global_data()
		TutorialManager.setup_and_start_tutorial("begin")
	else:
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_compendium_pressed() -> void:
	SceneLoader.change_scene("res://Scenes/compendium.tscn")


func _setup_version_and_credits() -> void:
	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.name = "VersionCreditsBar"
	hb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hb.offset_left = -260.0
	hb.offset_top = -44.0
	hb.offset_right = -18.0
	hb.offset_bottom = -14.0
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 10)
	add_child(hb)

	var credits_btn: Button = Button.new()
	credits_btn.name = "CreditsButton"
	credits_btn.text = "CREDITS"
	credits_btn.custom_minimum_size = Vector2(82, 26)
	credits_btn.add_theme_font_size_override("font_size", 11)
	credits_btn.pressed.connect(_open_credits_popup)
	hb.add_child(credits_btn)

	var ver_lbl: Label = Label.new()
	ver_lbl.name = "VersionLabel"
	ver_lbl.text = "v" + ver
	ver_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	hb.add_child(ver_lbl)


func _open_credits_popup() -> void:
	AudioManager.play_sfx("ui_click")
	if _credits_layer != null:
		_credits_layer.visible = true
		return
	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "MainMenuCreditsLayer"
	layer.layer = 120
	add_child(layer)
	_credits_layer = layer

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 18, 14))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr: Label = Label.new()
	hdr.text = "CLASH v%s — CREDITS & LICENSES" % ver
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	vb.add_child(hdr)

	var body: Label = Label.new()
	body.text = (
		"CLASH — Tactical Card Fighter\n\n"
		+ "Engine: Godot Engine 4.7 (MIT License — godotengine.org)\n"
		+ "Music & Audio Integration: Ovani Audio HipHop Vol. 3 & OvaniPlugin\n\n"
		+ "Controls: Mouse/Touch · Keys 1–8 (Cards) · Tab/I (Inspect) · Esc (Pause)"
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	vb.add_child(body)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		layer.visible = false
	)
	vb.add_child(close_btn)

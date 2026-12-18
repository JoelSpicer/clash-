extends Node
class_name BattleBannerOverlays

var _effects_ctrl: Node
var _host_layer: CanvasLayer
var _outcome_banner: PanelContainer = null
var _outcome_headline: Label = null
var _outcome_detail: Label = null
var _outcome_tween: Tween = null
var _super_banner: PanelContainer = null
var _super_tween: Tween = null
var finisher_triggered: bool = false


func setup(effects_ctrl: Node, host_layer: CanvasLayer) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_effects_ctrl = effects_ctrl
	_host_layer = host_layer
	create_outcome_banner()


func create_outcome_banner() -> void:
	if _host_layer == null:
		return
	_outcome_banner = PanelContainer.new()
	_outcome_banner.name = "ClashOutcomeBanner"
	_outcome_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_banner.visible = false
	_outcome_banner.z_index = 60

	_outcome_banner.anchor_left = 0.5
	_outcome_banner.anchor_right = 0.5
	_outcome_banner.anchor_top = 0.0
	_outcome_banner.anchor_bottom = 0.0
	_outcome_banner.offset_left = -220.0
	_outcome_banner.offset_right = 220.0
	_outcome_banner.offset_top = 86.0
	_outcome_banner.offset_bottom = 138.0

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UITheme.BG_PANEL
	style.border_color = UITheme.BORDER_CYAN
	style.border_width_left = 4
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.set_corner_radius_all(4)
	style.shadow_color = UITheme.SHADOW_GLOW
	style.shadow_size = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_outcome_banner.add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	_outcome_banner.add_child(vbox)

	_outcome_headline = Label.new()
	_outcome_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome_headline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_headline.add_theme_font_size_override("font_size", 21)
	_outcome_headline.add_theme_color_override("font_outline_color", Color.BLACK)
	_outcome_headline.add_theme_constant_override("outline_size", 4)
	vbox.add_child(_outcome_headline)

	_outcome_detail = Label.new()
	_outcome_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_detail.add_theme_font_size_override("font_size", 13)
	_outcome_detail.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	_outcome_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vbox.add_child(_outcome_detail)

	_host_layer.add_child(_outcome_banner)


func show_clash_outcome_banner(headline: String, detail: String, accent: Color) -> void:
	if _outcome_banner == null or DisplayServer.get_name() == "headless":
		return
	if _outcome_tween != null and _outcome_tween.is_valid():
		_outcome_tween.kill()

	var resolved_accent: Color = accent if accent.a > 0.01 else UITheme.ACCENT_CYAN
	var style: StyleBoxFlat = _outcome_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.bg_color = UITheme.BG_PANEL
		style.border_color = resolved_accent
		style.shadow_color = Color(resolved_accent.r, resolved_accent.g, resolved_accent.b, 0.24)
		style.shadow_size = 8

	_outcome_headline.text = headline
	_outcome_headline.add_theme_color_override("font_color", resolved_accent.lerp(UITheme.TEXT_PRIMARY, 0.35))
	_outcome_detail.text = detail
	_outcome_detail.visible = detail != ""

	_outcome_banner.visible = true
	_outcome_banner.modulate.a = 0.0
	_outcome_banner.pivot_offset = _outcome_banner.size / 2.0
	_outcome_banner.scale = Vector2(0.86, 0.86)

	_outcome_tween = create_tween()
	_outcome_tween.set_parallel(true)
	_outcome_tween.tween_property(_outcome_banner, "modulate:a", 1.0, 0.14).set_ease(Tween.EASE_OUT)
	_outcome_tween.tween_property(_outcome_banner, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_outcome_tween.chain().tween_interval(1.65)
	_outcome_tween.chain().tween_property(_outcome_banner, "modulate:a", 0.0, 0.32).set_ease(Tween.EASE_IN)
	_outcome_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(_outcome_banner):
			_outcome_banner.visible = false
	)


func hide_clash_outcome_banner() -> void:
	if _outcome_tween != null and _outcome_tween.is_valid():
		_outcome_tween.kill()
	if is_instance_valid(_outcome_banner):
		_outcome_banner.visible = false


func play_super_cut_in(player_id: int, fighter_name: String, super_name: String, accent_color: Color) -> void:
	if _host_layer == null or DisplayServer.get_name() == "headless":
		return
	if _super_banner != null and is_instance_valid(_super_banner):
		_super_banner.queue_free()
	if _super_tween != null and _super_tween.is_valid():
		_super_tween.kill()

	var vp: Vector2 = _host_layer.get_viewport().get_visible_rect().size
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "SuperCutInBanner"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 75
	panel.position = Vector2(-vp.x if player_id == 1 else vp.x, vp.y * 0.36)
	panel.size = Vector2(vp.x, 86.0)

	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.04, 0.06, 0.92)
	st.border_color = accent_color
	st.border_width_top = 4
	st.border_width_bottom = 4
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", st)
	_host_layer.add_child(panel)
	_super_banner = panel

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var tag: Label = Label.new()
	tag.text = "★ SUPER ART — %s ★" % fighter_name.to_upper()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", accent_color)
	vb.add_child(tag)

	var title: Label = Label.new()
	title.text = super_name.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 6)
	vb.add_child(title)

	_effects_ctrl.call("play_speed_lines", 0.55, 0.55)
	_effects_ctrl.call("apply_camera_impact", 0.06, 10.0)

	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var tw: Tween = create_tween()
	_super_tween = tw
	tw.tween_property(panel, "position:x", 0.0, 0.14 / maxf(0.5, spd)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.32 / maxf(0.5, spd))
	tw.tween_property(panel, "position:x", vp.x if player_id == 1 else -vp.x, 0.16 / maxf(0.5, spd)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free()
	)


func play_combo_badge(player_id: int, streak: int, is_perfect_read: bool = false) -> void:
	if _host_layer == null or DisplayServer.get_name() == "headless":
		return
	if streak < 2 and not is_perfect_read:
		return
	var vp: Vector2 = _host_layer.get_viewport().get_visible_rect().size
	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 62
	var accent: Color = Color(1.0, 0.85, 0.28) if is_perfect_read else (Color(0.45, 0.90, 1.0) if player_id == 1 else Color(1.0, 0.48, 0.40))
	lbl.text = "★ PERFECT READ! ★" if is_perfect_read else ("%d HIT COMBO!" % streak)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if player_id == 1 else HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 24 if is_perfect_read else 22)
	lbl.add_theme_color_override("font_color", accent)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.position = Vector2(36.0, vp.y * 0.25) if player_id == 1 else Vector2(vp.x - 276.0, vp.y * 0.25)
	lbl.size = Vector2(240.0, 38.0)
	_host_layer.add_child(lbl)

	lbl.pivot_offset = lbl.size * 0.5
	lbl.scale = Vector2(0.7, 0.7) if (SettingsManager == null or not SettingsManager.is_reduce_motion()) else Vector2.ONE
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - 18.0, 0.85).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(lbl.queue_free)


func play_match_intro_banner(env_name: String) -> void:
	if DisplayServer.get_name() == "headless" or _host_layer == null:
		return
	var band: PanelContainer = PanelContainer.new()
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.5
	band.anchor_bottom = 0.5
	band.offset_top = -54.0
	band.offset_bottom = 54.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.z_index = 90
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.04, 0.04, 0.94)
	st.border_color = Color.WHITE
	st.border_width_top = 3
	st.border_width_bottom = 3
	band.add_theme_stylebox_override("panel", st)
	_host_layer.add_child(band)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(vb)

	var sub: Label = Label.new()
	sub.text = "— %s —" % env_name.to_upper()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	vb.add_child(sub)

	var main_lbl: Label = Label.new()
	main_lbl.text = "CLASH!"
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.add_theme_font_size_override("font_size", 58)
	main_lbl.add_theme_color_override("font_color", Color.WHITE)
	main_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	main_lbl.add_theme_constant_override("outline_size", 8)
	vb.add_child(main_lbl)

	band.modulate.a = 0.0
	band.scale = Vector2(1.0, 0.2)
	band.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 54.0)
	AudioManager.play_sfx("game_start")

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(band, "modulate:a", 1.0, 0.14)
	tw.tween_property(band, "scale:y", 1.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(0.55)
	tw.set_parallel(true)
	tw.tween_property(band, "modulate:a", 0.0, 0.22)
	tw.tween_property(band, "scale:y", 0.1, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(band.queue_free)


func play_super_cutin(player_id: int, super_name: String, fighter: CharacterData) -> void:
	if DisplayServer.get_name() == "headless" or _host_layer == null:
		return
	var is_right: bool = (player_id == 2)
	var strip: PanelContainer = PanelContainer.new()
	strip.anchor_left = 0.0
	strip.anchor_right = 1.0
	strip.anchor_top = 0.5
	strip.anchor_bottom = 0.5
	strip.offset_top = -76.0
	strip.offset_bottom = 76.0
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.z_index = 95
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.05, 0.05, 0.96)
	st.border_color = Color.WHITE
	st.border_width_top = 4
	st.border_width_bottom = 4
	st.content_margin_left = 36
	st.content_margin_right = 36
	strip.add_theme_stylebox_override("panel", st)
	_host_layer.add_child(strip)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 24)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(hb)

	var port: TextureRect = TextureRect.new()
	port.custom_minimum_size = Vector2(128, 128)
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port.flip_h = is_right
	if fighter and fighter.portrait:
		port.texture = fighter.portrait

	var text_vb: VBoxContainer = VBoxContainer.new()
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var tag: Label = Label.new()
	tag.text = "ULTIMATE ART  ·  %s" % ((fighter.character_name if fighter else "FIGHTER").to_upper())
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_right else HORIZONTAL_ALIGNMENT_LEFT
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	text_vb.add_child(tag)

	var title: Label = Label.new()
	title.text = super_name.to_upper() + "!!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_right else HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	text_vb.add_child(title)

	if is_right:
		hb.add_child(text_vb)
		hb.add_child(port)
	else:
		hb.add_child(port)
		hb.add_child(text_vb)

	var vw: float = get_viewport().get_visible_rect().size.x
	strip.position.x = vw if is_right else -vw
	AudioManager.play_sfx("hit_heavy", 0.04)
	_effects_ctrl.call("apply_camera_impact", 0.12, 18.0)
	_effects_ctrl.call("play_speed_lines", 0.55, 0.55)

	var tw: Tween = create_tween()
	tw.tween_property(strip, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(strip, "position:x", -vw if is_right else vw, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(strip.queue_free)
	await tw.finished


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func play_finisher_sequence(ko_text: String = "K.O.!") -> void:
	if finisher_triggered:
		return
	finisher_triggered = true

	if DisplayServer.get_name() != "headless" and (SettingsManager == null or not SettingsManager.is_reduce_motion()):
		Engine.time_scale = 0.28
		await get_tree().create_timer(0.24, true, false, true).timeout
		Engine.time_scale = 1.0
		if not is_inside_tree():
			return

	HitStopManager.stop_frame(1.5)
	_effects_ctrl.set("zoom_strength", 0.45)
	_effects_ctrl.set("shake_strength", 0.0)

	if GlobalCinematics:
		GlobalCinematics.apply_finisher_effect()

	if DisplayServer.get_name() != "headless" and _host_layer != null:
		var ko_band: PanelContainer = PanelContainer.new()
		ko_band.anchor_left = 0.0
		ko_band.anchor_right = 1.0
		ko_band.anchor_top = 0.5
		ko_band.anchor_bottom = 0.5
		ko_band.offset_top = -56.0
		ko_band.offset_bottom = 56.0
		ko_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ko_band.z_index = 100
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.04, 0.04, 0.04, 0.94)
		st.border_color = Color.WHITE
		st.border_width_top = 4
		st.border_width_bottom = 4
		ko_band.add_theme_stylebox_override("panel", st)
		_host_layer.add_child(ko_band)

		var lbl: Label = Label.new()
		lbl.text = ko_text
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 74)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl.add_theme_constant_override("outline_size", 10)
		ko_band.add_child(lbl)

		ko_band.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 56.0)
		ko_band.scale = Vector2(2.2, 2.2)
		var tw: Tween = create_tween()
		tw.tween_property(ko_band, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.3)
		tw.tween_property(ko_band, "modulate:a", 0.0, 0.35)
		tw.tween_callback(ko_band.queue_free)


func reset_finisher_state() -> void:
	Engine.time_scale = 1.0
	finisher_triggered = false
	if GlobalCinematics:
		GlobalCinematics.reset_visuals()

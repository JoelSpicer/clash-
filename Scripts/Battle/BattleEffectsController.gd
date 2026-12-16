extends Node
class_name BattleEffectsController

const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")

var host_layer: CanvasLayer
var background: TextureRect
var clash_layer: Control
var left_card_display: Control
var right_card_display: Control
var p1_hud: Control
var p2_hud: Control
var momentum_tracker: Control
var p1_bark_label: PanelContainer
var p2_bark_label: PanelContainer
var floating_text_scene: PackedScene

var camera: Camera2D
var shake_strength: float = 0.0
var shake_decay: float = 5.0
var zoom_strength: float = 0.0
var zoom_decay: float = 5.0
var max_parallax: float = 15.0
var parallax_smoothness: float = 4.0
var base_bg_pos: Vector2 = Vector2.ZERO
var finisher_triggered: bool = false
var _momentum_base_x: float = 0.0
var _momentum_base_captured: bool = false
var _wall_crush_tween: Tween = null
var _p1_bark_tween: Tween = null
var _p2_bark_tween: Tween = null
var _outcome_banner: PanelContainer = null
var _outcome_headline: Label = null
var _outcome_detail: Label = null
var _outcome_tween: Tween = null
var _speed_lines_node: Control = null
var _speed_lines_tween: Tween = null
var _clutch_vignette: Control = null
var _clutch_active: bool = false
var _clutch_phase: float = 0.0
var _super_banner: PanelContainer = null
var _super_tween: Tween = null


class _ClutchVignetteOverlay extends Control:
	var intensity: float = 0.0

	func _draw() -> void:
		if intensity <= 0.005:
			return
		var sz: Vector2 = size
		var bands: int = 5
		for i: int in range(bands):
			var thickness: float = 10.0 + float(i) * 14.0
			var a: float = intensity * (1.0 - float(i) / float(bands)) * 0.28
			var col: Color = Color(0.95, 0.08, 0.12, a)
			draw_rect(Rect2(0.0, 0.0, sz.x, thickness), col, true)
			draw_rect(Rect2(0.0, sz.y - thickness, sz.x, thickness), col, true)
			draw_rect(Rect2(0.0, 0.0, thickness, sz.y), col, true)
			draw_rect(Rect2(sz.x - thickness, 0.0, thickness, sz.y), col, true)


class _SpeedLinesOverlay extends Control:
	var line_alpha: float = 0.0

	func _draw() -> void:
		if line_alpha <= 0.01:
			return
		var sz: Vector2 = size
		var center: Vector2 = sz * 0.5
		var outer_r: float = sz.length() * 0.62
		var inner_r: float = minf(sz.x, sz.y) * 0.34
		var count: int = 36
		var col: Color = Color(1.0, 1.0, 1.0, line_alpha)
		for i: int in range(count):
			var angle: float = (TAU * float(i) / float(count)) + (0.04 if i % 2 == 0 else -0.02)
			var dir: Vector2 = Vector2(cos(angle), sin(angle))
			var p_in: Vector2 = center + dir * (inner_r + float((i * 19) % 48))
			var p_out: Vector2 = center + dir * outer_r
			draw_line(p_in, p_out, col, 2.2 if i % 3 == 0 else 1.2)


func setup(
	p_host: CanvasLayer,
	p_background: TextureRect,
	p_clash_layer: Control,
	p_left_card: Control,
	p_right_card: Control,
	p_p1_hud: Control,
	p_p2_hud: Control,
	p_momentum_tracker: Control,
	p_p1_bark: PanelContainer,
	p_p2_bark: PanelContainer,
	p_floating_text_scene: PackedScene
) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	host_layer = p_host
	background = p_background
	clash_layer = p_clash_layer
	left_card_display = p_left_card
	right_card_display = p_right_card
	p1_hud = p_p1_hud
	p2_hud = p_p2_hud
	momentum_tracker = p_momentum_tracker
	p1_bark_label = p_p1_bark
	p2_bark_label = p_p2_bark
	floating_text_scene = p_floating_text_scene

	if GlobalCinematics:
		GlobalCinematics.reset_visuals()

	# Hardware Camera2D for CanvasLayer zoom & shake
	camera = Camera2D.new()
	camera.position = host_layer.get_viewport().get_visible_rect().size / 2.0
	host_layer.add_child(camera)
	host_layer.follow_viewport_enabled = true

	if clash_layer:
		clash_layer.visible = false

	_create_outcome_banner()
	_create_speed_lines()
	_create_clutch_vignette()


func _create_clutch_vignette() -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	var cv: _ClutchVignetteOverlay = _ClutchVignetteOverlay.new()
	cv.name = "ClutchVignetteOverlay"
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.z_index = 42
	cv.visible = false
	host_layer.add_child(cv)
	_clutch_vignette = cv


func update_clutch_state(p1_hp: int, p2_hp: int) -> void:
	var low_hp: bool = (p1_hp > 0 and p1_hp <= 2) or (p2_hp > 0 and p2_hp <= 2)
	_clutch_active = low_hp
	if _clutch_vignette != null and is_instance_valid(_clutch_vignette):
		_clutch_vignette.visible = low_hp
		if not low_hp:
			(_clutch_vignette as _ClutchVignetteOverlay).intensity = 0.0
			_clutch_vignette.queue_redraw()
	if AudioManager != null and AudioManager.has_method("set_danger_mode"):
		AudioManager.set_danger_mode(low_hp)


func play_super_cut_in(player_id: int, fighter_name: String, super_name: String, accent_color: Color) -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	if _super_banner != null and is_instance_valid(_super_banner):
		_super_banner.queue_free()
	if _super_tween != null and _super_tween.is_valid():
		_super_tween.kill()

	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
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
	host_layer.add_child(panel)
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

	play_speed_lines(0.55, 0.55)
	apply_camera_impact(0.06, 10.0)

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
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	if streak < 2 and not is_perfect_read:
		return
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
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
	host_layer.add_child(lbl)

	lbl.pivot_offset = lbl.size * 0.5
	lbl.scale = Vector2(0.7, 0.7) if (SettingsManager == null or not SettingsManager.is_reduce_motion()) else Vector2.ONE
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - 18.0, 0.85).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(lbl.queue_free)


func _create_speed_lines() -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	var overlay: _SpeedLinesOverlay = _SpeedLinesOverlay.new()
	overlay.name = "SpeedLinesOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 45
	overlay.visible = false
	host_layer.add_child(overlay)
	_speed_lines_node = overlay


func play_speed_lines(duration: float = 0.36, peak_alpha: float = 0.42) -> void:
	if _speed_lines_node == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	var ov: _SpeedLinesOverlay = _speed_lines_node as _SpeedLinesOverlay
	if ov == null:
		return
	if _speed_lines_tween != null and _speed_lines_tween.is_valid():
		_speed_lines_tween.kill()
	ov.visible = true
	ov.line_alpha = clampf(peak_alpha, 0.05, 0.85)
	ov.queue_redraw()
	_speed_lines_tween = create_tween()
	_speed_lines_tween.tween_method(func(a: float) -> void:
		if is_instance_valid(ov):
			ov.line_alpha = a
			ov.queue_redraw()
	, ov.line_alpha, 0.0, maxf(0.12, duration)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_speed_lines_tween.tween_callback(func() -> void:
		if is_instance_valid(ov):
			ov.visible = false
	)


func _create_outcome_banner() -> void:
	if host_layer == null:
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

	host_layer.add_child(_outcome_banner)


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


func _process(delta: float) -> void:
	var is_frozen: bool = (finisher_triggered and get_tree().paused)

	if _clutch_active and _clutch_vignette != null and is_instance_valid(_clutch_vignette):
		_clutch_phase += delta * 4.2
		(_clutch_vignette as _ClutchVignetteOverlay).intensity = 0.52 + 0.48 * sin(_clutch_phase)
		_clutch_vignette.queue_redraw()

	if not is_frozen:
		if shake_strength > 0.0:
			shake_strength = lerpf(shake_strength, 0.0, shake_decay * delta)
			if shake_strength < 0.1:
				shake_strength = 0.0

		if zoom_strength > 0.0:
			zoom_strength = lerpf(zoom_strength, 0.0, zoom_decay * delta)
			if zoom_strength < 0.001:
				zoom_strength = 0.0

	if camera:
		var current_zoom: float = 1.0 + zoom_strength
		camera.zoom = Vector2(current_zoom, current_zoom)
		if shake_strength > 0.0:
			camera.offset = Vector2(
				randf_range(-shake_strength, shake_strength),
				randf_range(-shake_strength, shake_strength)
			)
		else:
			camera.offset = Vector2.ZERO

	if background and not is_frozen:
		var screen_size: Vector2 = get_viewport().get_visible_rect().size
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		var center: Vector2 = screen_size / 2.0
		if center.x > 0.0 and center.y > 0.0:
			var mouse_offset: Vector2 = Vector2(
				(mouse_pos.x - center.x) / center.x,
				(mouse_pos.y - center.y) / center.y
			)
			var target_pos: Vector2 = base_bg_pos - (mouse_offset * max_parallax)
			background.position = background.position.lerp(target_pos, delta * parallax_smoothness)


func update_background() -> void:
	if not background:
		return
	var env_name: String = GameManager.current_environment_name
	if GameManager.environment_backgrounds.has(env_name):
		background.texture = GameManager.environment_backgrounds[env_name]
	else:
		DebugLog.log("Warning: No art found for '" + env_name + "'. Using default.")


func init_background_parallax() -> void:
	if not background:
		return
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	background.pivot_offset = screen_size / 2.0
	background.scale = Vector2(1.05, 1.05)
	base_bg_pos = background.position


func apply_camera_impact(zoom_amount: float, shake_amount: float) -> void:
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	zoom_strength = maxf(zoom_strength, zoom_amount)
	shake_strength = maxf(shake_strength, shake_amount)


func play_match_intro_banner(env_name: String) -> void:
	if DisplayServer.get_name() == "headless" or host_layer == null:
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
	host_layer.add_child(band)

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
	if DisplayServer.get_name() == "headless" or host_layer == null:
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
	host_layer.add_child(strip)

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
	apply_camera_impact(0.12, 18.0)
	play_speed_lines(0.55, 0.55)

	var tw: Tween = create_tween()
	tw.tween_property(strip, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(strip, "position:x", -vw if is_right else vw, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(strip.queue_free)
	await tw.finished


func play_finisher_sequence(ko_text: String = "K.O.!") -> void:
	if finisher_triggered:
		return
	finisher_triggered = true

	HitStopManager.stop_frame(1.5)
	zoom_strength = 0.45
	shake_strength = 0.0

	if GlobalCinematics:
		GlobalCinematics.apply_finisher_effect()

	if DisplayServer.get_name() != "headless" and host_layer != null:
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
		host_layer.add_child(ko_band)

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
	finisher_triggered = false
	if GlobalCinematics:
		GlobalCinematics.reset_visuals()


func _slam_card_to_flank(
	card_display: Control,
	card: ActionData,
	start_x: float,
	target_x: float,
	card_y: float,
	start_rot: float,
	target_rot: float,
	dur: float,
	sfx_pitch: float
) -> Tween:
	if card_display == null or card == null:
		if card_display != null:
			card_display.visible = false
		return null
	card_display.call("set_card_data", card)
	card_display.visible = true
	card_display.position = Vector2(start_x, card_y)
	card_display.scale = Vector2(0.86, 0.86)
	card_display.rotation_degrees = start_rot
	AudioManager.play_sfx("ui_click", 0.04, sfx_pitch)

	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_display, "position:x", target_x, dur)
	tw.tween_property(card_display, "scale", Vector2(0.96, 0.96), dur)
	tw.tween_property(card_display, "rotation_degrees", target_rot, dur)
	return tw


func play_clash_animation(p1_card: ActionData, p2_card: ActionData, choreography: Dictionary = {}, _choreo_duration: float = 0.0) -> void:
	var is_sequenced: bool = not choreography.is_empty()
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var dt_scale: float = 1.0 / maxf(0.5, spd)

	var card_size: Vector2 = Vector2(180, 250)
	left_card_display.custom_minimum_size = card_size
	right_card_display.custom_minimum_size = card_size
	left_card_display.size = card_size
	right_card_display.size = card_size
	left_card_display.pivot_offset = card_size / 2.0
	right_card_display.pivot_offset = card_size / 2.0

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var card_y: float = clampf(vp.y * 0.21, 124.0, 175.0)
	var left_flank_x: float = 22.0
	var right_flank_x: float = vp.x - card_size.x - 22.0
	var left_start_x: float = -card_size.x - 40.0
	var right_start_x: float = vp.x + 40.0

	var vs_icon: Control = clash_layer.get_node_or_null("ClashIcon") as Control
	if vs_icon != null:
		vs_icon.visible = false

	if not is_sequenced:
		# Legacy fallback when choreography payload is unavailable
		if p1_card != null and p1_card.is_super:
			await play_super_cutin(1, p1_card.display_name, GameManager.p1_data)
			if not is_inside_tree():
				return
		if p2_card != null and p2_card.is_super:
			await play_super_cutin(2, p2_card.display_name, GameManager.p2_data)
			if not is_inside_tree():
				return

		clash_layer.visible = true
		var tw_l: Tween = _slam_card_to_flank(left_card_display, p1_card, left_start_x, left_flank_x, card_y, -4.0, -2.0, 0.16 * dt_scale, 1.0)
		var tw_r: Tween = _slam_card_to_flank(right_card_display, p2_card, right_start_x, right_flank_x, card_y, 4.0, 2.0, 0.16 * dt_scale, 1.0)
		if tw_l != null:
			await tw_l.finished
		elif tw_r != null:
			await tw_r.finished
		if not is_inside_tree():
			return

		var is_big_clash: bool = (
			(p1_card != null and (p1_card.is_super or p1_card.guard_break or p1_card.is_parry or p1_card.damage >= 3))
			or (p2_card != null and (p2_card.is_super or p2_card.guard_break or p2_card.is_parry or p2_card.damage >= 3))
		)
		apply_camera_impact(0.12 if is_big_clash else 0.08, 30.0 if is_big_clash else 20.0)
		if is_big_clash:
			play_speed_lines(0.40 * dt_scale, 0.44)
		AudioManager.play_sfx("hit_heavy", 0.08)
		_flash_clash_screen(Color.WHITE, 0.55 if is_big_clash else 0.32, 0.28 * dt_scale)

		var settle_legacy: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		settle_legacy.tween_property(left_card_display, "scale", Vector2(0.88, 0.88), 0.18 * dt_scale)
		settle_legacy.tween_property(right_card_display, "scale", Vector2(0.88, 0.88), 0.18 * dt_scale)

		HitStopManager.stop_frame((0.22 if is_big_clash else 0.16) * dt_scale)
		await get_tree().create_timer(1.05 * dt_scale).timeout
		if not is_inside_tree():
			return
	else:
		# Strict 3-Beat Exchange: Beat 1 Attack Reveal -> Beat 2 Defence Reveal -> Beat 3 Result
		var plan: Dictionary = BattleStageControllerScript.compute_reveal_plan(p1_card, p2_card, choreography, dt_scale)
		var first_id: int = int(plan["first_id"])
		var second_id: int = int(plan["second_id"])
		var first_card: ActionData = plan["first_card"] as ActionData
		var second_card: ActionData = plan["second_card"] as ActionData
		var first_data: CharacterData = GameManager.p1_data if first_id == 1 else GameManager.p2_data
		var second_data: CharacterData = GameManager.p1_data if second_id == 1 else GameManager.p2_data
		var simultaneous_reveal: bool = bool(plan["simultaneous_reveal"])
		var t_card_in: float = float(plan["t_card_in"])
		var t_beat1_hold: float = float(plan["t_beat1_hold"])
		var t_beat2_hold: float = float(plan["t_beat2_hold"])

		left_card_display.visible = false
		right_card_display.visible = false
		clash_layer.visible = true

		# --- BEAT 1: ATTACK / FIRST REVEAL ---
		if bool(plan["first_is_super"]) and first_card != null:
			await play_super_cutin(first_id, first_card.display_name, first_data)
			if not is_inside_tree():
				return
		if simultaneous_reveal:
			if bool(plan["second_is_super"]) and second_card != null:
				await play_super_cutin(second_id, second_card.display_name, second_data)
				if not is_inside_tree():
					return
			var sim_l: Tween = _slam_card_to_flank(left_card_display, p1_card, left_start_x, left_flank_x, card_y, -4.0, -2.0, t_card_in, 1.1)
			var sim_r: Tween = _slam_card_to_flank(right_card_display, p2_card, right_start_x, right_flank_x, card_y, 4.0, 2.0, t_card_in, 1.1)
			if sim_l != null:
				await sim_l.finished
			elif sim_r != null:
				await sim_r.finished
			if not is_inside_tree():
				return
			await get_tree().create_timer(t_beat1_hold).timeout
			if not is_inside_tree():
				return
		else:
			var first_disp: Control = left_card_display if first_id == 1 else right_card_display
			var first_sx: float = left_start_x if first_id == 1 else right_start_x
			var first_tx: float = left_flank_x if first_id == 1 else right_flank_x
			var first_sr: float = -4.0 if first_id == 1 else 4.0
			var first_tr: float = -2.0 if first_id == 1 else 2.0
			var tw_first: Tween = _slam_card_to_flank(first_disp, first_card, first_sx, first_tx, card_y, first_sr, first_tr, t_card_in, 1.15)
			if tw_first != null:
				await tw_first.finished
				if not is_inside_tree():
					return
			await get_tree().create_timer(t_beat1_hold).timeout
			if not is_inside_tree():
				return

			# --- BEAT 2: DEFENCE / SECOND REVEAL ---
			if bool(plan["second_is_super"]) and second_card != null:
				await play_super_cutin(second_id, second_card.display_name, second_data)
				if not is_inside_tree():
					return
			if first_disp != null and first_disp.visible:
				var settle_first: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				settle_first.tween_property(first_disp, "scale", Vector2(0.88, 0.88), t_card_in)
			var second_disp: Control = left_card_display if second_id == 1 else right_card_display
			var second_sx: float = left_start_x if second_id == 1 else right_start_x
			var second_tx: float = left_flank_x if second_id == 1 else right_flank_x
			var second_sr: float = -4.0 if second_id == 1 else 4.0
			var second_tr: float = -2.0 if second_id == 1 else 2.0
			var tw_second: Tween = _slam_card_to_flank(second_disp, second_card, second_sx, second_tx, card_y, second_sr, second_tr, t_card_in, 0.92)
			if tw_second != null:
				await tw_second.finished
				if not is_inside_tree():
					return
			await get_tree().create_timer(t_beat2_hold).timeout
			if not is_inside_tree():
				return

		# --- BEAT 3: RESULT (CONTACT & RINGCRAFT SHIFT) ---
		var settle_tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if left_card_display.visible:
			settle_tw.tween_property(left_card_display, "scale", Vector2(0.88, 0.88), 0.16 * dt_scale)
		if right_card_display.visible:
			settle_tw.tween_property(right_card_display, "scale", Vector2(0.88, 0.88), 0.16 * dt_scale)

		var outcome_kind: String = str(plan["outcome_kind"])
		var max_dmg: int = maxi(int(choreography.get("p1_dmg", 0)), int(choreography.get("p2_dmg", 0)))
		var is_super: bool = bool(plan["first_is_super"]) or bool(plan["second_is_super"])
		var beat3_elapsed: float = 0.0

		match outcome_kind:
			"parry", "reversal":
				apply_camera_impact(0.10, 18.0)
				play_speed_lines(0.36 * dt_scale, 0.42)
				_flash_clash_screen(
					Color(1.0, 0.88, 0.3) if outcome_kind == "parry" else Color(0.35, 1.0, 0.85),
					0.26,
					0.22 * dt_scale
				)
			"guard_break", "wall_crush":
				apply_camera_impact(0.12, 26.0)
				play_speed_lines(0.40 * dt_scale, 0.46)
				_flash_clash_screen(Color.WHITE, 0.46, 0.26 * dt_scale)
			"flurry":
				var flurry_hits: int = int(plan["flurry_hits"])
				var step_dt: float = float(plan["flurry_step_dt"])
				for i: int in range(flurry_hits):
					if i < flurry_hits - 1:
						apply_camera_impact(0.03, 7.0)
						await get_tree().create_timer(step_dt).timeout
						if not is_inside_tree():
							return
						beat3_elapsed += step_dt
					else:
						if max_dmg >= 3 or is_super:
							apply_camera_impact(0.10, 20.0)
							play_speed_lines(0.36 * dt_scale, 0.42)
							_flash_clash_screen(Color.WHITE, 0.36, 0.24 * dt_scale)
						else:
							apply_camera_impact(0.05, 10.0)
			"hit", "trade":
				if max_dmg >= 3 or is_super:
					apply_camera_impact(0.12, 26.0)
					play_speed_lines(0.40 * dt_scale, 0.46)
					_flash_clash_screen(Color.WHITE, 0.46, 0.26 * dt_scale)
				else:
					apply_camera_impact(0.07, 14.0)
					_flash_clash_screen(Color.WHITE, 0.26, 0.20 * dt_scale)
			"block":
				apply_camera_impact(0.03, 7.0)
			"dodge":
				apply_camera_impact(0.02, 0.0)
			_:
				pass

		var beat3_total: float = float(plan["t_impact"]) + float(plan["t_retal"]) + float(plan["t_ring_shift"])
		var remaining: float = maxf(0.20 * dt_scale, beat3_total - beat3_elapsed)
		await get_tree().create_timer(remaining).timeout
		if not is_inside_tree():
			return

	left_card_display.rotation_degrees = 0.0
	right_card_display.rotation_degrees = 0.0
	clash_layer.visible = false
	GameManager.clash_animation_finished.emit()


func _flash_clash_screen(flash_color: Color, peak_alpha: float, fade_duration: float) -> void:
	if clash_layer == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	var flash: ColorRect = ColorRect.new()
	flash.color = flash_color
	flash.modulate.a = peak_alpha
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clash_layer.add_child(flash)

	var f_tween: Tween = create_tween()
	f_tween.tween_property(flash, "modulate:a", 0.0, maxf(0.08, fade_duration))
	f_tween.tween_callback(flash.queue_free)


func play_wall_crush_shake(target_id: int) -> void:
	apply_camera_impact(0.05, 15.0)
	play_speed_lines(0.32, 0.38)
	if not momentum_tracker:
		return
	if not _momentum_base_captured:
		_momentum_base_x = momentum_tracker.position.x
		_momentum_base_captured = true
	if _wall_crush_tween != null and _wall_crush_tween.is_valid():
		_wall_crush_tween.kill()
		momentum_tracker.position.x = _momentum_base_x
	var shake_dir: float = -10.0 if target_id == 1 else 10.0
	_wall_crush_tween = create_tween()
	_wall_crush_tween.tween_property(momentum_tracker, "position:x", _momentum_base_x + shake_dir, 0.05)
	_wall_crush_tween.tween_property(momentum_tracker, "position:x", _momentum_base_x, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func spawn_floating_text(target_id: int, text: String, color: Color, y_offset: float = 0.0) -> void:
	if not floating_text_scene or not host_layer:
		return
	var pos: Vector2 = _get_clash_text_pos(target_id)
	pos.y += y_offset
	var popup: Node = floating_text_scene.instantiate()
	host_layer.add_child(popup)
	popup.call("setup", text, color, pos)


func show_bark(player_id: int, text: String) -> void:
	var bubble: PanelContainer = p1_bark_label if player_id == 1 else p2_bark_label
	if not bubble:
		return
	var prev_tw: Tween = _p1_bark_tween if player_id == 1 else _p2_bark_tween
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	var text_label: Label = bubble.get_child(0) as Label
	if text_label:
		text_label.text = text

	bubble.modulate.a = 0.0
	bubble.pivot_offset = Vector2(bubble.size.x / 2.0, bubble.size.y)
	bubble.scale = Vector2(0.5, 0.5)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(bubble, "modulate:a", 1.0, 0.2)
	tween.tween_property(bubble, "scale", Vector2(1.1, 1.1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(bubble, "scale", Vector2(1.0, 1.0), 0.1)
	tween.chain().tween_interval(1.5)
	tween.chain().tween_property(bubble, "modulate:a", 0.0, 0.3)
	if player_id == 1:
		_p1_bark_tween = tween
	else:
		_p2_bark_tween = tween


func show_player_identity_flash() -> void:
	if not host_layer:
		return
	if not multiplayer.has_multiplayer_peer() or multiplayer.get_peers().is_empty():
		return
	if multiplayer.is_server() or OS.get_cmdline_args().has("--server"):
		return

	var my_id: int = multiplayer.get_unique_id()
	var is_p1: bool = (my_id == GameManager.p1_network_id)
	var active_title: String = RunManager.get_active_title()
	var title_line: String = ("\n« %s »" % active_title.to_upper()) if active_title != "" else ""

	var flash_label: Label = Label.new()
	flash_label.text = ("YOU ARE PLAYER 1\n(LEFT SIDE)" if is_p1 else "YOU ARE PLAYER 2\n(RIGHT SIDE)") + title_line
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	flash_label.add_theme_font_size_override("font_size", 64)
	flash_label.add_theme_color_override("font_color", Color.CYAN if is_p1 else Color.RED)
	flash_label.add_theme_color_override("font_outline_color", Color.BLACK)
	flash_label.add_theme_constant_override("outline_size", 12)
	flash_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host_layer.add_child(flash_label)
	host_layer.move_child(flash_label, 1)

	flash_label.scale = Vector2(0.5, 0.5)
	flash_label.modulate.a = 0.0
	flash_label.pivot_offset = get_viewport().get_visible_rect().size / 2.0

	var tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash_label, "scale", Vector2(1.0, 1.0), 0.4)
	tween.parallel().tween_property(flash_label, "modulate:a", 1.0, 0.2)
	tween.tween_interval(2.5)
	tween.tween_property(flash_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(flash_label.queue_free)


func _get_clash_text_pos(target_id: int) -> Vector2:
	var hud: Control = p1_hud if target_id == 1 else p2_hud
	var pos: Vector2 = hud.global_position + (hud.size / 2.0)
	var center_offset: float = 100.0
	pos.y += 75.0
	if target_id == 1:
		pos.x += center_offset
	else:
		pos.x -= center_offset
	return pos

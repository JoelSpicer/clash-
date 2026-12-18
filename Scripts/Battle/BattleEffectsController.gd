extends Node
class_name BattleEffectsController

const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")
const BattleClashAnimatorScript = preload("res://Scripts/Battle/BattleClashAnimator.gd")
const BattleBannerOverlaysScript = preload("res://Scripts/Battle/BattleBannerOverlays.gd")
const CHROMA_SHADER: Shader = preload("res://Data/Shaders/impact_chroma.gdshader")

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
var _p1_bark_tween: Tween = null
var _p2_bark_tween: Tween = null
var _speed_lines_node: Control = null
var _speed_lines_tween: Tween = null
var _clutch_vignette: Control = null
var _clutch_active: bool = false
var _clutch_phase: float = 0.0
var _clash_anim: Node = null
var _banner_overlays: Node = null
var _camera_punch: Vector2 = Vector2.ZERO
var _bg_dim_tween: Tween = null
var _chroma_rect: ColorRect = null
var _chroma_tween: Tween = null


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

	_banner_overlays = BattleBannerOverlaysScript.new() as Node
	_banner_overlays.name = "BattleBannerOverlays"
	add_child(_banner_overlays)
	_banner_overlays.call("setup", self, host_layer)

	_clash_anim = BattleClashAnimatorScript.new() as Node
	_clash_anim.name = "BattleClashAnimator"
	add_child(_clash_anim)
	_clash_anim.call("setup", self, clash_layer, left_card_display, right_card_display, momentum_tracker)

	_create_speed_lines()
	_create_clutch_vignette()
	_create_chroma_overlay()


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


func update_clutch_state(p1_hp: int, p2_hp: int, p2_is_human: bool = false) -> void:
	var low_hp: bool = (p1_hp > 0 and p1_hp <= 2) or (p2_is_human and p2_hp > 0 and p2_hp <= 2)
	_clutch_active = low_hp
	if _clutch_vignette != null and is_instance_valid(_clutch_vignette):
		_clutch_vignette.visible = low_hp
		if not low_hp:
			(_clutch_vignette as _ClutchVignetteOverlay).intensity = 0.0
			_clutch_vignette.queue_redraw()
	if AudioManager != null and AudioManager.has_method("set_danger_mode"):
		AudioManager.set_danger_mode(low_hp)


func play_super_cut_in(player_id: int, fighter_name: String, super_name: String, accent_color: Color) -> void:
	if _banner_overlays:
		_banner_overlays.call("play_super_cut_in", player_id, fighter_name, super_name, accent_color)


func play_combo_badge(player_id: int, streak: int, is_perfect_read: bool = false) -> void:
	if _banner_overlays:
		_banner_overlays.call("play_combo_badge", player_id, streak, is_perfect_read)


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


func show_clash_outcome_banner(headline: String, detail: String, accent: Color) -> void:
	if _banner_overlays:
		_banner_overlays.call("show_clash_outcome_banner", headline, detail, accent)


func hide_clash_outcome_banner() -> void:
	if _banner_overlays:
		_banner_overlays.call("hide_clash_outcome_banner")


func _process(delta: float) -> void:
	var is_frozen: bool = (_banner_overlays != null and bool(_banner_overlays.get("finisher_triggered")) and get_tree().paused)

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

		if _camera_punch.length() > 0.1:
			_camera_punch = _camera_punch.lerp(Vector2.ZERO, minf(1.0, 14.0 * delta))
		else:
			_camera_punch = Vector2.ZERO

	if camera:
		var current_zoom: float = 1.0 + zoom_strength
		camera.zoom = Vector2(current_zoom, current_zoom)
		if shake_strength > 0.0 or _camera_punch != Vector2.ZERO:
			var jitter: Vector2 = Vector2(
				randf_range(-shake_strength, shake_strength),
				randf_range(-shake_strength, shake_strength)
			) if shake_strength > 0.0 else Vector2.ZERO
			camera.offset = _camera_punch + jitter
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


func apply_camera_impact(zoom_amount: float, shake_amount: float, punch_dir: Vector2 = Vector2.ZERO) -> void:
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	zoom_strength = maxf(zoom_strength, zoom_amount)
	shake_strength = maxf(shake_strength, shake_amount)
	if punch_dir != Vector2.ZERO:
		_camera_punch = punch_dir


func _create_chroma_overlay() -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	_chroma_rect = ColorRect.new()
	_chroma_rect.name = "ImpactChromaOverlay"
	_chroma_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chroma_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chroma_rect.z_index = 68
	_chroma_rect.visible = false
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = CHROMA_SHADER
	mat.set_shader_parameter("split_px", 0.0)
	_chroma_rect.material = mat
	host_layer.add_child(_chroma_rect)


func play_chroma_pulse(strength_px: float = 6.0, duration_sec: float = 0.14) -> void:
	if _chroma_rect == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	if _chroma_tween != null and _chroma_tween.is_valid():
		_chroma_tween.kill()
	var mat: ShaderMaterial = _chroma_rect.material as ShaderMaterial
	if mat == null:
		return
	_chroma_rect.visible = true
	mat.set_shader_parameter("split_px", strength_px)
	_chroma_tween = create_tween()
	_chroma_tween.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("split_px", v)
	, strength_px, 0.0, maxf(0.06, duration_sec)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_chroma_tween.tween_callback(func() -> void:
		if is_instance_valid(_chroma_rect):
			_chroma_rect.visible = false
	)


func dim_background(target_brightness: float = 0.46, hold_sec: float = 0.16, recover_sec: float = 0.24) -> void:
	if background == null or DisplayServer.get_name() == "headless":
		return
	if _bg_dim_tween != null and _bg_dim_tween.is_valid():
		_bg_dim_tween.kill()
	var dim_col: Color = Color(target_brightness, target_brightness, target_brightness, 1.0)
	_bg_dim_tween = create_tween()
	_bg_dim_tween.tween_property(background, "modulate", dim_col, 0.05)
	_bg_dim_tween.tween_interval(hold_sec)
	_bg_dim_tween.tween_property(background, "modulate", Color.WHITE, recover_sec).set_ease(Tween.EASE_OUT)


func play_match_intro_banner(env_name: String) -> void:
	if _banner_overlays:
		_banner_overlays.call("play_match_intro_banner", env_name)


func play_super_cutin(player_id: int, super_name: String, fighter: CharacterData) -> void:
	if _banner_overlays:
		await _banner_overlays.call("play_super_cutin", player_id, super_name, fighter)


func play_finisher_sequence(ko_text: String = "K.O.!") -> void:
	if _banner_overlays:
		_banner_overlays.call("play_finisher_sequence", ko_text)


func reset_finisher_state() -> void:
	if _banner_overlays:
		_banner_overlays.call("reset_finisher_state")


func play_clash_animation(p1_card: ActionData, p2_card: ActionData, choreography: Dictionary = {}, _choreo_duration: float = 0.0) -> void:
	if _clash_anim:
		await _clash_anim.call("play_clash_animation", p1_card, p2_card, choreography)


func play_wall_crush_shake(target_id: int) -> void:
	if _clash_anim:
		_clash_anim.call("play_wall_crush_shake", target_id)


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

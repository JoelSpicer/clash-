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
var _impact_rays_node: Control = null
var _impact_rays_tween: Tween = null
var _stage_focus_offset_x: float = 0.0
var _stage_focus_current_x: float = 0.0
var _stage_base_zoom: float = 0.0
var _stage_base_zoom_current: float = 0.0
var _stage_pan_target: float = 0.0
var _stage_pan_current: float = 0.0
var _corner_pressure_overlay: Control = null


class _CornerPressureOverlay extends Control:
	var near_wall_player: int = 0
	var cornered_player: int = 0
	var left_alpha: float = 0.0
	var right_alpha: float = 0.0
	var left_flash: float = 0.0
	var right_flash: float = 0.0
	var pulse_phase: float = 0.0

	func set_corner_state(p_cornered: int, p_near_wall: int) -> void:
		cornered_player = p_cornered
		near_wall_player = p_near_wall
		if cornered_player != 0 or near_wall_player != 0:
			visible = true
		queue_redraw()

	func trigger_wall_impact(victim_id: int) -> void:
		if victim_id == 1:
			left_flash = 1.0
		elif victim_id == 2:
			right_flash = 1.0
		visible = true
		queue_redraw()

	func step(delta: float, reduce_motion: bool) -> void:
		var target_l: float = 1.0 if cornered_player == 1 else (0.48 if near_wall_player == 1 else 0.0)
		var target_r: float = 1.0 if cornered_player == 2 else (0.48 if near_wall_player == 2 else 0.0)
		var prev_l: float = left_alpha
		var prev_r: float = right_alpha
		var prev_fl: float = left_flash
		var prev_fr: float = right_flash
		var lerp_t: float = minf(1.0, delta * 5.5)
		left_alpha = lerpf(left_alpha, target_l, lerp_t)
		right_alpha = lerpf(right_alpha, target_r, lerp_t)
		left_flash = maxf(0.0, left_flash - delta * 3.2)
		right_flash = maxf(0.0, right_flash - delta * 3.2)
		var active: bool = left_alpha > 0.005 or right_alpha > 0.005 or left_flash > 0.005 or right_flash > 0.005
		if not active:
			left_alpha = 0.0
			right_alpha = 0.0
			if visible:
				visible = false
			return
		visible = true
		if not reduce_motion and (cornered_player != 0 or near_wall_player != 0):
			var rate: float = 5.2 if cornered_player != 0 else 3.2
			pulse_phase += delta * rate
			queue_redraw()
		elif absf(left_alpha - prev_l) > 0.002 or absf(right_alpha - prev_r) > 0.002 or absf(left_flash - prev_fl) > 0.002 or absf(right_flash - prev_fr) > 0.002:
			queue_redraw()

	func _draw() -> void:
		var pulse_wave: float = 0.5 + 0.5 * sin(pulse_phase)
		if left_alpha > 0.005 or left_flash > 0.005:
			var l_pinned: bool = (cornered_player == 1)
			var l_mod: float = (0.78 + 0.22 * pulse_wave) if (l_pinned or near_wall_player == 1) else 1.0
			_draw_edge_glow(true, left_alpha * l_mod, left_flash, l_pinned)
		if right_alpha > 0.005 or right_flash > 0.005:
			var r_pinned: bool = (cornered_player == 2)
			var r_mod: float = (0.78 + 0.22 * pulse_wave) if (r_pinned or near_wall_player == 2) else 1.0
			_draw_edge_glow(false, right_alpha * r_mod, right_flash, r_pinned)

	func _draw_edge_glow(is_left: bool, strength: float, flash: float, is_pinned: bool) -> void:
		var sz: Vector2 = size
		var bands: int = 10
		var total_w: float = sz.x * (0.18 if (is_pinned or flash > 0.1) else 0.13)
		var base_col: Color = Color(0.95, 0.10, 0.14, 1.0) if is_pinned else Color(0.98, 0.32, 0.14, 1.0)
		var glow_col: Color = base_col.lerp(Color(1.0, 0.72, 0.45, 1.0), clampf(flash, 0.0, 1.0))
		var peak_alpha: float = clampf((0.38 if is_pinned else 0.26) * strength, 0.0, 0.38)
		if flash > 0.005:
			peak_alpha = maxf(peak_alpha, clampf(0.62 * flash, 0.0, 0.62))
		var strip_w: float = total_w / float(bands)
		for i: int in range(bands):
			var t: float = float(i) / float(bands)
			var falloff: float = (1.0 - t) * (1.0 - t)
			var x_pos: float = (float(i) * strip_w) if is_left else (sz.x - float(i + 1) * strip_w)
			draw_rect(Rect2(x_pos, 0.0, strip_w + 1.0, sz.y), Color(glow_col.r, glow_col.g, glow_col.b, peak_alpha * falloff), true)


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


class _ImpactRaysOverlay extends Control:
	var focal_point: Vector2 = Vector2(640.0, 360.0)
	var accent_color: Color = Color(1.0, 0.85, 0.25, 1.0)
	var progress: float = 1.0

	func _draw() -> void:
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		if alpha <= 0.02:
			return
		var outer_r: float = size.length() * 0.95
		var inner_r: float = lerpf(42.0, 165.0, progress)
		var ring_r: float = lerpf(32.0, 148.0, progress)
		draw_arc(focal_point, ring_r, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, alpha * 0.85), maxf(2.0, 12.0 * (1.0 - progress)), true)
		draw_arc(focal_point, ring_r * 1.18, 0.0, TAU, 36, Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.72), maxf(1.5, 6.0 * (1.0 - progress)), true)
		var rays: int = 24
		for i: int in range(rays):
			var ang: float = (TAU * float(i) / float(rays)) + (0.05 if i % 2 == 0 else -0.04)
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var r_start: float = inner_r + float((i * 23) % 44)
			var half_w: float = (18.0 if i % 3 == 0 else 10.0) * (1.0 - progress * 0.7)
			var col: Color = Color(1.0, 1.0, 1.0, alpha * 0.82) if (i % 2 == 0) else Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.65)
			var tri: PackedVector2Array = PackedVector2Array([
				focal_point + dir * r_start,
				focal_point + dir * outer_r + perp * half_w,
				focal_point + dir * outer_r - perp * half_w,
			])
			draw_colored_polygon(tri, col)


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
	_create_impact_rays()
	_create_corner_pressure_overlay()
	_create_clutch_vignette()
	_create_chroma_overlay()


func _create_corner_pressure_overlay() -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	var cp: _CornerPressureOverlay = _CornerPressureOverlay.new()
	cp.name = "CornerPressureOverlay"
	cp.set_anchors_preset(Control.PRESET_FULL_RECT)
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cp.z_index = -60
	cp.visible = false
	host_layer.add_child(cp)
	if background != null and background.get_parent() == host_layer:
		host_layer.move_child(cp, background.get_index() + 1)
	_corner_pressure_overlay = cp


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


func _create_impact_rays() -> void:
	if host_layer == null or DisplayServer.get_name() == "headless":
		return
	var ir: _ImpactRaysOverlay = _ImpactRaysOverlay.new()
	ir.name = "SakugaImpactRaysOverlay"
	ir.set_anchors_preset(Control.PRESET_FULL_RECT)
	ir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ir.z_index = 46
	ir.visible = false
	host_layer.add_child(ir)
	_impact_rays_node = ir


func play_sakuga_impact_frame(focal_pos: Vector2, accent_color: Color, duration_sec: float = 0.16) -> void:
	if _impact_rays_node == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	var ir: _ImpactRaysOverlay = _impact_rays_node as _ImpactRaysOverlay
	if ir == null:
		return
	if _impact_rays_tween != null and _impact_rays_tween.is_valid():
		_impact_rays_tween.kill()
	ir.focal_point = focal_pos
	ir.accent_color = accent_color
	ir.progress = 0.0
	ir.visible = true
	ir.queue_redraw()
	_impact_rays_tween = create_tween()
	_impact_rays_tween.tween_method(func(t: float) -> void:
		if is_instance_valid(ir):
			ir.progress = t
			ir.queue_redraw()
	, 0.0, 1.0, maxf(0.08, duration_sec)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_impact_rays_tween.tween_callback(func() -> void:
		if is_instance_valid(ir):
			ir.visible = false
	)


func set_stage_framing(focus_offset_x: float, base_zoom_boost: float, bg_pan_norm: float = 0.0, cornered_player: int = 0, near_wall_player: int = 0) -> void:
	if _corner_pressure_overlay != null and is_instance_valid(_corner_pressure_overlay):
		(_corner_pressure_overlay as _CornerPressureOverlay).set_corner_state(cornered_player, near_wall_player)
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		_stage_focus_offset_x = 0.0
		_stage_base_zoom = 0.0
		_stage_pan_target = 0.0
		return
	_stage_focus_offset_x = focus_offset_x
	_stage_base_zoom = clampf(base_zoom_boost, 0.0, 0.08)
	_stage_pan_target = clampf(bg_pan_norm, -1.0, 1.0)


func trigger_wall_impact(victim_id: int) -> void:
	if _corner_pressure_overlay != null and is_instance_valid(_corner_pressure_overlay):
		(_corner_pressure_overlay as _CornerPressureOverlay).trigger_wall_impact(victim_id)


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

	var reduce_motion: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())

	if _corner_pressure_overlay != null and is_instance_valid(_corner_pressure_overlay):
		(_corner_pressure_overlay as _CornerPressureOverlay).step(delta, reduce_motion)

	if background and not is_frozen:
		_stage_focus_current_x = lerpf(_stage_focus_current_x, _stage_focus_offset_x, minf(1.0, delta * 4.5))
		_stage_base_zoom_current = lerpf(_stage_base_zoom_current, _stage_base_zoom, minf(1.0, delta * 4.5))
		_stage_pan_current = lerpf(_stage_pan_current, _stage_pan_target, minf(1.0, delta * 4.5))
		var screen_size: Vector2 = get_viewport().get_visible_rect().size
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		var center: Vector2 = screen_size / 2.0
		background.pivot_offset = center
		var bg_s: float = 1.05 if reduce_motion else (1.20 + _stage_base_zoom_current * 0.75)
		var max_safe_pan_x: float = maxf(0.0, screen_size.x * (bg_s - 1.0) * 0.5 - max_parallax - 18.0)
		var room_pan_x: float = 0.0 if reduce_motion else clampf(_stage_pan_current * (screen_size.x * 0.068), -max_safe_pan_x, max_safe_pan_x)
		if center.x > 0.0 and center.y > 0.0:
			var mouse_offset: Vector2 = Vector2(
				(mouse_pos.x - center.x) / center.x,
				(mouse_pos.y - center.y) / center.y
			)
			var parallax_px: float = 0.0 if reduce_motion else max_parallax
			var target_pos: Vector2 = base_bg_pos - (mouse_offset * parallax_px) - Vector2(room_pan_x, 0.0)
			background.position = background.position.lerp(target_pos, minf(1.0, delta * parallax_smoothness))
		background.scale = Vector2(bg_s, bg_s)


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
	var reduce_motion: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())
	var base_s: float = 1.05 if reduce_motion else 1.20
	background.pivot_offset = screen_size / 2.0
	background.scale = Vector2(base_s, base_s)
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


func play_ki_action_vfx(actor_id: int, card: ActionData) -> void:
	if card == null or (card.charge_value <= 0 and card.discharge_target == ActionData.DischargeTarget.NONE) or DisplayServer.get_name() == "headless":
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1152.0, 648.0)
	var start_x: float = vp.x * 0.28 if actor_id == 1 else vp.x * 0.72
	var end_x: float = vp.x * 0.72 if actor_id == 1 else vp.x * 0.28
	var mid_y: float = vp.y * 0.56
	var reduce: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())
	var name_low: String = card.display_name.to_lower()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 32
	add_child(layer)

	if "beam" in name_low or name_low == "ki blast":
		var is_super: bool = card.is_super
		var beam_h: float = 42.0 if is_super else (26.0 if "piercing" in name_low else 14.0)
		var col: Color = Color(1.0, 0.88, 0.22, 0.92) if (is_super or "piercing" in name_low) else Color(0.22, 0.90, 1.0, 0.90)
		var beam: ColorRect = ColorRect.new()
		beam.color = col
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.position = Vector2(minf(start_x, end_x), mid_y - beam_h * 0.5)
		beam.size = Vector2(absf(end_x - start_x), beam_h)
		beam.pivot_offset = Vector2(0.0 if actor_id == 1 else beam.size.x, beam_h * 0.5)
		beam.scale = Vector2(0.1, 1.0) if not reduce else Vector2.ONE
		layer.add_child(beam)
		var tw: Tween = create_tween()
		if not reduce:
			tw.tween_property(beam, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(beam, "modulate:a", 0.0, 0.24).set_delay(0.08)
		tw.tween_callback(layer.queue_free)
	elif "barrage" in name_low:
		var bolts: int = 1 if reduce else 3
		for i: int in range(bolts):
			var bolt: ColorRect = ColorRect.new()
			bolt.color = Color(0.30, 0.92, 1.0, 0.92)
			bolt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bolt.size = Vector2(48.0, 12.0)
			var y_off: float = float(i - 1) * 26.0
			bolt.position = Vector2(start_x - 24.0, mid_y + y_off)
			layer.add_child(bolt)
			var tw_b: Tween = create_tween()
			tw_b.tween_interval(float(i) * 0.06)
			tw_b.tween_property(bolt, "position:x", end_x - 24.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_b.tween_property(bolt, "modulate:a", 0.0, 0.08)
			if i == bolts - 1:
				tw_b.tween_callback(layer.queue_free)
	elif "barrier" in name_low:
		var shield: Panel = Panel.new()
		shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shield.size = Vector2(120.0, 180.0)
		shield.position = Vector2(start_x - 60.0, mid_y - 90.0)
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.20, 0.88, 1.0, 0.22)
		st.border_color = Color(0.50, 0.96, 1.0, 0.95)
		st.set_border_width_all(4)
		st.set_corner_radius_all(60)
		shield.add_theme_stylebox_override("panel", st)
		layer.add_child(shield)
		var tw_s: Tween = create_tween()
		tw_s.tween_property(shield, "modulate:a", 0.0, 0.34).set_delay(0.08)
		tw_s.tween_callback(layer.queue_free)
	elif "transmission" in name_low:
		var ghost: ColorRect = ColorRect.new()
		ghost.color = Color(0.25, 0.94, 1.0, 0.42)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.size = Vector2(76.0, 180.0)
		ghost.position = Vector2(start_x - 38.0, mid_y - 90.0)
		layer.add_child(ghost)
		var tw_g: Tween = create_tween()
		tw_g.tween_property(ghost, "modulate:a", 0.0, 0.28)
		tw_g.tween_callback(layer.queue_free)
	else:
		var ring: Panel = Panel.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.size = Vector2(140.0, 48.0)
		ring.position = Vector2(start_x - 70.0, mid_y + 42.0)
		ring.pivot_offset = Vector2(70.0, 24.0)
		var rs: StyleBoxFlat = StyleBoxFlat.new()
		rs.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		rs.border_color = Color(1.0, 0.88, 0.22, 0.95)
		rs.set_border_width_all(4)
		rs.set_corner_radius_all(24)
		ring.add_theme_stylebox_override("panel", rs)
		layer.add_child(ring)
		var tw_r: Tween = create_tween().set_parallel(true)
		if not reduce:
			tw_r.tween_property(ring, "position:y", mid_y - 90.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_r.tween_property(ring, "scale", Vector2(1.35, 1.2), 0.32)
		tw_r.tween_property(ring, "modulate:a", 0.0, 0.36)
		tw_r.chain().tween_callback(layer.queue_free)


func play_shinobi_action_vfx(actor_id: int, card: ActionData) -> void:
	if card == null or DisplayServer.get_name() == "headless":
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1152.0, 648.0)
	var cx: float = vp.x * 0.28 if actor_id == 1 else vp.x * 0.72
	var cy: float = vp.y * 0.56
	var reduce: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 32
	add_child(layer)

	if card.is_smoke:
		var puff: Panel = Panel.new()
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puff.size = Vector2(120.0, 120.0)
		puff.position = Vector2(cx - 60.0, cy - 60.0)
		puff.pivot_offset = Vector2(60.0, 60.0)
		var ps: StyleBoxFlat = StyleBoxFlat.new()
		ps.bg_color = Color(0.58, 0.30, 0.90, 0.62)
		ps.border_color = Color(0.84, 0.62, 1.0, 0.85)
		ps.set_border_width_all(3)
		ps.set_corner_radius_all(60)
		puff.add_theme_stylebox_override("panel", ps)
		layer.add_child(puff)
		var tw: Tween = create_tween().set_parallel(true)
		if not reduce:
			tw.tween_property(puff, "scale", Vector2(1.9, 1.7), 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "modulate:a", 0.0, 0.34)
		tw.chain().tween_callback(layer.queue_free)
	else:
		var tx: float = vp.x * 0.72 if actor_id == 1 else vp.x * 0.28
		var slash: ColorRect = ColorRect.new()
		slash.color = Color(0.82, 0.44, 1.0, 0.92)
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slash.size = Vector2(190.0, 10.0)
		slash.position = Vector2(tx - 95.0, cy - 5.0)
		slash.pivot_offset = Vector2(95.0, 5.0)
		slash.rotation_degrees = -28.0 if actor_id == 1 else 28.0
		layer.add_child(slash)
		var tw_s: Tween = create_tween().set_parallel(true)
		if not reduce:
			tw_s.tween_property(slash, "scale:x", 1.6, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_s.tween_property(slash, "modulate:a", 0.0, 0.24)
		tw_s.chain().tween_callback(layer.queue_free)


func play_duelist_trap_vfx(actor_id: int, card: ActionData) -> void:
	if card == null or DisplayServer.get_name() == "headless":
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1152.0, 648.0)
	var tx: float = vp.x * 0.72 if actor_id == 1 else vp.x * 0.28
	var cy: float = vp.y * 0.56
	var reduce: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 32
	add_child(layer)

	var seal: Panel = Panel.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.size = Vector2(130.0, 130.0)
	seal.position = Vector2(tx - 65.0, cy - 65.0)
	seal.pivot_offset = Vector2(65.0, 65.0)
	seal.rotation_degrees = 45.0
	var ss: StyleBoxFlat = StyleBoxFlat.new()
	ss.bg_color = Color(0.95, 0.18, 0.36, 0.18)
	ss.border_color = Color(1.0, 0.78, 0.20, 0.96)
	ss.set_border_width_all(4)
	ss.set_corner_radius_all(10)
	seal.add_theme_stylebox_override("panel", ss)
	layer.add_child(seal)

	var tw: Tween = create_tween().set_parallel(true)
	if not reduce:
		tw.tween_property(seal, "scale", Vector2(1.45, 1.45), 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(seal, "rotation_degrees", 135.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(seal, "modulate:a", 0.0, 0.36)
	tw.chain().tween_callback(layer.queue_free)

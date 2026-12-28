extends Node2D
class_name FighterActor

const TARGET_HEIGHT_PX: float = 248.0
const AURA_SHADER: Shader = preload("res://Data/Shaders/fighter_aura.gdshader")

var sprite: AnimatedSprite2D = null
var fallback_sprite: Sprite2D = null
var shadow_poly: Polygon2D = null
var boss_aura: Polygon2D = null
var aura_particles: CPUParticles2D = null

var is_player_2: bool = false
var is_boss: bool = false
var is_rival: bool = false
var boss_accent_color: Color = Color(0.95, 0.22, 0.18, 1.0)
var home_position: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _base_visual_y: float = -TARGET_HEIGHT_PX * 0.48
var _action_tween: Tween = null
var _move_tween: Tween = null
var _flash_tween: Tween = null
var _idle_time: float = 0.0
var _is_ko: bool = false
var _in_action: bool = false
var _hitstop_remaining: float = 0.0
var _hitstop_vibrate_px: float = 0.0
var _hitstop_base_visual_x: float = 0.0
var _phase2_boosted: bool = false
var _min_arena_x: float = -10000.0
var _max_arena_x: float = 10000.0
var _is_cornered: bool = false
var _near_wall: bool = false
var _corner_pulse: float = 0.0
var _ki_level: int = 0
var _ki_ascended: bool = false


static func resolve_variant_accent(character: CharacterData, treat_as_rival: bool = false) -> Color:
	if character != null:
		for eq: EquipmentData in character.equipment:
			if eq == null:
				continue
			var epithet_var: Variant = eq.get("boss_epithet")
			var epithet: String = str(epithet_var).to_upper() if epithet_var != null else ""
			if epithet == "":
				continue
			if "BERSERKER" in epithet or "BRAWLER" in epithet:
				return Color(1.0, 0.22, 0.16, 1.0)
			if "IRON WALL" in epithet:
				return Color(0.55, 0.80, 1.0, 1.0)
			if "GRANDMASTER" in epithet:
				return Color(1.0, 0.85, 0.28, 1.0)
			if "JUGGERNAUT" in epithet:
				return Color(1.0, 0.50, 0.14, 1.0)
			if "BLITZ" in epithet or "RELENTLESS" in epithet:
				return Color(0.22, 0.94, 1.0, 1.0)
			if "PHANTOM" in epithet or "TACTICIAN" in epithet or "ENDLESS" in epithet:
				return Color(0.76, 0.36, 1.0, 1.0)
			return Color(0.98, 0.26, 0.20, 1.0)
	if treat_as_rival:
		return Color(1.0, 0.22, 0.52, 1.0)
	return Color(0.0, 0.0, 0.0, 0.0)


func _ready() -> void:
	_build_visual_nodes()


func _exit_tree() -> void:
	_kill_all_tweens()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _hitstop_remaining > 0.0:
		_hitstop_remaining = maxf(0.0, _hitstop_remaining - delta)
		if _hitstop_vibrate_px > 0.0 and (SettingsManager == null or not SettingsManager.is_reduce_motion()):
			var vis_h: Node2D = _get_active_visual()
			if vis_h != null:
				vis_h.position.x = _hitstop_base_visual_x + sin(float(Time.get_ticks_msec()) * 0.09) * _hitstop_vibrate_px
		if _hitstop_remaining <= 0.0:
			_resume_from_hitstop()
		return
	if _is_ko or _in_action:
		return
	var idle_rate: float = 5.6 if _is_cornered else (4.2 if _near_wall else 3.4)
	_idle_time += delta * idle_rate
	var breath_amp: float = 0.044 if _is_cornered else 0.028
	var breath_y: float = 1.0 + sin(_idle_time) * breath_amp
	var breath_x: float = 1.0 - sin(_idle_time) * (breath_amp * 0.48)
	var bob_y: float = sin(_idle_time * 0.5) * (3.5 if _is_cornered else 2.5)
	var crouch_y: float = 6.0 if _is_cornered else (2.5 if _near_wall else 0.0)
	var visual: Node2D = _get_active_visual()
	if visual != null:
		visual.scale = Vector2(_base_scale.x * breath_x, _base_scale.y * breath_y)
		visual.position.y = _base_visual_y + crouch_y + bob_y
		if _is_cornered:
			_corner_pulse += delta * 6.5
			var forward_lean: float = 3.2 if not is_player_2 else -3.2
			visual.rotation_degrees = forward_lean + sin(_corner_pulse) * 0.9
		else:
			visual.rotation_degrees = lerpf(visual.rotation_degrees, 0.0, minf(1.0, delta * 10.0))
	if boss_aura != null and boss_aura.visible:
		var pulse: float = 1.0 + sin(_idle_time * 1.4) * 0.08
		boss_aura.scale = Vector2(pulse, pulse)


func _build_visual_nodes() -> void:
	if shadow_poly == null:
		var shadow_penumbra: Polygon2D = Polygon2D.new()
		shadow_penumbra.name = "GroundShadowPenumbra"
		shadow_penumbra.color = Color(0.0, 0.0, 0.0, 0.22)
		shadow_penumbra.polygon = _make_ellipse(82.0, 22.0, 20)
		add_child(shadow_penumbra)

		shadow_poly = Polygon2D.new()
		shadow_poly.name = "GroundShadow"
		shadow_poly.color = Color(0.0, 0.0, 0.0, 0.44)
		shadow_poly.polygon = _make_ellipse(56.0, 14.0, 20)
		add_child(shadow_poly)

	if boss_aura == null:
		boss_aura = Polygon2D.new()
		boss_aura.name = "BossAura"
		boss_aura.color = Color(0.95, 0.22, 0.18, 0.34)
		boss_aura.polygon = _make_ellipse(82.0, 24.0, 20)
		boss_aura.visible = false
		add_child(boss_aura)

	if aura_particles == null and DisplayServer.get_name() != "headless":
		aura_particles = CPUParticles2D.new()
		aura_particles.name = "BossAuraParticles"
		aura_particles.emitting = false
		aura_particles.amount = 18
		aura_particles.lifetime = 0.95
		aura_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		aura_particles.emission_rect_extents = Vector2(56.0, 8.0)
		aura_particles.direction = Vector2(0.0, -1.0)
		aura_particles.spread = 18.0
		aura_particles.gravity = Vector2(0.0, -65.0)
		aura_particles.initial_velocity_min = 30.0
		aura_particles.initial_velocity_max = 75.0
		aura_particles.scale_amount_min = 3.0
		aura_particles.scale_amount_max = 6.5
		aura_particles.position = Vector2(0.0, -10.0)
		add_child(aura_particles)

	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "AnimatedSprite"
		sprite.centered = true
		add_child(sprite)

	if fallback_sprite == null:
		fallback_sprite = Sprite2D.new()
		fallback_sprite.name = "FallbackSprite"
		fallback_sprite.centered = true
		fallback_sprite.visible = false
		add_child(fallback_sprite)


func setup(character: CharacterData, p_is_player_2: bool) -> void:
	if shadow_poly == null:
		_build_visual_nodes()

	is_player_2 = p_is_player_2
	_is_ko = false
	_in_action = false
	_phase2_boosted = false
	_hitstop_remaining = 0.0
	is_boss = false
	is_rival = (p_is_player_2 and RunManager.is_arcade_mode and RunManager.is_rival_match)

	if character != null:
		for eq: EquipmentData in character.equipment:
			if eq is BossModifierData:
				is_boss = true
				break

	var accent: Color = resolve_variant_accent(character, is_rival)
	var has_variant: bool = (accent.a > 0.05)
	if has_variant:
		boss_accent_color = accent

	if boss_aura != null:
		boss_aura.visible = has_variant
		if has_variant:
			boss_aura.color = Color(accent.r, accent.g, accent.b, 0.36)

	if aura_particles != null:
		aura_particles.emitting = has_variant
		if has_variant:
			aura_particles.color = Color(accent.r, accent.g, accent.b, 0.72)

	var frames: SpriteFrames = character.sprite_frames if character != null else null
	if frames == null and character != null:
		frames = ClassFactory.get_class_sprite_frames(character.class_type)

	if frames != null and frames.has_animation(&"idle") and frames.get_frame_count(&"idle") > 0:
		sprite.sprite_frames = frames
		sprite.visible = true
		fallback_sprite.visible = false
		sprite.flip_h = is_player_2
		sprite.play(&"idle")
		var tex: Texture2D = frames.get_frame_texture(&"idle", 0)
		var tex_h: float = float(tex.get_height()) if tex != null and tex.get_height() > 0 else 256.0
		var scale_f: float = TARGET_HEIGHT_PX / tex_h
		_base_scale = Vector2(scale_f, scale_f)
		_base_visual_y = -TARGET_HEIGHT_PX * 0.48
		sprite.scale = _base_scale
		sprite.position = Vector2(0.0, _base_visual_y)
		sprite.self_modulate = Color.WHITE
		_apply_variant_shader(sprite, has_variant, accent)
		if not has_variant and character != null:
			_apply_player_palette(sprite, character.class_type)
	else:
		sprite.visible = false
		fallback_sprite.visible = true
		fallback_sprite.flip_h = is_player_2
		if character != null and character.portrait != null:
			fallback_sprite.texture = character.portrait
			var fh: float = float(character.portrait.get_height())
			var sf: float = (TARGET_HEIGHT_PX * 0.75) / maxf(1.0, fh)
			_base_scale = Vector2(sf, sf)
			_base_visual_y = -TARGET_HEIGHT_PX * 0.42
			fallback_sprite.scale = _base_scale
			fallback_sprite.position = Vector2(0.0, _base_visual_y)
			fallback_sprite.self_modulate = Color.WHITE
			_apply_variant_shader(fallback_sprite, has_variant, accent)


func _apply_variant_shader(target: CanvasItem, enabled: bool, accent: Color) -> void:
	if target == null:
		return
	if enabled and DisplayServer.get_name() != "headless":
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = AURA_SHADER
		mat.set_shader_parameter("rim_color", accent)
		mat.set_shader_parameter("tint_color", accent.lerp(Color.WHITE, 0.52))
		mat.set_shader_parameter("rim_strength", 1.15 if _phase2_boosted else 0.90)
		mat.set_shader_parameter("tint_mix", 0.24 if _phase2_boosted else 0.16)
		mat.set_shader_parameter("pulse_speed", 5.8 if _phase2_boosted else 3.2)
		target.material = mat
	else:
		target.material = null


func _apply_player_palette(target: CanvasItem, class_type: CharacterData.ClassType) -> void:
	if target == null or DisplayServer.get_name() == "headless":
		return
	var pal: Dictionary = PaletteCatalog.get_equipped_palette(class_type)
	if str(pal.get("id", "default")) == "default":
		return
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = AURA_SHADER
	mat.set_shader_parameter("rim_color", PaletteCatalog.to_color(pal.get("rim", []) as Array))
	mat.set_shader_parameter("tint_color", PaletteCatalog.to_color(pal.get("tint", []) as Array))
	mat.set_shader_parameter("rim_strength", float(pal.get("rim_strength", 0.85)))
	mat.set_shader_parameter("tint_mix", float(pal.get("tint_mix", 0.30)))
	mat.set_shader_parameter("pulse_speed", 2.4)
	target.material = mat


func trigger_phase2_aura() -> void:
	if DisplayServer.get_name() == "headless" or _phase2_boosted:
		return
	_phase2_boosted = true
	var boost_col: Color = boss_accent_color.lerp(Color(1.0, 0.35, 0.15, 1.0), 0.35)
	var visual: Node2D = _get_active_visual()
	if visual != null:
		_apply_variant_shader(visual, true, boost_col)
	if boss_aura != null:
		boss_aura.visible = true
		boss_aura.color = Color(boost_col.r, boost_col.g, boost_col.b, 0.55)
	if aura_particles != null:
		aura_particles.emitting = true
		aura_particles.amount = 28
		aura_particles.color = Color(boost_col.r, boost_col.g, boost_col.b, 0.90)


func set_ki_state(ki_level: int, max_ki: int, is_ascended: bool) -> void:
	if DisplayServer.get_name() == "headless":
		_ki_level = ki_level
		_ki_ascended = is_ascended
		return
	var was_asc: bool = _ki_ascended
	_ki_level = maxi(0, ki_level)
	_ki_ascended = is_ascended
	var visual: Node2D = _get_active_visual()
	if is_ascended and max_ki > 0:
		var gold: Color = Color(1.0, 0.88, 0.20, 1.0)
		if visual != null:
			var mat: ShaderMaterial = ShaderMaterial.new()
			mat.shader = AURA_SHADER
			mat.set_shader_parameter("rim_color", gold)
			mat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.72, 1.0))
			mat.set_shader_parameter("rim_strength", 1.35)
			mat.set_shader_parameter("tint_mix", 0.24)
			mat.set_shader_parameter("pulse_speed", 6.5)
			visual.material = mat
		if boss_aura != null:
			boss_aura.visible = true
			boss_aura.color = Color(1.0, 0.86, 0.18, 0.45)
		if aura_particles != null:
			aura_particles.emitting = true
			aura_particles.amount = 28
			aura_particles.color = Color(1.0, 0.90, 0.25, 0.92)
		if not was_asc and visual != null and (SettingsManager == null or not SettingsManager.is_reduce_motion()):
			var tw: Tween = create_tween()
			tw.tween_property(visual, "scale", _base_scale * 1.14, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw.tween_property(visual, "scale", _base_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _ki_level > 0:
		var cyan: Color = Color(0.20, 0.88, 1.0, 1.0)
		if visual != null and not is_boss and not is_rival:
			var mat_c: ShaderMaterial = ShaderMaterial.new()
			mat_c.shader = AURA_SHADER
			mat_c.set_shader_parameter("rim_color", cyan)
			mat_c.set_shader_parameter("tint_color", cyan.lerp(Color.WHITE, 0.55))
			mat_c.set_shader_parameter("rim_strength", 0.55 + 0.25 * float(_ki_level))
			mat_c.set_shader_parameter("tint_mix", 0.10 + 0.04 * float(_ki_level))
			mat_c.set_shader_parameter("pulse_speed", 3.5)
			visual.material = mat_c
		if boss_aura != null and not is_boss and not is_rival:
			boss_aura.visible = true
			boss_aura.color = Color(0.18, 0.86, 1.0, 0.22 + 0.06 * float(_ki_level))
		if aura_particles != null and not is_boss and not is_rival:
			aura_particles.emitting = true
			aura_particles.amount = 8 * _ki_level
			aura_particles.color = Color(0.28, 0.92, 1.0, 0.78)
	else:
		if not is_boss and not is_rival:
			if visual != null:
				visual.material = null
			if boss_aura != null:
				boss_aura.visible = false
			if aura_particles != null:
				aura_particles.emitting = false


func apply_hitstop(duration_sec: float, vibrate_px: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless" or duration_sec <= 0.0:
		return
	_hitstop_remaining = maxf(_hitstop_remaining, duration_sec)
	if vibrate_px > 0.0:
		var vis_h: Node2D = _get_active_visual()
		if vis_h != null and _hitstop_vibrate_px <= 0.0:
			_hitstop_base_visual_x = vis_h.position.x
		_hitstop_vibrate_px = maxf(_hitstop_vibrate_px, vibrate_px)
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.pause()
	if sprite != null and sprite.visible:
		sprite.pause()


func _resume_from_hitstop() -> void:
	if _hitstop_vibrate_px > 0.0:
		var vis_h: Node2D = _get_active_visual()
		if vis_h != null:
			vis_h.position.x = _hitstop_base_visual_x
		_hitstop_vibrate_px = 0.0
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.play()
	if sprite != null and sprite.visible and not _is_ko:
		sprite.play()


func set_arena_bounds(min_x: float, max_x: float) -> void:
	_min_arena_x = min_x
	_max_arena_x = maxf(min_x, max_x)


func set_cornered_state(cornered: bool, near_wall: bool) -> void:
	_is_cornered = cornered
	_near_wall = near_wall or cornered


func _clamp_x(x: float) -> float:
	return clampf(x, _min_arena_x, _max_arena_x)


func set_home_position(pos: Vector2, animate: bool = true, duration_sec: float = 0.28) -> void:
	home_position = pos
	if not animate or DisplayServer.get_name() == "headless":
		position = pos
		return
	var dx: float = pos.x - position.x
	var dur: float = maxf(0.06, duration_sec)
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if absf(dx) >= 16.0 and not _is_ko and not _in_action:
		var visual: Node2D = _get_active_visual()
		if visual != null:
			var lean_dir: float = 1.0 if dx > 0.0 else -1.0
			var step_tw: Tween = create_tween()
			step_tw.set_parallel(true)
			step_tw.tween_property(visual, "position:y", _base_visual_y - 7.0, dur * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			step_tw.tween_property(visual, "rotation_degrees", lean_dir * 3.5, dur * 0.45)
			step_tw.set_parallel(false)
			step_tw.set_parallel(true)
			step_tw.tween_property(visual, "position:y", _base_visual_y, dur * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			step_tw.tween_property(visual, "rotation_degrees", 0.0, dur * 0.55)
			step_tw.set_parallel(false)


func get_torso_global_position() -> Vector2:
	return global_position + Vector2(0.0, -TARGET_HEIGHT_PX * 0.52)


func play_action(anim_name: StringName, toward_dir: float, speed_mult: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	var dt: float = 1.0 / maxf(0.5, speed_mult)
	_set_anim(anim_name)

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation = 0.0

	_action_tween = create_tween()
	match anim_name:
		&"strike_heavy", &"super":
			var is_sup: bool = (anim_name == &"super")
			var lunge_dist: float = 152.0 if is_sup else 114.0
			# Frame 1: Anticipation crouch/squash
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x - toward_dir * (34.0 if is_sup else 26.0), 0.10 * dt).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.08, _base_scale.y * 0.90), 0.10 * dt)
			if is_sup:
				_action_tween.tween_property(visual, "modulate", Color(1.6, 1.45, 0.95, 1.0), 0.10 * dt)
			_action_tween.set_parallel(false)
			# Frame 2: Explosive stretched lunge + afterimage
			_action_tween.tween_callback(_spawn_afterimage)
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * lunge_dist, 0.11 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.12, _base_scale.y * 0.94), 0.08 * dt)
			_action_tween.set_parallel(false)
			if is_sup:
				_action_tween.tween_callback(_spawn_afterimage)
			# Frame 3: Follow-through settle & return
			_action_tween.tween_property(visual, "scale", _base_scale, 0.08 * dt)
			_action_tween.tween_interval(0.24 * dt)
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.24 * dt).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "modulate", Color.WHITE, 0.20 * dt)
			_action_tween.set_parallel(false)
		&"strike_flurry":
			for _i: int in range(3):
				_action_tween.tween_callback(_spawn_afterimage)
				_action_tween.set_parallel(true)
				_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * 86.0, 0.065 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.07, _base_scale.y * 0.96), 0.065 * dt)
				_action_tween.set_parallel(false)
				_action_tween.set_parallel(true)
				_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * 38.0, 0.055 * dt)
				_action_tween.tween_property(visual, "scale", _base_scale, 0.055 * dt)
				_action_tween.set_parallel(false)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.20 * dt).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		&"strike_light", &"counter":
			var dist: float = 95.0 if anim_name == &"counter" else 76.0
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * dist, 0.09 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.06, _base_scale.y * 0.96), 0.09 * dt)
			_action_tween.set_parallel(false)
			_action_tween.tween_property(visual, "scale", _base_scale, 0.07 * dt)
			_action_tween.tween_interval(0.18 * dt)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.20 * dt).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		&"parry":
			_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * 42.0, 0.08 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_action_tween.tween_interval(0.26 * dt)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.20 * dt).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		&"dodge":
			_action_tween.tween_callback(_spawn_afterimage)
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x - toward_dir * 58.0, 0.10 * dt).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "modulate:a", 0.55, 0.10 * dt)
			_action_tween.set_parallel(false)
			_action_tween.tween_interval(0.22 * dt)
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.22 * dt).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_action_tween.tween_property(visual, "modulate:a", 1.0, 0.22 * dt)
			_action_tween.set_parallel(false)
		&"block":
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x - toward_dir * 16.0, 0.08 * dt)
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.05, _base_scale.y * 0.94), 0.08 * dt)
			_action_tween.set_parallel(false)
			_action_tween.tween_interval(0.28 * dt)
			_action_tween.set_parallel(true)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.18 * dt)
			_action_tween.tween_property(visual, "scale", _base_scale, 0.18 * dt)
			_action_tween.set_parallel(false)
		&"buff":
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 0.94, _base_scale.y * 1.10), 0.14 * dt).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_action_tween.tween_interval(0.24 * dt)
			_action_tween.tween_property(visual, "scale", _base_scale, 0.18 * dt)
		_:
			_action_tween.tween_interval(0.3 * dt)

	_action_tween.tween_callback(_return_to_idle)


func play_approach(anim_name: StringName, toward_dir: float, lunge_px: float, duration_sec: float, with_afterimage: bool = false, is_feint: bool = false) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(anim_name)

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation = 0.0
	var dur: float = maxf(0.06, duration_sec)

	_action_tween = create_tween()
	if is_feint:
		var feint_p1: float = _clamp_x(home_position.x + toward_dir * (lunge_px * 0.45))
		var feint_p2: float = _clamp_x(home_position.x - toward_dir * 18.0)
		var feint_p3: float = _clamp_x(home_position.x + toward_dir * lunge_px)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", feint_p1, dur * 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.09, _base_scale.y * 0.90), dur * 0.30)
		_action_tween.tween_property(visual, "rotation_degrees", toward_dir * 6.5, dur * 0.30)
		_action_tween.set_parallel(false)
		_action_tween.tween_callback(_spawn_afterimage)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", feint_p2, dur * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.06, _base_scale.y * 0.92), dur * 0.22)
		_action_tween.tween_property(visual, "position:y", _base_visual_y + 8.0, dur * 0.22)
		_action_tween.tween_property(visual, "rotation_degrees", -toward_dir * 7.0, dur * 0.22)
		_action_tween.set_parallel(false)
		_action_tween.tween_callback(_spawn_afterimage)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", feint_p3, dur * 0.48).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.16, _base_scale.y * 0.91), dur * 0.36)
		_action_tween.tween_property(visual, "position:y", _base_visual_y - 12.0, dur * 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "rotation_degrees", toward_dir * 10.5, dur * 0.36)
		_action_tween.set_parallel(false)
	else:
		var is_heavy_app: bool = (anim_name == &"strike_heavy" or anim_name == &"super")
		var pullback: float = 34.0 if is_heavy_app else 20.0
		var squash_x: float = 1.12 if is_heavy_app else 1.08
		var squash_y: float = 0.86 if is_heavy_app else 0.90
		var back_x: float = _clamp_x(home_position.x - toward_dir * pullback)
		var target_x: float = _clamp_x(home_position.x + toward_dir * lunge_px)
		var mid_x: float = lerpf(back_x, target_x, 0.55)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", back_x, dur * 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * squash_x, _base_scale.y * squash_y), dur * 0.34)
		_action_tween.tween_property(visual, "position:y", _base_visual_y + 10.0, dur * 0.34)
		_action_tween.tween_property(visual, "rotation_degrees", -toward_dir * (8.5 if is_heavy_app else 4.5), dur * 0.34)
		if is_heavy_app:
			_action_tween.tween_property(visual, "modulate", Color(1.38, 1.32, 1.15, 1.0), dur * 0.34)
		_action_tween.set_parallel(false)
		if with_afterimage or is_heavy_app:
			_action_tween.tween_callback(_spawn_afterimage)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", mid_x, dur * 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.18, _base_scale.y * 0.90), dur * 0.32)
		_action_tween.tween_property(visual, "position:y", _base_visual_y - (18.0 if is_heavy_app else 9.0), dur * 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "rotation_degrees", toward_dir * (12.0 if is_heavy_app else 7.5), dur * 0.32)
		_action_tween.set_parallel(false)
		if with_afterimage or is_heavy_app:
			_action_tween.tween_callback(_spawn_afterimage)
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", target_x, dur * 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "position:y", _base_visual_y, dur * 0.34)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.12, _base_scale.y * 0.94), dur * 0.34)
		if is_heavy_app:
			_action_tween.tween_property(visual, "modulate", Color.WHITE, dur * 0.25)
		_action_tween.set_parallel(false)


func play_defend_brace(toward_dir: float, duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(&"block")

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation = 0.0
	var dur: float = maxf(0.08, duration_sec)

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x - toward_dir * 14.0), minf(0.09, dur * 0.35)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.06, _base_scale.y * 0.92), minf(0.09, dur * 0.35))
	_action_tween.tween_property(visual, "position:y", _base_visual_y + 6.0, minf(0.09, dur * 0.35))
	_action_tween.tween_property(visual, "rotation_degrees", -toward_dir * 4.5, minf(0.09, dur * 0.35))
	_action_tween.set_parallel(false)
	_action_tween.tween_interval(maxf(0.02, dur - minf(0.09, dur * 0.35)))


func play_parry_clash(toward_dir: float, hold_sec: float, return_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(&"parry")

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation_degrees = 0.0

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x + toward_dir * 52.0), 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.08, _base_scale.y * 0.94), 0.07)
	_action_tween.tween_property(visual, "rotation_degrees", toward_dir * 9.0, 0.07)
	_action_tween.tween_property(visual, "modulate", Color(1.5, 1.35, 0.75, 1.0), 0.07)
	_action_tween.set_parallel(false)
	_action_tween.tween_interval(maxf(0.02, hold_sec))
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", home_position.x, maxf(0.08, return_sec)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", _base_scale, maxf(0.08, return_sec))
	_action_tween.tween_property(visual, "rotation_degrees", 0.0, maxf(0.08, return_sec))
	_action_tween.tween_property(visual, "modulate", Color.WHITE, maxf(0.08, return_sec))
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_return_to_idle)


func play_dodge_evade(toward_dir: float, duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(&"dodge")

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation_degrees = 0.0
	var dur: float = maxf(0.10, duration_sec)
	_spawn_afterimage()

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x - toward_dir * 66.0), dur * 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "position:y", _base_visual_y + 22.0, dur * 0.30)
	_action_tween.tween_property(visual, "rotation_degrees", -toward_dir * 13.0, dur * 0.30)
	_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.06, _base_scale.y * 0.88), dur * 0.30)
	_action_tween.tween_property(visual, "modulate:a", 0.44, dur * 0.30)
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_spawn_afterimage)
	_action_tween.tween_interval(dur * 0.32)
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", home_position.x, dur * 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "position:y", _base_visual_y, dur * 0.38)
	_action_tween.tween_property(visual, "rotation_degrees", 0.0, dur * 0.38)
	_action_tween.tween_property(visual, "scale", _base_scale, dur * 0.38)
	_action_tween.tween_property(visual, "modulate:a", 1.0, dur * 0.38)
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_return_to_idle)


func play_recoil(away_dir: float, dist_px: float, duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	var dur: float = maxf(0.08, duration_sec)

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x + away_dir * dist_px), dur * 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 0.94, _base_scale.y * 1.06), dur * 0.35)
	_action_tween.tween_property(visual, "rotation_degrees", away_dir * 11.0, dur * 0.35)
	_action_tween.set_parallel(false)
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", home_position.x, dur * 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", _base_scale, dur * 0.65)
	_action_tween.tween_property(visual, "rotation_degrees", 0.0, dur * 0.65)
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_return_to_idle)


func play_flurry_step(toward_dir: float, step_idx: int, total_steps: int, step_sec: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(&"strike_flurry")

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	var dur: float = maxf(0.04, step_sec)
	if step_idx % 2 == 0 or step_idx == total_steps - 1:
		_spawn_afterimage()
	var is_last: bool = (step_idx == total_steps - 1)
	var reach: float = 112.0 if is_last else (78.0 + float(step_idx % 2) * 16.0)
	var height_off: float = -12.0 if is_last else (-8.0 if step_idx % 2 == 0 else 6.0)
	var tilt: float = toward_dir * (12.0 if is_last else (6.0 if step_idx % 2 == 0 else 10.5))

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x + toward_dir * reach), dur * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * (1.14 if is_last else 1.09), _base_scale.y * 0.93), dur * 0.55)
	_action_tween.tween_property(visual, "position:y", _base_visual_y + height_off, dur * 0.55)
	_action_tween.tween_property(visual, "rotation_degrees", tilt, dur * 0.55)
	_action_tween.set_parallel(false)
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", _clamp_x(home_position.x + toward_dir * 34.0), dur * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", _base_scale, dur * 0.45)
	_action_tween.tween_property(visual, "position:y", _base_visual_y, dur * 0.45)
	_action_tween.tween_property(visual, "rotation_degrees", 0.0, dur * 0.45)
	_action_tween.set_parallel(false)


func play_return_to_home(duration_sec: float = 0.20, move_x: bool = true) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true

	var visual: Node2D = _get_active_visual()
	var dur: float = maxf(0.06, duration_sec)
	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	if move_x:
		_action_tween.tween_property(self, "position:x", home_position.x, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if visual != null:
		_action_tween.tween_property(visual, "scale", _base_scale, dur)
		_action_tween.tween_property(visual, "position:y", _base_visual_y, dur)
		_action_tween.tween_property(visual, "rotation_degrees", 0.0, dur)
		_action_tween.tween_property(visual, "modulate", Color.WHITE, dur)
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_return_to_idle)


func play_hit(knock_dir: float, heavy: bool = false) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	_set_anim(&"hurt")
	_in_action = true

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	if heavy:
		_flash_tween.tween_property(visual, "modulate", Color(3.8, 3.8, 3.8, 1.0), 0.035)
		_flash_tween.tween_property(visual, "modulate", Color(1.9, 1.4, 1.1, 1.0), 0.05)
		_flash_tween.tween_property(visual, "modulate", Color.WHITE, 0.20)
	else:
		_flash_tween.tween_property(visual, "modulate", Color(2.8, 2.8, 2.8, 1.0), 0.04)
		_flash_tween.tween_property(visual, "modulate", Color.WHITE, 0.18)

	_kill_action_tween()
	var knock_px: float = 64.0 if heavy else 30.0
	var raw_target_x: float = home_position.x + knock_dir * knock_px
	var clamped_target_x: float = _clamp_x(raw_target_x)
	var hit_wall: bool = (absf(clamped_target_x - raw_target_x) > 6.0) or _is_cornered
	var impact_scale: Vector2 = Vector2(_base_scale.x * 0.84, _base_scale.y * 1.14) if hit_wall else Vector2(_base_scale.x * 0.90, _base_scale.y * 1.10)
	var tilt_deg: float = knock_dir * (14.0 if heavy else 7.5)
	var pop_y: float = _base_visual_y - (16.0 if heavy else 6.0)

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", clamped_target_x, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", impact_scale, 0.06)
	_action_tween.tween_property(visual, "position:y", pop_y, 0.06)
	_action_tween.tween_property(visual, "rotation_degrees", tilt_deg, 0.06)
	_action_tween.set_parallel(false)
	if hit_wall:
		var rebound_x: float = _clamp_x(clamped_target_x - knock_dir * (28.0 if heavy else 16.0))
		_action_tween.set_parallel(true)
		_action_tween.tween_property(self, "position:x", rebound_x, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.07, _base_scale.y * 0.93), 0.11)
		_action_tween.tween_property(visual, "position:y", _base_visual_y + 6.0, 0.11)
		_action_tween.set_parallel(false)
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", home_position.x, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(visual, "scale", _base_scale, 0.20)
	_action_tween.tween_property(visual, "position:y", _base_visual_y, 0.20)
	_action_tween.tween_property(visual, "rotation_degrees", 0.0, 0.20)
	_action_tween.set_parallel(false)
	_action_tween.tween_callback(_return_to_idle)


func play_ko(knock_dir: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_is_ko = true
	_in_action = true
	_kill_action_tween()
	_set_anim(&"ko")
	if aura_particles != null:
		aura_particles.emitting = false
	var visual: Node2D = _get_active_visual()
	_action_tween = create_tween()
	# Multi-phase KO launch & floor bounce
	_action_tween.set_parallel(true)
	_action_tween.tween_property(self, "position:x", home_position.x + knock_dir * 78.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if visual != null:
		_action_tween.tween_property(visual, "position:y", (-TARGET_HEIGHT_PX * 0.48) - 24.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.set_parallel(false)
	if visual != null:
		_action_tween.tween_property(visual, "position:y", -TARGET_HEIGHT_PX * 0.44, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func play_victory() -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	_set_anim(&"buff")
	var visual: Node2D = _get_active_visual()
	if visual != null:
		_action_tween = create_tween()
		_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 1.06, _base_scale.y * 1.08), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _return_to_idle() -> void:
	if _is_ko:
		return
	_in_action = false
	_set_anim(&"idle")
	var visual: Node2D = _get_active_visual()
	if visual != null:
		visual.scale = _base_scale
		visual.position.y = _base_visual_y
		visual.rotation_degrees = 0.0
		visual.modulate = Color.WHITE


func _set_anim(anim_name: StringName) -> void:
	if sprite == null or not sprite.visible or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation(&"idle"):
		sprite.play(&"idle")


func _spawn_afterimage() -> void:
	if sprite == null or not sprite.visible or sprite.sprite_frames == null or get_parent() == null:
		return
	var cur_anim: StringName = sprite.animation
	if not sprite.sprite_frames.has_animation(cur_anim) or sprite.sprite_frames.get_frame_count(cur_anim) == 0:
		return
	var ghost: Sprite2D = Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(cur_anim, sprite.frame)
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(boss_accent_color.r, boss_accent_color.g, boss_accent_color.b, 0.48) if (is_boss or is_rival) else Color(0.85, 0.92, 1.0, 0.45)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)
	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func _get_active_visual() -> Node2D:
	if sprite != null and sprite.visible:
		return sprite
	return fallback_sprite


func _kill_action_tween() -> void:
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
		_action_tween = null


func _kill_all_tweens() -> void:
	_kill_action_tween()
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
		_move_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
		_flash_tween = null


static func _make_ellipse(rx: float, ry: float, steps: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(steps):
		var a: float = TAU * float(i) / float(steps)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts

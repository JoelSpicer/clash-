extends Node2D
class_name FighterActor

const TARGET_HEIGHT_PX: float = 248.0

var sprite: AnimatedSprite2D = null
var fallback_sprite: Sprite2D = null
var shadow_poly: Polygon2D = null
var boss_aura: Polygon2D = null

var is_player_2: bool = false
var is_boss: bool = false
var home_position: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _action_tween: Tween = null
var _move_tween: Tween = null
var _flash_tween: Tween = null
var _idle_time: float = 0.0
var _is_ko: bool = false
var _in_action: bool = false


func _ready() -> void:
	_build_visual_nodes()


func _exit_tree() -> void:
	_kill_all_tweens()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko or _in_action:
		return
	_idle_time += delta * 3.4
	var breath_y: float = 1.0 + sin(_idle_time) * 0.025
	var breath_x: float = 1.0 - sin(_idle_time) * 0.012
	var visual: Node2D = _get_active_visual()
	if visual != null:
		visual.scale = Vector2(_base_scale.x * breath_x, _base_scale.y * breath_y)


func _build_visual_nodes() -> void:
	if shadow_poly == null:
		shadow_poly = Polygon2D.new()
		shadow_poly.name = "GroundShadow"
		shadow_poly.color = Color(0.0, 0.0, 0.0, 0.45)
		shadow_poly.polygon = _make_ellipse(68.0, 18.0, 20)
		add_child(shadow_poly)

	if boss_aura == null:
		boss_aura = Polygon2D.new()
		boss_aura.name = "BossAura"
		boss_aura.color = Color(0.95, 0.22, 0.18, 0.34)
		boss_aura.polygon = _make_ellipse(82.0, 24.0, 20)
		boss_aura.visible = false
		add_child(boss_aura)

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
	is_boss = false
	if character != null:
		for eq: EquipmentData in character.equipment:
			if eq is BossModifierData:
				is_boss = true
				break

	if boss_aura != null:
		boss_aura.visible = is_boss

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
		sprite.scale = _base_scale
		sprite.position = Vector2(0.0, -TARGET_HEIGHT_PX * 0.48)
		sprite.self_modulate = Color(1.16, 0.78, 0.78, 1.0) if is_boss else Color.WHITE
	else:
		sprite.visible = false
		fallback_sprite.visible = true
		fallback_sprite.flip_h = is_player_2
		if character != null and character.portrait != null:
			fallback_sprite.texture = character.portrait
			var fh: float = float(character.portrait.get_height())
			var sf: float = (TARGET_HEIGHT_PX * 0.75) / maxf(1.0, fh)
			_base_scale = Vector2(sf, sf)
			fallback_sprite.scale = _base_scale
			fallback_sprite.position = Vector2(0.0, -TARGET_HEIGHT_PX * 0.42)
			fallback_sprite.self_modulate = Color(1.16, 0.78, 0.78, 1.0) if is_boss else Color.WHITE


func set_home_position(pos: Vector2, animate: bool = true) -> void:
	home_position = pos
	if not animate or DisplayServer.get_name() == "headless":
		position = pos
		return
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func get_torso_global_position() -> Vector2:
	return global_position + Vector2(0.0, -TARGET_HEIGHT_PX * 0.52)


func play_action(anim_name: StringName, toward_dir: float, speed_mult: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or _is_ko:
		return
	_kill_action_tween()
	_in_action = true
	var dt: float = 1.0 / maxf(1.0, speed_mult)
	_set_anim(anim_name)

	var visual: Node2D = _get_active_visual()
	if visual == null:
		return
	visual.scale = _base_scale
	visual.rotation = 0.0

	_action_tween = create_tween()
	match anim_name:
		&"strike_heavy", &"super":
			var lunge_dist: float = 145.0 if anim_name == &"super" else 110.0
			_action_tween.tween_property(self, "position:x", home_position.x - toward_dir * 26.0, 0.09 * dt).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_action_tween.tween_callback(_spawn_afterimage)
			_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * lunge_dist, 0.12 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_action_tween.tween_interval(0.32 * dt)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.24 * dt).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		&"strike_flurry":
			for _i: int in range(3):
				_action_tween.tween_callback(_spawn_afterimage)
				_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * 86.0, 0.07 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * 38.0, 0.06 * dt)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.20 * dt).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		&"strike_light", &"counter":
			var dist: float = 95.0 if anim_name == &"counter" else 76.0
			_action_tween.tween_property(self, "position:x", home_position.x + toward_dir * dist, 0.10 * dt).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_action_tween.tween_interval(0.24 * dt)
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
			_action_tween.tween_property(self, "position:x", home_position.x - toward_dir * 16.0, 0.08 * dt)
			_action_tween.tween_interval(0.32 * dt)
			_action_tween.tween_property(self, "position:x", home_position.x, 0.18 * dt)
		&"buff":
			_action_tween.tween_property(visual, "scale", Vector2(_base_scale.x * 0.94, _base_scale.y * 1.10), 0.14 * dt).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_action_tween.tween_interval(0.24 * dt)
			_action_tween.tween_property(visual, "scale", _base_scale, 0.18 * dt)
		_:
			_action_tween.tween_interval(0.3 * dt)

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
	_flash_tween.tween_property(visual, "modulate", Color(2.6, 2.6, 2.6, 1.0), 0.05)
	_flash_tween.tween_property(visual, "modulate", Color.WHITE, 0.22)

	_kill_action_tween()
	var knock_px: float = 52.0 if heavy else 26.0
	_action_tween = create_tween()
	_action_tween.tween_property(self, "position:x", home_position.x + knock_dir * knock_px, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(self, "position:x", home_position.x, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_callback(_return_to_idle)


func play_ko(knock_dir: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_is_ko = true
	_in_action = true
	_kill_action_tween()
	_set_anim(&"ko")
	_action_tween = create_tween()
	_action_tween.tween_property(self, "position:x", home_position.x + knock_dir * 70.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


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
	ghost.modulate = Color(0.85, 0.92, 1.0, 0.45)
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

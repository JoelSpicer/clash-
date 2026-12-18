extends Control
class_name FighterSpritePreview
## Reusable full-body animated sprite widget for menus, VS screen, and victory screens.
## Renders ClassFactory SpriteFrames with subtle breathing / pose support and optional Boss aura.

const AURA_SHADER: Shader = preload("res://Data/Shaders/fighter_aura.gdshader")

var _sprite: AnimatedSprite2D = null
var _fallback: TextureRect = null
var _base_scale: Vector2 = Vector2.ONE
var _idle_time: float = 0.0
var _anim_name: StringName = &"idle"
var _flip_h: bool = false
var _animate_idle: bool = true
var _current_class: CharacterData.ClassType = CharacterData.ClassType.HEAVY
var _current_frames: SpriteFrames = null
var _current_portrait: Texture2D = null
var _aura_color: Color = Color(0.0, 0.0, 0.0, 0.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_ensure_nodes()
	resized.connect(_layout_sprite)
	_layout_sprite()


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "PreviewAnimatedSprite"
		_sprite.centered = true
		add_child(_sprite)
	if _fallback == null:
		_fallback = TextureRect.new()
		_fallback.name = "PreviewFallback"
		_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fallback.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fallback.visible = false
		add_child(_fallback)


func set_fighter(
	char_data: CharacterData,
	p_flip_h: bool = false,
	p_pose: StringName = &"idle",
	p_boss_aura: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void:
	if char_data == null:
		return
	var frames: SpriteFrames = char_data.sprite_frames
	if frames == null:
		frames = ClassFactory.get_class_sprite_frames(char_data.class_type)
	set_class_sprite(char_data.class_type, p_flip_h, p_pose, char_data.portrait, p_boss_aura, frames)


func set_class_sprite(
	class_type: CharacterData.ClassType,
	p_flip_h: bool = false,
	p_pose: StringName = &"idle",
	fallback_tex: Texture2D = null,
	p_boss_aura: Color = Color(0.0, 0.0, 0.0, 0.0),
	explicit_frames: SpriteFrames = null
) -> void:
	_ensure_nodes()
	_current_class = class_type
	_flip_h = p_flip_h
	_anim_name = p_pose
	_current_portrait = fallback_tex
	_aura_color = p_boss_aura
	_current_frames = explicit_frames if explicit_frames != null else ClassFactory.get_class_sprite_frames(class_type)
	_animate_idle = (p_pose != &"ko")

	if _current_frames != null and _current_frames.has_animation(p_pose) and _current_frames.get_frame_count(p_pose) > 0:
		_sprite.sprite_frames = _current_frames
		_sprite.flip_h = _flip_h
		_sprite.play(p_pose)
		_sprite.visible = true
		_fallback.visible = false
	elif _current_frames != null and _current_frames.has_animation(&"idle") and _current_frames.get_frame_count(&"idle") > 0:
		_sprite.sprite_frames = _current_frames
		_sprite.flip_h = _flip_h
		_sprite.play(&"idle")
		_sprite.visible = true
		_fallback.visible = false
	else:
		_sprite.visible = false
		_fallback.visible = true
		_fallback.texture = _current_portrait
		_fallback.flip_h = _flip_h

	_apply_aura_shader()
	_layout_sprite()


func set_pose(p_pose: StringName) -> void:
	_ensure_nodes()
	_anim_name = p_pose
	_animate_idle = (p_pose == &"idle")
	if _sprite == null or _current_frames == null:
		return
	if _current_frames.has_animation(p_pose) and _current_frames.get_frame_count(p_pose) > 0:
		_sprite.play(p_pose)
	elif _current_frames.has_animation(&"idle") and _current_frames.get_frame_count(&"idle") > 0:
		_sprite.play(&"idle")
	_layout_sprite()


func _apply_aura_shader() -> void:
	if _sprite == null:
		return
	if _aura_color.a > 0.05 and DisplayServer.get_name() != "headless":
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = AURA_SHADER
		mat.set_shader_parameter("rim_color", _aura_color)
		mat.set_shader_parameter("tint_color", _aura_color.lerp(Color.WHITE, 0.55))
		mat.set_shader_parameter("rim_strength", 0.95)
		mat.set_shader_parameter("tint_mix", 0.18)
		mat.set_shader_parameter("pulse_speed", 3.4)
		_sprite.material = mat
	elif DisplayServer.get_name() != "headless":
		var pal: Dictionary = PaletteCatalog.get_equipped_palette(_current_class)
		if str(pal.get("id", "default")) != "default":
			var pmat: ShaderMaterial = ShaderMaterial.new()
			pmat.shader = AURA_SHADER
			pmat.set_shader_parameter("rim_color", PaletteCatalog.to_color(pal.get("rim", []) as Array))
			pmat.set_shader_parameter("tint_color", PaletteCatalog.to_color(pal.get("tint", []) as Array))
			pmat.set_shader_parameter("rim_strength", float(pal.get("rim_strength", 0.85)))
			pmat.set_shader_parameter("tint_mix", float(pal.get("tint_mix", 0.30)))
			pmat.set_shader_parameter("pulse_speed", 2.2)
			_sprite.material = pmat
		else:
			_sprite.material = null
	else:
		_sprite.material = null


func _layout_sprite() -> void:
	if _sprite == null or not _sprite.visible or _sprite.sprite_frames == null:
		return
	var box: Vector2 = size
	if box.x < 10.0 or box.y < 10.0:
		box = custom_minimum_size
	if box.x < 10.0 or box.y < 10.0:
		box = Vector2(180.0, 180.0)

	var anim_key: StringName = _sprite.animation
	if not _sprite.sprite_frames.has_animation(anim_key) or _sprite.sprite_frames.get_frame_count(anim_key) == 0:
		return
	var tex: Texture2D = _sprite.sprite_frames.get_frame_texture(anim_key, 0)
	var tw: float = float(tex.get_width()) if tex != null and tex.get_width() > 0 else 256.0
	var th: float = float(tex.get_height()) if tex != null and tex.get_height() > 0 else 256.0
	var fit: float = minf((box.x * 0.94) / tw, (box.y * 0.94) / th)
	_base_scale = Vector2(fit, fit)
	_sprite.scale = _base_scale
	_sprite.position = box * 0.5


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or not _animate_idle:
		return
	if _sprite == null or not _sprite.visible:
		return
	_idle_time += delta * 3.1
	var by: float = 1.0 + sin(_idle_time) * 0.022
	var bx: float = 1.0 - sin(_idle_time) * 0.010
	_sprite.scale = Vector2(_base_scale.x * bx, _base_scale.y * by)

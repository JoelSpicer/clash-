extends Node

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

var _host_control: Control = null
var _title_label: Control = null
var _left_fighter: FighterSpritePreview = null
var _right_fighter: FighterSpritePreview = null
var _clash_timer: Timer = null
var _clash_tween: Tween = null


func _exit_tree() -> void:
	cleanup()


func cleanup() -> void:
	if _clash_timer != null and is_instance_valid(_clash_timer):
		_clash_timer.stop()
	if _clash_tween != null and _clash_tween.is_valid():
		_clash_tween.kill()
	_clash_tween = null


func setup(p_host_control: Control, p_title_label: Control) -> void:
	_host_control = p_host_control
	_title_label = p_title_label
	if _host_control == null or DisplayServer.get_name() == "headless":
		return

	var preset_paths: Array[String] = ContentRegistry.get_enabled_preset_paths("res://Data/Presets")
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
	_host_control.add_child(left_sp)
	if _title_label != null:
		_host_control.move_child(left_sp, _title_label.get_index())
	left_sp.set_fighter(p1_data, false, &"idle")
	_left_fighter = left_sp

	var right_sp: FighterSpritePreview = FighterSpritePreviewScript.new()
	right_sp.name = "RightFlankFighter"
	right_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_sp.anchor_left = 0.73
	right_sp.anchor_right = 0.97
	right_sp.anchor_top = 0.24
	right_sp.anchor_bottom = 0.84
	right_sp.modulate = Color(0.88, 0.94, 1.0, 0.85)
	_host_control.add_child(right_sp)
	if _title_label != null:
		_host_control.move_child(right_sp, _title_label.get_index())
	right_sp.set_fighter(p2_data, true, &"idle")
	_right_fighter = right_sp

	_clash_timer = Timer.new()
	_clash_timer.name = "BackgroundClashTimer"
	_clash_timer.one_shot = true
	_clash_timer.wait_time = 2.2
	_clash_timer.timeout.connect(_play_background_clash)
	add_child(_clash_timer)
	_clash_timer.start()


func _schedule_next_clash() -> void:
	if _clash_timer != null and is_instance_valid(_clash_timer) and is_inside_tree():
		_clash_timer.wait_time = randf_range(3.2, 5.5)
		_clash_timer.start()


func _set_flank_offset_x(fighter: FighterSpritePreview, dx: float) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	fighter.offset_left = dx
	fighter.offset_right = dx


func _spawn_menu_clash_spark(accent: Color) -> void:
	if _host_control == null or not _host_control.is_inside_tree():
		return
	var spark: ColorRect = ColorRect.new()
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spark.color = accent
	spark.anchor_left = 0.5
	spark.anchor_right = 0.5
	spark.anchor_top = 0.52
	spark.anchor_bottom = 0.52
	spark.offset_left = -36.0
	spark.offset_right = 36.0
	spark.offset_top = -36.0
	spark.offset_bottom = 36.0
	spark.pivot_offset = Vector2(36.0, 36.0)
	spark.rotation_degrees = 45.0
	spark.modulate.a = 0.72
	_host_control.add_child(spark)
	if _title_label != null:
		_host_control.move_child(spark, _title_label.get_index())

	var stw: Tween = create_tween().set_parallel(true)
	stw.tween_property(spark, "scale", Vector2(2.4, 2.4), 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	stw.tween_property(spark, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	stw.chain().tween_callback(spark.queue_free)


func _play_background_clash() -> void:
	if not is_inside_tree() or _left_fighter == null or _right_fighter == null:
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		_schedule_next_clash()
		return
	if _clash_tween != null and _clash_tween.is_valid():
		_clash_tween.kill()

	var left_attacks: bool = randi_range(0, 1) == 0
	var attacker: FighterSpritePreview = _left_fighter if left_attacks else _right_fighter
	var defender: FighterSpritePreview = _right_fighter if left_attacks else _left_fighter
	var atk_dir: float = 1.0 if left_attacks else -1.0
	var def_dir: float = -atk_dir

	var vp_w: float = get_viewport().get_visible_rect().size.x
	var lunge_px: float = clampf(vp_w * 0.16, 130.0, 230.0)
	var clash_kind: int = randi_range(0, 5)
	var base_mod: Color = Color(0.88, 0.94, 1.0, 0.85)
	var spark_col: Color = UITheme.ACCENT_CYAN if left_attacks else UITheme.OFFENCE_COL

	var atk_end: float = 0.0
	var def_end: float = 0.0
	_clash_tween = create_tween()
	match clash_kind:
		0:
			var strike_pose: StringName = &"strike_heavy" if randi_range(0, 1) == 0 else &"strike_light"
			attacker.set_pose(strike_pose)
			defender.set_pose(&"block")
			atk_end = atk_dir * lunge_px
			def_end = def_dir * (lunge_px * 0.22) - atk_dir * 26.0
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_dir * (lunge_px * 0.45), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_callback(func() -> void:
				defender.set_pose(&"hurt")
				_spawn_menu_clash_spark(spark_col)
			)
			_clash_tween.chain().tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), def_dir * (lunge_px * 0.45), def_end, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_interval(0.26)
		1:
			attacker.set_pose(&"strike_heavy")
			defender.set_pose(&"block")
			atk_end = atk_dir * lunge_px
			def_end = def_dir * (lunge_px * 0.58)
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_end, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_callback(func() -> void:
				_spawn_menu_clash_spark(Color(0.75, 0.88, 1.0))
			)
			_clash_tween.chain().tween_interval(0.32)
		2:
			attacker.set_pose(&"strike_heavy")
			defender.set_pose(&"parry")
			atk_end = atk_dir * (lunge_px * 0.92)
			def_end = def_dir * (lunge_px * 0.65)
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_end, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_callback(func() -> void:
				_spawn_menu_clash_spark(UITheme.FOIL_GOLD)
			)
			_clash_tween.chain().tween_interval(0.20)
			_clash_tween.chain().tween_callback(func() -> void:
				defender.set_pose(&"counter")
				attacker.set_pose(&"hurt")
				_spawn_menu_clash_spark(UITheme.FOIL_GOLD)
			)
			_clash_tween.chain().tween_interval(0.32)
		3:
			attacker.set_pose(&"strike_light")
			defender.set_pose(&"dodge")
			atk_end = atk_dir * (lunge_px * 1.05)
			def_end = def_dir * (lunge_px * 0.15) - atk_dir * 42.0
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_end, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_property(defender, "modulate:a", 0.48, 0.14)
			_clash_tween.chain().tween_interval(0.32)
			_clash_tween.chain().tween_property(defender, "modulate:a", base_mod.a, 0.18)
		4:
			attacker.set_pose(&"strike_flurry")
			defender.set_pose(&"strike_light")
			atk_end = atk_dir * (lunge_px * 0.78)
			def_end = def_dir * (lunge_px * 0.78)
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_end, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_callback(func() -> void: _spawn_menu_clash_spark(Color.WHITE))
			_clash_tween.chain().tween_interval(0.18)
			_clash_tween.chain().tween_callback(func() -> void: _spawn_menu_clash_spark(spark_col))
			_clash_tween.chain().tween_interval(0.28)
		_:
			attacker.set_pose(&"super" if randi_range(0, 1) == 0 else &"buff")
			defender.set_pose(&"parry" if randi_range(0, 1) == 0 else &"block")
			atk_end = atk_dir * (lunge_px * 0.72)
			def_end = def_dir * (lunge_px * 0.72)
			_clash_tween.set_parallel(true)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), 0.0, atk_end, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), 0.0, def_end, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_clash_tween.chain().tween_callback(func() -> void:
				_spawn_menu_clash_spark(UITheme.FOIL_GOLD)
			)
			_clash_tween.chain().tween_interval(0.38)

	_clash_tween.chain().set_parallel(true)
	_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(attacker, x), atk_end, 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_clash_tween.tween_method(func(x: float) -> void: _set_flank_offset_x(defender, x), def_end, 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_clash_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(_left_fighter):
			_left_fighter.modulate = base_mod
			_left_fighter.set_pose(&"idle")
			_set_flank_offset_x(_left_fighter, 0.0)
		if is_instance_valid(_right_fighter):
			_right_fighter.modulate = base_mod
			_right_fighter.set_pose(&"idle")
			_set_flank_offset_x(_right_fighter, 0.0)
		_schedule_next_clash()
	)

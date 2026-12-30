extends Node
class_name BattleClashAnimator

const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")

var _effects_ctrl: Node
var _clash_layer: Control
var _left_card: Control
var _right_card: Control
var _momentum_tracker: Control
var _momentum_base_x: float = 0.0
var _momentum_base_captured: bool = false
var _wall_crush_tween: Tween = null


func setup(
	effects_ctrl: Node,
	clash_layer: Control,
	left_card: Control,
	right_card: Control,
	momentum_tracker: Control
) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_effects_ctrl = effects_ctrl
	_clash_layer = clash_layer
	_left_card = left_card
	_right_card = right_card
	_momentum_tracker = momentum_tracker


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


func play_clash_animation(p1_card: ActionData, p2_card: ActionData, choreography: Dictionary = {}) -> void:
	var is_sequenced: bool = not choreography.is_empty()
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var dt_scale: float = 1.0 / maxf(0.5, spd)

	var card_size: Vector2 = Vector2(180, 250)
	_left_card.custom_minimum_size = card_size
	_right_card.custom_minimum_size = card_size
	_left_card.size = card_size
	_right_card.size = card_size
	_left_card.pivot_offset = card_size / 2.0
	_right_card.pivot_offset = card_size / 2.0

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var card_y: float = clampf(vp.y * 0.21, 124.0, 175.0)
	var left_flank_x: float = 22.0
	var right_flank_x: float = vp.x - card_size.x - 22.0
	var left_start_x: float = -card_size.x - 40.0
	var right_start_x: float = vp.x + 40.0

	var vs_icon: Control = _clash_layer.get_node_or_null("ClashIcon") as Control
	if vs_icon != null:
		vs_icon.visible = false

	if not is_sequenced:
		if p1_card != null and p1_card.is_super:
			await _effects_ctrl.call("play_super_cutin", 1, p1_card.display_name, GameManager.p1_data)
			if not is_inside_tree():
				return
		if p2_card != null and p2_card.is_super:
			await _effects_ctrl.call("play_super_cutin", 2, p2_card.display_name, GameManager.p2_data)
			if not is_inside_tree():
				return

		_clash_layer.visible = true
		var tw_l: Tween = _slam_card_to_flank(_left_card, p1_card, left_start_x, left_flank_x, card_y, -4.0, -2.0, 0.16 * dt_scale, 1.0)
		var tw_r: Tween = _slam_card_to_flank(_right_card, p2_card, right_start_x, right_flank_x, card_y, 4.0, 2.0, 0.16 * dt_scale, 1.0)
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
		_effects_ctrl.call("apply_camera_impact", 0.12 if is_big_clash else 0.08, 30.0 if is_big_clash else 20.0)
		_trigger_card_special_vfx(1, p1_card)
		_trigger_card_special_vfx(2, p2_card)
		if is_big_clash:
			_effects_ctrl.call("play_speed_lines", 0.40 * dt_scale, 0.44)
		AudioManager.play_sfx("hit_heavy", 0.08)
		flash_clash_screen(Color.WHITE, 0.55 if is_big_clash else 0.32, 0.28 * dt_scale)

		var settle_legacy: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		settle_legacy.tween_property(_left_card, "scale", Vector2(0.88, 0.88), 0.18 * dt_scale)
		settle_legacy.tween_property(_right_card, "scale", Vector2(0.88, 0.88), 0.18 * dt_scale)

		await get_tree().create_timer(1.05 * dt_scale).timeout
		if not is_inside_tree():
			return
	else:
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

		_left_card.visible = false
		_right_card.visible = false
		_clash_layer.visible = true

		if bool(plan["first_is_super"]) and first_card != null:
			await _effects_ctrl.call("play_super_cutin", first_id, first_card.display_name, first_data)
			if not is_inside_tree():
				return
		if simultaneous_reveal:
			if bool(plan["second_is_super"]) and second_card != null:
				await _effects_ctrl.call("play_super_cutin", second_id, second_card.display_name, second_data)
				if not is_inside_tree():
					return
			var sim_l: Tween = _slam_card_to_flank(_left_card, p1_card, left_start_x, left_flank_x, card_y, -4.0, -2.0, t_card_in, 1.1)
			var sim_r: Tween = _slam_card_to_flank(_right_card, p2_card, right_start_x, right_flank_x, card_y, 4.0, 2.0, t_card_in, 1.1)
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
			var first_disp: Control = _left_card if first_id == 1 else _right_card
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

			if bool(plan["second_is_super"]) and second_card != null:
				await _effects_ctrl.call("play_super_cutin", second_id, second_card.display_name, second_data)
				if not is_inside_tree():
					return
			if first_disp != null and first_disp.visible:
				var settle_first: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				settle_first.tween_property(first_disp, "scale", Vector2(0.88, 0.88), t_card_in)
			var second_disp: Control = _left_card if second_id == 1 else _right_card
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

		var settle_tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var winner_id_c: int = int(choreography.get("winner_id", 0))
		var left_won: bool = (winner_id_c == 1)
		var right_won: bool = (winner_id_c == 2)
		if _left_card.visible:
			_left_card.modulate = Color(1.0, 1.0, 1.0, 1.0) if (left_won or winner_id_c == 0) else Color(0.76, 0.78, 0.84, 1.0)
			if left_won:
				_left_card.scale = Vector2(1.06, 1.06)
			settle_tw.tween_property(_left_card, "scale", Vector2(0.88, 0.88), 0.16 * dt_scale)
		if _right_card.visible:
			_right_card.modulate = Color(1.0, 1.0, 1.0, 1.0) if (right_won or winner_id_c == 0) else Color(0.76, 0.78, 0.84, 1.0)
			if right_won:
				_right_card.scale = Vector2(1.06, 1.06)
			settle_tw.tween_property(_right_card, "scale", Vector2(0.88, 0.88), 0.16 * dt_scale)

		var outcome_kind: String = str(plan["outcome_kind"])
		var max_dmg: int = maxi(int(choreography.get("p1_dmg", 0)), int(choreography.get("p2_dmg", 0)))
		var is_super: bool = bool(plan["first_is_super"]) or bool(plan["second_is_super"])
		var punch_x: float = 1.0 if first_id == 1 else -1.0
		var beat3_elapsed: float = 0.0
		_trigger_card_special_vfx(1, p1_card)
		_trigger_card_special_vfx(2, p2_card)

		match outcome_kind:
			"parry", "reversal":
				_effects_ctrl.call("apply_camera_impact", 0.10, 18.0, Vector2(-punch_x * 16.0, 0.0))
				_effects_ctrl.call("play_speed_lines", 0.36 * dt_scale, 0.42)
				_effects_ctrl.call("dim_background", 0.50, 0.14 * dt_scale, 0.22 * dt_scale)
				_effects_ctrl.call("play_chroma_pulse", 5.0, 0.12 * dt_scale)
				flash_clash_screen(
					Color(1.0, 0.88, 0.3) if outcome_kind == "parry" else Color(0.35, 1.0, 0.85),
					0.26,
					0.22 * dt_scale
				)
			"guard_break", "wall_crush":
				_effects_ctrl.call("apply_camera_impact", 0.13, 26.0, Vector2(punch_x * 22.0, 0.0))
				_effects_ctrl.call("play_speed_lines", 0.40 * dt_scale, 0.46)
				_effects_ctrl.call("dim_background", 0.42, 0.18 * dt_scale, 0.26 * dt_scale)
				_effects_ctrl.call("play_chroma_pulse", 7.5, 0.15 * dt_scale)
				flash_clash_screen(Color.WHITE, 0.46, 0.26 * dt_scale)
			"flurry":
				var flurry_hits: int = int(plan["flurry_hits"])
				var step_dt: float = float(plan["flurry_step_dt"])
				for i: int in range(flurry_hits):
					if i < flurry_hits - 1:
						_effects_ctrl.call("apply_camera_impact", 0.03, 7.0, Vector2(punch_x * 7.0, 0.0))
						await get_tree().create_timer(step_dt).timeout
						if not is_inside_tree():
							return
						beat3_elapsed += step_dt
					else:
						if max_dmg >= 3 or is_super:
							_effects_ctrl.call("apply_camera_impact", 0.11, 20.0, Vector2(punch_x * 18.0, 0.0))
							_effects_ctrl.call("play_speed_lines", 0.36 * dt_scale, 0.42)
							_effects_ctrl.call("dim_background", 0.48, 0.14 * dt_scale, 0.22 * dt_scale)
							_effects_ctrl.call("play_chroma_pulse", 6.0, 0.14 * dt_scale)
							flash_clash_screen(Color.WHITE, 0.36, 0.24 * dt_scale)
						else:
							_effects_ctrl.call("apply_camera_impact", 0.05, 10.0, Vector2(punch_x * 10.0, 0.0))
			"hit", "trade":
				if max_dmg >= 3 or is_super:
					_effects_ctrl.call("apply_camera_impact", 0.12, 26.0, Vector2(punch_x * 20.0, 0.0))
					_effects_ctrl.call("play_speed_lines", 0.40 * dt_scale, 0.46)
					_effects_ctrl.call("dim_background", 0.44, 0.16 * dt_scale, 0.24 * dt_scale)
					_effects_ctrl.call("play_chroma_pulse", 6.5, 0.14 * dt_scale)
					flash_clash_screen(Color.WHITE, 0.46, 0.26 * dt_scale)
				else:
					_effects_ctrl.call("apply_camera_impact", 0.07, 14.0, Vector2(punch_x * 11.0, 0.0))
					flash_clash_screen(Color.WHITE, 0.26, 0.20 * dt_scale)
			"block":
				_effects_ctrl.call("apply_camera_impact", 0.03, 7.0, Vector2(punch_x * 6.0, 0.0))
			"dodge":
				_effects_ctrl.call("apply_camera_impact", 0.02, 0.0)
			_:
				pass

		var beat3_total: float = float(plan["t_impact"]) + float(plan["t_retal"]) + float(plan["t_ring_shift"])
		var remaining: float = maxf(0.20 * dt_scale, beat3_total - beat3_elapsed)
		await get_tree().create_timer(remaining).timeout
		if not is_inside_tree():
			return

	_left_card.rotation_degrees = 0.0
	_right_card.rotation_degrees = 0.0
	_left_card.modulate = Color.WHITE
	_right_card.modulate = Color.WHITE
	_clash_layer.visible = false
	GameManager.clash_animation_finished.emit()


func flash_clash_screen(flash_color: Color, peak_alpha: float, fade_duration: float) -> void:
	if _clash_layer == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	var flash: ColorRect = ColorRect.new()
	flash.color = flash_color
	flash.modulate.a = peak_alpha
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clash_layer.add_child(flash)

	var f_tween: Tween = create_tween()
	f_tween.tween_property(flash, "modulate:a", 0.0, maxf(0.08, fade_duration))
	f_tween.tween_callback(flash.queue_free)


func play_wall_crush_shake(target_id: int) -> void:
	_effects_ctrl.call("apply_camera_impact", 0.05, 15.0)
	_effects_ctrl.call("play_speed_lines", 0.32, 0.38)
	if not _momentum_tracker:
		return
	if not _momentum_base_captured:
		_momentum_base_x = _momentum_tracker.position.x
		_momentum_base_captured = true
	if _wall_crush_tween != null and _wall_crush_tween.is_valid():
		_wall_crush_tween.kill()
		_momentum_tracker.position.x = _momentum_base_x
	var shake_dir: float = -10.0 if target_id == 1 else 10.0
	_wall_crush_tween = create_tween()
	_wall_crush_tween.tween_property(_momentum_tracker, "position:x", _momentum_base_x + shake_dir, 0.05)
	_wall_crush_tween.tween_property(_momentum_tracker, "position:x", _momentum_base_x, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _trigger_card_special_vfx(actor_id: int, card: ActionData) -> void:
	if card == null or _effects_ctrl == null:
		return
	if card.charge_value > 0 or card.discharge_target != ActionData.DischargeTarget.NONE:
		_effects_ctrl.call("play_ki_action_vfx", actor_id, card)
	if card.is_smoke or card.is_ambush:
		_effects_ctrl.call("play_shinobi_action_vfx", actor_id, card)
	if card.trap_condition != ActionData.TrapCondition.NONE:
		_effects_ctrl.call("play_duelist_trap_vfx", actor_id, card)

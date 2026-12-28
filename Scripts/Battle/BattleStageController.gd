extends Node2D
class_name BattleStageController

const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")
const BattleStageAtmosphereScript = preload("res://Scripts/Battle/BattleStageAtmosphere.gd")
const SUPER_CUTIN_SEC: float = 0.87

var host_layer: CanvasLayer = null
var _effects_ctrl: Node = null
var p1_actor: FighterActor = null
var p2_actor: FighterActor = null
var _arena_fx_root: Node2D = null
var _stage_ambient_visual: _StageAmbientVisual = null
var _vfx_root: Node2D = null
var _atmosphere: Node = null
var _choreographed_this_clash: bool = false
var _choreo_tween: Tween = null
var _last_layout: Dictionary = {}
var _framing_tween: Tween = null


class _StageAmbientVisual extends Node2D:
	var floor_y: float = 466.0
	var target_focal_x: float = 576.0
	var current_focal_x: float = 576.0
	var target_span_x: float = 400.0
	var current_span_x: float = 400.0
	var arena_key: String = "ring"
	var corner_pressure: float = 0.0
	var initialized: bool = false

	func _process(delta: float) -> void:
		if DisplayServer.get_name() == "headless":
			return
		var dx: float = absf(target_focal_x - current_focal_x)
		var ds: float = absf(target_span_x - current_span_x)
		if dx > 0.4 or ds > 0.4:
			var t: float = minf(1.0, delta * 7.5)
			current_focal_x = lerpf(current_focal_x, target_focal_x, t)
			current_span_x = lerpf(current_span_x, target_span_x, t)
			if absf(target_focal_x - current_focal_x) <= 0.4:
				current_focal_x = target_focal_x
			if absf(target_span_x - current_span_x) <= 0.4:
				current_span_x = target_span_x
			queue_redraw()

	func update_layout(layout: Dictionary, p_arena_name: String, animate: bool = true) -> void:
		floor_y = float(layout.get("floor_y", 466.0))
		target_focal_x = float(layout.get("focal_x", 576.0))
		var p1_x: float = float(layout.get("p1_x", 432.0))
		var p2_x: float = float(layout.get("p2_x", 720.0))
		target_span_x = maxf(180.0, absf(p2_x - p1_x) + 110.0)
		corner_pressure = float(layout.get("corner_pressure", 0.0))
		arena_key = p_arena_name.to_lower()
		if not initialized or not animate:
			current_focal_x = target_focal_x
			current_span_x = target_span_x
			initialized = true
		queue_redraw()

	func _arena_light_tint() -> Color:
		if arena_key.find("dojo") != -1 or arena_key.find("colosseum") != -1:
			return Color(1.0, 0.84, 0.58, 1.0)
		if arena_key.find("street") != -1 or arena_key.find("subway") != -1 or arena_key.find("rooftop") != -1:
			return Color(0.56, 0.86, 1.0, 1.0)
		return Color(1.0, 0.96, 0.88, 1.0)

	func _draw_soft_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
		const SEGMENTS: int = 28
		var pts: PackedVector2Array = PackedVector2Array()
		pts.resize(SEGMENTS)
		for i: int in range(SEGMENTS):
			var ang: float = TAU * float(i) / float(SEGMENTS)
			pts[i] = center + Vector2(cos(ang) * rx, sin(ang) * ry)
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		var center: Vector2 = Vector2(current_focal_x, floor_y + 4.0)
		var shadow_rx_factors: Array[float] = [0.56, 0.46, 0.37, 0.28]
		var shadow_rys: Array[float] = [28.0, 22.0, 17.0, 13.0]
		var shadow_alphas: Array[float] = [0.045, 0.045, 0.05, 0.055]
		for i: int in range(shadow_rx_factors.size()):
			var col: Color = Color(0.01, 0.02, 0.04, shadow_alphas[i])
			_draw_soft_ellipse(center, current_span_x * shadow_rx_factors[i], shadow_rys[i], col)

		var tint: Color = _arena_light_tint()
		_draw_soft_ellipse(center + Vector2(0.0, -2.0), current_span_x * 0.36, 16.0, Color(tint.r, tint.g, tint.b, 0.035))
		_draw_soft_ellipse(center + Vector2(0.0, -2.0), current_span_x * 0.20, 9.0, Color(tint.r, tint.g, tint.b, 0.045))


func setup(p_host_layer: CanvasLayer, p_effects_ctrl: Node = null) -> void:
	host_layer = p_host_layer
	_effects_ctrl = p_effects_ctrl
	z_index = -50

	_arena_fx_root = Node2D.new()
	_arena_fx_root.name = "ArenaAtmosphereRoot"
	_arena_fx_root.z_index = -10
	add_child(_arena_fx_root)

	_stage_ambient_visual = _StageAmbientVisual.new()
	_stage_ambient_visual.name = "StageAmbientVisual"
	_stage_ambient_visual.z_index = -15
	add_child(_stage_ambient_visual)

	p1_actor = FighterActorScript.new()
	p1_actor.name = "P1_FighterActor"
	add_child(p1_actor)

	p2_actor = FighterActorScript.new()
	p2_actor.name = "P2_FighterActor"
	add_child(p2_actor)

	_vfx_root = Node2D.new()
	_vfx_root.name = "ClashVFXRoot"
	_vfx_root.z_index = 25
	add_child(_vfx_root)

	_atmosphere = BattleStageAtmosphereScript.new()
	_atmosphere.name = "BattleStageAtmosphere"
	add_child(_atmosphere)
	_atmosphere.call("setup", host_layer, _arena_fx_root, _vfx_root)

	setup_arena_atmosphere(GameManager.current_environment_name if GameManager != null else "Ring")

	if not GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.connect(_on_damage_dealt)
	if not GameManager.healing_received.is_connected(_on_healing_received):
		GameManager.healing_received.connect(_on_healing_received)
	if not GameManager.status_applied.is_connected(_on_status_applied):
		GameManager.status_applied.connect(_on_status_applied)
	if not GameManager.wall_crush_occurred.is_connected(_on_wall_crush):
		GameManager.wall_crush_occurred.connect(_on_wall_crush)
	if not GameManager.combat_callout.is_connected(_on_combat_callout):
		GameManager.combat_callout.connect(_on_combat_callout)
	if not GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.connect(_on_game_over)
	if not GameManager.state_changed.is_connected(_on_state_changed):
		GameManager.state_changed.connect(_on_state_changed)


func _exit_tree() -> void:
	if _choreo_tween != null and _choreo_tween.is_valid():
		_choreo_tween.kill()
		_choreo_tween = null
	if _framing_tween != null and _framing_tween.is_valid():
		_framing_tween.kill()
		_framing_tween = null
	if GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.disconnect(_on_damage_dealt)
	if GameManager.healing_received.is_connected(_on_healing_received):
		GameManager.healing_received.disconnect(_on_healing_received)
	if GameManager.status_applied.is_connected(_on_status_applied):
		GameManager.status_applied.disconnect(_on_status_applied)
	if GameManager.wall_crush_occurred.is_connected(_on_wall_crush):
		GameManager.wall_crush_occurred.disconnect(_on_wall_crush)
	if GameManager.combat_callout.is_connected(_on_combat_callout):
		GameManager.combat_callout.disconnect(_on_combat_callout)
	if GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.disconnect(_on_game_over)
	if GameManager.state_changed.is_connected(_on_state_changed):
		GameManager.state_changed.disconnect(_on_state_changed)


func _on_state_changed(new_state: GameManager.State) -> void:
	if new_state == GameManager.State.SELECTION or new_state == GameManager.State.SETUP:
		_choreographed_this_clash = false


func initialize_fighters(p1_data: CharacterData, p2_data: CharacterData) -> void:
	if p1_actor != null:
		p1_actor.setup(p1_data, false)
	if p2_actor != null:
		p2_actor.setup(p2_data, true)
	update_momentum_positions(GameManager.state.momentum, false)


static func compute_stage_positions(vp: Vector2, momentum_val: int, total_slots: int) -> Dictionary:
	var slots: int = maxi(2, total_slots)
	var left_wall_x: float = vp.x * 0.04
	var right_wall_x: float = vp.x * 0.96
	var wall_pad: float = clampf(vp.x * 0.055, 50.0, 68.0)
	var floor_y: float = vp.y * 0.72
	var min_x: float = left_wall_x + wall_pad
	var max_x: float = right_wall_x - wall_pad

	var slot_xs: Array[float] = []
	for i: int in range(slots):
		var t: float = float(i) / float(slots - 1)
		slot_xs.append(lerpf(max_x, min_x, t))

	var p1_x: float = vp.x * 0.5
	var p2_x: float = vp.x * 0.5
	var focal_x: float = vp.x * 0.5
	var corner_pressure: float = 0.0
	var cornered_player: int = 0
	var near_wall_player: int = 0

	if momentum_val <= 0:
		var neutral_half: float = clampf(vp.x * 0.145, 128.0, 182.0)
		p1_x = vp.x * 0.5 - neutral_half
		p2_x = vp.x * 0.5 + neutral_half
	else:
		var clamped_mom: int = clampi(momentum_val, 1, slots)
		var norm: float = clampf(float(clamped_mom - 1) / float(slots - 1), 0.0, 1.0)
		var edge_closeness: float = absf(norm - 0.5) * 2.0
		var mid_gap: float = clampf(vp.x * 0.25, 220.0, 310.0)
		var wall_gap: float = clampf(vp.x * 0.145, 148.0, 196.0)
		var pair_gap: float = lerpf(mid_gap, wall_gap, edge_closeness)

		if clamped_mom == 1:
			p2_x = max_x
			p1_x = p2_x - pair_gap
			focal_x = (p1_x + p2_x) * 0.5
			cornered_player = 2
			near_wall_player = 2
			corner_pressure = 1.0
		elif clamped_mom == slots:
			p1_x = min_x
			p2_x = p1_x + pair_gap
			focal_x = (p1_x + p2_x) * 0.5
			cornered_player = 1
			near_wall_player = 1
			corner_pressure = 1.0
		else:
			focal_x = lerpf(max_x - pair_gap * 0.5, min_x + pair_gap * 0.5, norm)
			p1_x = clampf(focal_x - pair_gap * 0.5, min_x, max_x - pair_gap)
			p2_x = p1_x + pair_gap
			focal_x = (p1_x + p2_x) * 0.5
			if clamped_mom <= 2:
				near_wall_player = 2
				corner_pressure = 0.55
			elif clamped_mom >= slots - 1:
				near_wall_player = 1
				corner_pressure = 0.55
			else:
				corner_pressure = clampf(edge_closeness * 0.35, 0.0, 0.35)

	var camera_focus_offset_x: float = (focal_x - vp.x * 0.5) * 0.14
	var camera_zoom_boost: float = 0.045 if cornered_player != 0 else (0.02 if near_wall_player != 0 else 0.0)
	var bg_pan_norm: float = clampf((focal_x - vp.x * 0.5) / maxf(1.0, (max_x - min_x) * 0.36), -1.0, 1.0)

	return {
		"vp_x": vp.x,
		"vp_y": vp.y,
		"p1_x": p1_x,
		"p2_x": p2_x,
		"floor_y": floor_y,
		"left_wall_x": left_wall_x,
		"right_wall_x": right_wall_x,
		"wall_pad": wall_pad,
		"focal_x": focal_x,
		"corner_pressure": corner_pressure,
		"cornered_player": cornered_player,
		"near_wall_player": near_wall_player,
		"camera_focus_offset_x": camera_focus_offset_x,
		"camera_zoom_boost": camera_zoom_boost,
		"bg_pan_norm": bg_pan_norm,
		"slot_xs": slot_xs,
	}


static func compute_contact_lunge_px(attacker_x: float, defender_x: float, contact_margin: float = 54.0) -> float:
	return clampf(absf(defender_x - attacker_x) - contact_margin, 24.0, 240.0)


func update_momentum_positions(momentum_val: int, animate: bool = true, move_duration: float = 0.28) -> void:
	if p1_actor == null or p2_actor == null or host_layer == null:
		return
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
	var total_slots: int = maxi(2, GameManager.TOTAL_MOMENTUM_SLOTS)
	var layout: Dictionary = compute_stage_positions(vp, momentum_val, total_slots)
	_last_layout = layout

	var floor_y: float = float(layout["floor_y"])
	var left_wall_x: float = float(layout["left_wall_x"])
	var right_wall_x: float = float(layout["right_wall_x"])
	var wall_pad: float = float(layout["wall_pad"])
	var p1_x: float = float(layout["p1_x"])
	var p2_x: float = float(layout["p2_x"])
	var cornered_p: int = int(layout["cornered_player"])
	var near_wall_p: int = int(layout["near_wall_player"])

	p1_actor.set_arena_bounds(left_wall_x + wall_pad, right_wall_x - wall_pad)
	p2_actor.set_arena_bounds(left_wall_x + wall_pad, right_wall_x - wall_pad)
	p1_actor.set_cornered_state(cornered_p == 1, near_wall_p == 1)
	p2_actor.set_cornered_state(cornered_p == 2, near_wall_p == 2)

	if animate and absf(p1_x - p1_actor.position.x) >= 18.0:
		_spawn_foot_dust(p1_actor.position, 1.0 if p1_x > p1_actor.position.x else -1.0)
	if animate and absf(p2_x - p2_actor.position.x) >= 18.0:
		_spawn_foot_dust(p2_actor.position, 1.0 if p2_x > p2_actor.position.x else -1.0)

	p1_actor.set_home_position(Vector2(p1_x, floor_y), animate, move_duration)
	p2_actor.set_home_position(Vector2(p2_x, floor_y), animate, move_duration)

	if _stage_ambient_visual != null:
		_stage_ambient_visual.update_layout(layout, GameManager.current_environment_name if GameManager != null else "Ring", animate)

	var cam_off_x: float = float(layout["camera_focus_offset_x"])
	var cam_zoom_b: float = float(layout["camera_zoom_boost"])
	var bg_pan_norm: float = float(layout.get("bg_pan_norm", 0.0))
	if _effects_ctrl != null and _effects_ctrl.has_method("set_stage_framing"):
		_effects_ctrl.call("set_stage_framing", cam_off_x, cam_zoom_b, bg_pan_norm, cornered_p, near_wall_p)

	# Apply gentle corner-pressure framing directly on the stage node so HUD stays unclipped
	if DisplayServer.get_name() != "headless":
		var reduce: bool = (SettingsManager != null and SettingsManager.is_reduce_motion())
		var target_scale: float = 1.0 if reduce else (1.0 + cam_zoom_b)
		var target_pos: Vector2 = Vector2.ZERO
		if not reduce:
			var pivot_x: float = vp.x * 0.5
			var pivot_y: float = floor_y * 0.72
			target_pos = Vector2(
				pivot_x * (1.0 - target_scale) - cam_off_x * 0.55,
				pivot_y * (1.0 - target_scale)
			)
		if _framing_tween != null and _framing_tween.is_valid():
			_framing_tween.kill()
		if animate:
			_framing_tween = create_tween().set_parallel(true)
			_framing_tween.tween_property(self, "scale", Vector2(target_scale, target_scale), maxf(0.18, move_duration)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_framing_tween.tween_property(self, "position", target_pos, maxf(0.18, move_duration)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			scale = Vector2(target_scale, target_scale)
			position = target_pos


static func compute_reveal_plan(p1_card: ActionData, p2_card: ActionData, choreography: Dictionary, dt: float) -> Dictionary:
	var outcome_kind: String = str(choreography.get("outcome_kind", "positioning"))
	var initiator_id: int = int(choreography.get("initiator_id", 0))
	var winner_id: int = int(choreography.get("winner_id", 0))
	var p1_hits: int = int(choreography.get("p1_hits", 1))
	var p2_hits: int = int(choreography.get("p2_hits", 1))
	var p1_retal: int = int(choreography.get("p1_retaliated", 0))
	var p2_retal: int = int(choreography.get("p2_retaliated", 0))
	var p1_feint: bool = bool(choreography.get("p1_feint", false))
	var p2_feint: bool = bool(choreography.get("p2_feint", false))

	var simultaneous_reveal: bool = (outcome_kind == "trade")
	var first_id: int = 1
	if initiator_id == 1 or initiator_id == 2:
		first_id = initiator_id
	elif winner_id == 1 or winner_id == 2:
		first_id = winner_id
	var second_id: int = 3 - first_id

	var first_card: ActionData = p1_card if first_id == 1 else p2_card
	var second_card: ActionData = p1_card if second_id == 1 else p2_card
	var first_is_super: bool = (first_card != null and first_card.is_super)
	var second_is_super: bool = (second_card != null and second_card.is_super)
	var has_feint: bool = (p1_feint and first_id == 1) or (p2_feint and first_id == 2)

	var t_card_in: float = 0.16 * dt
	var first_super_sec: float = SUPER_CUTIN_SEC if first_is_super else 0.0
	var second_super_sec: float = SUPER_CUTIN_SEC if second_is_super else 0.0
	var t_beat1_hold: float = (0.42 if has_feint else 0.30) * dt
	var t_beat1_total: float = first_super_sec + (second_super_sec if simultaneous_reveal else 0.0) + t_card_in + t_beat1_hold
	var t_beat2_hold: float = 0.0 if simultaneous_reveal else 0.30 * dt
	var t_beat2_total: float = 0.0 if simultaneous_reveal else (second_super_sec + t_card_in + t_beat2_hold)

	var flurry_attacker_id: int = initiator_id if initiator_id != 0 else (1 if p1_hits >= p2_hits else 2)
	var flurry_hits: int = clampi(p1_hits if flurry_attacker_id == 1 else p2_hits, 2, 6)
	var flurry_step_dt: float = 0.13 * dt

	var t_impact: float = 0.32 * dt
	if outcome_kind == "flurry":
		t_impact = float(flurry_hits - 1) * flurry_step_dt + 0.22 * dt
	elif outcome_kind in ["parry", "reversal", "guard_break", "wall_crush"]:
		t_impact = 0.40 * dt

	var has_retaliate: bool = (p1_retal > 0 or p2_retal > 0)
	var t_retal: float = 0.20 * dt if has_retaliate else 0.0
	var t_ring_shift: float = 0.34 * dt
	var total_duration: float = t_beat1_total + t_beat2_total + t_impact + t_retal + t_ring_shift

	return {
		"outcome_kind": outcome_kind,
		"initiator_id": initiator_id,
		"winner_id": winner_id,
		"simultaneous_reveal": simultaneous_reveal,
		"first_id": first_id,
		"second_id": second_id,
		"first_card": first_card,
		"second_card": second_card,
		"first_is_super": first_is_super,
		"second_is_super": second_is_super,
		"has_feint": has_feint,
		"t_card_in": t_card_in,
		"first_super_sec": first_super_sec,
		"second_super_sec": second_super_sec,
		"t_beat1_hold": t_beat1_hold,
		"t_beat1_total": t_beat1_total,
		"t_beat2_hold": t_beat2_hold,
		"t_beat2_total": t_beat2_total,
		"flurry_attacker_id": flurry_attacker_id,
		"flurry_hits": flurry_hits,
		"flurry_step_dt": flurry_step_dt,
		"t_impact": t_impact,
		"has_retaliate": has_retaliate,
		"t_retal": t_retal,
		"t_ring_shift": t_ring_shift,
		"total_duration": total_duration,
	}


func play_clash_choreography(p1_card: ActionData, p2_card: ActionData, choreography: Dictionary = {}) -> float:
	if _choreo_tween != null and _choreo_tween.is_valid():
		_choreo_tween.kill()
		_choreo_tween = null

	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var dt: float = 1.0 / maxf(0.5, spd)

	if DisplayServer.get_name() == "headless" or choreography.is_empty() or p1_actor == null or p2_actor == null:
		_choreographed_this_clash = false
		if p1_actor != null and p1_card != null:
			var p1_anim: StringName = FighterAnimResolver.resolve_action_anim(p1_card)
			p1_actor.play_action(p1_anim, 1.0, spd)
		if p2_actor != null and p2_card != null:
			var p2_anim: StringName = FighterAnimResolver.resolve_action_anim(p2_card)
			p2_actor.play_action(p2_anim, -1.0, spd)
		return 0.0

	_choreographed_this_clash = true

	var plan: Dictionary = compute_reveal_plan(p1_card, p2_card, choreography, dt)
	var outcome_kind: String = str(plan["outcome_kind"])
	var initiator_id: int = int(plan["initiator_id"])
	var simultaneous_reveal: bool = bool(plan["simultaneous_reveal"])
	var first_id: int = int(plan["first_id"])
	var second_id: int = int(plan["second_id"])
	var first_card: ActionData = plan["first_card"] as ActionData
	var second_card: ActionData = plan["second_card"] as ActionData
	var has_feint: bool = bool(plan["has_feint"])
	var t_card_in: float = float(plan["t_card_in"])
	var first_super_sec: float = float(plan["first_super_sec"])
	var second_super_sec: float = float(plan["second_super_sec"])
	var t_beat1_hold: float = float(plan["t_beat1_hold"])
	var t_beat2_hold: float = float(plan["t_beat2_hold"])
	var flurry_attacker_id: int = int(plan["flurry_attacker_id"])
	var flurry_hits: int = int(plan["flurry_hits"])
	var flurry_step_dt: float = float(plan["flurry_step_dt"])
	var t_impact: float = float(plan["t_impact"])
	var has_retaliate: bool = bool(plan["has_retaliate"])
	var t_retal: float = float(plan["t_retal"])
	var t_ring_shift: float = float(plan["t_ring_shift"])

	var p1_dmg: int = int(choreography.get("p1_dmg", 0))
	var p2_dmg: int = int(choreography.get("p2_dmg", 0))
	var p1_parry: bool = bool(choreography.get("p1_parry", false))
	var p2_parry: bool = bool(choreography.get("p2_parry", false))
	var p1_dodged: bool = bool(choreography.get("p1_dodged", false))
	var p2_dodged: bool = bool(choreography.get("p2_dodged", false))
	var p1_rev: bool = bool(choreography.get("p1_reversal", false))
	var p2_rev: bool = bool(choreography.get("p2_reversal", false))
	var p1_retal: int = int(choreography.get("p1_retaliated", 0))
	var wall_crush_target: int = int(choreography.get("wall_crush_target", 0))
	var post_mom: int = int(choreography.get("post_mom", GameManager.state.momentum))
	var p1_feint: bool = bool(choreography.get("p1_feint", false))
	var p2_feint: bool = bool(choreography.get("p2_feint", false))

	_choreo_tween = create_tween()

	# --- BEAT 1: ATTACK / FIRST REVEAL ---
	var beat1_pre_wait: float = first_super_sec + (second_super_sec if simultaneous_reveal else 0.0)
	if first_super_sec > 0.0 or (simultaneous_reveal and second_super_sec > 0.0):
		AudioManager.play_sfx("super_unleash", 0.03)
	if beat1_pre_wait > 0.0:
		_choreo_tween.tween_interval(beat1_pre_wait)
	var beat1_action_dur: float = t_card_in + t_beat1_hold
	_choreo_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if simultaneous_reveal:
			var trade_lunge: float = compute_contact_lunge_px(p1_actor.home_position.x, p2_actor.home_position.x, 76.0) * 0.58
			if p1_actor != null:
				p1_actor.play_approach(FighterAnimResolver.resolve_action_anim(p1_card), 1.0, trade_lunge, beat1_action_dur, true, p1_feint)
			if p2_actor != null:
				p2_actor.play_approach(FighterAnimResolver.resolve_action_anim(p2_card), -1.0, trade_lunge, beat1_action_dur, true, p2_feint)
		else:
			var first_actor: FighterActor = _get_actor(first_id)
			var other_actor: FighterActor = _get_actor(second_id)
			var first_dir: float = 1.0 if first_id == 1 else -1.0
			var first_anim: StringName = FighterAnimResolver.resolve_action_anim(first_card)
			if first_actor != null:
				if (first_card != null and first_card.type == ActionData.Type.OFFENCE) or initiator_id == first_id:
					var is_big: bool = (first_card != null and (first_card.is_super or first_card.damage >= 3 or first_card.guard_break))
					var contact_margin: float = 42.0 if (first_card != null and first_card.is_super) else (48.0 if is_big else 58.0)
					var approach_px: float = 92.0
					if other_actor != null:
						approach_px = compute_contact_lunge_px(first_actor.home_position.x, other_actor.home_position.x, contact_margin)
					first_actor.play_approach(first_anim, first_dir, approach_px, beat1_action_dur, is_big, has_feint)
					_spawn_foot_dust(first_actor.position, first_dir)
					AudioManager.play_whoosh(1.12 if is_big else 1.28)
					if has_feint:
						_spawn_hit_sparks(first_actor.get_torso_global_position(), first_dir, Color(0.45, 0.95, 1.0), 8, 210.0)
				else:
					first_actor.play_action(first_anim, first_dir, spd)
	)
	_choreo_tween.tween_interval(beat1_action_dur)

	# --- BEAT 2: DEFENCE / SECOND REVEAL ---
	if not simultaneous_reveal:
		if second_super_sec > 0.0:
			_choreo_tween.tween_callback(func() -> void: AudioManager.play_sfx("super_unleash", 0.03))
			_choreo_tween.tween_interval(second_super_sec)
		var beat2_action_dur: float = t_card_in + t_beat2_hold
		_choreo_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			var def_actor: FighterActor = _get_actor(second_id)
			var def_dir: float = 1.0 if second_id == 1 else -1.0
			if def_actor == null:
				return
			var flurry_blocked: bool = (outcome_kind == "flurry" and ((flurry_attacker_id == 1 and p1_dmg == 0) or (flurry_attacker_id == 2 and p2_dmg == 0)))
			if outcome_kind in ["block", "guard_break"] or flurry_blocked:
				def_actor.play_defend_brace(def_dir, beat2_action_dur + t_impact)
			elif outcome_kind == "parry":
				def_actor.play_approach(&"parry", def_dir, 26.0, beat2_action_dur, false, false)
			elif outcome_kind == "dodge":
				def_actor.play_approach(&"dodge", -def_dir, 18.0, beat2_action_dur, false, false)
			elif outcome_kind == "reversal":
				def_actor.play_approach(&"counter", def_dir, 22.0, beat2_action_dur, false, false)
			elif outcome_kind == "positioning":
				def_actor.play_action(FighterAnimResolver.resolve_action_anim(second_card), def_dir, spd)
			elif first_card != null and second_card != null and first_card.type == ActionData.Type.OFFENCE and second_card.type == ActionData.Type.OFFENCE:
				# Neutral opener-vs-opener: slower fighter begins wind-up and gets visibly stuffed
				def_actor.play_approach(FighterAnimResolver.resolve_action_anim(second_card), def_dir, 26.0, beat2_action_dur, false, false)
			elif second_card != null and second_card.block_value > 0:
				def_actor.play_defend_brace(def_dir, beat2_action_dur)
			else:
				def_actor.play_approach(FighterAnimResolver.resolve_action_anim(second_card), -def_dir, 12.0, beat2_action_dur, false, false)
		)
		_choreo_tween.tween_interval(beat2_action_dur)

	# --- BEAT 3: RESULT (CONTACT & RINGCRAFT SHIFT) ---
	if outcome_kind == "flurry":
		var f_att_id: int = flurry_attacker_id
		var f_def_id: int = 3 - f_att_id
		var f_att_dir: float = 1.0 if f_att_id == 1 else -1.0
		var f_def_knock: float = 1.0 if f_def_id == 2 else -1.0
		var total_dmg: int = p1_dmg if f_att_id == 1 else p2_dmg
		var was_blocked: bool = (total_dmg == 0)
		for i: int in range(flurry_hits):
			var step_i: int = i
			var is_last: bool = (step_i == flurry_hits - 1)
			_choreo_tween.tween_callback(func() -> void:
				if not is_instance_valid(self) or not is_inside_tree():
					return
				var att_a: FighterActor = _get_actor(f_att_id)
				var def_a: FighterActor = _get_actor(f_def_id)
				if att_a != null:
					att_a.play_flurry_step(f_att_dir, step_i, flurry_hits, flurry_step_dt)
				if def_a != null:
					var torso: Vector2 = def_a.get_torso_global_position()
					if was_blocked:
						def_a.play_defend_brace(-f_att_dir, flurry_step_dt * 1.4)
						_spawn_hit_sparks(torso, f_def_knock, Color(0.55, 0.85, 1.0), 7, 220.0)
						AudioManager.play_combo_hit_sfx("block", step_i)
					else:
						def_a.play_hit(f_def_knock, is_last and total_dmg >= 3)
						var spark_y_offsets: Array[float] = [-24.0, 10.0, -10.0, 16.0]
						var arc_angles: Array[float] = [-24.0, 20.0, -14.0, 26.0]
						var spark_pos: Vector2 = torso + Vector2(0.0, spark_y_offsets[step_i % spark_y_offsets.size()])
						var spark_col: Color = Color(1.0, 0.45, 0.18) if is_last else Color(1.0, 0.92, 0.65)
						_spawn_strike_arc(spark_pos, f_att_dir, spark_col, 108.0 if is_last else 84.0, arc_angles[step_i % arc_angles.size()], 0.22 if is_last else 0.16)
						_spawn_impact_star(spark_pos, spark_col, 88.0 if is_last else 52.0, 10 if is_last else 6, 0.20 if is_last else 0.14)
						_spawn_hit_sparks(
							spark_pos,
							f_def_knock,
							spark_col,
							16 if is_last else (8 + step_i * 3),
							400.0 if is_last else (240.0 + float(step_i) * 45.0)
						)
						AudioManager.play_combo_hit_sfx("hit_heavy" if is_last else "hit_light", step_i)
						if is_last:
							AudioManager.play_sub_thump(0.56, -5.5)
						if is_last and total_dmg >= 3:
							trigger_hitstop(0.065, f_def_id)
							_trigger_sakuga_frame(spark_pos, spark_col, 0.16)
							_trigger_ring_crowd_flash()
			)
			if not is_last:
				_choreo_tween.tween_interval(flurry_step_dt)
		_choreo_tween.tween_interval(0.22 * dt)
	else:
		_choreo_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			_play_beat2_outcome(
				outcome_kind, initiator_id, p1_card, p2_card,
				p1_dmg, p2_dmg, p1_parry, p2_parry,
				p1_dodged, p2_dodged, p1_rev, p2_rev,
				wall_crush_target, dt
			)
		)
		_choreo_tween.tween_interval(t_impact)

	if has_retaliate:
		var retal_victim_id: int = 1 if p1_retal > 0 else 2
		_choreo_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			var v_actor: FighterActor = _get_actor(retal_victim_id)
			if v_actor != null:
				var v_knock: float = -1.0 if retal_victim_id == 1 else 1.0
				var pos: Vector2 = v_actor.get_torso_global_position()
				v_actor.play_hit(v_knock, false)
				_spawn_geometric_burst(pos, 5, Color(1.0, 0.35, 0.85), 105.0, 5.5, 0.28)
				_spawn_hit_sparks(pos, v_knock, Color(1.0, 0.45, 0.88), 12, 290.0)
				AudioManager.play_sfx("clash", 0.0, 1.25)
		)
		_choreo_tween.tween_interval(t_retal)

	_choreo_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		update_momentum_positions(post_mom, true, 0.28 * dt)
		if p1_actor != null:
			p1_actor.play_return_to_home(0.28 * dt, false)
		if p2_actor != null:
			p2_actor.play_return_to_home(0.28 * dt, false)
	)
	_choreo_tween.tween_interval(t_ring_shift)

	return float(plan["total_duration"])


func _get_actor(player_id: int) -> FighterActor:
	return p1_actor if player_id == 1 else p2_actor


func _get_card(player_id: int, p1_card: ActionData, p2_card: ActionData) -> ActionData:
	return p1_card if player_id == 1 else p2_card


func _get_class_pitch(player_id: int) -> float:
	var c: CharacterData = GameManager.p1_data if player_id == 1 else GameManager.p2_data
	if c == null:
		return 1.0
	return AudioManager.get_class_pitch_scale(c.class_type)


func _play_beat2_outcome(
	outcome_kind: String, initiator_id: int,
	p1_card: ActionData, p2_card: ActionData,
	p1_dmg: int, p2_dmg: int,
	p1_parry: bool, _p2_parry: bool,
	p1_dodged: bool, _p2_dodged: bool,
	p1_rev: bool, _p2_rev: bool,
	wall_crush_target: int, dt: float
) -> void:
	match outcome_kind:
		"parry":
			var parrier_id: int = 1 if p1_parry else 2
			var att_id: int = 3 - parrier_id
			var parrier_actor: FighterActor = _get_actor(parrier_id)
			var att_actor: FighterActor = _get_actor(att_id)
			var parrier_dir: float = 1.0 if parrier_id == 1 else -1.0
			var pitch: float = _get_class_pitch(parrier_id)
			if parrier_actor != null:
				parrier_actor.play_parry_clash(parrier_dir, 0.15 * dt, 0.18 * dt)
			if att_actor != null:
				att_actor.play_recoil(parrier_dir, 54.0, 0.22 * dt)
			var mid_pos: Vector2 = _get_midpoint_pos(parrier_actor, att_actor)
			_spawn_geometric_burst(mid_pos, 6, Color(1.0, 0.85, 0.2), 130.0, 6.5, 0.36)
			_spawn_impact_star(mid_pos, Color(1.0, 0.88, 0.25), 96.0, 8, 0.24)
			_spawn_strike_arc(mid_pos, parrier_dir, Color(1.0, 0.90, 0.35), 112.0, -35.0, 0.22)
			_spawn_hit_sparks(mid_pos, parrier_dir, Color(1.0, 0.9, 0.35), 16, 320.0)
			_trigger_sakuga_frame(mid_pos, Color(1.0, 0.86, 0.22), 0.16)
			trigger_hitstop(0.075, att_id)
			AudioManager.play_sfx("parry", 0.03, pitch)
			AudioManager.play_sub_thump(0.62, -6.5)
		"reversal":
			var rev_id: int = 1 if p1_rev else 2
			var opp_id: int = 3 - rev_id
			var rev_actor: FighterActor = _get_actor(rev_id)
			var opp_actor: FighterActor = _get_actor(opp_id)
			var rev_dir: float = 1.0 if rev_id == 1 else -1.0
			var rev_dmg: int = p1_dmg if rev_id == 1 else p2_dmg
			var pitch: float = _get_class_pitch(rev_id)
			if rev_actor != null:
				var rev_lunge: float = compute_contact_lunge_px(rev_actor.home_position.x, opp_actor.home_position.x, 48.0) if opp_actor != null else 96.0
				rev_actor.play_approach(&"counter", rev_dir, rev_lunge, 0.12 * dt, true, false)
			if opp_actor != null:
				if rev_dmg > 0:
					opp_actor.play_hit(rev_dir, rev_dmg >= 3)
				else:
					opp_actor.play_recoil(rev_dir, 48.0, 0.22 * dt)
			var mid_r: Vector2 = _get_midpoint_pos(rev_actor, opp_actor)
			_spawn_geometric_burst(mid_r, 6, Color(0.35, 1.0, 0.85), 125.0, 6.0, 0.34)
			_spawn_impact_star(mid_r, Color(0.35, 1.0, 0.85), 92.0, 8, 0.22)
			_spawn_strike_arc(mid_r, rev_dir, Color(0.45, 1.0, 0.88), 114.0, 14.0, 0.22)
			_spawn_hit_sparks(mid_r, rev_dir, Color(0.45, 1.0, 0.88), 15, 320.0)
			_trigger_sakuga_frame(mid_r, Color(0.35, 1.0, 0.85), 0.16)
			trigger_hitstop(0.07, opp_id)
			AudioManager.play_sfx("reversal", 0.04, pitch)
		"dodge":
			var dodger_id: int = 2 if p1_dodged else 1
			var att_id_d: int = 3 - dodger_id
			var dodger_actor: FighterActor = _get_actor(dodger_id)
			var att_actor_d: FighterActor = _get_actor(att_id_d)
			var dodger_dir: float = 1.0 if dodger_id == 1 else -1.0
			var att_dir_d: float = - dodger_dir
			if dodger_actor != null:
				dodger_actor.play_dodge_evade(dodger_dir, 0.28 * dt)
				_spawn_hit_sparks(dodger_actor.get_torso_global_position(), -dodger_dir, UITheme.ACCENT_CYAN, 10, 260.0)
				_spawn_whiff_slash(dodger_actor.get_torso_global_position() + Vector2(-dodger_dir * 28.0, -8.0), -dodger_dir)
			if att_actor_d != null:
				att_actor_d.play_recoil(att_dir_d, 20.0, 0.20 * dt)
			AudioManager.play_sfx("dodge", 0.06, _get_class_pitch(dodger_id))
		"guard_break":
			var att_id_g: int = initiator_id if initiator_id != 0 else (1 if p1_dmg >= p2_dmg else 2)
			var def_id_g: int = 3 - att_id_g
			var def_actor_g: FighterActor = _get_actor(def_id_g)
			var def_knock_g: float = -1.0 if def_id_g == 1 else 1.0
			var pitch_g: float = _get_class_pitch(def_id_g)
			if def_actor_g != null:
				var pos_g: Vector2 = def_actor_g.get_torso_global_position()
				def_actor_g.play_hit(def_knock_g, true)
				_spawn_geometric_burst(pos_g, 4, Color(0.35, 0.9, 1.0), 125.0, 6.5, 0.34)
				_spawn_guard_break_shield(pos_g)
				_spawn_impact_star(pos_g, Color(1.0, 0.58, 0.22), 108.0, 10, 0.24)
				_spawn_strike_arc(pos_g, def_knock_g, Color(0.35, 0.92, 1.0), 122.0, -18.0, 0.24)
				_spawn_hit_sparks(pos_g, def_knock_g, Color(1.0, 0.58, 0.22), 18, 390.0)
				_spawn_foot_dust(def_actor_g.position, -def_knock_g)
				_trigger_sakuga_frame(pos_g, Color(0.35, 0.92, 1.0), 0.18)
			trigger_hitstop(0.08, def_id_g)
			_trigger_ring_crowd_flash()
			AudioManager.play_sfx("guard_break", 0.03, pitch_g)
			AudioManager.play_sub_thump(0.52, -4.5)
			AudioManager.duck_music(-5.0, 0.18, 0.30)
		"wall_crush":
			var victim_id: int = wall_crush_target
			var v_actor: FighterActor = _get_actor(victim_id)
			var v_knock: float = -1.0 if victim_id == 1 else 1.0
			var vp_x: float = float(_last_layout.get("vp_x", 1152.0))
			var edge_x: float = 6.0 if victim_id == 1 else (vp_x - 6.0)
			if _effects_ctrl != null and _effects_ctrl.has_method("trigger_wall_impact"):
				_effects_ctrl.call("trigger_wall_impact", victim_id)
			if v_actor != null:
				var pos_w: Vector2 = v_actor.get_torso_global_position()
				v_actor.play_hit(v_knock, true)
				_spawn_geometric_burst(pos_w, 8, Color(1.0, 0.25, 0.2), 165.0, 8.0, 0.42)
				_spawn_impact_star(pos_w, Color(1.0, 0.28, 0.22), 118.0, 12, 0.26)
				_spawn_hit_sparks(pos_w, -v_knock, Color(1.0, 0.38, 0.22), 24, 480.0)
				_spawn_wall_crack(victim_id, edge_x)
				_spawn_foot_dust(v_actor.position, -v_knock)
				_trigger_sakuga_frame(pos_w, Color(1.0, 0.22, 0.18), 0.20)
			trigger_hitstop(0.085, victim_id)
			_trigger_ring_crowd_flash()
			AudioManager.play_sfx("wall_crush", 0.04)
			AudioManager.play_sub_thump(0.50, -4.0)
			AudioManager.duck_music(-5.5, 0.20, 0.35)
		"block":
			var def_id_b: int = 2 if (initiator_id == 1) else 1
			var att_id_b: int = 3 - def_id_b
			var def_actor_b: FighterActor = _get_actor(def_id_b)
			var att_actor_b: FighterActor = _get_actor(att_id_b)
			var def_knock_b: float = -1.0 if def_id_b == 1 else 1.0
			if def_actor_b != null:
				_spawn_hit_sparks(def_actor_b.get_torso_global_position(), def_knock_b, Color(0.55, 0.85, 1.0), 9, 220.0)
			if att_actor_b != null:
				att_actor_b.play_recoil(def_knock_b, 18.0, 0.18 * dt)
			AudioManager.play_sfx("block", 0.04)
		"trade":
			if p1_actor != null:
				p1_actor.play_hit(-1.0, p2_dmg >= 3)
			if p2_actor != null:
				p2_actor.play_hit(1.0, p1_dmg >= 3)
			var mid_t: Vector2 = _get_midpoint_pos(p1_actor, p2_actor)
			_spawn_geometric_burst(mid_t, 6, Color(1.0, 0.72, 0.35), 115.0, 5.5, 0.30)
			_spawn_impact_star(mid_t, Color(1.0, 0.78, 0.35), 88.0, 8, 0.22)
			_spawn_hit_sparks(mid_t, 0.0, Color(1.0, 0.78, 0.35), 18, 360.0)
			if p1_dmg >= 3 or p2_dmg >= 3:
				_trigger_sakuga_frame(mid_t, Color(1.0, 0.72, 0.30), 0.16)
			trigger_hitstop(0.065)
			AudioManager.play_sfx("hit_heavy", 0.05)
		"hit":
			var target_id: int = 2 if p1_dmg > 0 else 1
			var att_id_h: int = 3 - target_id
			var att_card_h: ActionData = _get_card(att_id_h, p1_card, p2_card)
			var dmg: int = p1_dmg if target_id == 2 else p2_dmg
			var t_actor: FighterActor = _get_actor(target_id)
			var t_knock: float = -1.0 if target_id == 1 else 1.0
			var is_heavy: bool = dmg >= 3 or (att_card_h != null and att_card_h.is_super)
			if t_actor != null:
				var pos_h: Vector2 = t_actor.get_torso_global_position()
				var hit_col: Color = Color(1.0, 0.42, 0.15) if is_heavy else Color(1.0, 0.92, 0.65)
				t_actor.play_hit(t_knock, is_heavy)
				_spawn_foot_dust(t_actor.position, -t_knock)
				_spawn_strike_arc(pos_h, t_knock, hit_col, 114.0 if is_heavy else 86.0, -16.0 if is_heavy else 10.0, 0.22 if is_heavy else 0.16)
				_spawn_impact_star(pos_h, hit_col, 96.0 if is_heavy else 58.0, 10 if is_heavy else 6, 0.22 if is_heavy else 0.14)
				_spawn_hit_sparks(
					pos_h,
					t_knock,
					hit_col,
					18 if is_heavy else 10,
					420.0 if is_heavy else 260.0
				)
				if is_heavy:
					_trigger_sakuga_frame(pos_h, hit_col, 0.17)
			trigger_hitstop(0.075 if dmg >= 5 else (0.060 if is_heavy else 0.035), target_id)
			if is_heavy:
				_trigger_ring_crowd_flash()
				AudioManager.play_sub_thump(0.54, -5.0)
			if dmg >= 4:
				AudioManager.duck_music(-4.5, 0.16, 0.28)
			AudioManager.play_sfx("hit_heavy" if is_heavy else "hit_light", 0.05)
		_:
			var has_sustain: bool = (
				(p1_card != null and (p1_card.heal_value > 0 or p1_card.recover_value > 0))
				or (p2_card != null and (p2_card.heal_value > 0 or p2_card.recover_value > 0))
			)
			if has_sustain:
				AudioManager.play_sfx("buff", 0.04)


func _get_midpoint_pos(a: FighterActor, b: FighterActor) -> Vector2:
	if a != null and b != null:
		return (a.get_torso_global_position() + b.get_torso_global_position()) * 0.5
	if a != null:
		return a.get_torso_global_position()
	if b != null:
		return b.get_torso_global_position()
	return Vector2(640.0, 360.0)


func get_fighter_screen_pos(player_id: int) -> Vector2:
	var actor: FighterActor = p1_actor if player_id == 1 else p2_actor
	if actor != null:
		return actor.get_torso_global_position()
	return Vector2.ZERO


func trigger_hitstop(duration_sec: float, vibrate_target_id: int = 0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var scaled: float = duration_sec / maxf(0.5, spd)
	if p1_actor != null:
		p1_actor.apply_hitstop(scaled, 4.5 if vibrate_target_id == 1 else 0.0)
	if p2_actor != null:
		p2_actor.apply_hitstop(scaled, 4.5 if vibrate_target_id == 2 else 0.0)


func trigger_boss_phase2() -> void:
	if p2_actor != null and p2_actor.is_boss:
		p2_actor.trigger_phase2_aura()


func _on_damage_dealt(target_id: int, amount: int, is_blocked: bool) -> void:
	if _choreographed_this_clash:
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor == null:
		return
	var knock_dir: float = -1.0 if target_id == 1 else 1.0
	var torso: Vector2 = actor.get_torso_global_position()
	if is_blocked:
		actor.play_action(&"block", -knock_dir, 1.2)
		_spawn_hit_sparks(torso, knock_dir, Color(0.55, 0.85, 1.0), 8, 220.0)
	elif amount > 0:
		var is_heavy: bool = amount >= 3
		actor.play_hit(knock_dir, is_heavy)
		_spawn_hit_sparks(
			torso,
			knock_dir,
			Color(1.0, 0.42, 0.15) if is_heavy else Color(1.0, 0.92, 0.65),
			18 if is_heavy else 10,
			420.0 if is_heavy else 260.0
		)
		if is_heavy:
			trigger_hitstop(0.075 if amount >= 5 else 0.060)
			_trigger_ring_crowd_flash()


func _on_combat_callout(target_id: int, text: String, _color: Color) -> void:
	if _choreographed_this_clash:
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	var pos: Vector2 = actor.get_torso_global_position() if actor != null else Vector2(640.0, 360.0)
	if text == "GUARD BREAK!":
		trigger_hitstop(0.065)
		_spawn_geometric_burst(pos, 4, Color(0.35, 0.9, 1.0), 115.0, 6.0, 0.34)
		_spawn_hit_sparks(pos, -1.0 if target_id == 1 else 1.0, Color(0.45, 0.92, 1.0), 16, 360.0)
	elif text == "PARRIED!":
		trigger_hitstop(0.065)
		_spawn_geometric_burst(pos, 6, Color(1.0, 0.85, 0.2), 125.0, 6.5, 0.36)
		_spawn_hit_sparks(pos, 1.0 if target_id == 1 else -1.0, Color(1.0, 0.9, 0.35), 14, 310.0)


func _on_status_applied(target_id: int, status_name: String) -> void:
	if _choreographed_this_clash:
		return
	if status_name != "DODGED":
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		var facing_dir: float = 1.0 if target_id == 1 else -1.0
		actor.play_action(&"dodge", facing_dir, 1.2)
		_spawn_hit_sparks(actor.get_torso_global_position(), -facing_dir, UITheme.ACCENT_CYAN, 10, 280.0)


func _on_wall_crush(target_id: int, _damage: int) -> void:
	if _choreographed_this_clash:
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		var knock_dir: float = -1.0 if target_id == 1 else 1.0
		var vp_x: float = float(_last_layout.get("vp_x", 1152.0))
		var edge_x: float = 6.0 if target_id == 1 else (vp_x - 6.0)
		if _effects_ctrl != null and _effects_ctrl.has_method("trigger_wall_impact"):
			_effects_ctrl.call("trigger_wall_impact", target_id)
		actor.play_hit(knock_dir, true)
		trigger_hitstop(0.085)
		var pos: Vector2 = actor.get_torso_global_position()
		_spawn_geometric_burst(pos, 8, Color(1.0, 0.25, 0.2), 165.0, 8.0, 0.42)
		_spawn_hit_sparks(pos, -knock_dir, Color(1.0, 0.38, 0.22), 24, 480.0)
		_spawn_wall_crack(target_id, edge_x)
		_trigger_ring_crowd_flash()


func _on_healing_received(target_id: int, amount: int) -> void:
	if amount <= 0 or _atmosphere == null:
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		_atmosphere.call("spawn_heal_sparkles", actor.get_torso_global_position())


func setup_arena_atmosphere(arena_name: String) -> void:
	if _atmosphere != null:
		_atmosphere.call("setup_arena_atmosphere", arena_name)


func _trigger_ring_crowd_flash() -> void:
	if _atmosphere != null:
		_atmosphere.call("trigger_ring_crowd_flash")


func _spawn_hit_sparks(world_pos: Vector2, dir_x: float, spark_color: Color, count: int, speed: float) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_hit_sparks", world_pos, dir_x, spark_color, count, speed)


func _spawn_foot_dust(world_pos: Vector2, dir_x: float) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_foot_dust", world_pos, dir_x)


func _spawn_wall_crack(victim_id: int, wall_x: float = -1.0) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_wall_crack", victim_id, wall_x)


func _spawn_strike_arc(world_pos: Vector2, dir_x: float, arc_color: Color, radius: float = 96.0, angle_offset_deg: float = 0.0, duration: float = 0.20) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_strike_arc", world_pos, dir_x, arc_color, radius, angle_offset_deg, duration)


func _spawn_impact_star(world_pos: Vector2, star_color: Color, outer_r: float = 78.0, points: int = 8, duration: float = 0.22) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_impact_star", world_pos, star_color, outer_r, points, duration)


func _trigger_sakuga_frame(focal_pos: Vector2, accent_color: Color, duration_sec: float = 0.16) -> void:
	if _effects_ctrl != null and _effects_ctrl.has_method("play_sakuga_impact_frame"):
		_effects_ctrl.call("play_sakuga_impact_frame", focal_pos, accent_color, duration_sec)


func _spawn_guard_break_shield(world_pos: Vector2) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_guard_break_shield", world_pos)


func _spawn_whiff_slash(world_pos: Vector2, dir_x: float) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_whiff_slash", world_pos, dir_x)


func _spawn_geometric_burst(
	world_pos: Vector2,
	sides: int,
	col: Color,
	max_r: float,
	width: float,
	duration: float
) -> void:
	if _atmosphere != null:
		_atmosphere.call("spawn_geometric_burst", world_pos, sides, col, max_r, width, duration)


func _on_game_over(winner_id: int) -> void:
	if _choreo_tween != null and _choreo_tween.is_valid():
		_choreo_tween.kill()
		_choreo_tween = null
	if p1_actor == null or p2_actor == null:
		return
	if DisplayServer.get_name() != "headless" and not (SettingsManager != null and SettingsManager.is_reduce_motion()):
		var tw: Tween = create_tween()
		tw.tween_property(self, "scale", Vector2(1.045, 1.045), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if winner_id == 1:
		p1_actor.play_victory()
		p2_actor.play_ko(1.0)
	elif winner_id == 2:
		p2_actor.play_victory()
		p1_actor.play_ko(-1.0)


func update_fighter_ki_auras(p1: CharacterData, p2: CharacterData) -> void:
	if p1_actor != null and p1 != null:
		p1_actor.set_ki_state(p1.current_ki, p1.max_ki, p1.is_ascended())
	if p2_actor != null and p2 != null:
		p2_actor.set_ki_state(p2.current_ki, p2.max_ki, p2.is_ascended())

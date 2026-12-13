extends Node2D
class_name BattleStageController

const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")
const SUPER_CUTIN_SEC: float = 0.87

var host_layer: CanvasLayer = null
var p1_actor: FighterActor = null
var p2_actor: FighterActor = null
var _arena_fx_root: Node2D = null
var _vfx_root: Node2D = null
var _ring_flash_rect: ColorRect = null
var _active_arena: String = "Ring"
var _choreographed_this_clash: bool = false
var _choreo_tween: Tween = null


class _GeometricBurstVFX extends Node2D:
	var sides: int = 6
	var burst_color: Color = Color(1.0, 0.85, 0.25, 1.0)
	var max_radius: float = 110.0
	var line_width: float = 5.0
	var progress: float = 0.0

	func _draw() -> void:
		var r: float = lerpf(16.0, max_radius, progress)
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		var col: Color = Color(burst_color.r, burst_color.g, burst_color.b, alpha)
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides + 1):
			var ang: float = (TAU * float(i) / float(sides)) - PI * 0.5 + progress * 0.45
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		draw_polyline(pts, col, maxf(1.0, line_width * (1.0 - progress * 0.5)), true)
		var inner_pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides + 1):
			var ang2: float = (TAU * float(i) / float(sides)) - PI * 0.5 - progress * 0.25
			inner_pts.append(Vector2(cos(ang2), sin(ang2)) * (r * 0.62))
		draw_polyline(inner_pts, Color(1.0, 1.0, 1.0, alpha * 0.7), maxf(1.0, line_width * 0.5), true)


func setup(p_host_layer: CanvasLayer) -> void:
	host_layer = p_host_layer
	z_index = -50

	_arena_fx_root = Node2D.new()
	_arena_fx_root.name = "ArenaAtmosphereRoot"
	_arena_fx_root.z_index = -10
	add_child(_arena_fx_root)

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

	setup_arena_atmosphere(GameManager.current_environment_name if GameManager != null else "Ring")

	if not GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.connect(_on_damage_dealt)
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
	if GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.disconnect(_on_damage_dealt)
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


func update_momentum_positions(momentum_val: int, animate: bool = true, move_duration: float = 0.28) -> void:
	if p1_actor == null or p2_actor == null or host_layer == null:
		return
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
	var floor_y: float = vp.y * 0.72
	var total_slots: int = maxi(2, GameManager.TOTAL_MOMENTUM_SLOTS)

	# Neutral (0) centers both fighters; advantage shifts the focal point toward defender's wall
	var center_t: float = 0.5
	if momentum_val > 0:
		var norm: float = float(momentum_val - 1) / float(total_slots - 1)
		center_t = lerpf(0.62, 0.38, clampf(norm, 0.0, 1.0))

	var focal_x: float = vp.x * center_t
	var half_gap: float = clampf(vp.x * 0.11, 105.0, 155.0)
	var p1_x: float = clampf(focal_x - half_gap, vp.x * 0.24, vp.x * 0.62)
	var p2_x: float = clampf(focal_x + half_gap, vp.x * 0.38, vp.x * 0.76)

	p1_actor.set_home_position(Vector2(p1_x, floor_y), animate, move_duration)
	p2_actor.set_home_position(Vector2(p2_x, floor_y), animate, move_duration)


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
	var p2_retal: int = int(choreography.get("p2_retaliated", 0))
	var wall_crush_target: int = int(choreography.get("wall_crush_target", 0))
	var post_mom: int = int(choreography.get("post_mom", GameManager.state.momentum))
	var p1_feint: bool = bool(choreography.get("p1_feint", false))
	var p2_feint: bool = bool(choreography.get("p2_feint", false))

	_choreo_tween = create_tween()

	# --- BEAT 1: ATTACK / FIRST REVEAL ---
	var beat1_pre_wait: float = first_super_sec + (second_super_sec if simultaneous_reveal else 0.0)
	if beat1_pre_wait > 0.0:
		_choreo_tween.tween_interval(beat1_pre_wait)
	var beat1_action_dur: float = t_card_in + t_beat1_hold
	_choreo_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if simultaneous_reveal:
			if p1_actor != null:
				p1_actor.play_approach(FighterAnimResolver.resolve_action_anim(p1_card), 1.0, 92.0, beat1_action_dur, true, p1_feint)
			if p2_actor != null:
				p2_actor.play_approach(FighterAnimResolver.resolve_action_anim(p2_card), -1.0, 92.0, beat1_action_dur, true, p2_feint)
		else:
			var first_actor: FighterActor = _get_actor(first_id)
			var first_dir: float = 1.0 if first_id == 1 else -1.0
			var first_anim: StringName = FighterAnimResolver.resolve_action_anim(first_card)
			if first_actor != null:
				if (first_card != null and first_card.type == ActionData.Type.OFFENCE) or initiator_id == first_id:
					var is_big: bool = (first_card != null and (first_card.is_super or first_card.damage >= 3 or first_card.guard_break))
					var approach_px: float = 128.0 if (first_card != null and first_card.is_super) else (104.0 if is_big else 84.0)
					first_actor.play_approach(first_anim, first_dir, approach_px, beat1_action_dur, is_big, has_feint)
					if has_feint:
						_spawn_hit_sparks(first_actor.get_torso_global_position(), first_dir, Color(0.45, 0.95, 1.0), 8, 210.0)
				else:
					first_actor.play_action(first_anim, first_dir, spd)
	)
	_choreo_tween.tween_interval(beat1_action_dur)

	# --- BEAT 2: DEFENCE / SECOND REVEAL ---
	if not simultaneous_reveal:
		if second_super_sec > 0.0:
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
						_spawn_hit_sparks(
							torso,
							f_def_knock,
							Color(1.0, 0.45, 0.18) if is_last else Color(1.0, 0.92, 0.65),
							16 if is_last else 9,
							400.0 if is_last else 250.0
						)
						AudioManager.play_combo_hit_sfx("hit_heavy" if is_last else "hit_light", step_i)
						if is_last and total_dmg >= 3:
							trigger_hitstop(0.065)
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
	p1_parry: bool, p2_parry: bool,
	p1_dodged: bool, p2_dodged: bool,
	p1_rev: bool, p2_rev: bool,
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
			_spawn_hit_sparks(mid_pos, parrier_dir, Color(1.0, 0.9, 0.35), 16, 320.0)
			trigger_hitstop(0.075)
			AudioManager.play_sfx("clash", 0.0, 1.48 * pitch)
			AudioManager.play_sfx("block", 0.0, 1.32 * pitch)
		"reversal":
			var rev_id: int = 1 if p1_rev else 2
			var opp_id: int = 3 - rev_id
			var rev_actor: FighterActor = _get_actor(rev_id)
			var opp_actor: FighterActor = _get_actor(opp_id)
			var rev_dir: float = 1.0 if rev_id == 1 else -1.0
			var rev_dmg: int = p1_dmg if rev_id == 1 else p2_dmg
			var pitch: float = _get_class_pitch(rev_id)
			if rev_actor != null:
				rev_actor.play_approach(&"counter", rev_dir, 96.0, 0.12 * dt, true, false)
			if opp_actor != null:
				if rev_dmg > 0:
					opp_actor.play_hit(rev_dir, rev_dmg >= 3)
				else:
					opp_actor.play_recoil(rev_dir, 48.0, 0.22 * dt)
			var mid_r: Vector2 = _get_midpoint_pos(rev_actor, opp_actor)
			_spawn_geometric_burst(mid_r, 6, Color(0.35, 1.0, 0.85), 125.0, 6.0, 0.34)
			_spawn_hit_sparks(mid_r, rev_dir, Color(0.45, 1.0, 0.88), 15, 320.0)
			trigger_hitstop(0.07)
			AudioManager.play_sfx("clash", 0.0, 1.35 * pitch)
		"dodge":
			var dodger_id: int = 2 if p1_dodged else 1
			var att_id_d: int = 3 - dodger_id
			var dodger_actor: FighterActor = _get_actor(dodger_id)
			var att_actor_d: FighterActor = _get_actor(att_id_d)
			var dodger_dir: float = 1.0 if dodger_id == 1 else -1.0
			var att_dir_d: float = -dodger_dir
			if dodger_actor != null:
				dodger_actor.play_dodge_evade(dodger_dir, 0.28 * dt)
				_spawn_hit_sparks(dodger_actor.get_torso_global_position(), -dodger_dir, UITheme.ACCENT_CYAN, 10, 260.0)
			if att_actor_d != null:
				att_actor_d.play_recoil(att_dir_d, 20.0, 0.20 * dt)
			AudioManager.play_sfx("buff", 0.02, 1.25)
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
				_spawn_hit_sparks(pos_g, def_knock_g, Color(1.0, 0.58, 0.22), 18, 390.0)
			trigger_hitstop(0.08)
			_trigger_ring_crowd_flash()
			AudioManager.play_sfx("hit_heavy", 0.0, 1.18 * pitch_g)
			AudioManager.play_sfx("clash", 0.0, 0.78 * pitch_g)
		"wall_crush":
			var victim_id: int = wall_crush_target
			var v_actor: FighterActor = _get_actor(victim_id)
			var v_knock: float = -1.0 if victim_id == 1 else 1.0
			if v_actor != null:
				var pos_w: Vector2 = v_actor.get_torso_global_position()
				v_actor.play_hit(v_knock, true)
				_spawn_geometric_burst(pos_w, 8, Color(1.0, 0.25, 0.2), 165.0, 8.0, 0.42)
				_spawn_hit_sparks(pos_w, -v_knock, Color(1.0, 0.38, 0.22), 24, 480.0)
			trigger_hitstop(0.085)
			_trigger_ring_crowd_flash()
			AudioManager.play_sfx("hit_heavy", 0.0, 0.68)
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
			_spawn_hit_sparks(mid_t, 0.0, Color(1.0, 0.78, 0.35), 18, 360.0)
			trigger_hitstop(0.065)
			AudioManager.play_sfx("hit_heavy", 0.05)
		"hit":
			var target_id: int = 2 if p1_dmg > 0 else 1
			var dmg: int = p1_dmg if target_id == 2 else p2_dmg
			var t_actor: FighterActor = _get_actor(target_id)
			var t_knock: float = -1.0 if target_id == 1 else 1.0
			var is_heavy: bool = dmg >= 3
			if t_actor != null:
				t_actor.play_hit(t_knock, is_heavy)
				_spawn_hit_sparks(
					t_actor.get_torso_global_position(),
					t_knock,
					Color(1.0, 0.42, 0.15) if is_heavy else Color(1.0, 0.92, 0.65),
					18 if is_heavy else 10,
					420.0 if is_heavy else 260.0
				)
			trigger_hitstop(0.075 if dmg >= 5 else (0.060 if is_heavy else 0.035))
			if is_heavy:
				_trigger_ring_crowd_flash()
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


func trigger_hitstop(duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var scaled: float = duration_sec / maxf(0.5, spd)
	if p1_actor != null:
		p1_actor.apply_hitstop(scaled)
	if p2_actor != null:
		p2_actor.apply_hitstop(scaled)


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
		actor.play_hit(knock_dir, true)
		trigger_hitstop(0.085)
		var pos: Vector2 = actor.get_torso_global_position()
		_spawn_geometric_burst(pos, 8, Color(1.0, 0.25, 0.2), 165.0, 8.0, 0.42)
		_spawn_hit_sparks(pos, -knock_dir, Color(1.0, 0.38, 0.22), 24, 480.0)
		_trigger_ring_crowd_flash()


func setup_arena_atmosphere(arena_name: String) -> void:
	if _arena_fx_root == null or host_layer == null or DisplayServer.get_name() == "headless":
		return
	for ch: Node in _arena_fx_root.get_children():
		ch.queue_free()
	_ring_flash_rect = null

	_active_arena = arena_name
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
	var key: String = arena_name.to_lower()

	if key.find("dojo") != -1:
		# Drifting sakura petals & sunlit dust motes
		var petals: CPUParticles2D = CPUParticles2D.new()
		petals.name = "DojoPetals"
		petals.position = Vector2(vp.x * 0.5, -10.0)
		petals.amount = 22
		petals.lifetime = 6.5
		petals.preprocess = 3.0
		petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		petals.emission_rect_extents = Vector2(vp.x * 0.55, 10.0)
		petals.direction = Vector2(-0.35, 1.0)
		petals.spread = 22.0
		petals.gravity = Vector2(-6.0, 14.0)
		petals.initial_velocity_min = 24.0
		petals.initial_velocity_max = 52.0
		petals.angular_velocity_min = -45.0
		petals.angular_velocity_max = 45.0
		petals.scale_amount_min = 3.5
		petals.scale_amount_max = 6.5
		petals.color = Color(1.0, 0.76, 0.84, 0.42)
		_arena_fx_root.add_child(petals)
	elif key.find("street") != -1 or key.find("rooftop") != -1:
		# Slanted night rain streaks + subtle neon ambient bars
		var rain: CPUParticles2D = CPUParticles2D.new()
		rain.name = "StreetRain"
		rain.position = Vector2(vp.x * 0.55, -20.0)
		rain.amount = 60 if key.find("rooftop") != -1 else 48
		rain.lifetime = 1.25
		rain.preprocess = 1.0
		rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		rain.emission_rect_extents = Vector2(vp.x * 0.65, 10.0)
		rain.direction = Vector2(-0.28 if key.find("rooftop") != -1 else -0.22, 1.0)
		rain.spread = 4.0
		rain.gravity = Vector2.ZERO
		rain.initial_velocity_min = 520.0
		rain.initial_velocity_max = 720.0
		rain.scale_amount_min = 1.8
		rain.scale_amount_max = 3.2
		rain.color = Color(0.65, 0.84, 1.0, 0.30)
		_arena_fx_root.add_child(rain)

		var neon_l: ColorRect = ColorRect.new()
		neon_l.position = Vector2(0.0, 0.0)
		neon_l.size = Vector2(vp.x * 0.25, vp.y)
		neon_l.color = Color(0.95, 0.15, 0.65, 0.055)
		neon_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(neon_l)

		var neon_r: ColorRect = ColorRect.new()
		neon_r.position = Vector2(vp.x * 0.75, 0.0)
		neon_r.size = Vector2(vp.x * 0.25, vp.y)
		neon_r.color = Color(0.1, 0.85, 1.0, 0.055)
		neon_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(neon_r)
	elif key.find("subway") != -1:
		# Cool fluorescent ceiling strip + drifting station dust & horizontal train light streaks
		var strip: ColorRect = ColorRect.new()
		strip.position = Vector2(0.0, 0.0)
		strip.size = Vector2(vp.x, vp.y * 0.18)
		strip.color = Color(0.55, 0.90, 1.0, 0.05)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(strip)

		var streaks: CPUParticles2D = CPUParticles2D.new()
		streaks.name = "SubwayStreaks"
		streaks.position = Vector2(-20.0, vp.y * 0.44)
		streaks.amount = 14
		streaks.lifetime = 1.6
		streaks.preprocess = 1.0
		streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		streaks.emission_rect_extents = Vector2(10.0, vp.y * 0.16)
		streaks.direction = Vector2(1.0, 0.0)
		streaks.spread = 2.0
		streaks.gravity = Vector2.ZERO
		streaks.initial_velocity_min = 680.0
		streaks.initial_velocity_max = 920.0
		streaks.scale_amount_min = 2.5
		streaks.scale_amount_max = 4.5
		streaks.color = Color(0.75, 0.95, 1.0, 0.22)
		_arena_fx_root.add_child(streaks)
	elif key.find("cage") != -1:
		# Underground MMA steel cage: harsh tungsten central spotlight + floating industrial embers
		var cone: Polygon2D = Polygon2D.new()
		cone.polygon = PackedVector2Array([
			Vector2(vp.x * 0.42, 0.0),
			Vector2(vp.x * 0.58, 0.0),
			Vector2(vp.x * 0.82, vp.y * 0.88),
			Vector2(vp.x * 0.18, vp.y * 0.88),
		])
		cone.color = Color(1.0, 0.78, 0.45, 0.06)
		_arena_fx_root.add_child(cone)

		var sparks: CPUParticles2D = CPUParticles2D.new()
		sparks.name = "CageEmbers"
		sparks.position = Vector2(vp.x * 0.5, vp.y * 0.85)
		sparks.amount = 18
		sparks.lifetime = 4.2
		sparks.preprocess = 2.0
		sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		sparks.emission_rect_extents = Vector2(vp.x * 0.42, 10.0)
		sparks.direction = Vector2(0.0, -1.0)
		sparks.spread = 25.0
		sparks.gravity = Vector2(0.0, -10.0)
		sparks.initial_velocity_min = 18.0
		sparks.initial_velocity_max = 42.0
		sparks.scale_amount_min = 2.2
		sparks.scale_amount_max = 4.2
		sparks.color = Color(1.0, 0.62, 0.22, 0.38)
		_arena_fx_root.add_child(sparks)
	else:
		# Ring / Colosseum: dual overhead spotlight cones + crowd camera flash overlay (+ golden dust for Colosseum)
		var is_colosseum: bool = key.find("colosseum") != -1
		for idx: int in range(2):
			var cone: Polygon2D = Polygon2D.new()
			var top_x: float = vp.x * (0.28 if idx == 0 else 0.72)
			var bot_l: float = vp.x * (0.10 if idx == 0 else 0.48)
			var bot_r: float = vp.x * (0.52 if idx == 0 else 0.90)
			cone.polygon = PackedVector2Array([
				Vector2(top_x - 24.0, 0.0),
				Vector2(top_x + 24.0, 0.0),
				Vector2(bot_r, vp.y * 0.85),
				Vector2(bot_l, vp.y * 0.85),
			])
			cone.color = Color(1.0, 0.88, 0.55, 0.06) if is_colosseum else Color(1.0, 0.96, 0.85, 0.045)
			_arena_fx_root.add_child(cone)

		if is_colosseum:
			var motes: CPUParticles2D = CPUParticles2D.new()
			motes.name = "ColosseumDust"
			motes.position = Vector2(vp.x * 0.5, vp.y * 0.4)
			motes.amount = 26
			motes.lifetime = 5.5
			motes.preprocess = 2.5
			motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			motes.emission_rect_extents = Vector2(vp.x * 0.48, vp.y * 0.35)
			motes.direction = Vector2(0.15, -0.4)
			motes.spread = 40.0
			motes.gravity = Vector2.ZERO
			motes.initial_velocity_min = 8.0
			motes.initial_velocity_max = 20.0
			motes.scale_amount_min = 2.5
			motes.scale_amount_max = 5.0
			motes.color = Color(1.0, 0.88, 0.52, 0.36)
			_arena_fx_root.add_child(motes)

		_ring_flash_rect = ColorRect.new()
		_ring_flash_rect.position = Vector2.ZERO
		_ring_flash_rect.size = vp
		_ring_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
		_ring_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(_ring_flash_rect)


func _trigger_ring_crowd_flash() -> void:
	if _ring_flash_rect == null or not is_instance_valid(_ring_flash_rect):
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	_ring_flash_rect.color = Color(1.0, 0.98, 0.92, 0.14)
	var tw: Tween = create_tween()
	tw.tween_property(_ring_flash_rect, "color:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)


func _spawn_hit_sparks(world_pos: Vector2, dir_x: float, spark_color: Color, count: int, speed: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.32
	p.direction = Vector2(dir_x, -0.35).normalized()
	p.spread = 48.0
	p.gravity = Vector2(0.0, 480.0)
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.5
	p.color = spark_color
	_vfx_root.add_child(p)
	p.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


func _spawn_geometric_burst(
	world_pos: Vector2,
	sides: int,
	col: Color,
	max_r: float,
	width: float,
	duration: float
) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var burst: _GeometricBurstVFX = _GeometricBurstVFX.new()
	burst.position = world_pos
	burst.sides = sides
	burst.burst_color = col
	burst.max_radius = max_r
	burst.line_width = width
	_vfx_root.add_child(burst)
	var tw: Tween = create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(burst):
			burst.progress = t
			burst.queue_redraw()
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(burst.queue_free)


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

extends RefCounted
class_name CombatEngine

## Pure, autoload-free clash resolution engine.
## Takes a CombatSnapshot + P1/P2 inputs and returns { snapshot, events, winner_id, p1_card, p2_card, fatal }.

const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")
const CombatEngineStatusScript = preload("res://Scripts/Battle/CombatEngineStatus.gd")
const CombatEnginePresentationScript = preload("res://Scripts/Battle/CombatEnginePresentation.gd")

const MAX_BIDE_STACKS: int = 1
const STATE_SELECTION: int = 1
const STATE_POST_CLASH: int = 4
const STATE_GAME_OVER: int = 5


static func resolve_clash(snapshot: CombatSnapshotScript, p1_input: Dictionary, p2_input: Dictionary) -> Dictionary:
	var s: CombatSnapshotScript = snapshot.clone() as CombatSnapshotScript
	var st: MatchState = s.match_state
	var events: Array[Dictionary] = []

	st.attacker_override = 0

	var p1_in_card: ActionData = p1_input.get("card", st.p1_action_queue) as ActionData
	var p2_in_card: ActionData = p2_input.get("card", st.p2_action_queue) as ActionData
	if p1_input.has("rage"):
		st.p1_rage_active = bool(p1_input["rage"])
	if p2_input.has("rage"):
		st.p2_rage_active = bool(p2_input["rage"])

	if p1_in_card != null:
		st.p1_last_action_name = p1_in_card.display_name
		st.p1_last_cost = p1_in_card.cost
	else:
		st.p1_last_action_name = ""
		st.p1_last_cost = 0

	if p2_in_card != null:
		st.p2_last_action_name = p2_in_card.display_name
		st.p2_last_cost = p2_in_card.cost
	else:
		st.p2_last_action_name = ""
		st.p2_last_cost = 0

	st.p1_action_queue = p1_in_card.duplicate() as ActionData
	st.p2_action_queue = p2_in_card.duplicate() as ActionData

	var winner_id: int = 0
	var initial_clash_reason: String = ""

	if st.p1_action_queue.type == ActionData.Type.OFFENCE and st.p2_action_queue.type == ActionData.Type.DEFENCE:
		winner_id = 1
		initial_clash_reason = "Offence beats Defence"
	elif st.p2_action_queue.type == ActionData.Type.OFFENCE and st.p1_action_queue.type == ActionData.Type.DEFENCE:
		winner_id = 2
		initial_clash_reason = "Offence beats Defence"
	elif st.p1_action_queue.cost < st.p2_action_queue.cost:
		winner_id = 1
		initial_clash_reason = "Lower Cost (%d vs %d)" % [st.p1_action_queue.cost, st.p2_action_queue.cost]
	elif st.p2_action_queue.cost < st.p1_action_queue.cost:
		winner_id = 2
		initial_clash_reason = "Lower Cost (%d vs %d)" % [st.p2_action_queue.cost, st.p1_action_queue.cost]
	else:
		events.append({ "type": "log", "text": "Tie! Priority Token Used." })
		winner_id = st.priority_player
		initial_clash_reason = "Cost Tie · Priority Token!"
		st.priority_player = 3 - st.priority_player

	var pre_clash_mom: int = st.momentum
	var log_text: String = "Clash Winner: P" + str(winner_id)
	events.append({
		"type": "clash_resolved",
		"winner_id": winner_id,
		"p1_card": st.p1_action_queue,
		"p2_card": st.p2_action_queue,
		"results": { "log_text": log_text },
	})

	var is_initial_clash: bool = (st.momentum == 0)
	var p1_started_injured: bool = _has_status(s, 1, "Injured")
	var p2_started_injured: bool = _has_status(s, 2, "Injured")
	var p1_ascended: bool = _is_ascended(s.p1)
	var p2_ascended: bool = _is_ascended(s.p2)
	var p1_had_clone: bool = bool(s.p1.get("shadow_clone_active", false))
	var p2_had_clone: bool = bool(s.p2.get("shadow_clone_active", false))
	var p1_armed_trap: int = st.p1_active_trap
	var p2_armed_trap: int = st.p2_active_trap
	st.p1_active_trap = 0
	st.p2_active_trap = 0

	var p1_hits: int = _pay_cost_for_hits(s, 1, st.p1_action_queue, p1_ascended, events)
	var p2_hits: int = _pay_cost_for_hits(s, 2, st.p2_action_queue, p2_ascended, events)
	var p1_active: bool = (p1_hits > 0)
	var p2_active: bool = (p2_hits > 0)

	if p1_active:
		p1_hits = _apply_discharge(s, 1, st.p1_action_queue, p1_hits, events)
		_apply_ambush_and_clone_offence(s, 1, 2, st.p1_action_queue, p1_had_clone, events)
	if p2_active:
		p2_hits = _apply_discharge(s, 2, st.p2_action_queue, p2_hits, events)
		_apply_ambush_and_clone_offence(s, 2, 1, st.p2_action_queue, p2_had_clone, events)

	var p1_trap_fatal: bool = _resolve_armed_trap(s, 1, 2, p1_armed_trap, st.p1_action_queue, p1_active, events)
	var p2_trap_fatal: bool = _resolve_armed_trap(s, 2, 1, p2_armed_trap, st.p2_action_queue, p2_active, events)
	if p1_trap_fatal or p2_trap_fatal:
		var trap_res_empty: Dictionary = { "fatal": false, "opening": 0, "opportunity": 0, "dmg_dealt": 0, "blocked": false, "guard_broken": false, "retaliated": 0, "trap_placed": 0 }
		var trap_choreo: Dictionary = _build_choreography_payload(
			winner_id, is_initial_clash, pre_clash_mom, st.momentum,
			st.p1_action_queue, st.p2_action_queue, p1_active, p2_active, p1_hits, p2_hits,
			false, false, false, false, false, false, 0, trap_res_empty, trap_res_empty, true
		)
		_push_outcome_banner_event(
			s, winner_id, is_initial_clash, initial_clash_reason, pre_clash_mom, st.momentum,
			st.p1_action_queue, st.p2_action_queue, p1_active, p2_active,
			false, false, false, false, false, false, 0, trap_res_empty, trap_res_empty, true, events, trap_choreo
		)
		_handle_death(s, winner_id, events)
		return { "snapshot": s, "events": events, "winner_id": winner_id, "p1_card": st.p1_action_queue, "p2_card": st.p2_action_queue, "fatal": true, "choreography": trap_choreo }

	var p1_consumed_bide: bool = false
	var p2_consumed_bide: bool = false
	if p1_active:
		p1_consumed_bide = _consume_patient_bide(s, 1, st.p1_action_queue, events)
	if p2_active:
		p2_consumed_bide = _consume_patient_bide(s, 2, st.p2_action_queue, events)

	if p1_active and winner_id == 1 and st.p1_action_queue.type == ActionData.Type.OFFENCE:
		if st.current_combo_attacker != 1:
			s.p1["combo_action_count"] = 0
		_advance_combo_hits(s, 1, p1_hits, events)
	else:
		s.p1["combo_action_count"] = 0

	if p2_active and winner_id == 2 and st.p2_action_queue.type == ActionData.Type.OFFENCE:
		if st.current_combo_attacker != 2:
			s.p2["combo_action_count"] = 0
		_advance_combo_hits(s, 2, p2_hits, events)
	else:
		s.p2["combo_action_count"] = 0

	if p1_active and st.p1_action_queue.is_super:
		s.p1["has_used_super"] = true
		events.append({ "type": "log", "text": ">> P1 unleashes their Ultimate Art!" })
	if p2_active and st.p2_action_queue.is_super:
		s.p2["has_used_super"] = true
		events.append({ "type": "log", "text": ">> P2 unleashes their Ultimate Art!" })

	if p1_active:
		_apply_phase_1_self_effects(s, 1, st.p1_action_queue, p1_hits, events)
	if p2_active:
		_apply_phase_1_self_effects(s, 2, st.p2_action_queue, p2_hits, events)

	var p1_is_dodged: bool = false
	var p2_is_dodged: bool = false
	var p1_reps: int = p1_hits if p1_active else 1
	var p2_reps: int = p2_hits if p2_active else 1
	var p1_total_cost: int = st.p1_action_queue.cost * p1_reps
	var p2_total_cost: int = st.p2_action_queue.cost * p2_reps

	if p2_active and st.p2_action_queue.dodge_value > 0 and st.p2_action_queue.dodge_value >= p1_total_cost:
		p1_is_dodged = true
		events.append({ "type": "callout", "target_id": 2, "text": "DODGED!", "color": Color(0.4, 0.9, 1.0) })
		if bool(s.p2.get("has_shadow_clone_mechanic", false)) and not bool(s.p2.get("shadow_clone_active", false)):
			s.p2["shadow_clone_active"] = true
			events.append({ "type": "callout", "target_id": 2, "text": "SHADOW CLONE!", "color": Color(0.76, 0.42, 1.0) })
	if p1_active and st.p1_action_queue.dodge_value > 0 and st.p1_action_queue.dodge_value >= p2_total_cost:
		p2_is_dodged = true
		events.append({ "type": "callout", "target_id": 1, "text": "DODGED!", "color": Color(0.4, 0.9, 1.0) })
		if bool(s.p1.get("has_shadow_clone_mechanic", false)) and not bool(s.p1.get("shadow_clone_active", false)):
			s.p1["shadow_clone_active"] = true
			events.append({ "type": "callout", "target_id": 1, "text": "SHADOW CLONE!", "color": Color(0.76, 0.42, 1.0) })

	var p1_parries: bool = (p1_active and st.p1_action_queue.is_parry)
	var p2_parries: bool = (p2_active and st.p2_action_queue.is_parry)

	var daily_mom_bonus: int = 1 if (bool(s.rules.get("is_daily_mode", false)) and str(s.rules.get("daily_mutator", "")) == "DOUBLE_MOMENTUM") else 0
	var p1_total_gain: int = _calculate_projected_momentum(st, 1, st.p1_action_queue, p1_active, p1_hits, p1_ascended) + ((daily_mom_bonus * p1_reps) if (p1_active and st.p1_action_queue.momentum_gain > 0) else 0)
	var p2_total_gain: int = _calculate_projected_momentum(st, 2, st.p2_action_queue, p2_active, p2_hits, p2_ascended) + ((daily_mom_bonus * p2_reps) if (p2_active and st.p2_action_queue.momentum_gain > 0) else 0)

	var p1_stolen: int = p2_total_gain if p1_parries else 0
	var p2_stolen: int = p1_total_gain if p2_parries else 0

	var p1_fb: int = (st.p1_action_queue.fall_back_value * p1_reps) if p1_active else 0
	var p2_fb: int = (st.p2_action_queue.fall_back_value * p2_reps) if p2_active else 0

	var total_slots: int = int(s.rules.get("total_momentum_slots", 8))
	var wall_crush_target: int = 0
	# On the initial clash momentum is 0 (unset) and gets overwritten afterwards,
	# so there is no wall to be crushed against.
	if not is_initial_clash and p1_fb > 0 and st.momentum >= total_slots:
		_apply_wall_crush(s, 1, p1_fb, events)
		wall_crush_target = 1
		p1_fb = 0
	if not is_initial_clash and p2_fb > 0 and st.momentum <= 1:
		_apply_wall_crush(s, 2, p2_fb, events)
		wall_crush_target = 2
		p2_fb = 0

	var p1_contribution: int = p1_total_gain
	if p2_parries or p1_is_dodged:
		p1_contribution = 0

	var p2_contribution: int = p2_total_gain
	if p1_parries or p2_is_dodged:
		p2_contribution = 0

	var delta: int = (-(p1_contribution + p1_stolen) + p1_fb) + ((p2_contribution + p2_stolen) - p2_fb)

	var p1_parry_success: bool = (p1_parries and delta < 0)
	var p2_parry_success: bool = (p2_parries and delta > 0)
	if p1_parry_success:
		events.append({ "type": "callout", "target_id": 1, "text": "PARRIED!", "color": Color(1.0, 0.88, 0.25) })
	if p2_parry_success:
		events.append({ "type": "callout", "target_id": 2, "text": "PARRIED!", "color": Color(1.0, 0.88, 0.25) })

	var p1_results: Dictionary = { "fatal": false, "opening": 0, "opportunity": 0, "dmg_dealt": 0, "blocked": false, "guard_broken": false, "retaliated": 0 }
	var p2_results: Dictionary = { "fatal": false, "opening": 0, "opportunity": 0, "dmg_dealt": 0, "blocked": false, "guard_broken": false, "retaliated": 0 }

	var p2_immune_or_dodged: bool = p2_parry_success or p1_is_dodged
	var p1_immune_or_dodged: bool = p1_parry_success or p2_is_dodged

	if p1_active:
		p1_results = _apply_phase_2_combat_effects(s, 1, 2, st.p1_action_queue, st.p2_action_queue, p2_immune_or_dodged, p1_hits, p2_active, events)
	if p2_active:
		p2_results = _apply_phase_2_combat_effects(s, 2, 1, st.p2_action_queue, st.p1_action_queue, p1_immune_or_dodged, p2_hits, p1_active, events)

	var p1_took_dmg: bool = int(p2_results.get("dmg_dealt", 0)) > 0 or int(p2_results.get("retaliated", 0)) > 0
	var p2_took_dmg: bool = int(p1_results.get("dmg_dealt", 0)) > 0 or int(p1_results.get("retaliated", 0)) > 0
	if p1_active:
		_grant_patient_bide_if_clean_defence(s, 1, st.p1_action_queue, p1_took_dmg, p1_consumed_bide, events)
	if p2_active:
		_grant_patient_bide_if_clean_defence(s, 2, st.p2_action_queue, p2_took_dmg, p2_consumed_bide, events)

	_update_turn_constraints(st, p1_results, p2_results, st.p1_action_queue, st.p2_action_queue, p1_parry_success, p2_parry_success, p1_active, p2_active, events)

	var p1_reversed: bool = (p1_active and st.p1_action_queue.reversal and delta < 0)
	var p2_reversed: bool = (p2_active and st.p2_action_queue.reversal and delta > 0)

	if bool(p1_results.get("fatal", false)) or bool(p2_results.get("fatal", false)):
		var fatal_choreo: Dictionary = _build_choreography_payload(
			winner_id, is_initial_clash, pre_clash_mom, st.momentum,
			st.p1_action_queue, st.p2_action_queue, p1_active, p2_active, p1_hits, p2_hits,
			p1_parry_success, p2_parry_success, p1_is_dodged, p2_is_dodged,
			p1_reversed, p2_reversed, wall_crush_target, p1_results, p2_results, true
		)
		_push_outcome_banner_event(
			s, winner_id, is_initial_clash, initial_clash_reason, pre_clash_mom, st.momentum,
			st.p1_action_queue, st.p2_action_queue, p1_active, p2_active,
			p1_parry_success, p2_parry_success, p1_is_dodged, p2_is_dodged,
			p1_reversed, p2_reversed, wall_crush_target, p1_results, p2_results, true, events, fatal_choreo
		)
		_handle_death(s, winner_id, events)
		return { "snapshot": s, "events": events, "winner_id": winner_id, "p1_card": st.p1_action_queue, "p2_card": st.p2_action_queue, "fatal": true, "choreography": fatal_choreo }

	if is_initial_clash:
		st.momentum = int(s.rules.get("momentum_p1_max", 4)) if winner_id == 1 else int(s.rules.get("momentum_p2_start", 5))
		if p1_reversed:
			st.attacker_override = 1
			events.append({ "type": "callout", "target_id": 1, "text": "REVERSAL!", "color": Color(0.35, 1.0, 0.85) })
			events.append({ "type": "log", "text": ">> P1 Reverses! Seizing Offence." })
		elif p2_reversed:
			st.attacker_override = 2
			events.append({ "type": "callout", "target_id": 2, "text": "REVERSAL!", "color": Color(0.35, 1.0, 0.85) })
			events.append({ "type": "log", "text": ">> P2 Reverses! Seizing Offence." })
	else:
		st.momentum = clampi(st.momentum + delta, 1, total_slots)
		_update_super_unlocks(s, true, events)
		if p1_reversed:
			st.attacker_override = 1
			events.append({ "type": "callout", "target_id": 1, "text": "REVERSAL!", "color": Color(0.35, 1.0, 0.85) })
			events.append({ "type": "log", "text": ">> P1 REVERSAL SUCCESSFUL!" })
		elif p2_reversed:
			st.attacker_override = 2
			events.append({ "type": "callout", "target_id": 2, "text": "REVERSAL!", "color": Color(0.35, 1.0, 0.85) })
			events.append({ "type": "log", "text": ">> P2 REVERSAL SUCCESSFUL!" })

	var choreo: Dictionary = _build_choreography_payload(
		winner_id, is_initial_clash, pre_clash_mom, st.momentum,
		st.p1_action_queue, st.p2_action_queue, p1_active, p2_active, p1_hits, p2_hits,
		p1_parry_success, p2_parry_success, p1_is_dodged, p2_is_dodged,
		p1_reversed, p2_reversed, wall_crush_target, p1_results, p2_results, false
	)

	_push_outcome_banner_event(
		s, winner_id, is_initial_clash, initial_clash_reason, pre_clash_mom, st.momentum,
		st.p1_action_queue, st.p2_action_queue, p1_active, p2_active,
		p1_parry_success, p2_parry_success, p1_is_dodged, p2_is_dodged,
		p1_reversed, p2_reversed, wall_crush_target, p1_results, p2_results, false, events, choreo
	)

	_handle_status_damage(s, p1_started_injured, p2_started_injured, events)
	_check_reversal_state(s, events)
	_handle_locks(st, winner_id, p1_active, p2_active, events)

	st.p1_action_queue = null
	st.p2_action_queue = null

	if int(s.p1["current_hp"]) <= 0 or int(s.p2["current_hp"]) <= 0:
		choreo["fatal"] = true
		_handle_death(s, winner_id, events)
		return { "snapshot": s, "events": events, "winner_id": winner_id, "p1_card": p1_in_card, "p2_card": p2_in_card, "fatal": true, "choreography": choreo }

	events.append({ "type": "state_change", "state": STATE_POST_CLASH })
	events.append({ "type": "broadcast_snapshot" })
	events.append({ "type": "state_change", "state": STATE_SELECTION })

	return { "snapshot": s, "events": events, "winner_id": winner_id, "p1_card": p1_in_card, "p2_card": p2_in_card, "fatal": false, "choreography": choreo }


static func _get_fighter(s: CombatSnapshotScript, id: int) -> Dictionary:
	return s.p1 if id == 1 else s.p2


static func _has_status(s: CombatSnapshotScript, id: int, status_name: String) -> bool:
	return CombatEngineStatusScript.has_status(s, id, status_name)


static func _apply_status(s: CombatSnapshotScript, id: int, status_name: String, value: int, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.apply_status(s, id, status_name, value, events)


static func _remove_status(s: CombatSnapshotScript, id: int, status_name: String, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.remove_status(s, id, status_name, events)


static func _get_opportunity(st: MatchState, id: int) -> int:
	return st.p1_opportunity_stat if id == 1 else st.p2_opportunity_stat


static func _get_wall_momentum(s: CombatSnapshotScript, id: int) -> int:
	return CombatEngineStatusScript.get_wall_momentum(s, id)


static func _is_super_disabled(s: CombatSnapshotScript, id: int) -> bool:
	return CombatEngineStatusScript.is_super_disabled(s, id)


static func _get_attacker(s: CombatSnapshotScript) -> int:
	var st: MatchState = s.match_state
	if st.current_combo_attacker != 0:
		return st.current_combo_attacker
	if st.attacker_override != 0:
		return st.attacker_override
	if st.momentum == 0:
		return 0
	return 1 if st.momentum <= int(s.rules.get("momentum_p1_max", 4)) else 2


static func _is_ascended(f: Dictionary) -> bool:
	var max_ki: int = int(f.get("max_ki", CharacterData.MAX_KI))
	return bool(f.get("has_ascended_mechanic", false)) and max_ki > 0 and int(f.get("current_ki", 0)) >= max_ki


static func _apply_ambush_and_clone_offence(_s: CombatSnapshotScript, owner_id: int, _target_id: int, card: ActionData, had_clone: bool, events: Array[Dictionary]) -> void:
	if card == null:
		return
	if card.is_ambush and had_clone:
		card.guard_break = true
		events.append({ "type": "callout", "target_id": owner_id, "text": "AMBUSH!", "color": Color(0.84, 0.46, 1.0) })
		events.append({ "type": "log", "text": ">> P%d triggers AMBUSH! (Guard Break)" % owner_id })


static func _resolve_armed_trap(s: CombatSnapshotScript, target_id: int, owner_id: int, armed_trap: int, target_card: ActionData, target_active: bool, events: Array[Dictionary]) -> bool:
	if armed_trap == ActionData.TrapCondition.NONE:
		return false
	var target: Dictionary = _get_fighter(s, target_id)
	var owner: Dictionary = _get_fighter(s, owner_id)
	if target_active and target_card != null and ActionData.card_triggers_trap(target_card, armed_trap):
		target["current_hp"] = int(target["current_hp"]) - 1
		events.append({ "type": "callout", "target_id": target_id, "text": "TRAP! -1 HP", "color": Color(1.0, 0.32, 0.52) })
		events.append({ "type": "damage", "target_id": target_id, "amount": 1, "is_blocked": false })
		events.append({ "type": "log", "text": ">> P%d springs P%d's Trap (%s)! -1 HP" % [target_id, owner_id, ActionData.get_trap_condition_label(armed_trap)] })
		return int(target["current_hp"]) <= 0
	events.append({ "type": "log", "text": ">> P%d avoided P%d's Trap." % [target_id, owner_id] })
	if bool(owner.get("has_mind_game_mechanic", false)):
		owner["current_sp"] = mini(int(owner["current_sp"]) + 1, int(owner["max_sp"]))
		events.append({ "type": "callout", "target_id": owner_id, "text": "MIND GAME +1 SP", "color": Color(0.42, 0.88, 1.0) })
		events.append({ "type": "log", "text": ">> P%d's Mind Game triggers (+1 SP)!" % owner_id })
	return false


static func _apply_discharge(s: CombatSnapshotScript, player_id: int, card: ActionData, hits: int, events: Array[Dictionary]) -> int:
	if card == null or card.discharge_target == ActionData.DischargeTarget.NONE:
		return hits
	var f: Dictionary = _get_fighter(s, player_id)
	var cur_ki: int = int(f.get("current_ki", 0))
	if cur_ki <= 0:
		return hits
	f["current_ki"] = 0
	match card.discharge_target:
		ActionData.DischargeTarget.DAMAGE:
			card.damage += cur_ki
		ActionData.DischargeTarget.BLOCK:
			card.block_value += cur_ki
		ActionData.DischargeTarget.DODGE:
			card.dodge_value += cur_ki
		ActionData.DischargeTarget.MOMENTUM:
			card.momentum_gain += cur_ki
		ActionData.DischargeTarget.REPEAT:
			hits += cur_ki
	events.append({ "type": "callout", "target_id": player_id, "text": "DISCHARGE! (%d KI)" % cur_ki, "color": Color(1.0, 0.85, 0.25) })
	events.append({ "type": "log", "text": ">> P%d %s (+%d from %d Ki)" % [player_id, card.get_discharge_label(), cur_ki, cur_ki] })
	return hits


static func _get_effective_repeat_count(f: Dictionary, card: ActionData, opp_val: int, is_free: bool, rage_is_on: bool, ascended: bool = false) -> int:
	var max_reps: int = maxi(1, card.repeat_count)
	if is_free:
		return max_reps
	var single_cost: int = maxi(0, card.cost - (1 if ascended else 0))
	var first_hit_cost: int = maxi(0, single_cost - opp_val)
	if single_cost == 0:
		return max_reps
	var can_hp: bool = bool(f.get("can_pay_with_hp", false))
	var cur_hp: int = int(f.get("current_hp", 0))
	var cur_sp: int = int(f.get("current_sp", 0))
	if rage_is_on and can_hp:
		var hp_budget: int = maxi(0, cur_hp - 1)
		if hp_budget < first_hit_cost:
			return 0
		return 1 + mini(max_reps - 1, floori(float(hp_budget - first_hit_cost) / float(single_cost)))
	if cur_sp >= first_hit_cost:
		return 1 + mini(max_reps - 1, floori(float(cur_sp - first_hit_cost) / float(single_cost)))
	if can_hp and (cur_sp + cur_hp) > first_hit_cost:
		return 1
	return 0


static func _pay_cost_for_hits(s: CombatSnapshotScript, player_id: int, card: ActionData, ascended: bool, events: Array[Dictionary]) -> int:
	var f: Dictionary = _get_fighter(s, player_id)
	var st: MatchState = s.match_state
	var is_free: bool = (st.p1_locked_card != null if player_id == 1 else st.p2_locked_card != null)
	var rage_is_on: bool = (st.p1_rage_active if player_id == 1 else st.p2_rage_active)
	var opp_val: int = _get_opportunity(st, player_id)
	var can_hp: bool = bool(f.get("can_pay_with_hp", false))

	var hits: int = _get_effective_repeat_count(f, card, opp_val, is_free, rage_is_on, ascended)
	if hits <= 0:
		if rage_is_on and can_hp:
			events.append({ "type": "log", "text": ">> RAGE failed! Not enough HP." })
		else:
			events.append({ "type": "log", "text": ">> P" + str(player_id) + " Out of SP! Action Fails!" })
		return 0

	var single_cost: int = maxi(0, card.cost - (1 if ascended else 0))
	var first_hit_cost: int = maxi(0, single_cost - opp_val)
	var total_cost: int = 0 if is_free else (first_hit_cost + single_cost * (hits - 1))

	if rage_is_on and can_hp:
		f["current_hp"] = int(f["current_hp"]) - total_cost
		events.append({ "type": "callout", "target_id": player_id, "text": "RAGE -" + str(total_cost) + " HP!", "color": Color(1.0, 0.3, 0.3) })
		events.append({ "type": "log", "text": ">> RAGE! P" + str(player_id) + " pays " + str(total_cost) + " HP." })
		events.append({ "type": "damage", "target_id": player_id, "amount": total_cost, "is_blocked": false })
		return hits

	if int(f["current_sp"]) >= total_cost:
		f["current_sp"] = int(f["current_sp"]) - total_cost
		return hits

	if can_hp and (int(f["current_sp"]) + int(f["current_hp"])) > total_cost:
		var sp_avail: int = int(f["current_sp"])
		var hp_cost: int = total_cost - sp_avail
		f["current_sp"] = 0
		f["current_hp"] = int(f["current_hp"]) - hp_cost
		events.append({ "type": "log", "text": ">> Rage! P" + str(player_id) + " pays " + str(hp_cost) + " HP for action." })
		events.append({ "type": "damage", "target_id": player_id, "amount": hp_cost, "is_blocked": false })
		return hits

	events.append({ "type": "log", "text": ">> P" + str(player_id) + " Out of SP! Action Fails!" })
	return 0


static func _consume_patient_bide(s: CombatSnapshotScript, player_id: int, card: ActionData, events: Array[Dictionary]) -> bool:
	return CombatEngineStatusScript.consume_patient_bide(s, player_id, card, events)


static func _grant_patient_bide_if_clean_defence(s: CombatSnapshotScript, player_id: int, card: ActionData, took_damage: bool, consumed_bide: bool, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.grant_patient_bide_if_clean_defence(s, player_id, card, took_damage, consumed_bide, events)


static func _advance_combo_hits(s: CombatSnapshotScript, owner_id: int, hits: int, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.advance_combo_hits(s, owner_id, hits, events)


static func _apply_phase_1_self_effects(s: CombatSnapshotScript, owner_id: int, my_card: ActionData, hits: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, owner_id)
	var total_hits: int = hits if hits > 0 else maxi(1, my_card.repeat_count)
	for _i: int in range(total_hits):
		var actual_recover: int = my_card.recover_value
		if my_card.type == ActionData.Type.DEFENCE and my_card.damage == 0:
			actual_recover += 1
		if actual_recover > 0:
			f["current_sp"] = mini(int(f["current_sp"]) + actual_recover, int(f["max_sp"]))
		if my_card.heal_value > 0:
			f["current_hp"] = mini(int(f["current_hp"]) + my_card.heal_value, int(f["max_hp"]))
			events.append({ "type": "heal", "target_id": owner_id, "amount": my_card.heal_value })
		if my_card.heal_value > 0 or my_card.fall_back_value > 0:
			if _has_status(s, owner_id, "Injured"):
				_remove_status(s, owner_id, "Injured", events)
				events.append({ "type": "log", "text": ">> P" + str(owner_id) + " cures Injury!" })
	if my_card.charge_value > 0:
		var prev_ki: int = int(f.get("current_ki", 0))
		var max_ki: int = int(f.get("max_ki", CharacterData.MAX_KI))
		var mod_charge: int = 0
		for mod: BaseModifierData in (f.get("modifiers", []) as Array):
			if mod != null:
				mod_charge += mod.bonus_charge_value
		var added_ki: int = (my_card.charge_value + mod_charge) * total_hits
		var new_ki: int = mini(prev_ki + added_ki, max_ki)
		f["current_ki"] = new_ki
		var actual_gain: int = new_ki - prev_ki
		if actual_gain > 0:
			events.append({ "type": "callout", "target_id": owner_id, "text": "+%d KI" % actual_gain, "color": Color(0.25, 0.92, 1.0) })
			events.append({ "type": "log", "text": ">> P%d charges +%d Ki (%d/%d)." % [owner_id, actual_gain, new_ki, max_ki] })
			if bool(f.get("has_ascended_mechanic", false)) and new_ki >= max_ki and prev_ki < max_ki:
				events.append({ "type": "callout", "target_id": owner_id, "text": "ASCENDED!", "color": Color(1.0, 0.88, 0.25) })
				events.append({ "type": "log", "text": ">> P%d enters Ascended Form!" % owner_id })
	if my_card.is_smoke:
		if not bool(f.get("shadow_clone_active", false)):
			f["shadow_clone_active"] = true
			events.append({ "type": "callout", "target_id": owner_id, "text": "SHADOW CLONE!", "color": Color(0.76, 0.42, 1.0) })
		events.append({ "type": "log", "text": ">> P%d vanishes in SMOKE! (Shadow Clone)" % owner_id })
	for effect: Dictionary in my_card.statuses_to_apply:
		if not bool(effect.get("self", false)):
			continue
		var s_name: String = str(effect.get("name", "Unknown"))
		var s_val: int = int(effect.get("amount", 1))
		if not _has_status(s, owner_id, s_name):
			_apply_status(s, owner_id, s_name, s_val, events)


static func _calculate_projected_momentum(st: MatchState, player_id: int, card: ActionData, is_active: bool, hits: int, ascended: bool = false) -> int:
	if not is_active:
		return 0
	var opp_val: int = _get_opportunity(st, player_id)
	var total_hits: int = hits if hits > 0 else maxi(1, card.repeat_count)
	return (card.momentum_gain * total_hits) + opp_val + (1 if ascended else 0)


static func _apply_wall_crush(s: CombatSnapshotScript, player_id: int, amount: int, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.apply_wall_crush(s, player_id, amount, events)


static func _apply_phase_2_combat_effects(
	s: CombatSnapshotScript,
	owner_id: int,
	target_id: int,
	my_card: ActionData,
	enemy_card: ActionData,
	target_is_immune: bool,
	hits: int,
	enemy_active: bool,
	events: Array[Dictionary]
) -> Dictionary:
	var character: Dictionary = _get_fighter(s, owner_id)
	var target: Dictionary = _get_fighter(s, target_id)
	var st: MatchState = s.match_state
	var result: Dictionary = {
		"fatal": false, "opening": 0, "opportunity": 0,
		"dmg_dealt": 0, "blocked": false, "guard_broken": false, "retaliated": 0,
		"trap_placed": 0,
	}

	if target_is_immune:
		events.append({ "type": "log", "text": "P" + str(owner_id) + " attack NULLIFIED (Dodge/Parry)!" })
		events.append({ "type": "status", "target_id": owner_id, "status": "MISS" })
		events.append({ "type": "status", "target_id": target_id, "status": "DODGED" })
		return result

	var dmg_mod: int = 0
	var attacker_block_mod: int = 0
	var defender_block_mod: int = 0
	var thorns_dmg: int = 0

	for mod: BaseModifierData in (character.get("modifiers", []) as Array):
		if mod != null:
			dmg_mod += mod.damage_modifier
			attacker_block_mod += mod.block_modifier
	for mod: BaseModifierData in (target.get("modifiers", []) as Array):
		if mod != null:
			defender_block_mod += mod.block_modifier
			thorns_dmg += mod.thorns

	if owner_id == 1:
		attacker_block_mod += st.p1_gym_block_bonus
	elif target_id == 1:
		defender_block_mod += st.p1_gym_block_bonus

	if bool(s.rules.get("is_daily_mode", false)):
		var mut: String = str(s.rules.get("daily_mutator", ""))
		if mut == "GLASS_CANNON":
			dmg_mod += 1
		elif mut == "IRON_DEFENCE":
			attacker_block_mod += 1
			defender_block_mod += 1

	var total_hits: int = hits if hits > 0 else maxi(1, my_card.repeat_count)
	for i: int in range(total_hits):
		var total_damage: int = maxi(0, my_card.damage + dmg_mod) if my_card.damage > 0 else 0
		var enemy_block: int = (maxi(0, enemy_card.block_value + defender_block_mod) if enemy_card.block_value > 0 else 0) if enemy_active else 0

		if my_card.guard_break:
			if enemy_block > 0 and i == 0:
				result["guard_broken"] = true
				events.append({ "type": "callout", "target_id": target_id, "text": "GUARD BREAK!", "color": Color(1.0, 0.55, 0.15) })
			enemy_block = 0

		var net_damage: int = maxi(0, total_damage - enemy_block)

		if my_card.tiring > 0:
			if bool(target.get("tiring_drains_hp", false)) and int(target["current_sp"]) < my_card.tiring:
				var sp_avail: int = int(target["current_sp"])
				var hp_cost: int = my_card.tiring - sp_avail
				target["current_sp"] = 0
				target["current_hp"] = int(target["current_hp"]) - hp_cost
				events.append({ "type": "callout", "target_id": target_id, "text": "TIRING -" + str(hp_cost) + " HP!", "color": Color(1.0, 0.4, 0.25) })
				events.append({ "type": "log", "text": ">> Rage! P" + str(target_id) + " takes " + str(hp_cost) + " HP dmg instead of SP." })
				events.append({ "type": "damage", "target_id": target_id, "amount": hp_cost, "is_blocked": false })
			else:
				var prev_sp: int = int(target["current_sp"])
				target["current_sp"] = maxi(0, prev_sp - my_card.tiring)
				var drained_sp: int = prev_sp - int(target["current_sp"])
				if drained_sp > 0:
					events.append({ "type": "callout", "target_id": target_id, "text": "TIRING -" + str(drained_sp) + " SP", "color": Color(1.0, 0.82, 0.35) })
				events.append({ "type": "log", "text": ">> Tiring! P" + str(target_id) + " drained of " + str(my_card.tiring) + " SP." })

		for effect: Dictionary in my_card.statuses_to_apply:
			if bool(effect.get("self", false)):
				continue
			var s_name: String = str(effect.get("name", "Unknown"))
			var s_val: int = int(effect.get("amount", 1))
			if not _has_status(s, target_id, s_name):
				_apply_status(s, target_id, s_name, s_val, events)

		if my_card.create_opening > 0:
			events.append({ "type": "log", "text": "P" + str(owner_id) + " creates an Opening! (Lvl " + str(my_card.create_opening) + ")" })
			result["opening"] = my_card.create_opening

		if i == 0 and my_card.trap_condition != ActionData.TrapCondition.NONE:
			result["trap_placed"] = int(my_card.trap_condition)
			events.append({ "type": "callout", "target_id": owner_id, "text": "TRAP SET!", "color": Color(1.0, 0.72, 0.25) })
			events.append({ "type": "log", "text": ">> P%d sets %s on P%d!" % [owner_id, my_card.get_trap_label(), target_id] })

		if my_card.opportunity > 0:
			result["opportunity"] = my_card.opportunity

		if net_damage > 0 and bool(target.get("shadow_clone_active", false)):
			target["shadow_clone_active"] = false
			net_damage = maxi(0, net_damage - 1)
			events.append({ "type": "callout", "target_id": target_id, "text": "SUBSTITUTION!", "color": Color(0.76, 0.42, 1.0) })
			events.append({ "type": "log", "text": ">> P%d's Shadow Clone absorbs 1 damage!" % target_id })

		if net_damage > 0:
			target["current_hp"] = int(target["current_hp"]) - net_damage
			result["dmg_dealt"] = int(result["dmg_dealt"]) + net_damage
			events.append({ "type": "damage", "target_id": target_id, "amount": net_damage, "is_blocked": false })
			events.append({ "type": "log", "text": "P" + str(owner_id) + " hits P" + str(target_id) + ": -" + str(net_damage) + " HP" })
			if thorns_dmg > 0:
				character["current_hp"] = int(character["current_hp"]) - thorns_dmg
				events.append({ "type": "damage", "target_id": owner_id, "amount": thorns_dmg, "is_blocked": false })
				events.append({ "type": "log", "text": ">> Spikes! P" + str(owner_id) + " took " + str(thorns_dmg) + " Thorns damage!" })
				if int(character["current_hp"]) <= 0:
					result["fatal"] = true
					return result
		elif total_damage > 0:
			result["blocked"] = true
			events.append({ "type": "log", "text": "P" + str(owner_id) + " attack blocked (0 Dmg)." })
			events.append({ "type": "damage", "target_id": target_id, "amount": 0, "is_blocked": true })

		if total_damage > 0 and enemy_active and enemy_card.retaliate:
			var self_block_val: int = maxi(0, my_card.block_value + attacker_block_mod) if my_card.block_value > 0 else 0
			var self_block: int = self_block_val + my_card.dodge_value
			var net_recoil: int = maxi(0, total_damage - self_block)
			if net_recoil > 0:
				character["current_hp"] = int(character["current_hp"]) - net_recoil
				result["retaliated"] = int(result["retaliated"]) + net_recoil
				events.append({ "type": "callout", "target_id": owner_id, "text": "RETALIATE -" + str(net_recoil) + "!", "color": Color(1.0, 0.35, 0.85) })
				events.append({ "type": "damage", "target_id": owner_id, "amount": net_recoil, "is_blocked": false })
				events.append({ "type": "log", "text": ">> RETALIATE! P" + str(target_id) + " reflects " + str(net_recoil) + " dmg!" })
				if int(character["current_hp"]) <= 0:
					result["fatal"] = true
					return result
			else:
				events.append({ "type": "log", "text": ">> RETALIATE! Reflected damage blocked by P" + str(owner_id) + "." })

		if int(target["current_hp"]) <= 0:
			result["fatal"] = true
			return result

	events.append({ "type": "check_danger" })
	return result


static func _handle_status_damage(s: CombatSnapshotScript, p1_started_injured: bool, p2_started_injured: bool, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.handle_status_damage(s, p1_started_injured, p2_started_injured, events)


static func _check_reversal_state(s: CombatSnapshotScript, events: Array[Dictionary]) -> void:
	var st: MatchState = s.match_state
	var active_attacker: int = _get_attacker(s)
	if st.attacker_override != 0:
		st.current_combo_attacker = st.attacker_override
		if st.attacker_override == 1:
			st.p2_must_opener = true
		else:
			st.p1_must_opener = true
		return
	if active_attacker != 0:
		var att: Dictionary = _get_fighter(s, active_attacker)
		if int(att["current_sp"]) <= 0:
			events.append({ "type": "log", "text": ">> Attacker Out of SP. Combo Ends." })
			st.current_combo_attacker = 0
		else:
			st.current_combo_attacker = active_attacker
	else:
		st.current_combo_attacker = 0


static func _handle_locks(st: MatchState, winner_id: int, p1_active: bool, p2_active: bool, events: Array[Dictionary]) -> void:
	st.p1_locked_card = null
	st.p2_locked_card = null
	var p1_multi: bool = p1_active and st.p1_action_queue != null and st.p1_action_queue.multi_limit > 0
	var p2_multi: bool = p2_active and st.p2_action_queue != null and st.p2_action_queue.multi_limit > 0
	if not p1_multi and not p2_multi:
		return
	var locker_id: int = winner_id if (p1_multi and p2_multi) else (1 if p1_multi else 2)
	var target_card_obj: ActionData = st.p2_action_queue if locker_id == 1 else st.p1_action_queue
	events.append({ "type": "log", "text": "Multi Triggered! Opponent Locked." })
	if locker_id == 1:
		st.p2_locked_card = target_card_obj
	else:
		st.p1_locked_card = target_card_obj


static func _update_turn_constraints(
	st: MatchState, p1_res: Dictionary, p2_res: Dictionary,
	p1_card: ActionData, p2_card: ActionData,
	p1_parry_win: bool, p2_parry_win: bool,
	p1_active: bool, p2_active: bool,
	events: Array[Dictionary]
) -> void:
	var next_p1_limit: int = 99
	var next_p2_limit: int = 99
	var next_p1_opening: int = 0
	var next_p2_opening: int = 0
	st.p1_must_opener = false
	st.p2_must_opener = false
	st.p1_from_multi = false
	st.p2_from_multi = false

	var p1_open: int = int(p1_res.get("opening", 0))
	var p2_open: int = int(p2_res.get("opening", 0))
	if p1_open > 0:
		next_p2_limit = mini(next_p2_limit, p1_open)
		next_p1_opening = p1_open
	if p2_open > 0:
		next_p1_limit = mini(next_p1_limit, p2_open)
		next_p2_opening = p2_open

	if p1_active and p1_card.multi_limit > 0:
		next_p1_limit = mini(next_p1_limit, p1_card.multi_limit)
		st.p1_from_multi = true
	if p2_active and p2_card.multi_limit > 0:
		next_p2_limit = mini(next_p2_limit, p2_card.multi_limit)
		st.p2_from_multi = true

	if p1_parry_win:
		st.p2_must_opener = true
		events.append({ "type": "log", "text": ">> P2 is unbalanced! Must use Opener next turn." })
	if p2_parry_win:
		st.p1_must_opener = true
		events.append({ "type": "log", "text": ">> P1 is unbalanced! Must use Opener next turn." })

	st.p1_cost_limit = next_p1_limit
	st.p2_cost_limit = next_p2_limit
	st.p1_opening_stat = next_p1_opening
	st.p2_opening_stat = next_p2_opening
	st.p1_opportunity_stat = int(p1_res.get("opportunity", 0))
	st.p2_opportunity_stat = int(p2_res.get("opportunity", 0))
	st.p2_active_trap = int(p1_res.get("trap_placed", 0))
	st.p1_active_trap = int(p2_res.get("trap_placed", 0))
	if st.p1_opportunity_stat > 0:
		events.append({ "type": "log", "text": "P1 gains Opportunity." })
	if st.p2_opportunity_stat > 0:
		events.append({ "type": "log", "text": "P2 gains Opportunity." })


static func _update_super_unlocks(s: CombatSnapshotScript, emit_feedback: bool, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.update_super_unlocks(s, emit_feedback, events)


static func _handle_death(s: CombatSnapshotScript, winner_id: int, events: Array[Dictionary]) -> void:
	CombatEngineStatusScript.handle_death(s, winner_id, events)


static func _push_outcome_banner_event(
	s: CombatSnapshotScript, winner_id: int, is_initial_clash: bool, initial_reason: String,
	pre_mom: int, post_mom: int, p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_parry: bool, p2_parry: bool,
	p1_dodged: bool, p2_dodged: bool, p1_rev: bool, p2_rev: bool,
	wall_crush_target: int, p1_res: Dictionary, p2_res: Dictionary,
	is_fatal: bool, events: Array[Dictionary], choreo: Dictionary = {}
) -> void:
	CombatEnginePresentationScript.push_outcome_banner_event(
		s, winner_id, is_initial_clash, initial_reason,
		pre_mom, post_mom, p1_card, p2_card,
		p1_active, p2_active, p1_parry, p2_parry,
		p1_dodged, p2_dodged, p1_rev, p2_rev,
		wall_crush_target, p1_res, p2_res,
		is_fatal, events, choreo
	)


static func _build_choreography_payload(
	winner_id: int, is_initial_clash: bool, pre_mom: int, post_mom: int,
	p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_hits: int, p2_hits: int,
	p1_parry: bool, p2_parry: bool, p1_dodged: bool, p2_dodged: bool,
	p1_rev: bool, p2_rev: bool, wall_crush_target: int,
	p1_res: Dictionary, p2_res: Dictionary, is_fatal: bool
) -> Dictionary:
	return CombatEnginePresentationScript.build_choreography_payload(
		winner_id, is_initial_clash, pre_mom, post_mom,
		p1_card, p2_card, p1_active, p2_active, p1_hits, p2_hits,
		p1_parry, p2_parry, p1_dodged, p2_dodged,
		p1_rev, p2_rev, wall_crush_target,
		p1_res, p2_res, is_fatal
	)

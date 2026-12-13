extends RefCounted
class_name CombatEngine

## Pure, autoload-free clash resolution engine.
## Takes a CombatSnapshot + P1/P2 inputs and returns { snapshot, events, winner_id, p1_card, p2_card, fatal }.

const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")

const MAX_BIDE_STACKS: int = 2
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

	var p1_hits: int = _pay_cost_for_hits(s, 1, st.p1_action_queue, events)
	var p2_hits: int = _pay_cost_for_hits(s, 2, st.p2_action_queue, events)
	var p1_active: bool = (p1_hits > 0)
	var p2_active: bool = (p2_hits > 0)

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
	if p1_active and st.p1_action_queue.dodge_value > 0 and st.p1_action_queue.dodge_value >= p2_total_cost:
		p2_is_dodged = true
		events.append({ "type": "callout", "target_id": 1, "text": "DODGED!", "color": Color(0.4, 0.9, 1.0) })

	var p1_parries: bool = (p1_active and st.p1_action_queue.is_parry)
	var p2_parries: bool = (p2_active and st.p2_action_queue.is_parry)

	var daily_mom_bonus: int = 1 if (bool(s.rules.get("is_daily_mode", false)) and str(s.rules.get("daily_mutator", "")) == "DOUBLE_MOMENTUM") else 0
	var p1_single_gain: int = (st.p1_action_queue.momentum_gain + (daily_mom_bonus if st.p1_action_queue.momentum_gain > 0 else 0) + _get_opportunity(st, 1)) if p1_active else 0
	var p2_single_gain: int = (st.p2_action_queue.momentum_gain + (daily_mom_bonus if st.p2_action_queue.momentum_gain > 0 else 0) + _get_opportunity(st, 2)) if p2_active else 0

	var p1_total_gain: int = _calculate_projected_momentum(st, 1, st.p1_action_queue, p1_active, p1_hits)
	var p2_total_gain: int = _calculate_projected_momentum(st, 2, st.p2_action_queue, p2_active, p2_hits)

	var p1_stolen: int = p2_single_gain if p1_parries else 0
	var p2_stolen: int = p1_single_gain if p2_parries else 0

	var p1_fb: int = (st.p1_action_queue.fall_back_value * p1_reps) if p1_active else 0
	var p2_fb: int = (st.p2_action_queue.fall_back_value * p2_reps) if p2_active else 0

	var total_slots: int = int(s.rules.get("total_momentum_slots", 8))
	var wall_crush_target: int = 0
	if p1_fb > 0 and st.momentum >= total_slots:
		_apply_wall_crush(s, 1, p1_fb, events)
		wall_crush_target = 1
		p1_fb = 0
	if p2_fb > 0 and st.momentum <= 1:
		_apply_wall_crush(s, 2, p2_fb, events)
		wall_crush_target = 2
		p2_fb = 0

	var p1_contribution: int = p1_total_gain
	if p2_parries:
		p1_contribution = maxi(0, p1_contribution - p1_single_gain)
	if p1_is_dodged:
		p1_contribution = 0

	var p2_contribution: int = p2_total_gain
	if p1_parries:
		p2_contribution = maxi(0, p2_contribution - p2_single_gain)
	if p2_is_dodged:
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
	var f: Dictionary = _get_fighter(s, id)
	return (f.get("statuses", {}) as Dictionary).has(status_name)


static func _apply_status(s: CombatSnapshotScript, id: int, status_name: String, value: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, id)
	var statuses: Dictionary = f["statuses"] as Dictionary
	statuses[status_name] = value
	events.append({ "type": "status", "target_id": id, "status": status_name })
	events.append({ "type": "log", "text": ">> P" + str(id) + " gained status: " + status_name })


static func _remove_status(s: CombatSnapshotScript, id: int, status_name: String, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, id)
	var statuses: Dictionary = f["statuses"] as Dictionary
	if statuses.has(status_name):
		statuses.erase(status_name)
		events.append({ "type": "status", "target_id": id, "status": "CURED" })


static func _get_opportunity(st: MatchState, id: int) -> int:
	return st.p1_opportunity_stat if id == 1 else st.p2_opportunity_stat


static func _get_wall_momentum(s: CombatSnapshotScript, id: int) -> int:
	return 1 if id == 1 else int(s.rules.get("total_momentum_slots", 8))


static func _is_super_disabled(s: CombatSnapshotScript, id: int) -> bool:
	var f: Dictionary = _get_fighter(s, id)
	for mod: BaseModifierData in (f.get("modifiers", []) as Array):
		if mod != null and mod.disable_supers:
			return true
	return false


static func _get_attacker(s: CombatSnapshotScript) -> int:
	var st: MatchState = s.match_state
	if st.current_combo_attacker != 0:
		return st.current_combo_attacker
	if st.attacker_override != 0:
		return st.attacker_override
	if st.momentum == 0:
		return 0
	return 1 if st.momentum <= int(s.rules.get("momentum_p1_max", 4)) else 2


static func _get_effective_repeat_count(f: Dictionary, card: ActionData, opp_val: int, is_free: bool, rage_is_on: bool) -> int:
	var max_reps: int = maxi(1, card.repeat_count)
	if is_free:
		return max_reps
	var single_cost: int = maxi(0, card.cost)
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


static func _pay_cost_for_hits(s: CombatSnapshotScript, player_id: int, card: ActionData, events: Array[Dictionary]) -> int:
	var f: Dictionary = _get_fighter(s, player_id)
	var st: MatchState = s.match_state
	var is_free: bool = (st.p1_locked_card != null if player_id == 1 else st.p2_locked_card != null)
	var rage_is_on: bool = (st.p1_rage_active if player_id == 1 else st.p2_rage_active)
	var opp_val: int = _get_opportunity(st, player_id)
	var can_hp: bool = bool(f.get("can_pay_with_hp", false))

	var hits: int = _get_effective_repeat_count(f, card, opp_val, is_free, rage_is_on)
	if hits <= 0:
		if rage_is_on and can_hp:
			events.append({ "type": "log", "text": ">> RAGE failed! Not enough HP." })
		else:
			events.append({ "type": "log", "text": ">> P" + str(player_id) + " Out of SP! Action Fails!" })
		return 0

	var single_cost: int = maxi(0, card.cost)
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
	var f: Dictionary = _get_fighter(s, player_id)
	if not bool(f.get("has_bide_mechanic", false)):
		return false
	var stacks: int = int(f.get("patient_bide_stacks", 0))
	if stacks <= 0 and bool(f.get("patient_buff_active", false)):
		stacks = 1
	if stacks > 0 and card.damage > 0:
		card.damage += stacks
		f["patient_bide_stacks"] = 0
		f["patient_buff_active"] = false
		events.append({ "type": "callout", "target_id": player_id, "text": "BIDE +%d DMG!" % stacks, "color": Color(1.0, 0.88, 0.3) })
		events.append({ "type": "log", "text": ">> P" + str(player_id) + " BIDE Unleashed! (+" + str(stacks) + " Dmg)" })
		return true
	return false


static func _grant_patient_bide_if_clean_defence(s: CombatSnapshotScript, player_id: int, card: ActionData, took_damage: bool, consumed_bide: bool, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, player_id)
	if not bool(f.get("has_bide_mechanic", false)):
		return
	if card.type == ActionData.Type.DEFENCE and not took_damage and not consumed_bide:
		var cur_stacks: int = int(f.get("patient_bide_stacks", 0))
		if cur_stacks < MAX_BIDE_STACKS:
			cur_stacks += 1
			f["patient_bide_stacks"] = cur_stacks
			f["patient_buff_active"] = true
			events.append({ "type": "callout", "target_id": player_id, "text": "BIDE +%d DMG" % cur_stacks, "color": Color(0.55, 0.85, 1.0) })
			events.append({ "type": "log", "text": ">> P" + str(player_id) + " Bides their time! (Next Attack +" + str(cur_stacks) + " Dmg)" })


static func _advance_combo_hits(s: CombatSnapshotScript, owner_id: int, hits: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, owner_id)
	var bonus: int = 0
	for mod: BaseModifierData in (f.get("modifiers", []) as Array):
		if mod != null:
			bonus += mod.combo_sp_regen_bonus
	var base_rate: int = int(f.get("combo_sp_recovery_rate", 0))
	var rate: int = 0
	if base_rate > 0:
		rate = maxi(2, base_rate - bonus)
	elif bonus > 0:
		rate = maxi(2, 4 - bonus)
	for _i: int in range(hits):
		f["combo_action_count"] = int(f["combo_action_count"]) + 1
		if rate > 0 and (int(f["combo_action_count"]) % rate == 0):
			f["current_sp"] = mini(int(f["current_sp"]) + 1, int(f["max_sp"]))
			events.append({ "type": "callout", "target_id": owner_id, "text": "RELENTLESS +1 SP!", "color": Color(0.45, 1.0, 0.55) })
			events.append({ "type": "log", "text": ">> Flow! P" + str(owner_id) + " recovers 1 SP." })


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


static func _calculate_projected_momentum(st: MatchState, player_id: int, card: ActionData, is_active: bool, hits: int) -> int:
	if not is_active:
		return 0
	var opp_val: int = _get_opportunity(st, player_id)
	var total_hits: int = hits if hits > 0 else maxi(1, card.repeat_count)
	return (card.momentum_gain * total_hits) + opp_val


static func _apply_wall_crush(s: CombatSnapshotScript, player_id: int, amount: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = _get_fighter(s, player_id)
	var attacker_id: int = 2 if player_id == 1 else 1
	var attacker: Dictionary = _get_fighter(s, attacker_id)
	var final_amount: int = amount

	for mod: BaseModifierData in (attacker.get("modifiers", []) as Array):
		if mod != null:
			final_amount += mod.wall_crush_damage_bonus
	if bool(s.rules.get("is_daily_mode", false)) and str(s.rules.get("daily_mutator", "")) == "WALL_CRUSH_FRENZY":
		final_amount += 2
	if str(s.rules.get("arena_hazard_id", "")) in ["ELECTRIFIED_CAGE", "ROUGH_ASPHALT"]:
		final_amount += 1

	events.append({ "type": "wall_crush", "target_id": player_id, "amount": final_amount })
	events.append({ "type": "callout", "target_id": player_id, "text": "WALL CRUSH -" + str(final_amount) + "!", "color": Color(1.0, 0.25, 0.25) })
	events.append({ "type": "log", "text": ">> P" + str(player_id) + " CRUSHED against the wall!" })

	if int(f["current_sp"]) >= final_amount:
		f["current_sp"] = int(f["current_sp"]) - final_amount
		events.append({ "type": "log", "text": "   Lost " + str(final_amount) + " SP to hold ground." })
	else:
		var sp_paid: int = int(f["current_sp"])
		var hp_damage: int = final_amount - sp_paid
		f["current_sp"] = 0
		f["current_hp"] = int(f["current_hp"]) - hp_damage
		events.append({ "type": "log", "text": "   Lost " + str(sp_paid) + " SP and took " + str(hp_damage) + " HP DAMAGE!" })
		events.append({ "type": "damage", "target_id": player_id, "amount": hp_damage, "is_blocked": false })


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
			var s_name: String = str(effect.get("name", "Unknown"))
			var s_val: int = int(effect.get("amount", 1))
			var dest_id: int = owner_id if bool(effect.get("self", false)) else target_id
			if not _has_status(s, dest_id, s_name):
				_apply_status(s, dest_id, s_name, s_val, events)

		if my_card.create_opening > 0:
			events.append({ "type": "log", "text": "P" + str(owner_id) + " creates an Opening! (Lvl " + str(my_card.create_opening) + ")" })
			result["opening"] = my_card.create_opening

		if my_card.opportunity > 0:
			result["opportunity"] = my_card.opportunity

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
	for id: int in [1, 2]:
		var f: Dictionary = _get_fighter(s, id)
		var started_injured: bool = p1_started_injured if id == 1 else p2_started_injured
		var statuses: Dictionary = f.get("statuses", {}) as Dictionary
		for s_name: String in statuses.keys():
			match s_name:
				"Injured":
					if started_injured:
						f["current_hp"] = int(f["current_hp"]) - 1
						events.append({ "type": "log", "text": ">> P" + str(id) + " suffers Injury damage!" })
						events.append({ "type": "damage", "target_id": id, "amount": 1, "is_blocked": false })
				"Poison":
					var stacks: int = int(statuses["Poison"])
					f["current_hp"] = int(f["current_hp"]) - stacks
					events.append({ "type": "log", "text": ">> P" + str(id) + " takes Poison dmg!" })
					events.append({ "type": "damage", "target_id": id, "amount": stacks, "is_blocked": false })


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
	if st.p1_opportunity_stat > 0:
		events.append({ "type": "log", "text": "P1 gains Opportunity." })
	if st.p2_opportunity_stat > 0:
		events.append({ "type": "log", "text": "P2 gains Opportunity." })


static func _update_super_unlocks(s: CombatSnapshotScript, emit_feedback: bool, events: Array[Dictionary]) -> void:
	var st: MatchState = s.match_state
	if st.momentum <= 0:
		return
	if st.momentum <= _get_wall_momentum(s, 1) and not st.p1_super_unlocked:
		st.p1_super_unlocked = true
		if emit_feedback and not bool(s.p1.get("has_used_super", false)) and not _is_super_disabled(s, 1):
			events.append({ "type": "callout", "target_id": 1, "text": "SUPER UNLOCKED!", "color": Color(1.0, 0.85, 0.25) })
			events.append({ "type": "log", "text": ">> P1 reached the Wall! Super UNLOCKED for the rest of combat." })
	if st.momentum >= _get_wall_momentum(s, 2) and not st.p2_super_unlocked:
		st.p2_super_unlocked = true
		if emit_feedback and not bool(s.p2.get("has_used_super", false)) and not _is_super_disabled(s, 2):
			events.append({ "type": "callout", "target_id": 2, "text": "SUPER UNLOCKED!", "color": Color(1.0, 0.55, 0.25) })
			events.append({ "type": "log", "text": ">> P2 reached the Wall! Super UNLOCKED for the rest of combat." })


static func _handle_death(s: CombatSnapshotScript, winner_id: int, events: Array[Dictionary]) -> void:
	if bool(s.rules.get("is_training_mode", false)) and bool(s.rules.get("training_auto_refill_hp", true)):
		s.p1["current_hp"] = int(s.p1["max_hp"])
		s.p2["current_hp"] = int(s.p2["max_hp"])
		return
	if int(s.rules.get("current_state", 0)) == STATE_GAME_OVER:
		return
	s.rules["current_state"] = STATE_GAME_OVER
	s.match_state.p1_action_queue = null
	s.match_state.p2_action_queue = null

	var game_winner: int = winner_id
	if int(s.p1["current_hp"]) > 0:
		game_winner = 1
	elif int(s.p2["current_hp"]) > 0:
		game_winner = 2

	if game_winner == 1 and bool(s.rules.get("is_arcade_mode", false)):
		var heal_amt: int = 0
		for mod: BaseModifierData in (s.p1.get("modifiers", []) as Array):
			if mod != null:
				heal_amt += mod.heal_on_win
		if heal_amt > 0:
			s.p1["current_hp"] = mini(int(s.p1["current_hp"]) + heal_amt, int(s.p1["max_hp"]))
			events.append({ "type": "log", "text": ">> Victory Sustain! Recovered " + str(heal_amt) + " HP." })

	events.append({ "type": "game_over", "winner_id": game_winner })


static func _push_outcome_banner_event(
	s: CombatSnapshotScript, winner_id: int, is_initial_clash: bool, initial_reason: String,
	pre_mom: int, post_mom: int, p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_parry: bool, p2_parry: bool,
	p1_dodged: bool, p2_dodged: bool, p1_rev: bool, p2_rev: bool,
	wall_crush_target: int, p1_res: Dictionary, p2_res: Dictionary,
	is_fatal: bool, events: Array[Dictionary], choreo: Dictionary = {}
) -> void:
	var p1_name: String = str(s.p1.get("character_name", "P1"))
	var p2_name: String = str(s.p2.get("character_name", "P2"))
	var mom_note: String = (" · Mom %d→%d" % [pre_mom, post_mom]) if (pre_mom != post_mom and pre_mom > 0) else ""
	var ko_tag: String = " — KO!" if is_fatal else ""

	var headline: String = ""
	var detail: String = ""
	var accent: Color = Color(0.85, 0.9, 1.0)

	if p1_active and p1_card.is_super:
		headline = "SUPER UNLEASHED!" + ko_tag
		detail = "%s fires %s (%d dmg)%s" % [p1_name, p1_card.display_name, int(p1_res.get("dmg_dealt", 0)), mom_note]
		accent = Color(1.0, 0.82, 0.25)
	elif p2_active and p2_card.is_super:
		headline = "SUPER UNLEASHED!" + ko_tag
		detail = "%s fires %s (%d dmg)%s" % [p2_name, p2_card.display_name, int(p2_res.get("dmg_dealt", 0)), mom_note]
		accent = Color(1.0, 0.45, 0.25)
	elif wall_crush_target != 0:
		var victim_name: String = p1_name if wall_crush_target == 1 else p2_name
		headline = "WALL CRUSH!" + ko_tag
		detail = "%s fell back at the Wall and took crush damage!" % victim_name
		accent = Color(1.0, 0.3, 0.3)
	elif p1_parry or p2_parry:
		var parrier: String = p1_name if p1_parry else p2_name
		headline = "PARRIED!" + ko_tag
		detail = "%s stole Momentum & negated the strike%s" % [parrier, mom_note]
		accent = Color(1.0, 0.88, 0.28)
	elif p1_rev or p2_rev:
		var reverser: String = p1_name if p1_rev else p2_name
		headline = "REVERSAL!" + ko_tag
		detail = "%s flipped Momentum and seized Offence%s" % [reverser, mom_note]
		accent = Color(0.35, 1.0, 0.85)
	elif p1_dodged or p2_dodged:
		var dodger: String = p2_name if p1_dodged else p1_name
		headline = "DODGED!" + ko_tag
		detail = "%s completely evaded the incoming attack%s" % [dodger, mom_note]
		accent = Color(0.45, 0.88, 1.0)
	elif bool(p1_res.get("guard_broken", false)) or bool(p2_res.get("guard_broken", false)):
		var breaker: String = p1_name if bool(p1_res.get("guard_broken", false)) else p2_name
		var dmg: int = int(p1_res.get("dmg_dealt", 0)) if bool(p1_res.get("guard_broken", false)) else int(p2_res.get("dmg_dealt", 0))
		headline = "GUARD BROKEN!" + ko_tag
		detail = "%s shattered Block for %d dmg%s" % [breaker, dmg, mom_note]
		accent = Color(1.0, 0.58, 0.18)
	elif int(p1_res.get("retaliated", 0)) > 0 or int(p2_res.get("retaliated", 0)) > 0:
		var reflected: int = maxi(int(p1_res.get("retaliated", 0)), int(p2_res.get("retaliated", 0)))
		var reflector: String = p2_name if int(p1_res.get("retaliated", 0)) > 0 else p1_name
		headline = "RETALIATED!" + ko_tag
		detail = "%s reflected %d damage back at the attacker!" % [reflector, reflected]
		accent = Color(1.0, 0.4, 0.88)
	elif is_initial_clash:
		var win_name: String = p1_name if winner_id == 1 else p2_name
		headline = "INITIAL CLASH · %s LEADS!" % win_name.to_upper()
		detail = "%s · Takes Offence" % initial_reason
		accent = Color(0.4, 0.92, 1.0) if winner_id == 1 else Color(1.0, 0.48, 0.45)
	elif (bool(p1_res.get("blocked", false)) or bool(p2_res.get("blocked", false))) and int(p1_res.get("dmg_dealt", 0)) == 0 and int(p2_res.get("dmg_dealt", 0)) == 0:
		headline = "BLOCKED!"
		detail = "Guard absorbed all incoming damage%s" % mom_note
		accent = Color(0.68, 0.78, 0.9)
	else:
		var p1_dmg: int = int(p1_res.get("dmg_dealt", 0))
		var p2_dmg: int = int(p2_res.get("dmg_dealt", 0))
		if p1_dmg > 0 and p2_dmg > 0:
			headline = "HEAVY TRADE!" + ko_tag
			detail = "%s -%d HP · %s -%d HP%s" % [p1_name, p2_dmg, p2_name, p1_dmg, mom_note]
			accent = Color(1.0, 0.72, 0.35)
		elif p1_dmg > 0:
			headline = ("CLEAN HIT! -%d HP" % p1_dmg) + ko_tag
			detail = "%s lands %s%s" % [p1_name, p1_card.display_name, mom_note]
			accent = Color(0.45, 0.9, 1.0)
		elif p2_dmg > 0:
			headline = ("CLEAN HIT! -%d HP" % p2_dmg) + ko_tag
			detail = "%s lands %s%s" % [p2_name, p2_card.display_name, mom_note]
			accent = Color(1.0, 0.48, 0.45)
		else:
			headline = "POSITIONING EXCHANGE"
			detail = "%s vs %s%s" % [p1_card.display_name, p2_card.display_name, mom_note]
			accent = Color(0.75, 0.82, 0.92)

	var tape_tags: Array[String] = []
	if p1_parry or p2_parry: tape_tags.append("PARRY")
	if p1_dodged or p2_dodged: tape_tags.append("DODGE")
	if p1_rev or p2_rev: tape_tags.append("REVERSAL")
	if bool(p1_res.get("guard_broken", false)) or bool(p2_res.get("guard_broken", false)): tape_tags.append("GUARD BREAK")
	if wall_crush_target != 0: tape_tags.append("WALL CRUSH")
	if (p1_card != null and p1_card.is_super) or (p2_card != null and p2_card.is_super): tape_tags.append("SUPER")
	if is_fatal: tape_tags.append("KO")

	events.append({
		"type": "outcome_banner",
		"headline": headline,
		"detail": detail,
		"accent": accent,
		"tape_entry": {
			"p1_card": p1_card.display_name if p1_card != null else "-",
			"p2_card": p2_card.display_name if p2_card != null else "-",
			"p1_hp": maxi(0, int(s.p1["current_hp"])),
			"p1_sp": maxi(0, int(s.p1["current_sp"])),
			"p2_hp": maxi(0, int(s.p2["current_hp"])),
			"p2_sp": maxi(0, int(s.p2["current_sp"])),
			"pre_mom": pre_mom,
			"post_mom": post_mom,
			"p1_dmg": int(p1_res.get("dmg_dealt", 0)),
			"p2_dmg": int(p2_res.get("dmg_dealt", 0)),
			"headline": headline,
			"tags": tape_tags,
			"winner_id": winner_id,
			"initiator_id": int(choreo.get("initiator_id", winner_id)),
			"outcome": str(choreo.get("outcome_kind", "positioning")),
			"p1_hits": int(choreo.get("p1_hits", 1)),
			"p2_hits": int(choreo.get("p2_hits", 1)),
			"p1_type": int(p1_card.type) if p1_card != null else 0,
			"p2_type": int(p2_card.type) if p2_card != null else 0,
			"p1_cost": p1_card.cost if p1_card != null else 0,
			"p2_cost": p2_card.cost if p2_card != null else 0,
			"p1_blocked": bool(p1_res.get("blocked", false)),
			"p2_blocked": bool(p2_res.get("blocked", false)),
			"p1_guard_broken": bool(p1_res.get("guard_broken", false)),
			"p2_guard_broken": bool(p2_res.get("guard_broken", false)),
			"p1_parry": p1_parry,
			"p2_parry": p2_parry,
			"p1_dodged": p1_dodged,
			"p2_dodged": p2_dodged,
			"p1_rev": p1_rev,
			"p2_rev": p2_rev,
			"wall_crush": wall_crush_target,
			"p1_retal": int(p1_res.get("retaliated", 0)),
			"p2_retal": int(p2_res.get("retaliated", 0)),
			"p1_feint": bool(p1_card != null and p1_card.feint),
			"p2_feint": bool(p2_card != null and p2_card.feint),
			"p1_super": bool(p1_card != null and p1_card.is_super),
			"p2_super": bool(p2_card != null and p2_card.is_super),
		},
	})


static func _build_choreography_payload(
	winner_id: int, is_initial_clash: bool, pre_mom: int, post_mom: int,
	p1_card: ActionData, p2_card: ActionData,
	p1_active: bool, p2_active: bool, p1_hits: int, p2_hits: int,
	p1_parry: bool, p2_parry: bool, p1_dodged: bool, p2_dodged: bool,
	p1_rev: bool, p2_rev: bool, wall_crush_target: int,
	p1_res: Dictionary, p2_res: Dictionary, is_fatal: bool
) -> Dictionary:
	var p1_dmg: int = int(p1_res.get("dmg_dealt", 0))
	var p2_dmg: int = int(p2_res.get("dmg_dealt", 0))
	var p1_blocked: bool = bool(p1_res.get("blocked", false))
	var p2_blocked: bool = bool(p2_res.get("blocked", false))
	var p1_guard_broken: bool = bool(p1_res.get("guard_broken", false))
	var p2_guard_broken: bool = bool(p2_res.get("guard_broken", false))
	var p1_retaliated: int = int(p1_res.get("retaliated", 0))
	var p2_retaliated: int = int(p2_res.get("retaliated", 0))

	var p1_is_off: bool = (p1_card != null and p1_card.type == ActionData.Type.OFFENCE)
	var p2_is_off: bool = (p2_card != null and p2_card.type == ActionData.Type.OFFENCE)
	var initiator_id: int = winner_id
	if p1_is_off and not p2_is_off:
		initiator_id = 1
	elif p2_is_off and not p1_is_off:
		initiator_id = 2
	elif p1_is_off and p2_is_off and p1_dmg > 0 and p2_dmg > 0:
		initiator_id = 0
	elif not p1_is_off and not p2_is_off:
		initiator_id = 0

	var p1_flurry: bool = (p1_active and p1_hits >= 2 and p1_is_off)
	var p2_flurry: bool = (p2_active and p2_hits >= 2 and p2_is_off)
	var outcome_kind: String = "positioning"
	if wall_crush_target != 0:
		outcome_kind = "wall_crush"
	elif p1_parry or p2_parry:
		outcome_kind = "parry"
	elif p1_rev or p2_rev:
		outcome_kind = "reversal"
	elif p1_dodged or p2_dodged:
		outcome_kind = "dodge"
	elif p1_guard_broken or p2_guard_broken:
		outcome_kind = "guard_break"
	elif p1_flurry or p2_flurry:
		outcome_kind = "flurry"
	elif p1_dmg > 0 and p2_dmg > 0:
		outcome_kind = "trade"
	elif p1_dmg > 0 or p2_dmg > 0:
		outcome_kind = "hit"
	elif p1_blocked or p2_blocked:
		outcome_kind = "block"

	return {
		"winner_id": winner_id,
		"initiator_id": initiator_id,
		"is_initial_clash": is_initial_clash,
		"p1_active": p1_active,
		"p2_active": p2_active,
		"p1_hits": p1_hits,
		"p2_hits": p2_hits,
		"p1_dmg": p1_dmg,
		"p2_dmg": p2_dmg,
		"p1_blocked": p1_blocked,
		"p2_blocked": p2_blocked,
		"p1_guard_broken": p1_guard_broken,
		"p2_guard_broken": p2_guard_broken,
		"p1_parry": p1_parry,
		"p2_parry": p2_parry,
		"p1_dodged": p1_dodged,
		"p2_dodged": p2_dodged,
		"p1_reversal": p1_rev,
		"p2_reversal": p2_rev,
		"p1_retaliated": p1_retaliated,
		"p2_retaliated": p2_retaliated,
		"wall_crush_target": wall_crush_target,
		"pre_mom": pre_mom,
		"post_mom": post_mom,
		"p1_feint": bool(p1_card != null and p1_card.feint),
		"p2_feint": bool(p2_card != null and p2_card.feint),
		"fatal": is_fatal,
		"outcome_kind": outcome_kind,
	}

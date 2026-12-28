extends Resource
class_name AIBehavior

## Base utility weights exported for Inspector tuning on .tres instances.
@export_group("Base Weights")
@export var w_dmg: float = 1.0
@export var w_def: float = 1.0
@export var w_tech: float = 1.0
@export var w_cost: float = 1.0

@export_group("Behavioral Thresholds")
@export var repetition_penalty: float = 22.0
@export var kill_shot_bonus: float = 1000.0
@export var panic_hp_threshold: int = 3

@export_group("Simulation Weights")
@export var sim_w_dmg: float = 18.0
@export var sim_w_def: float = 16.0
@export var sim_w_sp: float = 3.5
@export var sim_w_mom: float = 5.0
@export var sim_w_setup: float = 1.0
@export var sim_risk_aversion: float = 0.35


## Returns how many hits (1..repeat_count) this card will actually execute with [param me]'s current SP/Opportunity.
func _get_effective_hits(card: ActionData, me: CharacterData, my_id: int) -> int:
	return _get_effective_hits_with_rage(card, me, my_id, false)


## Returns how many hits (1..repeat_count) this card will execute with optional Heavy [param rage_active].
func _get_effective_hits_with_rage(card: ActionData, me: CharacterData, my_id: int, rage_active: bool) -> int:
	var opp_val: int = GameManager.state.p1_opportunity_stat if my_id == 1 else GameManager.state.p2_opportunity_stat
	var is_free: bool = (GameManager.state.p1_locked_card != null if my_id == 1 else GameManager.state.p2_locked_card != null)
	return max(1, GameManager.get_effective_repeat_count(me, card, opp_val, is_free, rage_active))


## Returns the total SP cost paid across [param hits] repetitions (Opportunity applies to hit 1 only).
func _get_effective_total_cost(card: ActionData, my_id: int, hits: int) -> int:
	var opp_val: int = GameManager.state.p1_opportunity_stat if my_id == 1 else GameManager.state.p2_opportunity_stat
	var single_cost: int = max(0, card.cost)
	var first_cost: int = max(0, single_cost - opp_val)
	return first_cost + single_cost * max(0, hits - 1)


## Returns expected total damage across [param hits], slightly discounting 1-dmg non-Guard-Break multi-hits for Block risk.
func _get_expected_damage(card: ActionData, hits: int) -> float:
	var raw: float = float(card.damage * hits)
	if hits > 1 and card.damage == 1 and not card.guard_break:
		return raw * 0.78
	return raw


## Evaluates how desirable [param card] is for [param me] against [param opp].
## Combines universal mechanics (lethal, 0-SP recovery, statuses, Bide, wall safety)
## with archetype-specific adjustments in [_score_archetype_bonus].
func score_action(card: ActionData, me: CharacterData, opp: CharacterData, my_id: int) -> float:
	if card == null or card.is_struggle:
		return -500.0

	var score: float = 0.0
	var match_state: MatchState = GameManager.state
	var attacker_id: int = GameManager.get_attacker()

	var hits: int = _get_effective_hits(card, me, my_id)
	var raw_total_dmg: int = card.damage * hits
	var exp_dmg: float = _get_expected_damage(card, hits)
	var total_mom: int = card.momentum_gain * hits
	var total_tiring: int = card.tiring * hits
	var total_cost: int = _get_effective_total_cost(card, my_id, hits)

	var my_last_action: String = match_state.p1_last_action_name if my_id == 1 else match_state.p2_last_action_name
	var opp_last_cost: int = match_state.p2_last_cost if my_id == 1 else match_state.p1_last_cost
	var my_opening: int = match_state.p1_opening_stat if my_id == 1 else match_state.p2_opening_stat
	var my_opp_stat: int = match_state.p1_opportunity_stat if my_id == 1 else match_state.p2_opportunity_stat
	var opp_sp_ratio: float = float(opp.current_sp) / float(max(1, opp.max_sp))

	# 1. Anti-repetition
	if card.display_name == my_last_action:
		score -= repetition_penalty

	# 2. Kill shot priority (accounts for multi-hit Repeat lethal)
	if raw_total_dmg >= opp.current_hp and opp.current_hp > 0:
		score += kill_shot_bonus * (0.75 if (hits > 1 and card.damage == 1 and not card.guard_break) else 1.0)

	# 3. Strict 0-SP recovery priority (use real SP recovery options before ever hitting Struggle)
	var eff_recover: int = (card.recover_value + (1 if (card.type == ActionData.Type.DEFENCE and card.damage == 0) else 0)) * hits
	if me.current_sp == 0 and eff_recover > 0:
		score += float(eff_recover) * 35.0

	# 4. Universal wall self-crush guard
	if card.fall_back_value > 0 and match_state.momentum > 0:
		var own_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if my_id == 1 else 1
		var dist_to_own_wall: int = absi(match_state.momentum - own_wall)
		if dist_to_own_wall <= card.fall_back_value:
			score -= 55.0

	# 5. Universal class-passive & status/multi scoring
	if card.type == ActionData.Type.OFFENCE and my_opening > 0 and card.counter_value > 0:
		score += 55.0 * w_tech

	if not card.statuses_to_apply.is_empty():
		var status_mult: float = 0.45 if opp.current_hp <= 2 else 1.0
		for eff: Dictionary in card.statuses_to_apply:
			var stacks: int = maxi(1, int(eff.get("stacks", 1)))
			score += float(stacks) * 6.5 * status_mult * w_tech

	if card.multi_limit > 0:
		if raw_total_dmg >= 1 or card.guard_break or card.create_opening > 0 or card.opportunity > 0:
			score += 8.0 * w_tech
		else:
			score -= 10.0

	if me.has_bide_mechanic:
		if card.type == ActionData.Type.DEFENCE and (card.block_value >= 1 or card.dodge_value > 0 or card.is_parry):
			if me.patient_bide_stacks < 1:
				score += 10.0 * w_def
		elif card.type == ActionData.Type.OFFENCE and me.patient_bide_stacks >= 1 and raw_total_dmg > 0:
			score += float(me.patient_bide_stacks) * 8.0

	if me.combo_sp_recovery_rate > 0 and hits >= 2 and card.type == ActionData.Type.OFFENCE:
		score += float(hits) * 4.0

	if card.charge_value > 0 and me.current_ki < me.max_ki:
		var gainable: int = mini(card.charge_value * hits, me.max_ki - me.current_ki)
		score += float(gainable) * 6.0 * w_tech
		if me.has_ascended_mechanic and me.current_ki + gainable >= me.max_ki:
			score += 9.0

	if card.discharge_target != ActionData.DischargeTarget.NONE and me.current_ki > 0:
		if me.current_ki >= 2:
			score += float(me.current_ki) * 7.5 * w_dmg
		elif me.has_ascended_mechanic:
			score -= 2.0
		else:
			score += float(me.current_ki) * 4.0

	if card.is_smoke and not me.shadow_clone_active:
		score += 11.0 * w_tech
	if card.is_ambush and me.shadow_clone_active:
		score += 14.0 * w_dmg

	var opp_active_trap: int = match_state.p2_active_trap if my_id == 1 else match_state.p1_active_trap
	var my_active_trap: int = match_state.p1_active_trap if my_id == 1 else match_state.p2_active_trap
	if card.trap_condition != ActionData.TrapCondition.NONE and opp_active_trap == ActionData.TrapCondition.NONE:
		score += 12.0 * w_tech
	if ActionData.card_triggers_trap(card, my_active_trap) and not (raw_total_dmg >= opp.current_hp and opp.current_hp > 0):
		score -= 45.0 if me.current_hp <= 1 else 18.0

	# 6. Survival instinct (only when hurt)
	if me.current_hp < panic_hp_threshold and me.current_hp < me.max_hp:
		score += (float(card.block_value) * 8.0 * w_def) + (float(card.heal_value * hits) * 15.0 * w_def) + (14.0 * w_def)

	# 7. Base stat & stamina cost trade-off (Repeat-aware)
	score += (exp_dmg * 8.0 * w_dmg) + (float(card.block_value) * 5.0 * w_def) + (float(card.heal_value * hits) * 6.0 * w_def)
	score += float(total_mom) * 3.5 * w_dmg
	if total_tiring > 0 and opp.current_sp > 0:
		score += float(total_tiring) * 5.0 * w_tech
	if card.create_opening > 0:
		var has_counter: bool = false
		for dc: ActionData in me.deck:
			if dc != null and dc.counter_value > 0 and dc.counter_value <= card.create_opening:
				has_counter = true
				break
		score += float(card.create_opening) * (6.0 if has_counter else 2.5) * w_tech

	if total_cost > 0:
		var my_sp_ratio: float = float(me.current_sp) / float(max(1, me.max_sp))
		var scarcity: float = 1.0 if my_sp_ratio > 0.35 else 1.5
		score -= float(total_cost) * (4.0 * w_cost * scarcity)

	# 8. Archetype-specific tactical adjustments
	var ctx: Dictionary = {
		"attacker_id": attacker_id,
		"hits": hits,
		"raw_total_dmg": raw_total_dmg,
		"exp_dmg": exp_dmg,
		"total_mom": total_mom,
		"total_tiring": total_tiring,
		"opp_last_cost": opp_last_cost,
		"my_opening": my_opening,
		"my_opp_stat": my_opp_stat,
		"opp_sp_ratio": opp_sp_ratio,
	}
	score += _score_archetype_bonus(card, me, opp, my_id, ctx)

	return score


## Override in subclasses for archetype-specific tactical bonuses.
func _score_archetype_bonus(_card: ActionData, _me: CharacterData, _opp: CharacterData, _my_id: int, _ctx: Dictionary) -> float:
	return 0.0

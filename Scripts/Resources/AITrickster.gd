extends AIBehavior
class_name AITrickster


func _init() -> void:
	w_dmg = 1.2
	w_def = 0.85
	w_tech = 1.35
	w_cost = 0.8
	panic_hp_threshold = 3
	sim_w_dmg = 17.0
	sim_w_def = 15.0
	sim_w_sp = 4.0
	sim_w_mom = 4.5
	sim_w_setup = 1.65
	sim_risk_aversion = 0.35


## Prioritizes openings, opportunity, counters, feints, statuses, and SP drain.
func _score_archetype_bonus(card: ActionData, _me: CharacterData, opp: CharacterData, my_id: int, ctx: Dictionary) -> float:
	var bonus: float = 0.0
	var attacker_id: int = int(ctx["attacker_id"])
	var raw_total_dmg: int = int(ctx["raw_total_dmg"])
	var exp_dmg: float = float(ctx["exp_dmg"])
	var total_tiring: int = int(ctx["total_tiring"])
	var opp_last_cost: int = int(ctx["opp_last_cost"])
	var my_opening: int = int(ctx["my_opening"])
	var my_opp_stat: int = int(ctx["my_opp_stat"])
	var opp_sp_ratio: float = float(ctx["opp_sp_ratio"])

	if my_opening > 0:
		if card.counter_value > 0:
			bonus += 12.0 * w_tech
		if raw_total_dmg > 0:
			bonus += exp_dmg * 6.0 * w_dmg
	elif card.create_opening > 0 and opp.current_hp > 3:
		bonus += float(card.create_opening) * 4.0 * w_tech

	if my_opp_stat > 0 and raw_total_dmg > 0:
		bonus += exp_dmg * 5.0 * w_dmg
	elif card.opportunity > 0 and opp.current_hp > 3:
		bonus += float(card.opportunity) * 5.0 * w_tech

	if card.feint:
		bonus += 22.0 * w_tech
	if card.guard_break:
		bonus += 26.0 * w_tech
	if total_tiring > 0 and opp.current_sp > 0:
		bonus += float(total_tiring) * 2.0 * w_tech
	if not card.statuses_to_apply.is_empty():
		bonus += 10.0 * w_tech

	if card.type == ActionData.Type.DEFENCE:
		if attacker_id != my_id and attacker_id != 0:
			if opp_last_cost >= 2 and card.dodge_value > 0:
				bonus += 22.0 * w_def
			if card.is_parry:
				bonus += 12.0 * w_tech
			if card.reversal:
				bonus += 14.0 * w_tech
	else:
		if raw_total_dmg == 0 and attacker_id == my_id:
			bonus -= 10.0
		if opp_last_cost >= 2 or opp_sp_ratio < 0.35:
			bonus += exp_dmg * 5.0 * w_dmg

	return bonus

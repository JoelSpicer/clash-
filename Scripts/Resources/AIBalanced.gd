extends AIBehavior
class_name AIBalanced


func _init() -> void:
	w_dmg = 1.15
	w_def = 1.0
	w_tech = 1.0
	w_cost = 0.8
	panic_hp_threshold = 4
	sim_w_dmg = 18.0
	sim_w_def = 16.0
	sim_w_sp = 3.5
	sim_w_mom = 5.0
	sim_w_setup = 1.0
	sim_risk_aversion = 0.35


## Balanced offense, defense, technical setup, and stamina economy adjustments.
func _score_archetype_bonus(card: ActionData, me: CharacterData, opp: CharacterData, _my_id: int, ctx: Dictionary) -> float:
	var bonus: float = 0.0
	var attacker_id: int = int(ctx["attacker_id"])
	var my_id: int = _my_id
	var hits: int = int(ctx["hits"])
	var raw_total_dmg: int = int(ctx["raw_total_dmg"])
	var exp_dmg: float = float(ctx["exp_dmg"])
	var opp_last_cost: int = int(ctx["opp_last_cost"])
	var opp_sp_ratio: float = float(ctx["opp_sp_ratio"])

	if card.type == ActionData.Type.OFFENCE:
		if opp_last_cost >= 2 or opp_sp_ratio < 0.35:
			bonus += exp_dmg * 5.0 * w_dmg
		if raw_total_dmg == 0 and attacker_id == my_id and card.opportunity == 0 and card.recover_value == 0:
			bonus -= 8.0
		if card.guard_break:
			bonus += 25.0 * w_tech
		if card.feint:
			bonus += 16.0 * w_tech
		if card.opportunity > 0:
			var my_sp_r: float = float(me.current_sp) / float(max(1, me.max_sp))
			bonus += float(card.opportunity) * (18.0 if my_sp_r <= 0.5 else 10.0) * w_tech
		if card.recover_value > 0 and me.current_sp < me.max_sp:
			var sp_deficit: float = float(me.max_sp - me.current_sp) / float(max(1, me.max_sp))
			bonus += float(card.recover_value * hits) * (14.0 * sp_deficit) * w_tech
	else:
		if attacker_id != my_id and attacker_id != 0:
			if card.is_parry:
				bonus += 18.0 * w_def
			if opp_last_cost >= 2:
				if card.dodge_value > 0:
					bonus += 22.0 * w_def
				if card.block_value >= 4:
					bonus += 16.0 * w_def
		if card.reversal and opp.current_hp <= 5:
			bonus += 16.0 * w_tech

	return bonus

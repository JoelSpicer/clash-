extends AIBehavior
class_name AIAggressive


func _init() -> void:
	w_dmg = 1.35
	w_def = 0.65
	w_tech = 0.9
	w_cost = 0.75
	panic_hp_threshold = 2
	sim_w_dmg = 22.0
	sim_w_def = 12.0
	sim_w_sp = 2.5
	sim_w_mom = 7.0
	sim_w_setup = 0.75
	sim_risk_aversion = 0.20


## Aggressive damage-first and momentum-pushing tactical adjustments.
func _score_archetype_bonus(card: ActionData, _me: CharacterData, _opp: CharacterData, my_id: int, ctx: Dictionary) -> float:
	var bonus: float = 0.0
	var attacker_id: int = int(ctx["attacker_id"])
	var raw_total_dmg: int = int(ctx["raw_total_dmg"])
	var exp_dmg: float = float(ctx["exp_dmg"])
	var total_mom: int = int(ctx["total_mom"])
	var opp_last_cost: int = int(ctx["opp_last_cost"])
	var opp_sp_ratio: float = float(ctx["opp_sp_ratio"])

	if card.type == ActionData.Type.OFFENCE:
		if opp_last_cost >= 2 or opp_sp_ratio < 0.35:
			bonus += exp_dmg * 4.5 * w_dmg
		if raw_total_dmg == 0 and attacker_id == my_id:
			bonus -= 10.0
		if raw_total_dmg >= 2:
			bonus += 14.0 * w_dmg
		if card.guard_break:
			bonus += 28.0 * w_tech
		if card.feint:
			bonus += 18.0 * w_tech
		bonus += float(total_mom) * 1.5 * w_dmg
	else:
		if attacker_id != my_id and attacker_id != 0:
			if card.is_parry:
				bonus += 14.0 * w_def
			if opp_last_cost >= 2:
				if card.dodge_value > 0:
					bonus += 20.0 * w_def
				if card.block_value >= 4:
					bonus += 15.0 * w_def

	return bonus

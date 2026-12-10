extends AIBehavior
class_name AIDefensive


func _init() -> void:
	w_dmg = 1.0
	w_def = 1.25
	w_tech = 1.0
	w_cost = 0.85
	panic_hp_threshold = 5
	sim_w_dmg = 15.0
	sim_w_def = 22.0
	sim_w_sp = 4.5
	sim_w_mom = 4.0
	sim_w_setup = 1.0
	sim_risk_aversion = 0.55


## Defensive mitigation, parries/counters, recovery, and decisive punish windows.
func _score_archetype_bonus(card: ActionData, me: CharacterData, _opp: CharacterData, my_id: int, ctx: Dictionary) -> float:
	var bonus: float = 0.0
	var attacker_id: int = int(ctx["attacker_id"])
	var hits: int = int(ctx["hits"])
	var raw_total_dmg: int = int(ctx["raw_total_dmg"])
	var exp_dmg: float = float(ctx["exp_dmg"])
	var opp_last_cost: int = int(ctx["opp_last_cost"])
	var my_opening: int = int(ctx["my_opening"])
	var opp_sp_ratio: float = float(ctx["opp_sp_ratio"])

	if me.current_sp == 0 and card.type == ActionData.Type.DEFENCE and card.damage == 0:
		bonus += 5.0 * float(hits)

	if card.type == ActionData.Type.DEFENCE:
		if attacker_id != my_id and attacker_id != 0:
			bonus += 8.0 * w_def
			if card.is_parry:
				bonus += 14.0 * w_def
			if opp_last_cost >= 2:
				if card.dodge_value > 0:
					bonus += 20.0 * w_def
				if card.block_value >= 4:
					bonus += 16.0 * w_def
			elif opp_last_cost <= 1 and card.block_value > 0 and card.cost <= 1:
				bonus += 8.0 * w_def
		if card.reversal:
			bonus += 12.0 * w_tech
		if card.retaliate:
			bonus += 22.0 * w_def
		if card.heal_value > 0 and me.current_hp < me.max_hp:
			bonus += float(card.heal_value * hits) * 8.0 * w_def
		if me.has_bide_mechanic and (card.block_value > 0 or card.dodge_value > 0 or card.is_parry):
			bonus += 6.0 * w_def
	else:
		if attacker_id == my_id and raw_total_dmg == 0:
			bonus -= 8.0
		if my_opening > 0 and card.counter_value > 0:
			bonus += 10.0 * w_tech
		if opp_last_cost >= 2 or opp_sp_ratio < 0.35:
			bonus += exp_dmg * 5.5 * w_dmg
		if card.guard_break:
			bonus += 26.0 * w_tech

	return bonus

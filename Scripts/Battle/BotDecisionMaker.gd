class_name BotDecisionMaker
extends RefCounted

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")
const CombatEngineScript = preload("res://Scripts/Battle/CombatEngine.gd")


## Returns a concise, player-facing summary of what an AI difficulty tier can do.
static func get_difficulty_description(diff: GameManager.Difficulty) -> String:
	match diff:
		GameManager.Difficulty.VERY_EASY:
			return "Very Easy: Basic card play with wide variety; may miss lethal openings and never simulates clashes."
		GameManager.Difficulty.EASY:
			return "Easy: Follows its AI personality and basic SP economy with relaxed randomness."
		GameManager.Difficulty.MEDIUM:
			return "Medium: Uses full personality, class passives, and wall safety; Boss Phase II steps up to Hard."
		GameManager.Difficulty.HARD:
			return "Hard: Punishes 0-SP openings, uses 1-clash CombatEngine lookahead, and tracks recent habits."
		GameManager.Difficulty.VERY_HARD:
			return "Very Hard: Full habit-weighted CombatEngine lookahead, setup valuation, and ruthless tactical play."
	return ""


## Evaluates all legal actions (Technical custom-technique variants and Heavy Rage variants) for
## [param character] and returns `{ "card": ActionData, "extra": Dictionary }`.
## When [param feint_mode] is true, enforces combined `base_feint_cost + card.cost` affordability
## and returns `{ "card": null, "extra": {} }` (SKIP FEINT) instead of `Struggle`.
static func choose_action(
	character: CharacterData,
	opponent: CharacterData,
	my_id: int,
	type_filter: Variant,
	must_be_opener: bool,
	max_cost: int,
	my_opening: int,
	allow_super: bool,
	my_opportunity: int,
	feint_mode: bool = false,
	base_feint_cost: int = 0
) -> Dictionary:
	var constraints: Dictionary = {
		"filter": type_filter,
		"needs_opener": must_be_opener,
		"max_cost": max_cost,
		"opening_stat": my_opening,
		"can_use_super": allow_super,
		"opportunity_stat": my_opportunity,
		"forbid_multi": (GameManager.state.p1_from_multi if my_id == 1 else GameManager.state.p2_from_multi),
	}

	var candidates: Array[Dictionary] = []
	var has_counter_in_deck: bool = false

	for card: ActionData in character.deck:
		if card != null and card.counter_value > 0:
			has_counter_in_deck = true
		var base_eval: Dictionary = CombatRulesScript.evaluate_card_legality(
			character, card, constraints, false, 0, feint_mode, base_feint_cost
		)
		var base_valid: bool = bool(base_eval["valid"])
		if base_valid:
			candidates.append({ "card": card, "sim": card, "extra": {} })

			if not feint_mode and character.has_technique_dropdown and (card.cost + 1) <= max_cost:
				var tech_first_cost: int = maxi(0, (card.cost + 1) - my_opportunity)
				if character.current_sp >= tech_first_cost + 1:
					if opponent.current_sp > 0:
						candidates.append({
							"card": card,
							"sim": CombatRulesScript.apply_technique(card, 2),
							"extra": { "technique": 2 }
						})
					if card.type == ActionData.Type.OFFENCE:
						candidates.append({
							"card": card,
							"sim": CombatRulesScript.apply_technique(card, 3),
							"extra": { "technique": 3 }
						})

		elif not feint_mode and str(base_eval["reason"]) == "needs_opener" and character.has_technique_dropdown:
			var opener_eval: Dictionary = CombatRulesScript.evaluate_card_legality(
				character, card, constraints, false, 1, false, 0
			)
			if bool(opener_eval["valid"]):
				candidates.append({
					"card": card,
					"sim": CombatRulesScript.apply_technique(card, 1),
					"extra": { "technique": 1 }
				})

		# Heavy Rage candidate generation (never self-lethal)
		if not feint_mode and character.can_pay_with_hp and card != null:
			var try_rage: bool = not base_valid
			if base_valid and card.repeat_count > 1:
				var normal_hits: int = GameManager.get_effective_repeat_count(character, card, my_opportunity, false, false)
				var rage_hits: int = GameManager.get_effective_repeat_count(character, card, my_opportunity, false, true)
				if rage_hits > normal_hits:
					try_rage = true
			if try_rage:
				var rage_eval: Dictionary = CombatRulesScript.evaluate_card_legality(
					character, card, constraints, true, 0, false, 0
				)
				var rage_hp_cost: int = int(rage_eval.get("effective_cost", maxi(0, card.cost - my_opportunity)))
				if bool(rage_eval["valid"]) and rage_hp_cost > 0 and character.current_hp > rage_hp_cost:
					candidates.append({
						"card": card,
						"sim": card,
						"extra": { "rage": true },
						"rage_hp_cost": rage_hp_cost,
					})

	if not feint_mode and character.current_sp == 0 and not candidates.is_empty():
		var only_noop_offence: bool = true
		for cand: Dictionary in candidates:
			if not _is_noop_offence(cand["sim"] as ActionData):
				only_noop_offence = false
				break
		if only_noop_offence:
			var req_type: ActionData.Type = type_filter as ActionData.Type if type_filter != null else ActionData.Type.OFFENCE
			return { "card": GameManager.get_struggle_action(req_type), "extra": {} }

	if candidates.is_empty():
		if feint_mode:
			return { "card": null, "extra": {} }
		var required_type: ActionData.Type = type_filter as ActionData.Type if type_filter != null else ActionData.Type.OFFENCE
		return { "card": GameManager.get_struggle_action(required_type), "extra": {} }

	if candidates.size() == 1:
		return { "card": candidates[0]["card"], "extra": candidates[0]["extra"] }

	var brain: AIBehavior = character.ai_profile
	if brain == null:
		brain = ClassFactory.pick_random_ai_profile()
		if brain == null:
			brain = preload("res://Scripts/Resources/AIBalanced.gd").new()
		character.ai_profile = brain

	var raw_diff: GameManager.Difficulty = GameManager.ai_difficulty
	var is_boss_phase2: bool = (_is_boss_character(character) and character.current_hp > 0 and character.current_hp * 2 <= character.max_hp)
	var effective_diff: GameManager.Difficulty = raw_diff
	if is_boss_phase2:
		if raw_diff == GameManager.Difficulty.MEDIUM:
			effective_diff = GameManager.Difficulty.HARD
		elif raw_diff == GameManager.Difficulty.HARD:
			effective_diff = GameManager.Difficulty.VERY_HARD

	var is_very_easy: bool = (effective_diff == GameManager.Difficulty.VERY_EASY)
	var is_easy: bool = (effective_diff == GameManager.Difficulty.EASY)
	var is_hard: bool = (effective_diff == GameManager.Difficulty.HARD)
	var is_very_hard: bool = (effective_diff == GameManager.Difficulty.VERY_HARD)

	var attacker_id: int = GameManager.get_attacker()
	var cur_mom: int = GameManager.state.momentum
	var own_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if my_id == 1 else 1
	var opp_wall: int = 1 if my_id == 1 else GameManager.TOTAL_MOMENTUM_SLOTS
	var self_pinned: bool = (cur_mom > 0 and ((my_id == 1 and cur_mom >= own_wall) or (my_id == 2 and cur_mom <= own_wall)))
	var opp_near_wall: bool = (cur_mom > 0 and abs(cur_mom - opp_wall) <= 2)
	var opp_super_ready: bool = _is_opponent_super_ready(my_id, opponent)

	# Never enable simulation lookahead on VERY_EASY or EASY (even for Boss Phase II)
	var use_sim: bool = (is_hard or is_very_hard) and not feint_mode and GameManager.p1_data != null and GameManager.p2_data != null
	var use_habits: bool = is_hard or is_very_hard or (brain is AIAdaptive)
	var base_snap: CombatSnapshotScript = null
	var opp_responses: Array[ActionData] = []
	var has_discharge_in_deck: bool = false
	for dc: ActionData in character.deck:
		if dc != null and dc.discharge_target != ActionData.DischargeTarget.NONE:
			has_discharge_in_deck = true
			break
	var sim_weight: float = 0.85 if is_very_hard else 0.50
	if use_sim:
		base_snap = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
		opp_responses = _collect_opp_sim_responses(opponent, 3 - my_id, use_habits)

	var scored: Array[Dictionary] = []
	var skip_lethal_on_very_easy: bool = (is_very_easy and randf() < 0.35)

	for cand: Dictionary in candidates:
		var sim_card: ActionData = cand["sim"] as ActionData
		var extra: Dictionary = cand["extra"] as Dictionary
		var is_rage: bool = bool(extra.get("rage", false))
		var score: float = brain.score_action(sim_card, character, opponent, my_id)

		# Avoid voluntarily spamming pure no-op stances (e.g. Lead In) when real actions are available
		if _is_noop_offence(sim_card):
			score -= 35.0

		# Rage adjustments: account for extra Repeat hits and HP self-damage penalty
		if is_rage:
			var normal_hits: int = brain._get_effective_hits_with_rage(sim_card, character, my_id, false)
			var rage_hits: int = brain._get_effective_hits_with_rage(sim_card, character, my_id, true)
			var rage_dmg: int = sim_card.damage * rage_hits
			var base_dmg: int = sim_card.damage * normal_hits
			var rage_lethal: bool = (rage_dmg >= opponent.current_hp and opponent.current_hp > 0)
			var base_lethal: bool = (base_dmg >= opponent.current_hp and opponent.current_hp > 0)
			if rage_lethal and not base_lethal:
				score += brain.kill_shot_bonus
			elif rage_hits > normal_hits:
				score += float(rage_dmg - base_dmg) * 8.0 * brain.w_dmg
			if not rage_lethal:
				var hp_cost: int = int(cand.get("rage_hp_cost", sim_card.cost))
				var hp_penalty_rate: float = 32.0 if character.current_hp <= 3 else 18.0
				score -= float(hp_cost) * hp_penalty_rate

		if skip_lethal_on_very_easy and score >= brain.kill_shot_bonus * 0.5:
			score -= brain.kill_shot_bonus

		if is_hard or is_very_hard:
			if sim_card.type == ActionData.Type.OFFENCE:
				if opponent.current_sp == 0 and sim_card.damage >= 2:
					score += 20.0
				if sim_card.guard_break and opponent.current_sp <= 1:
					score += 22.0
				if sim_card.damage == 0 and sim_card.create_opening == 0 and attacker_id == my_id:
					score -= 12.0
			else:
				if attacker_id != my_id and attacker_id != 0:
					if sim_card.is_parry and opponent.current_sp >= 1:
						score += 16.0
					if sim_card.reversal:
						score += 4.0
					if sim_card.block_value >= 3:
						score += 10.0
					elif sim_card.block_value >= 1 and sim_card.recover_value >= 1 and character.current_sp <= 2:
						score += 6.0

		if is_very_hard:
			score += _score_very_hard_tactics(
				sim_card, character, opponent, my_id, attacker_id,
				self_pinned, opp_near_wall, opp_super_ready, my_opening
			)

		if is_boss_phase2 and not is_very_easy and not is_easy:
			if sim_card.is_super:
				score += 28.0
			elif sim_card.type == ActionData.Type.OFFENCE and (sim_card.guard_break or sim_card.damage >= 3):
				score += 14.0
			elif sim_card.is_parry or sim_card.counter_value > 0:
				score += 12.0

		if use_sim and base_snap != null and not opp_responses.is_empty():
			score += sim_weight * _score_sim_lookahead(
				sim_card, my_id, base_snap, opp_responses, brain, is_rage, use_habits, has_counter_in_deck, has_discharge_in_deck
			)

		scored.append({ "card": cand["card"], "extra": extra, "score": score })

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))

	match effective_diff:
		GameManager.Difficulty.VERY_EASY:
			return _pick_softmax(scored, 5, 38.0)
		GameManager.Difficulty.EASY:
			return _pick_softmax(scored, 4, 24.0)
		GameManager.Difficulty.MEDIUM:
			return _pick_softmax(scored, 3, 12.0)
		GameManager.Difficulty.HARD:
			return _pick_softmax(scored, 2, 4.0)
		GameManager.Difficulty.VERY_HARD:
			if scored.size() >= 2 and absf(float(scored[0]["score"]) - float(scored[1]["score"])) <= 1.5:
				return _pick_softmax(scored, 2, 1.5)
			return { "card": scored[0]["card"], "extra": scored[0]["extra"] }

	return { "card": scored[0]["card"], "extra": scored[0]["extra"] }


static func _pick_softmax(scored: Array[Dictionary], top_k: int, temperature: float) -> Dictionary:
	var n: int = mini(top_k, scored.size())
	if n <= 1 or temperature <= 0.01:
		return { "card": scored[0]["card"], "extra": scored[0]["extra"] }
	var max_s: float = float(scored[0]["score"])
	var weights: Array[float] = []
	var total_w: float = 0.0
	for i: int in range(n):
		var delta: float = clampf((float(scored[i]["score"]) - max_s) / temperature, -20.0, 0.0)
		var w: float = exp(delta)
		weights.append(w)
		total_w += w
	if total_w <= 0.0:
		return { "card": scored[0]["card"], "extra": scored[0]["extra"] }
	var roll: float = randf() * total_w
	var acc: float = 0.0
	for i: int in range(n):
		acc += weights[i]
		if roll <= acc:
			return { "card": scored[i]["card"], "extra": scored[i]["extra"] }
	return { "card": scored[0]["card"], "extra": scored[0]["extra"] }


static func _is_boss_character(c: CharacterData) -> bool:
	if c == null:
		return false
	for eq: EquipmentData in c.equipment:
		if eq is BossModifierData:
			return true
	return false


static func _is_opponent_super_ready(my_id: int, opponent: CharacterData) -> bool:
	if opponent == null:
		return false
	var opp_id: int = 2 if my_id == 1 else 1
	var opp_c: Dictionary = CombatRulesScript.get_player_constraints(opp_id)
	if not bool(opp_c.get("can_use_super", false)):
		return false
	var opp_has_super: bool = false
	var min_super_cost: int = 99
	for c: ActionData in opponent.deck:
		if c != null and c.is_super:
			opp_has_super = true
			min_super_cost = mini(min_super_cost, c.cost)
	return opp_has_super and opponent.current_sp >= min_super_cost


static func _score_very_hard_tactics(
	card: ActionData,
	me: CharacterData,
	opp: CharacterData,
	my_id: int,
	attacker_id: int,
	self_pinned: bool,
	opp_near_wall: bool,
	opp_super_ready: bool,
	my_opening: int
) -> float:
	var bonus: float = 0.0
	var bide_stacks: int = opp.patient_bide_stacks if opp != null else 0

	if card.type == ActionData.Type.OFFENCE:
		# Punish 0-SP opponent with heavy damage or Guard Break
		if opp.current_sp == 0:
			if card.damage >= 3:
				bonus += 26.0
			elif card.is_opener and card.damage >= 2:
				bonus += 18.0
			if card.tiring > 0:
				bonus -= 10.0
			if card.feint:
				bonus -= 14.0

		# Exploit Wall Danger when opponent is near their wall
		if opp_near_wall and card.momentum_gain > 0:
			bonus += float(card.momentum_gain) * 12.0

		# Respect Patient Bide: avoid feeding clean 0-dmg defences; value Guard Break / high damage
		if bide_stacks > 0:
			if card.guard_break:
				bonus += 20.0 * float(bide_stacks)
			elif card.damage == 0:
				bonus -= 18.0

		# Capitalize on Opening with Counter cards
		if my_opening > 0 and card.counter_value > 0:
			bonus += 22.0

		# Respect Opponent Super threat: prefer high-damage interrupt / lethal / low-cost pressure
		if opp_super_ready and card.damage >= opp.current_hp:
			bonus += 45.0

		# Ascendant / Ki awareness on offence
		if me.has_ascended_mechanic and me.current_ki < me.max_ki and card.charge_value > 0 and not opp_super_ready:
			bonus += 16.0 if (me.current_ki + card.charge_value >= me.max_ki) else 10.0
		if me.is_ascended() and card.discharge_target == ActionData.DischargeTarget.NONE and card.damage > 0:
			bonus += 8.0
		if opp != null and opp.current_ki >= 2 and (card.guard_break or card.damage >= 3):
			bonus += 10.0
	else:
		# Defending against an active attacker
		if attacker_id != my_id and attacker_id != 0:
			# Never self-crush on own wall!
			if self_pinned and card.fall_back_value > 0:
				bonus -= 65.0

			# Respect Super-ready opponent: Dodge / Parry / high Block are huge
			if opp_super_ready:
				if card.dodge_value > 0:
					bonus += 38.0
				if card.is_parry:
					bonus += 26.0
				if card.block_value >= 3:
					bonus += 20.0

			# Respect Patient Bide stacks when defending
			if bide_stacks > 0:
				if card.dodge_value > 0 or card.is_parry:
					bonus += 16.0 * float(bide_stacks)
				elif card.block_value >= 2 + bide_stacks:
					bonus += 14.0

			# High SP opponent threat: hold Parry or strong Block
			if opp.current_sp >= 3:
				if card.is_parry:
					bonus += 14.0
				if card.block_value >= 3:
					bonus += 10.0

			# Own Patient Bide awareness: prioritize clean defence to stack Bide!
			if me.has_bide_mechanic and me.patient_bide_stacks < 1:
				if card.block_value >= 2 or card.dodge_value > 0 or card.is_parry:
					bonus += 14.0

			# Ascendant / Ki awareness on defence
			if me.has_ascended_mechanic and me.current_ki < me.max_ki and card.charge_value > 0 and not opp_super_ready:
				bonus += 16.0 if (me.current_ki + card.charge_value >= me.max_ki) else 10.0
			if opp != null and opp.current_ki >= 2:
				if card.dodge_value > 0 or card.is_parry or card.block_value >= 3:
					bonus += 12.0

	return bonus


static func _collect_opp_sim_responses(opponent: CharacterData, opp_id: int, use_habits: bool) -> Array[ActionData]:
	var max_n: int = 3 if GameManager.is_fast_simulating else 5
	var out: Array[ActionData] = []
	if opponent == null:
		return out
	var opp_constraints: Dictionary = CombatRulesScript.get_player_constraints(opp_id)
	var legal: Array[ActionData] = []
	for c: ActionData in opponent.deck:
		if c == null:
			continue
		var ev: Dictionary = CombatRulesScript.evaluate_card_legality(opponent, c, opp_constraints, false, 0, false, 0)
		if bool(ev.get("valid", false)):
			legal.append(c)
	if legal.is_empty():
		var req_t: ActionData.Type = opp_constraints.get("filter", ActionData.Type.DEFENCE) as ActionData.Type
		out.append(GameManager.get_struggle_action(req_t))
		return out
	var opp_opp_stat: int = int(opp_constraints.get("opportunity_stat", 0))
	legal.sort_custom(func(a: ActionData, b: ActionData) -> bool:
		var wa: float = AIAdaptive.get_card_habit_weight(opp_id, a) if use_habits else 1.0
		var wb: float = AIAdaptive.get_card_habit_weight(opp_id, b) if use_habits else 1.0
		var opp_ki: int = opponent.current_ki if opponent != null else 0
		var da: int = (a.damage + (opp_ki if a.discharge_target == ActionData.DischargeTarget.DAMAGE else 0))
		var db: int = (b.damage + (opp_ki if b.discharge_target == ActionData.DischargeTarget.DAMAGE else 0))
		var ha: int = maxi(1, GameManager.get_effective_repeat_count(opponent, a, opp_opp_stat, false, false)) + (opp_ki if a.discharge_target == ActionData.DischargeTarget.REPEAT else 0)
		var hb: int = maxi(1, GameManager.get_effective_repeat_count(opponent, b, opp_opp_stat, false, false)) + (opp_ki if b.discharge_target == ActionData.DischargeTarget.REPEAT else 0)
		var blka: int = a.block_value + (opp_ki if a.discharge_target == ActionData.DischargeTarget.BLOCK else 0)
		var blkb: int = b.block_value + (opp_ki if b.discharge_target == ActionData.DischargeTarget.BLOCK else 0)
		var ddga: int = a.dodge_value + (opp_ki if a.discharge_target == ActionData.DischargeTarget.DODGE else 0)
		var ddgb: int = b.dodge_value + (opp_ki if b.discharge_target == ActionData.DischargeTarget.DODGE else 0)
		var sa: float = float(da * ha * 4 + blka * 2 + ddga * 2 + (6 if a.guard_break else 0) + (6 if a.is_parry else 0) + (10 if a.is_super else 0)) * wa
		var sb: float = float(db * hb * 4 + blkb * 2 + ddgb * 2 + (6 if b.guard_break else 0) + (6 if b.is_parry else 0) + (10 if b.is_super else 0)) * wb
		return sa > sb
	)
	for i: int in range(mini(max_n, legal.size())):
		out.append(legal[i])
	return out


static func _count_status_stacks(statuses: Variant) -> int:
	if not (statuses is Dictionary):
		return 0
	var total: int = 0
	for val: Variant in (statuses as Dictionary).values():
		total += maxi(0, int(val))
	return total


static func _score_sim_lookahead(
	sim_card: ActionData,
	my_id: int,
	base_snap: CombatSnapshotScript,
	opp_responses: Array[ActionData],
	brain: AIBehavior,
	rage_active: bool,
	use_habits: bool,
	has_counter_in_deck: bool,
	has_discharge_in_deck: bool = false
) -> float:
	if opp_responses.is_empty():
		return 0.0
	var opp_id: int = 3 - my_id
	var pre_me: Dictionary = base_snap.p1 if my_id == 1 else base_snap.p2
	var pre_opp: Dictionary = base_snap.p2 if my_id == 1 else base_snap.p1
	var pre_my_hp: int = int(pre_me.get("current_hp", 0))
	var pre_opp_hp: int = int(pre_opp.get("current_hp", 0))
	var pre_my_sp: int = int(pre_me.get("current_sp", 0))
	var pre_my_bide: int = int(pre_me.get("patient_bide_stacks", 0))
	var my_has_bide: bool = bool(pre_me.get("has_bide_mechanic", false))
	var pre_my_ki: int = int(pre_me.get("current_ki", 0))
	var my_max_ki: int = int(pre_me.get("max_ki", CharacterData.MAX_KI))
	var my_has_asc: bool = bool(pre_me.get("has_ascended_mechanic", false))
	var pre_opp_ki: int = int(pre_opp.get("current_ki", 0))
	var opp_has_asc: bool = bool(pre_opp.get("has_ascended_mechanic", false))
	var pre_my_clone: bool = bool(pre_me.get("shadow_clone_active", false))
	var pre_my_statuses: int = _count_status_stacks(pre_me.get("statuses", {}))
	var pre_opp_statuses: int = _count_status_stacks(pre_opp.get("statuses", {}))
	var pre_opening: int = base_snap.match_state.p1_opening_stat if my_id == 1 else base_snap.match_state.p2_opening_stat
	var pre_opp_stat: int = base_snap.match_state.p1_opportunity_stat if my_id == 1 else base_snap.match_state.p2_opportunity_stat
	var pre_mom: int = base_snap.match_state.momentum
	var total_slots: int = int(base_snap.rules.get("total_momentum_slots", 8))
	var opp_wall: int = 1 if my_id == 1 else total_slots
	var pre_dist: int = absi(pre_mom - opp_wall) if pre_mom > 0 else total_slots

	var weighted_sum: float = 0.0
	var total_weight: float = 0.0
	var worst_score: float = 999999.0

	for opp_card: ActionData in opp_responses:
		var w: float = AIAdaptive.get_card_habit_weight(opp_id, opp_card) if use_habits else 1.0
		var p1_in: Dictionary = { "card": sim_card if my_id == 1 else opp_card, "rage": rage_active if my_id == 1 else false }
		var p2_in: Dictionary = { "card": opp_card if my_id == 1 else sim_card, "rage": rage_active if my_id == 2 else false }
		var res: Dictionary = CombatEngineScript.resolve_clash(base_snap, p1_in, p2_in)
		var ns: CombatSnapshotScript = res["snapshot"] as CombatSnapshotScript
		var post_me: Dictionary = ns.p1 if my_id == 1 else ns.p2
		var post_opp: Dictionary = ns.p2 if my_id == 1 else ns.p1
		var post_my_hp: int = int(post_me.get("current_hp", 0))
		var post_opp_hp: int = int(post_opp.get("current_hp", 0))
		var post_my_sp: int = int(post_me.get("current_sp", 0))
		var post_my_bide: int = int(post_me.get("patient_bide_stacks", 0))
		var post_my_statuses: int = _count_status_stacks(post_me.get("statuses", {}))
		var post_opp_statuses: int = _count_status_stacks(post_opp.get("statuses", {}))
		var post_opening: int = ns.match_state.p1_opening_stat if my_id == 1 else ns.match_state.p2_opening_stat
		var post_opp_stat: int = ns.match_state.p1_opportunity_stat if my_id == 1 else ns.match_state.p2_opportunity_stat
		var my_locked_after: ActionData = ns.match_state.p1_locked_card if my_id == 1 else ns.match_state.p2_locked_card
		var post_mom: int = ns.match_state.momentum
		var post_dist: int = absi(post_mom - opp_wall) if post_mom > 0 else total_slots

		var sc: float = 0.0
		if post_opp_hp <= 0:
			sc += 120.0
		if post_my_hp <= 0:
			sc -= 140.0
		sc += brain.sim_w_dmg * float(pre_opp_hp - post_opp_hp)
		sc -= brain.sim_w_def * float(pre_my_hp - post_my_hp)
		sc += brain.sim_w_sp * float(post_my_sp - pre_my_sp)
		sc += brain.sim_w_mom * float(pre_dist - post_dist)

		# Pseudo-2-ply setup state deltas
		var opening_delta: int = post_opening - pre_opening
		if opening_delta > 0:
			var open_w: float = (16.0 if (has_counter_in_deck and post_opening >= 2) else (10.0 if has_counter_in_deck else 2.5))
			sc += open_w * brain.sim_w_setup * float(opening_delta)
		var opp_stat_delta: int = post_opp_stat - pre_opp_stat
		if opp_stat_delta > 0:
			sc += 6.5 * brain.sim_w_setup * float(opp_stat_delta)
		if my_has_bide and post_my_bide > pre_my_bide:
			sc += 11.0 * brain.sim_w_setup * float(post_my_bide - pre_my_bide)
		var post_my_ki: int = int(post_me.get("current_ki", 0))
		var post_opp_ki: int = int(post_opp.get("current_ki", 0))
		var ki_delta: int = post_my_ki - pre_my_ki
		if ki_delta > 0:
			sc += (7.5 + (2.5 if has_discharge_in_deck else 0.0)) * brain.sim_w_setup * float(ki_delta)
			if my_has_asc and pre_my_ki < my_max_ki and post_my_ki >= my_max_ki:
				sc += 10.0 * brain.sim_w_setup
		elif ki_delta < 0:
			sc -= 4.0 * brain.sim_w_setup * float(-ki_delta)
			if my_has_asc and pre_my_ki >= my_max_ki and post_my_ki < my_max_ki:
				sc -= 7.0 * brain.sim_w_setup
		if post_opp_ki > pre_opp_ki:
			sc -= (4.0 if opp_has_asc else 2.5) * float(post_opp_ki - pre_opp_ki)
		var post_my_clone: bool = bool(post_me.get("shadow_clone_active", false))
		if post_my_clone and not pre_my_clone:
			sc += 9.5 * brain.sim_w_setup
		var opp_status_delta: int = post_opp_statuses - pre_opp_statuses
		if opp_status_delta > 0:
			sc += 5.5 * brain.sim_w_setup * float(opp_status_delta)
		var my_status_delta: int = post_my_statuses - pre_my_statuses
		if my_status_delta > 0:
			sc -= 5.0 * brain.sim_w_setup * float(my_status_delta)
		if my_locked_after != null and my_locked_after.damage == 0 and my_locked_after.type == ActionData.Type.OFFENCE:
			sc -= 12.0

		for ev: Dictionary in (res.get("events", []) as Array):
			if str(ev.get("type", "")) == "wall_crush":
				var wc_target: int = int(ev.get("target_id", 0))
				if wc_target == my_id:
					sc -= 35.0
				else:
					sc += 25.0

		weighted_sum += sc * w
		total_weight += w
		worst_score = minf(worst_score, sc)

	var avg_score: float = weighted_sum / maxf(0.001, total_weight)
	var risk: float = clampf(brain.sim_risk_aversion, 0.0, 0.9)
	return (1.0 - risk) * avg_score + risk * worst_score


static func _is_noop_offence(card: ActionData) -> bool:
	return (
		card != null
		and card.type == ActionData.Type.OFFENCE
		and card.damage == 0 and card.momentum_gain == 0
		and card.recover_value == 0 and card.heal_value == 0
		and card.tiring == 0 and card.create_opening == 0
		and card.opportunity == 0 and card.block_value == 0
		and card.dodge_value == 0 and card.charge_value == 0 and not card.feint
		and card.multi_limit == 0 and card.statuses_to_apply.is_empty()
	)

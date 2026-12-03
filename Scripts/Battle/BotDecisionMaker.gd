class_name BotDecisionMaker
extends RefCounted

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")

## Evaluates all legal actions (and Technical custom-technique variants) for [param character]
## and returns `{ "card": ActionData, "extra": Dictionary }` based on difficulty and AI profile.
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

	for card: ActionData in character.deck:
		var base_eval: Dictionary = CombatRulesScript.evaluate_card_legality(
			character, card, constraints, false, 0, feint_mode, base_feint_cost
		)
		if bool(base_eval["valid"]):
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

	if GameManager.ai_difficulty == GameManager.Difficulty.EASY and randf() < 0.80:
		var pick: Dictionary = candidates.pick_random()
		return { "card": pick["card"], "extra": pick["extra"] }

	var is_very_easy: bool = (GameManager.ai_difficulty == GameManager.Difficulty.VERY_EASY)
	var is_hard: bool = (GameManager.ai_difficulty == GameManager.Difficulty.HARD)
	var is_very_hard: bool = (GameManager.ai_difficulty == GameManager.Difficulty.VERY_HARD)
	var noise_range: float = 2.0
	match GameManager.ai_difficulty:
		GameManager.Difficulty.VERY_EASY: noise_range = 8.0
		GameManager.Difficulty.EASY: noise_range = 80.0
		GameManager.Difficulty.MEDIUM: noise_range = 45.0
		GameManager.Difficulty.HARD: noise_range = 2.0
		GameManager.Difficulty.VERY_HARD: noise_range = 0.0

	var attacker_id: int = GameManager.get_attacker()
	var is_boss_phase2: bool = (_is_boss_character(character) and character.current_hp > 0 and character.current_hp * 2 <= character.max_hp)
	var cur_mom: int = GameManager.state.momentum
	var own_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if my_id == 1 else 1
	var opp_wall: int = 1 if my_id == 1 else GameManager.TOTAL_MOMENTUM_SLOTS
	var self_pinned: bool = (cur_mom > 0 and ((my_id == 1 and cur_mom >= own_wall) or (my_id == 2 and cur_mom <= own_wall)))
	var opp_near_wall: bool = (cur_mom > 0 and abs(cur_mom - opp_wall) <= 2)
	var opp_super_ready: bool = _is_opponent_super_ready(my_id, opponent, cur_mom, opp_wall)
	var scored: Array[Dictionary] = []

	for cand: Dictionary in candidates:
		var sim_card: ActionData = cand["sim"] as ActionData
		var score: float = brain.score_action(sim_card, character, opponent, my_id)
		# Avoid voluntarily spamming pure no-op stances (e.g. Unassailable Stance) when real actions are available
		if _is_noop_offence(sim_card):
			score -= 35.0
		if GameManager.ai_difficulty == GameManager.Difficulty.EASY and score >= brain.kill_shot_bonus * 0.5:
			score -= brain.kill_shot_bonus
		if is_hard or is_very_hard:
			if sim_card.type == ActionData.Type.OFFENCE:
				if opponent.current_sp == 0 and sim_card.damage >= 2:
					score += 20.0
				if sim_card.guard_break and opponent.current_sp <= 1:
					score += 22.0
				if sim_card.damage == 0 and attacker_id == my_id:
					score -= 12.0
			else:
				if attacker_id != my_id and attacker_id != 0:
					if sim_card.is_parry and opponent.current_sp >= 1:
						score += 16.0
					if sim_card.reversal:
						score += 12.0
					if sim_card.block_value >= 1 and sim_card.cost == 0:
						score += 10.0

		if is_very_hard:
			score += _score_very_hard_tactics(
				sim_card, character, opponent, my_id, attacker_id,
				self_pinned, opp_near_wall, opp_super_ready, my_opening
			)

		if is_boss_phase2:
			if sim_card.is_super:
				score += 28.0
			elif sim_card.type == ActionData.Type.OFFENCE and (sim_card.guard_break or sim_card.damage >= 3):
				score += 14.0
			elif sim_card.is_parry or sim_card.counter_value > 0:
				score += 12.0

		if noise_range > 0.0:
			score += randf_range(-noise_range, noise_range)
		scored.append({ "card": cand["card"], "extra": cand["extra"], "score": score })

	if is_very_easy:
		scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) < float(b["score"]))
		return { "card": scored[0]["card"], "extra": scored[0]["extra"] }

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	if GameManager.ai_difficulty == GameManager.Difficulty.MEDIUM and scored.size() > 1 and randf() < 0.40:
		var sub_idx: int = mini(scored.size() - 1, randi_range(1, 2))
		return { "card": scored[sub_idx]["card"], "extra": scored[sub_idx]["extra"] }

	return { "card": scored[0]["card"], "extra": scored[0]["extra"] }


static func _is_boss_character(c: CharacterData) -> bool:
	if c == null:
		return false
	for eq: EquipmentData in c.equipment:
		if eq is BossModifierData:
			return true
	return false


static func _is_opponent_super_ready(my_id: int, opponent: CharacterData, cur_mom: int, opp_wall: int) -> bool:
	if opponent == null:
		return false
	var opp_id: int = 2 if my_id == 1 else 1
	if GameManager.is_super_disabled(opp_id):
		return false
	var opp_has_super: bool = false
	var min_super_cost: int = 99
	for c: ActionData in opponent.deck:
		if c != null and c.is_super:
			opp_has_super = true
			min_super_cost = mini(min_super_cost, c.cost)
	if not opp_has_super or opponent.current_sp < min_super_cost:
		return false
	var opp_super_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if opp_id == 1 else 1
	if cur_mom == opp_super_wall:
		return true
	if cur_mom > 0 and abs(cur_mom - opp_wall) == 0:
		return true
	return false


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
			if me.has_bide_mechanic and me.patient_bide_stacks < 3:
				if card.block_value >= 2 or card.dodge_value > 0 or card.is_parry:
					bonus += 14.0

	return bonus


static func _is_noop_offence(card: ActionData) -> bool:
	return (
		card != null
		and card.type == ActionData.Type.OFFENCE
		and card.damage == 0 and card.momentum_gain == 0
		and card.recover_value == 0 and card.heal_value == 0
		and card.tiring == 0 and card.create_opening == 0
		and card.opportunity == 0 and card.block_value == 0
		and card.dodge_value == 0 and not card.feint
		and card.multi_limit == 0 and card.statuses_to_apply.is_empty()
	)

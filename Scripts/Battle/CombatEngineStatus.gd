extends RefCounted
class_name CombatEngineStatus

const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")

const MAX_BIDE_STACKS: int = 1
const STATE_GAME_OVER: int = 5


static func get_fighter(s: CombatSnapshotScript, id: int) -> Dictionary:
	return s.p1 if id == 1 else s.p2


static func has_status(s: CombatSnapshotScript, id: int, status_name: String) -> bool:
	var f: Dictionary = get_fighter(s, id)
	return (f.get("statuses", {}) as Dictionary).has(status_name)


static func apply_status(s: CombatSnapshotScript, id: int, status_name: String, value: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = get_fighter(s, id)
	var statuses: Dictionary = f["statuses"] as Dictionary
	statuses[status_name] = value
	events.append({ "type": "status", "target_id": id, "status": status_name })
	events.append({ "type": "log", "text": ">> P" + str(id) + " gained status: " + status_name })


static func remove_status(s: CombatSnapshotScript, id: int, status_name: String, events: Array[Dictionary]) -> void:
	var f: Dictionary = get_fighter(s, id)
	var statuses: Dictionary = f["statuses"] as Dictionary
	if statuses.has(status_name):
		statuses.erase(status_name)
		events.append({ "type": "status", "target_id": id, "status": "CURED" })


static func get_wall_momentum(s: CombatSnapshotScript, id: int) -> int:
	return 1 if id == 1 else int(s.rules.get("total_momentum_slots", 8))


static func is_super_disabled(s: CombatSnapshotScript, id: int) -> bool:
	var f: Dictionary = get_fighter(s, id)
	for mod: BaseModifierData in (f.get("modifiers", []) as Array):
		if mod != null and mod.disable_supers:
			return true
	return false


static func consume_patient_bide(s: CombatSnapshotScript, player_id: int, card: ActionData, events: Array[Dictionary]) -> bool:
	var f: Dictionary = get_fighter(s, player_id)
	if not bool(f.get("has_bide_mechanic", false)):
		return false
	var stacks: int = int(f.get("patient_bide_stacks", 0))
	if stacks <= 0 and bool(f.get("patient_buff_active", false)):
		stacks = 1
	if stacks > 0 and card.damage > 0 and card.type == ActionData.Type.OFFENCE:
		card.damage += stacks
		f["patient_bide_stacks"] = 0
		f["patient_buff_active"] = false
		events.append({ "type": "callout", "target_id": player_id, "text": "BIDE +%d DMG!" % stacks, "color": Color(1.0, 0.88, 0.3) })
		events.append({ "type": "log", "text": ">> P" + str(player_id) + " BIDE Unleashed! (+" + str(stacks) + " Dmg)" })
		return true
	return false


static func grant_patient_bide_if_clean_defence(s: CombatSnapshotScript, player_id: int, card: ActionData, took_damage: bool, consumed_bide: bool, events: Array[Dictionary]) -> void:
	var f: Dictionary = get_fighter(s, player_id)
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


static func advance_combo_hits(s: CombatSnapshotScript, owner_id: int, hits: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = get_fighter(s, owner_id)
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


static func apply_wall_crush(s: CombatSnapshotScript, player_id: int, amount: int, events: Array[Dictionary]) -> void:
	var f: Dictionary = get_fighter(s, player_id)
	var attacker_id: int = 2 if player_id == 1 else 1
	var attacker: Dictionary = get_fighter(s, attacker_id)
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


static func handle_status_damage(s: CombatSnapshotScript, p1_started_injured: bool, p2_started_injured: bool, events: Array[Dictionary]) -> void:
	for id: int in [1, 2]:
		var f: Dictionary = get_fighter(s, id)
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


static func update_super_unlocks(s: CombatSnapshotScript, emit_feedback: bool, events: Array[Dictionary]) -> void:
	var st: MatchState = s.match_state
	if st.momentum <= 0:
		return
	if st.momentum <= get_wall_momentum(s, 1) and not st.p1_super_unlocked:
		st.p1_super_unlocked = true
		if emit_feedback and not bool(s.p1.get("has_used_super", false)) and not is_super_disabled(s, 1):
			events.append({ "type": "callout", "target_id": 1, "text": "SUPER UNLOCKED!", "color": Color(1.0, 0.85, 0.25) })
			events.append({ "type": "log", "text": ">> P1 reached the Wall! Super UNLOCKED for the rest of combat." })
	if st.momentum >= get_wall_momentum(s, 2) and not st.p2_super_unlocked:
		st.p2_super_unlocked = true
		if emit_feedback and not bool(s.p2.get("has_used_super", false)) and not is_super_disabled(s, 2):
			events.append({ "type": "callout", "target_id": 2, "text": "SUPER UNLOCKED!", "color": Color(1.0, 0.55, 0.25) })
			events.append({ "type": "log", "text": ">> P2 reached the Wall! Super UNLOCKED for the rest of combat." })


static func handle_death(s: CombatSnapshotScript, winner_id: int, events: Array[Dictionary]) -> void:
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

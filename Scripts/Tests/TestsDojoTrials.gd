extends RefCounted
class_name TestsDojoTrials

static func run(h: Node) -> void:
	_test_all_28_dojo_trials(h)

static func _test_all_28_dojo_trials(h: Node) -> void:
	var cases: Array[Dictionary] = [
		# Tier 1 (9)
		{"id": "drill_block_vs_light", "win": [ {"c": "Basic Block"}], "trap": [ {"c": "Basic Parry"}]},
		{"id": "drill_dodge_vs_guard_break", "win": [ {"c": "Basic Dodge"}], "trap": [ {"c": "Basic Block"}]},
		{"id": "drill_parry_vs_heavy", "win": [ {"c": "Basic Parry"}], "trap": [ {"c": "Basic Block"}]},
		{"id": "drill_reversal_vs_fallback", "win": [ {"c": "Basic Reversal"}], "trap": [ {"c": "Basic Block"}]},
		{"id": "drill_combo_and_momentum_swap", "win": [ {"c": "Basic Parry"}, {"c": "Basic Light"}], "trap": [ {"c": "Basic Block"}, {"c": "Basic Block"}]},
		{"id": "drill_initial_clash_priority", "win": [ {"c": "Basic Light"}], "trap": [ {"c": "Haymaker"}]},
		{"id": "drill_guard_break_vs_block", "win": [ {"c": "Basic Technical"}], "trap": [ {"c": "Basic Heavy"}]},
		{"id": "drill_wall_crush_danger", "win": [ {"c": "Basic Block"}], "trap": [ {"c": "Basic Parry"}]},
		{"id": "drill_opening_and_counter", "win": [ {"c": "Resounding Parry"}, {"c": "Resounding Counter"}], "trap": [ {"c": "Basic Block"}, {"c": "Basic Block"}]},
		# Tier 2 (6)
		{"id": "passive_heavy_rage", "win": [ {"c": "Drop Kick", "e": {"rage": true}}], "trap": [ {"c": "Basic Heavy", "e": {"rage": true}}]},
		{"id": "passive_patient_bide", "win": [ {"c": "Guarded Parry"}, {"c": "Haymaker"}], "trap": [ {"c": "Basic Block"}, {"c": "Basic Block"}]},
		{"id": "passive_quick_relentless", "win": [ {"c": "Roll Punch"}, {"c": "Basic Light"}], "trap": [ {"c": "Basic Heavy"}, {"c": "Basic Light"}]},
		{"id": "passive_technical_technique", "win": [ {"c": "Basic Technical", "e": {"technique": 1}}], "trap": [ {"c": "Basic Light"}]},
		{"id": "hybrid_crushing_block", "win": [ {"c": "Crushing Block"}], "trap": [ {"c": "Basic Block"}]},
		{"id": "hybrid_breakout", "win": [ {"c": "Breakout"}], "trap": [ {"c": "Basic Reversal"}]},
		# Tier 3 (13)
		{"id": "puzzle_feint_combine", "win": [ {"c": "Elbow Block"}], "trap": [ {"c": "Quick Dodge"}]},
		{"id": "puzzle_opportunity_tempo", "win": [ {"c": "Create Space"}, {"c": "Drop Kick"}], "trap": [ {"c": "Basic Reversal"}, {"c": "Basic Light"}]},
		{"id": "puzzle_grandmaster_exam", "win": [ {"c": "Resounding Parry"}, {"c": "Resounding Counter"}, {"c": "Basic Technical", "e": {"technique": 1}}], "trap": [ {"c": "Basic Block"}, {"c": "Basic Block"}, {"c": "Basic Block"}]},
		{"id": "puzzle_drain_the_tank", "win": [ {"c": "Headbutt"}, {"c": "Headbutt"}], "trap": [ {"c": "Basic Light"}, {"c": "Basic Light"}]},
		{"id": "puzzle_grapplers_trap", "win": [ {"c": "Grab"}, {"c": "Throw"}], "trap": [ {"c": "Haymaker"}, {"c": "Basic Light"}]},
		{"id": "puzzle_retaliate_recoil", "win": [ {"c": "Redirect"}], "trap": [ {"c": "Elbow Block"}]},
		{"id": "puzzle_wall_super_unlock", "win": [ {"c": "Drive Forward"}, {"c": "Vital Point Assault"}], "trap": [ {"c": "Basic Heavy"}, {"c": "Basic Heavy"}]},
		{"id": "puzzle_feint_cure_injury", "win": [ {"c": "Go with the Flow"}, {"c": "Master Tech"}], "trap": [ {"c": "Basic Positioning"}, {"c": "Master Tech"}]},
		{"id": "puzzle_bleeding_out", "win": [ {"c": "Twist Arm"}, {"c": "Basic Technical"}], "trap": [ {"c": "Basic Light"}, {"c": "Basic Light"}]},
		{"id": "puzzle_stamina_choke", "win": [ {"c": "Tiring Parry"}, {"c": "Basic Light"}], "trap": [ {"c": "Basic Parry"}, {"c": "Basic Block"}]},
		{"id": "puzzle_slip_and_strike", "win": [ {"c": "Slip Behind"}, {"c": "Resounding Counter"}], "trap": [ {"c": "Basic Dodge"}, {"c": "Basic Block"}]},
		{"id": "puzzle_master_tech_chain", "win": [ {"c": "Master Tech"}, {"c": "Drop Kick"}], "trap": [ {"c": "Basic Technical"}, {"c": "Basic Technical"}]},
		{"id": "puzzle_ten_hit_barrage", "win": [ {"c": "Roll Punch"}, {"c": "Ultimate Barrage"}], "trap": [ {"c": "Basic Heavy"}, {"c": "Ultimate Barrage"}]},
	]

	if SettingsManager == null or SettingsManager.is_anime_dlc_enabled():
		cases.append({"id": "passive_ascendant_form", "win": [ {"c": "Ki Strike"}, {"c": "Ki Blast"}], "trap": [ {"c": "Basic Light"}, {"c": "Ki Blast"}]})
		cases.append({"id": "puzzle_ki_instant_transmission", "win": [ {"c": "Instant Transmission"}], "trap": [ {"c": "Basic Block"}]})
		cases.append({"id": "puzzle_ki_barrage_flurry", "win": [ {"c": "Ki Barrage"}], "trap": [ {"c": "Basic Light"}]})
		cases.append({"id": "puzzle_ki_spirit_beam_ko", "win": [ {"c": "Spirit Beam"}], "trap": [ {"c": "Basic Heavy"}]})
		cases.append({"id": "passive_shinobi_clone", "win": [ {"c": "Shadow Step"}, {"c": "Kunai Toss"}], "trap": [ {"c": "Basic Block"}, {"c": "Kunai Toss"}]})
		cases.append({"id": "puzzle_shinobi_ambush", "win": [ {"c": "Substitution"}, {"c": "Kunai Toss"}], "trap": [ {"c": "Basic Block"}, {"c": "Basic Light"}]})
		cases.append({"id": "passive_duelist_mind_game", "win": [ {"c": "Read the Room"}, {"c": "Basic Light"}, {"c": "Grand Gambit"}], "trap": [ {"c": "Basic Light"}, {"c": "Basic Light"}, {"c": "Grand Gambit"}]})
		cases.append({"id": "puzzle_duelist_trap_ko", "win": [ {"c": "Read the Room"}, {"c": "Basic Light"}], "trap": [ {"c": "Basic Light"}, {"c": "Basic Light"}]})

	h._check("Trial roster count matches test coverage (%d trials)" % TrialManager.get_all_trials().size(),
		TrialManager.get_all_trials().size() == cases.size())

	for tc: Dictionary in cases:
		var tid: String = str(tc["id"])
		var win_res: String = run_trial_line(h, tid, tc["win"])
		var trap_res: String = run_trial_line(h, tid, tc["trap"])
		h._check("Dojo Trial '%s' (win=CLEARED, trap!=CLEARED)" % tid,
			win_res == "CLEARED" and trap_res != "CLEARED",
			"win=%s trap=%s" % [win_res, trap_res])


static func run_trial_line(h: Node, trial_id: String, steps: Array) -> String:
	var t: TrialData = TrialManager.get_trial_by_id(trial_id)
	if t == null:
		return "MISSING_TRIAL"

	TrialManager.clear_active_trial()
	TrialManager.active_trial = t
	TrialManager.is_trial_active = true
	TrialManager.current_turn = 0
	TrialManager._reset_telemetry()
	TrialManager._bind_combat_signals()

	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = null
	RunManager.active_gym_buff = ""

	var p1: CharacterData = TrialManager._build_trial_fighter(t.p1_name, t.p1_class, t.p1_max_hp, t.p1_start_hp, t.p1_max_sp, t.p1_start_sp, t.p1_card_names)
	var p2: CharacterData = TrialManager._build_trial_fighter(t.p2_name, t.p2_class, t.p2_max_hp, t.p2_start_hp, t.p2_max_sp, t.p2_start_sp, t.p2_card_names)

	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules(t.environment)
	GameManager.reset_combat()
	TrialManager.apply_trial_initial_state()

	for step: Dictionary in steps:
		h._match_ended = false
		h._match_winner = 0
		GameManager.current_state = GameManager.State.SELECTION

		var p1_card: ActionData = h._find_card(p1, str(step["c"]))
		var p2_card: ActionData = GameManager.state.p2_locked_card if GameManager.state.p2_locked_card != null else TrialManager.get_bot_card_for_turn(p2)
		var extra: Dictionary = step.get("e", {})
		if p1_card == null:
			return "MISSING_CARD:" + str(step["c"])

		var attacker_id: int = GameManager.get_attacker()
		var needs_opener: bool = (GameManager.state.momentum == 0 or (attacker_id == 1 and GameManager.state.current_combo_attacker == 0) or GameManager.state.p1_must_opener)
		var tech_idx: int = int(extra.get("technique", 0))
		var eff_opener: bool = p1_card.is_opener or (tech_idx == 1 and p1_card.type == ActionData.Type.OFFENCE)
		if attacker_id == 1 and p1_card.type != ActionData.Type.OFFENCE:
			return "ILLEGAL_NEED_OFFENCE"
		if attacker_id == 2 and p1_card.type != ActionData.Type.DEFENCE:
			return "ILLEGAL_NEED_DEFENCE"
		if needs_opener and p1_card.type == ActionData.Type.OFFENCE and not eff_opener:
			return "ILLEGAL_NEEDS_OPENER"
		if p1_card.counter_value > 0 and GameManager.state.p1_opening_stat <= 0:
			return "ILLEGAL_COUNTER_LOCKED"
		if p1_card.is_super and ((GameManager.state.momentum != GameManager.get_wall_momentum(1) and not GameManager.state.p1_super_unlocked) or p1.has_used_super):
			return "ILLEGAL_SUPER_LOCKED"
		if p1_card.cost > GameManager.state.p1_cost_limit:
			return "ILLEGAL_EXCEEDS_MULTI_LIMIT"
		var asc_disc: int = 1 if p1.is_ascended() else 0
		var eff_cost: int = maxi(0, p1_card.cost + (1 if tech_idx > 0 else 0) - GameManager.state.p1_opportunity_stat - asc_disc)
		if p1.current_sp < eff_cost and not bool(extra.get("rage", false)):
			return "ILLEGAL_CANNOT_AFFORD"

		var feint_name: String = str(step.get("feint", ""))
		var fcard: ActionData = h._find_card(p1, feint_name) if feint_name != "" else null
		h._clash(p1_card, p2_card, extra, {}, fcard)

		var outcome: Dictionary = TrialManager.evaluate_trial_outcome(h._match_ended, h._match_winner)
		var status: String = str(outcome.get("status", "CONTINUE"))
		if status != "CONTINUE":
			return status

	return "DID_NOT_FINISH"



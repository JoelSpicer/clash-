extends RefCounted
class_name TestsCombatCore

static func run(h: Node) -> void:
	_test_block_and_sp_recovery(h)
	_test_guard_break_ignores_block(h)
	_test_dodge_success_and_failure(h)
	_test_parry_success_and_failure(h)
	_test_reversal_steals_offence(h)
	_test_initial_clash_priority_and_tie(h)
	_test_wall_crush_sp_and_hp_overflow(h)
	_test_feint_combine_and_skip_live_path(h)
	_test_feint_preserves_reversal_and_recover_cures_injury(h)
	_test_multi_lock_and_cost_cap(h)
	_test_combat_rules_snapshot_roundtrip(h)
	_test_repeat_sp_scaling(h)
	_test_opening_and_opportunity(h)
	_test_injured_tick_and_cure(h)
	_test_failed_card_does_not_block_or_arm_bide(h)
	_test_status_death_fires_game_over_once(h)
	_test_retaliate_current_clash(h)
	_test_tiring_normal_vs_heavy(h)
	_test_class_passives_all_four(h)
	_test_super_one_use_per_match(h)
	_test_tier1_defence_recover_and_super_latch(h)
	_test_equipment_and_sponsor_modifiers(h)
	_test_sponsor_passives_and_mode_isolation(h)
	_test_class_factory_case_insensitive_and_speed(h)
	_test_clash_outcome_banner_signals(h)
	_test_ki_charge_discharge_and_ascended(h)
	_test_shinobi_clone_smoke_and_ambush(h)
	_test_duelist_traps_and_mind_game(h)

static func _test_block_and_sp_recovery(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	GameManager.p1_data.current_sp = 1
	h._clash(h._action("Basic Block"), h._action("Basic Light"))
	h._check("Block stops 1 dmg & recovers +2 SP", GameManager.p1_data.current_hp == 5 and GameManager.p1_data.current_sp == 3,
		"hp=%d sp=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp])


static func _test_guard_break_ignores_block(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	h._clash(h._action("Basic Technical"), h._action("Perfect Block"))
	h._check("Guard Break bypasses Block 4", GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)


static func _test_dodge_success_and_failure(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Dodge"), h._action("Basic Technical"))
	h._check("Dodge 2 nullifies Cost 2 Guard Break + Tiring",
		GameManager.p1_data.current_hp == 5 and GameManager.p1_data.current_sp == 5 and GameManager.state.momentum == 6,
		"hp=%d sp=%d mom=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp, GameManager.state.momentum])

	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Dodge"), h._action("Basic Heavy"))
	h._check("Dodge 2 fails against Cost 3 Heavy", GameManager.p1_data.current_hp == 2, "hp=%d" % GameManager.p1_data.current_hp)


static func _test_parry_success_and_failure(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Parry"), h._action("Basic Heavy"))
	h._check("Parry succeeds vs Mom 3 (0 dmg, Mom 5->4, p2_must_opener)",
		GameManager.p1_data.current_hp == 5 and GameManager.state.momentum == 4 and GameManager.state.p2_must_opener,
		"hp=%d mom=%d must_opener=%s" % [GameManager.p1_data.current_hp, GameManager.state.momentum, str(GameManager.state.p2_must_opener)])

	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Parry"), h._action("Lariat"))
	h._check("Parry fails vs Mom 2 (Mom == Fall Back 2 -> takes 3 dmg)",
		GameManager.p1_data.current_hp == 2 and not GameManager.state.p2_must_opener,
		"hp=%d must_opener=%s" % [GameManager.p1_data.current_hp, str(GameManager.state.p2_must_opener)])

	# Parry steals TOTAL momentum gain (including all Repeat hits)
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 3, 5, 2)
	h._clash(h._action("Basic Parry"), h._action("Roll Punch"))
	h._check("Parry succeeds vs 3-hit Roll Punch (total Mom 3 > Fall Back 2 -> 0 dmg, Mom 5->4, p2_must_opener)",
		GameManager.p1_data.current_hp == 5 and GameManager.state.momentum == 4 and GameManager.state.p2_must_opener,
		"hp=%d mom=%d must_opener=%s" % [GameManager.p1_data.current_hp, GameManager.state.momentum, str(GameManager.state.p2_must_opener)])

	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 2, 5, 2)
	h._clash(h._action("Basic Parry"), h._action("Roll Punch"))
	h._check("Parry fails vs 2-hit Roll Punch (total Mom 2 == Fall Back 2 -> takes 2 dmg)",
		GameManager.p1_data.current_hp == 3 and not GameManager.state.p2_must_opener,
		"hp=%d must_opener=%s" % [GameManager.p1_data.current_hp, str(GameManager.state.p2_must_opener)])


static func _test_reversal_steals_offence(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 6, 2)
	h._clash(h._action("Basic Reversal"), h._action("Basic Positioning"))
	h._check("Reversal flips attacker to P1 on Fall Back", GameManager.get_attacker() == 1 and GameManager.state.momentum == 5,
		"attacker=%d mom=%d" % [GameManager.get_attacker(), GameManager.state.momentum])


static func _test_initial_clash_priority_and_tie(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 2)
	h._clash(h._action("Basic Light"), h._action("Haymaker"))
	h._check("Initial Clash: lower Cost (1) beats higher Cost (3) despite P2 priority",
		GameManager.get_attacker() == 1 and GameManager.state.momentum == 4,
		"attacker=%d mom=%d" % [GameManager.get_attacker(), GameManager.state.momentum])

	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 2)
	h._clash(h._action("Basic Light"), h._action("Basic Light"))
	h._check("Initial Clash tie: Priority Token awards P2 & swaps to P1",
		GameManager.get_attacker() == 2 and GameManager.state.priority_player == 1,
		"attacker=%d prio=%d" % [GameManager.get_attacker(), GameManager.state.priority_player])


static func _test_wall_crush_sp_and_hp_overflow(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 8, 2)
	GameManager.p1_data.current_sp = 0
	# Def +1 SP in Phase 1 -> 1 SP, then Wall Crush (Fall Back 2) drains 1 SP + 1 HP
	h._clash(h._action("Basic Parry"), h._action("Basic Heavy"))
	h._check("Wall Crush overflows SP into HP at Mom 8",
		GameManager.p1_data.current_sp == 0 and GameManager.p1_data.current_hp == 4,
		"hp=%d sp=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp])


static func _test_feint_combine_and_skip_live_path(h: Node) -> void:
	# Reworked Wind Up (Block 1, Opportunity 2) blocks Basic Light & banks Opportunity 2 without dealing damage
	h._setup_match(CharacterData.ClassType.NONE, 1, 4, CharacterData.ClassType.NONE, 1, 4, 5, 2)
	h._clash(h._action("Wind Up"), h._action("Basic Light"))
	h._check("Reworked Wind Up blocks Basic Light & grants Opportunity 2",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp == 1 and GameManager.state.p1_opportunity_stat == 2,
		"p1_hp=%d p2_hp=%d opp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp, GameManager.state.p1_opportunity_stat])

	# Reworked Elbow Block (Block 1, Damage 1) blocks Basic Light & KOs 1 HP Sensei in 1 clash
	h._setup_match(CharacterData.ClassType.NONE, 1, 4, CharacterData.ClassType.NONE, 1, 4, 5, 2)
	h._clash(h._action("Elbow Block"), h._action("Basic Light"))
	h._check("Reworked Elbow Block blocks Basic Light & KOs 1 HP Sensei in 1 clash",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp <= 0,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])

	# Reworked Read Defence (Cost 2, Guard Break, Damage 1, Create Opening 2) pierces Block & sets Opening
	h._setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 3, 1)
	h._clash(h._action("Read Defence"), h._action("Basic Block"))
	h._check("Reworked Read Defence pierces Block & grants Opening 2",
		GameManager.p2_data.current_hp == 4 and GameManager.state.p1_opening_stat == 2 and GameManager.p1_data.current_sp == 2,
		"p2_hp=%d open=%d p1_sp=%d" % [GameManager.p2_data.current_hp, GameManager.state.p1_opening_stat, GameManager.p1_data.current_sp])


static func _test_multi_lock_and_cost_cap(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 1)
	h._clash(h._action("Grab"), h._action("Basic Reversal"))
	h._check("Multi 2 locks opponent card & caps P1 next cost to 2",
		GameManager.state.p2_locked_card != null and GameManager.state.p2_locked_card.display_name == "Basic Reversal" and GameManager.state.p1_cost_limit == 2,
		"locked=%s limit=%d" % [str(GameManager.state.p2_locked_card), GameManager.state.p1_cost_limit])

	# Defence Multi locks the attacker whenever it activates
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	var def_multi: ActionData = h._action("Basic Block")
	def_multi.multi_limit = 1
	h._clash(h._action("Basic Light"), def_multi)
	h._check("Defence Multi locks attacker & caps P2 next cost to 1",
		GameManager.state.p1_locked_card != null and GameManager.state.p1_locked_card.display_name == "Basic Light" and GameManager.state.p2_cost_limit == 1,
		"locked=%s limit=%d" % [str(GameManager.state.p1_locked_card), GameManager.state.p2_cost_limit])

	# One Two has is_opener = true so Multi Offence can start combos
	var one_two: ActionData = h._action("One Two")
	h._check("One Two is_opener is true", one_two != null and one_two.is_opener, "is_opener=%s" % str(one_two.is_opener if one_two else false))


static func _test_repeat_sp_scaling(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 2, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	h._clash(h._action("Roll Punch"), h._action("Basic Reversal"))
	h._check("Repeat 3 with 2 SP executes 2 hits (2 dmg, 0 SP left)",
		GameManager.p2_data.current_hp == 3 and GameManager.p1_data.current_sp == 0,
		"p2_hp=%d p1_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.current_sp])


static func _test_opening_and_opportunity(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Resounding Parry"), h._action("Basic Heavy"))
	h._check("Create Opening 2 sets p1_opening_stat = 2", GameManager.state.p1_opening_stat == 2, "opening=%d" % GameManager.state.p1_opening_stat)

	# Any Opening (>= 1) unlocks Counter 2 cards (e.g. Throw), while Opening 0 still blocks them
	var throw_card: ActionData = h._action("Throw")
	var legal_with_open1: Dictionary = h.CombatRulesScript.evaluate_card_legality(
		GameManager.p1_data, throw_card, {"opening_stat": 1, "max_cost": 99, "needs_opener": false, "can_use_super": false}
	)
	var illegal_with_open0: Dictionary = h.CombatRulesScript.evaluate_card_legality(
		GameManager.p1_data, throw_card, {"opening_stat": 0, "max_cost": 99, "needs_opener": false, "can_use_super": false}
	)
	h._check("Any Opening (>= 1) unlocks Counter 2 cards while Opening 0 blocks them",
		bool(legal_with_open1.get("valid", false)) and not bool(illegal_with_open0.get("valid", true)),
		"open1=%s open0=%s" % [str(legal_with_open1), str(illegal_with_open0)])

	h._setup_match(CharacterData.ClassType.NONE, 5, 2, CharacterData.ClassType.NONE, 5, 0, 5, 0)
	h._clash(h._action("Create Space"), h._action("Basic Positioning"))
	h._check("Opportunity 1 granted by Create Space", GameManager.state.p1_opportunity_stat == 1, "opp=%d" % GameManager.state.p1_opportunity_stat)
	h._clash(h._action("Drop Kick"), h._action("Basic Block"))
	h._check("Opportunity 1 discounts Drop Kick (3->2 SP) and lands 3 dmg",
		GameManager.p1_data.current_sp == 0 and GameManager.p2_data.current_hp == 2,
		"p1_sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])


static func _test_injured_tick_and_cure(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	h._clash(h._action("Twist Arm"), h._action("Master Block"))
	h._check("Injured applied through Block without ticking on application clash",
		GameManager.has_status(2, "Injured") and GameManager.p2_data.current_hp == 5,
		"has_inj=%s p2_hp=%d" % [str(GameManager.has_status(2, "Injured")), GameManager.p2_data.current_hp])
	h._clash(h._action("Basic Light"), h._action("Master Block"))
	h._check("Injured ticks for 1 HP on subsequent clash", GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)
	h._clash(h._action("Basic Light"), h._action("Basic Parry"))
	h._check("Fall Back cures Injured cleanly", not GameManager.has_status(2, "Injured"), "still_injured")


static func _test_retaliate_current_clash(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Redirect"), h._action("Lariat"))
	h._check("Retaliate reflects Lariat's 3 dmg in current clash",
		GameManager.p2_data.current_hp == 2 and GameManager.p1_data.current_hp == 2,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])


static func _test_tiring_normal_vs_heavy(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.QUICK, 5, 0, 3, 1)
	h._clash(h._action("Headbutt"), h._action("Perfect Block"))
	h._check("Tiring drains SP only on non-Heavy fighter (clamps at 0 SP, 0 HP loss)",
		GameManager.p2_data.current_sp == 0 and GameManager.p2_data.current_hp == 5,
		"p2_hp=%d p2_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p2_data.current_sp])

	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.HEAVY, 5, 4, 3, 1)
	GameManager.p2_data.current_sp = 1
	h._clash(h._action("Headbutt"), h._action("Master Block"))
	h._check("Tiring overflows into HP damage on Heavy fighter at low SP",
		GameManager.p2_data.current_sp == 0 and GameManager.p2_data.current_hp == 4,
		"p2_hp=%d p2_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p2_data.current_sp])


static func _test_class_passives_all_four(h: Node) -> void:
	# Heavy Rage
	h._setup_match(CharacterData.ClassType.HEAVY, 4, 0, CharacterData.ClassType.NONE, 3, 0, 3, 1)
	h._clash(h._action("Drop Kick"), h._action("Basic Block"), {"rage": true})
	h._check("Heavy Passive (Rage): pays 3 HP at 0 SP and lands lethal 3 dmg",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp <= 0,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])

	# Patient Bide (clean defence grants +1 Dmg, max +1, consumed only by next damaging OFFENCE action)
	h._setup_match(CharacterData.ClassType.PATIENT, 5, 4, CharacterData.ClassType.NONE, 3, 4, 3, 2)
	GameManager.p1_data.current_sp = 3
	GameManager.p2_data.current_sp = 1
	h._clash(h._action("Guarded Parry"), h._action("Basic Light"))
	h._check("Patient Passive (Bide): 0 damage taken while defending arms Bide (+1)",
		GameManager.p1_data.patient_buff_active and GameManager.p1_data.patient_bide_stacks == 1,
		"bide=%s stacks=%d" % [str(GameManager.p1_data.patient_buff_active), GameManager.p1_data.patient_bide_stacks])
	h._clash(h._action("Basic Block"), h._action("Basic Positioning"))
	h._check("Patient Passive (Bide): second clean defence does NOT exceed +1 cap and deals no dmg",
		GameManager.p2_data.current_hp == 3 and GameManager.p1_data.patient_bide_stacks == 1,
		"p2_hp=%d stacks=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.patient_bide_stacks])
	h._clash(h._action("Haymaker"), h._action("Basic Block"))
	h._check("Patient Passive (Bide): consumes +1 on next damaging Offence action (2+1-1=2 dmg)",
		GameManager.p2_data.current_hp == 1 and not GameManager.p1_data.patient_buff_active and GameManager.p1_data.patient_bide_stacks == 0,
		"p2_hp=%d stacks=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.patient_bide_stacks])

	# Bide must NOT be consumed by a defensive damaging card (Counter Strike)
	h._setup_match(CharacterData.ClassType.PATIENT, 5, 4, CharacterData.ClassType.NONE, 5, 4, 3, 2)
	GameManager.p1_data.current_sp = 4
	GameManager.p2_data.current_sp = 2
	h._clash(h._action("Guarded Parry"), h._action("Basic Light"))
	h._clash(h._action("Counter Strike"), h._action("Basic Light"))
	h._check("Patient Passive (Bide): Counter Strike (defence) does NOT consume Bide",
		GameManager.p1_data.patient_bide_stacks == 1,
		"stacks=%d" % GameManager.p1_data.patient_bide_stacks)

	# Quick Relentless
	h._setup_match(CharacterData.ClassType.QUICK, 5, 3, CharacterData.ClassType.NONE, 5, 0, 3, 1)
	h._clash(h._action("Roll Punch"), h._action("Basic Reversal"))
	h._check("Quick Passive (Relentless): 3-hit Repeat refunds +1 SP and keeps combo alive",
		GameManager.p1_data.current_sp == 1 and GameManager.state.current_combo_attacker == 1,
		"sp=%d combo=%d" % [GameManager.p1_data.current_sp, GameManager.state.current_combo_attacker])

	# Technical Custom Technique (+Opener)
	h._setup_match(CharacterData.ClassType.TECHNICAL, 5, 4, CharacterData.ClassType.NONE, 1, 4, 0, 0, 1)
	h._clash(h._action("Basic Technical"), h._action("Master Block"), {"technique": 1})
	h._check("Technical Passive (Custom Technique +Opener): costs +1 SP and KOs through Block",
		GameManager.p1_data.current_sp == 1 and GameManager.p2_data.current_hp <= 0,
		"sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])


static func _test_super_one_use_per_match(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 6, 6, CharacterData.ClassType.NONE, 10, 4, 1, 1)
	h._clash(h._action("Vital Point Assault"), h._action("Perfect Block"))
	h._check("Super marks has_used_super = true and deals Repeat Guard Break dmg",
		GameManager.p1_data.has_used_super and GameManager.p2_data.current_hp == 4,
		"used=%s p2_hp=%d" % [str(GameManager.p1_data.has_used_super), GameManager.p2_data.current_hp])


static func _test_tier1_defence_recover_and_super_latch(h: Node) -> void:
	# 1. Damaging Defence cards (Counter Strike, Resounding Counter) do NOT receive passive Defence +1 SP Recover
	h._setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 5, 2)
	GameManager.p1_data.current_sp = 4
	h._clash(h._action("Counter Strike"), h._action("Basic Light"))
	h._check("Damaging Defence card (Counter Strike) does NOT gain passive Defence +1 SP",
		GameManager.p1_data.current_sp == 2 and GameManager.p2_data.current_hp == 5,
		"p1_sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])

	# 2. Non-damaging Defence card (Master Block) STILL receives passive Defence +1 SP Recover
	h._setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 5, 2)
	GameManager.p1_data.current_sp = 2
	h._clash(h._action("Master Block"), h._action("Basic Light"))
	h._check("Non-damaging Defence card (Master Block) still gains passive Defence +1 SP",
		GameManager.p1_data.current_sp == 2, "p1_sp=%d" % GameManager.p1_data.current_sp)

	# 3. Super Unlock Latch: reaching Wall once unlocks Super for the rest of combat (even after moving away)
	h._setup_match(CharacterData.ClassType.HEAVY, 5, 4, CharacterData.ClassType.NONE, 10, 4, 2, 1)
	h._clash(h._action("Basic Light"), h._action("Basic Block"))
	h._check("Reaching Wall latches p1_super_unlocked = true",
		GameManager.state.momentum == 1 and GameManager.state.p1_super_unlocked,
		"mom=%d unlocked=%s" % [GameManager.state.momentum, str(GameManager.state.p1_super_unlocked)])

	# Push momentum back to 3 and verify Super remains legal AND Final Strike (Cost 5) is castable by Lv.1 Heavy via Rage
	GameManager.state.momentum = 3
	var c: Dictionary = h.CombatRulesScript.get_player_constraints(1)
	var fs: ActionData = h._action("Final Strike")
	GameManager.p1_data.current_sp = 4
	GameManager.p1_data.current_hp = 5
	var ev: Dictionary = h.CombatRulesScript.evaluate_card_legality(GameManager.p1_data, fs, c, false, 0, false, 0)
	h._check("Latched Super stays legal off-Wall & Lv.1 Heavy can cast Final Strike (Cost 5) via Rage",
		bool(c["can_use_super"]) and bool(ev["valid"]),
		"can_use_super=%s valid=%s reason=%s" % [str(c["can_use_super"]), str(ev["valid"]), str(ev["reason"])])

	# Verify MatchState dict roundtrip preserves p1_super_unlocked
	var dict_snap: Dictionary = GameManager.state.to_dict()
	var ms2: MatchState = MatchState.new()
	ms2.from_dict(dict_snap)
	h._check("MatchState serialization preserves p1_super_unlocked / p2_super_unlocked",
		ms2.p1_super_unlocked and not ms2.p2_super_unlocked)

	# 4. Basic Positioning 0-SP bot escape: bot at 0 SP with no-op opener/stance chooses Struggle or valid card
	h._setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 0, 0, 1)
	GameManager.p1_data.current_sp = 0
	GameManager.p1_data.deck = [h._action("Basic Light")]
	var bot_choice: Dictionary = preload("res://Scripts/Battle/BotDecisionMaker.gd").choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.OFFENCE, true, 99, 0, false, 0, false, 0
	)
	var picked_card: ActionData = bot_choice.get("card", null) as ActionData
	h._check("Bot at 0 SP with only Basic Light picks Struggle to recover SP (no 0-SP soft-lock)",
		picked_card != null and picked_card.is_struggle,
		"picked=%s" % (picked_card.display_name if picked_card else "null"))


static func _test_equipment_and_sponsor_modifiers(h: Node) -> void:
	var p1: CharacterData = h._make_fighter("P1", CharacterData.ClassType.NONE, 6, 5)
	var p2: CharacterData = h._make_fighter("P2", CharacterData.ClassType.NONE, 6, 5)
	var eq: EquipmentData = EquipmentData.new()
	eq.item_name = "Test Gloves"
	eq.damage_modifier = 2
	eq.starting_opportunity = 2
	p1.equipment.append(eq)

	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules("Dojo")
	GameManager.reset_combat()

	h._check("Equipment starting_opportunity applies in reset_combat()",
		GameManager.state.p1_opportunity_stat == 2, "opp=%d" % GameManager.state.p1_opportunity_stat)

	# Verify +damage_modifier does NOT turn 0-dmg Basic Positioning into an attack
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	h._clash(h._action("Basic Positioning"), h._action("Basic Reversal"))
	h._check("Equipment +damage_modifier does not add dmg to 0-dmg utility cards",
		GameManager.p2_data.current_hp == 6, "p2_hp=%d" % GameManager.p2_data.current_hp)


static func _test_feint_preserves_reversal_and_recover_cures_injury(h: Node) -> void:
	# Reworked Go with the Flow cures Injury via Fall Back 1 and grants Opportunity 2
	h._setup_match(CharacterData.ClassType.NONE, 3, 2, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	GameManager.p1_data.statuses["Injured"] = 1
	h._clash(h._action("Go with the Flow"), h._action("Basic Block"))
	h._check("Reworked Go with the Flow cures Injury via Fall Back 1 and grants Opportunity 2",
		not GameManager.has_status(1, "Injured") and GameManager.state.p1_opportunity_stat == 2,
		"has_inj=%s opp=%d" % [str(GameManager.has_status(1, "Injured")), GameManager.state.p1_opportunity_stat])

	# Reworked Read Offence (Cost 2, Dodge 1, Opening 2, Opportunity 1) dodges Cost 1 attack & grants Opening 2 + Opportunity 1
	h._setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 5, 2)
	h._clash(h._action("Read Offence"), h._action("Basic Light"))
	h._check("Reworked Read Offence dodges Cost 1 attack & grants Opening 2 + Opportunity 1",
		GameManager.p1_data.current_hp == 5 and GameManager.state.p1_opening_stat == 2 and GameManager.state.p1_opportunity_stat == 1,
		"p1_hp=%d open=%d opp=%d" % [GameManager.p1_data.current_hp, GameManager.state.p1_opening_stat, GameManager.state.p1_opportunity_stat])

	# Recover X alone (Basic Block) does NOT cure Injured (only Heal or Fall Back cures Injured)
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	GameManager.p1_data.statuses["Injured"] = 1
	h._clash(h._action("Basic Block"), h._action("Basic Light"))
	h._check("Recover X (Basic Block) does NOT passively cure Injured",
		GameManager.has_status(1, "Injured") and GameManager.p1_data.current_hp == 4,
		"has_inj=%s p1_hp=%d" % [str(GameManager.has_status(1, "Injured")), GameManager.p1_data.current_hp])


static func _test_combat_rules_snapshot_roundtrip(h: Node) -> void:
	var base: ActionData = h._action("Basic Technical")
	var tech_card: ActionData = h.CombatRulesScript.apply_technique(base, 1)
	var snap: Dictionary = h.CombatRulesScript.serialize_action_snapshot(tech_card)
	var restored: ActionData = h.CombatRulesScript.deserialize_action_snapshot(snap)
	h._check("CombatRules snapshot preserves Technical+ modified card (name, cost, is_opener, guard_break)",
		restored != null and restored.display_name == tech_card.display_name and restored.cost == tech_card.cost and restored.is_opener and restored.guard_break,
		"restored=%s" % str(restored))

	var struggle: ActionData = GameManager.get_struggle_action(ActionData.Type.DEFENCE)
	var s_restored: ActionData = h.CombatRulesScript.deserialize_action_snapshot(h.CombatRulesScript.serialize_action_snapshot(struggle))
	h._check("CombatRules snapshot preserves Struggle card",
		s_restored != null and s_restored.is_struggle and s_restored.type == ActionData.Type.DEFENCE)


static func _test_failed_card_does_not_block_or_arm_bide(h: Node) -> void:
	# P2 is Patient at 0 SP, plays Crushing Block (Cost 2, Block 2) vs P1 Basic Light (1 dmg)
	# Def +1 SP gives P2 1 SP < 2 SP -> action FAILS -> P2 must take full 1 dmg (no block)
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.PATIENT, 5, 0, 3, 1)
	h._clash(h._action("Basic Light"), h._action("Crushing Block"))
	h._check("Failed defensive card (insufficient SP) does NOT block incoming damage",
		GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)

	# Failed defensive card (insufficient SP -> takes damage) must NOT arm Patient Bide
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.PATIENT, 5, 0, 3, 1)
	var expensive_fb: ActionData = h._action("Guarded Parry")
	expensive_fb.cost = 3
	h._clash(h._action("Basic Light"), expensive_fb)
	h._check("Failed defensive card does NOT arm Patient Bide passive",
		not GameManager.p2_data.patient_buff_active and GameManager.p2_data.patient_bide_stacks == 0 and GameManager.p2_data.current_hp == 4,
		"bide=%s stacks=%d p2_hp=%d" % [str(GameManager.p2_data.patient_buff_active), GameManager.p2_data.patient_bide_stacks, GameManager.p2_data.current_hp])


static func _test_status_death_fires_game_over_once(h: Node) -> void:
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 1, 5, 3, 1)
	GameManager.p2_data.statuses["Injured"] = 1
	h._clash(h._action("Basic Light"), h._action("Master Block"))
	h._check("Status KO (Injured tick) fires game_over exactly once & sets State.GAME_OVER",
		h._game_over_count == 1 and h._match_winner == 1 and GameManager.current_state == GameManager.State.GAME_OVER,
		"count=%d winner=%d state=%d" % [h._game_over_count, h._match_winner, int(GameManager.current_state)])


static func _test_sponsor_passives_and_mode_isolation(h: Node) -> void:
	# 1. TitanDemolitions (+3 Wall Crush) activates in Arcade mode
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 1, 1)
	GameManager.p2_data.current_sp = 0
	RunManager.is_arcade_mode = true
	RunManager.active_sponsor = load("res://Data/Sponsors/TitanDemolitions.tres") as SponsorData
	# P2 is at Wall (Mom 1) with 0 SP (+1 Def SP = 1 SP), plays Basic Parry (Fall Back 2) vs Basic Positioning (0 dmg)
	# Wall Crush = 2 base + 3 TitanDemolitions = 5 -> drains 1 SP + 4 HP -> P2 goes 6 -> 2 HP!
	h._clash(h._action("Basic Positioning"), h._action("Basic Parry"))
	h._check("TitanDemolitions sponsor adds +3 Wall Crush damage in Arcade mode",
		GameManager.p2_data.current_hp == 2, "p2_hp=%d" % GameManager.p2_data.current_hp)

	# 2. PhantomSyndicate (+2 Combo SP Regen -> rate 2) activates in Arcade mode
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	GameManager.p1_data.current_sp = 2
	RunManager.is_arcade_mode = true
	RunManager.active_sponsor = load("res://Data/Sponsors/PhantomSyndicate.tres") as SponsorData
	# P1 starts with 2 SP, plays Roll Punch (2 hits = 2 SP spent) -> Hit #2 triggers Flow (+1 SP)!
	h._clash(h._action("Roll Punch"), h._action("Basic Block"))
	h._check("PhantomSyndicate sponsor activates Combo SP Regen (rate=2, +1 SP on 2nd hit) in Arcade mode",
		GameManager.get_effective_combo_sp_rate(1) == 2 and GameManager.p1_data.current_sp == 1,
		"rate=%d p1_sp=%d" % [GameManager.get_effective_combo_sp_rate(1), GameManager.p1_data.current_sp])

	# 3. Mode Isolation: when is_arcade_mode == false, active_sponsor MUST NOT leak!
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	GameManager.p1_data.current_sp = 2
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = load("res://Data/Sponsors/PhantomSyndicate.tres") as SponsorData
	h._clash(h._action("Roll Punch"), h._action("Basic Block"))
	h._check("Sponsor passives do NOT leak when RunManager.is_arcade_mode == false",
		GameManager.get_effective_combo_sp_rate(1) == 0 and GameManager.p1_data.current_sp == 0,
		"rate=%d p1_sp=%d" % [GameManager.get_effective_combo_sp_rate(1), GameManager.p1_data.current_sp])
	RunManager.active_sponsor = null


static func _test_class_factory_case_insensitive_and_speed(h: Node) -> void:
	h._check("ClassFactory.get_id_by_name handles mixed-case 'drive forward' (65) and 'Wind Up' (35)",
		ClassFactory.get_id_by_name("drive forward") == 65 and ClassFactory.get_id_by_name("Wind Up") == 35,
		"drive_forward=%d wind_up=%d" % [ClassFactory.get_id_by_name("drive forward"), ClassFactory.get_id_by_name("Wind Up")])
	var quick_char: CharacterData = ClassFactory.create_character(CharacterData.ClassType.QUICK, "QuickCheck")
	h._check("ClassFactory.create_character preserves class base_speed (Quick == 4)",
		quick_char.speed == 4, "speed=%d" % quick_char.speed)


static func _test_clash_outcome_banner_signals(h: Node) -> void:
	h._last_banner_headline = ""
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Parry"), h._action("Basic Heavy"))
	h._check("Clash outcome banner emits PARRIED! on successful Parry", h._last_banner_headline.begins_with("PARRIED!"), "got=" + h._last_banner_headline)

	h._last_banner_headline = ""
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	h._clash(h._action("Basic Dodge"), h._action("Basic Technical"))
	h._check("Clash outcome banner emits DODGED! on clean Dodge", h._last_banner_headline.begins_with("DODGED!"), "got=" + h._last_banner_headline)

	h._last_banner_headline = ""
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	h._clash(h._action("Basic Technical"), h._action("Perfect Block"))
	h._check("Clash outcome banner emits GUARD BROKEN! on Guard Break vs Block", h._last_banner_headline.begins_with("GUARD BROKEN!"), "got=" + h._last_banner_headline)


static func _test_ki_charge_discharge_and_ascended(h: Node) -> void:
	# 1. Charge builds Ki up to MAX_KI (3) and triggers Ascended Form on Ascendant
	h._setup_match(CharacterData.ClassType.ASCENDANT, 5, 3, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	h._clash(h._action("Power Up"), h._action("Basic Light"))
	h._check("Power Up charges +2 Ki", GameManager.p1_data.current_ki == 2 and not GameManager.p1_data.is_ascended(),
		"ki=%d asc=%s" % [GameManager.p1_data.current_ki, str(GameManager.p1_data.is_ascended())])
	h._clash(h._action("Meditative Guard"), h._action("Basic Light"))
	h._check("Meditative Guard reaches Max Ki (3) and ignites Ascended Form",
		GameManager.p1_data.current_ki == 3 and GameManager.p1_data.is_ascended(),
		"ki=%d asc=%s" % [GameManager.p1_data.current_ki, str(GameManager.p1_data.is_ascended())])

	# 2. Ascended Form discounts SP by 1 (min 0) and grants +1 Momentum, staying active during Discharge
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	GameManager.p1_data.current_sp = 1
	GameManager.p2_data.current_hp = 10
	h._clash(h._action("Piercing Beam"), h._action("Basic Block"))
	# Piercing Beam: cost 2 (-1 Ascended = 1 SP -> 0 SP left), dmg 2 + 3 Ki = 5 (Guard Break ignores Block), Ki resets to 0
	h._check("Ascended Piercing Beam discounts SP, deals 5 Guard Break dmg, and drains Ki to 0",
		GameManager.p1_data.current_sp == 0 and GameManager.p2_data.current_hp == 5 and GameManager.p1_data.current_ki == 0 and not GameManager.p1_data.is_ascended(),
		"p1_sp=%d p2_hp=%d p1_ki=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp, GameManager.p1_data.current_ki])

	# 3. Discharge works at 0 Ki at base stats
	GameManager.p1_data.current_sp = 2
	GameManager.p2_data.current_hp = 10
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	h._clash(h._action("Ki Barrage"), h._action("Basic Block"))
	h._check("Discharge Ki Barrage playable at 0 Ki (1 hit, 1 dmg blocked by Basic Block)",
		GameManager.p2_data.current_hp == 10 and GameManager.p1_data.current_sp == 1,
		"p2_hp=%d p1_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.current_sp])

	# 4. Discharge: Repeat adds free extra hits
	GameManager.p1_data.current_ki = 2
	GameManager.p1_data.current_sp = 1
	GameManager.p2_data.current_hp = 10
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	h._clash(h._action("Ki Barrage"), h._action("Basic Dodge"))
	# Cost 1 paid (sp->0), 2 Ki adds 2 free Repeat hits => 3 total hits * 1 dmg = 3 dmg (Basic Dodge only dodges cost<=2)
	h._check("Discharge: Repeat spends 2 Ki for 2 free extra hits (3 total dmg, 0 SP remaining)",
		GameManager.p1_data.current_sp == 0 and GameManager.p1_data.current_ki == 0 and GameManager.p2_data.current_hp == 7,
		"p1_sp=%d p1_ki=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p1_data.current_ki, GameManager.p2_data.current_hp])

	# 5. Discharge: Dodge scales dodge threshold with Ki
	h._setup_match(CharacterData.ClassType.ASCENDANT, 5, 3, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	GameManager.p1_data.current_ki = 2
	h._clash(h._action("Instant Transmission"), h._action("Basic Heavy"))
	# Basic Heavy costs 3; Instant Transmission base dodge 1 + 2 Ki = dodge 3 -> dodges completely!
	h._check("Discharge: Dodge scales with 2 Ki to dodge Cost 3 attack",
		GameManager.p1_data.current_hp == 5 and GameManager.p1_data.current_ki == 0,
		"p1_hp=%d p1_ki=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_ki])

	# 6. Ki Equipment modifiers (Weighted Gi starting_ki_bonus + Spirit Beads bonus_charge_value) & AscendantFrames
	h._setup_match(CharacterData.ClassType.ASCENDANT, 5, 3, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	var gi: EquipmentData = load("res://Data/Equipment/WeightedGi.tres") as EquipmentData
	var beads: EquipmentData = load("res://Data/Equipment/SpiritBeads.tres") as EquipmentData
	GameManager.p1_data.equipment = [gi, beads]
	GameManager.start_combat(GameManager.p1_data, GameManager.p2_data)
	GameManager.state.momentum = 5
	GameManager.state.current_combo_attacker = 2
	var start_ki_ok: bool = (GameManager.p1_data.current_ki == 1)
	h._clash(h._action("Meditative Guard"), h._action("Basic Light"))
	var frames_ok: bool = (ClassFactory.get_class_sprite_frames(CharacterData.ClassType.ASCENDANT) != null and ClassFactory.get_class_sprite_frames(CharacterData.ClassType.ASCENDANT).has_animation(&"super"))
	h._check("Ki Equipment (Weighted Gi + Spirit Beads) & AscendantFrames.tres work cleanly",
		start_ki_ok and GameManager.p1_data.current_ki == 3 and frames_ok,
		"start_ki_ok=%s end_ki=%d frames_ok=%s" % [str(start_ki_ok), GameManager.p1_data.current_ki, str(frames_ok)])


static func _test_shinobi_clone_smoke_and_ambush(h: Node) -> void:
	# 1. Clean Dodge creates Shadow Clone on Shinobi
	h._setup_match(CharacterData.ClassType.SHINOBI, 5, 4, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	h._clash(h._action("Basic Dodge"), h._action("Basic Light"))
	h._check("Shinobi clean Dodge spawns Shadow Clone",
		GameManager.p1_data.shadow_clone_active and GameManager.p1_data.current_hp == 5,
		"clone=%s hp=%d" % [str(GameManager.p1_data.shadow_clone_active), GameManager.p1_data.current_hp])

	# 2. Smoke creates Shadow Clone (without extra Opening); Ambush = +1 Dmg + Guard Break while keeping Clone
	h._setup_match(CharacterData.ClassType.SHINOBI, 5, 4, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	h._clash(h._action("Substitution"), h._action("Basic Light"))
	var clone_from_smoke: bool = GameManager.p1_data.shadow_clone_active and GameManager.state.p1_opening_stat == 0
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	h._clash(h._action("Kunai Toss"), h._action("Perfect Block"))
	h._check("Smoke + Ambush breaks Perfect Block for 1 dmg & keeps decoy Clone active",
		clone_from_smoke and GameManager.p2_data.current_hp == 9 and GameManager.p1_data.shadow_clone_active,
		"smoke=%s p2_hp=%d clone=%s" % [str(clone_from_smoke), GameManager.p2_data.current_hp, str(GameManager.p1_data.shadow_clone_active)])

	# 3. Shadow Clone Substitution absorbs 1 incoming damage on Defence
	h._setup_match(CharacterData.ClassType.SHINOBI, 5, 4, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	GameManager.p1_data.shadow_clone_active = true
	h._clash(h._action("Basic Positioning"), h._action("Basic Heavy"))
	h._check("Shadow Clone Substitution absorbs 1 incoming damage & consumes Clone",
		GameManager.p1_data.current_hp == 3 and not GameManager.p1_data.shadow_clone_active,
		"p1_hp=%d clone=%s" % [GameManager.p1_data.current_hp, str(GameManager.p1_data.shadow_clone_active)])

	# 4. P1/P2 Symmetry: Smoke creates Shadow Clone in Phase 1 before incoming damage for BOTH players
	var smoke_card_p1: ActionData = h._action("Smoke Bomb")
	if smoke_card_p1 == null:
		smoke_card_p1 = h._action("Substitution")
	var smoke_card_p2: ActionData = smoke_card_p1.duplicate() as ActionData
	h._setup_match(CharacterData.ClassType.SHINOBI, 5, 4, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	h._clash(smoke_card_p1, h._action("Basic Heavy"))
	var p1_hp_after: int = GameManager.p1_data.current_hp
	var p1_clone_after: bool = GameManager.p1_data.shadow_clone_active

	h._setup_match(CharacterData.ClassType.NONE, 10, 5, CharacterData.ClassType.SHINOBI, 5, 4, 3, 1)
	h._clash(h._action("Basic Heavy"), smoke_card_p2)
	var p2_hp_after: int = GameManager.p2_data.current_hp
	var p2_clone_after: bool = GameManager.p2_data.shadow_clone_active

	h._check("Smoke creates Shadow Clone in Phase 1 symmetrically for P1 and P2",
		p1_hp_after == 3 and not p1_clone_after and p2_hp_after == 3 and not p2_clone_after,
		"p1_hp=%d p1_clone=%s p2_hp=%d p2_clone=%s" % [p1_hp_after, str(p1_clone_after), p2_hp_after, str(p2_clone_after)])


static func _test_duelist_traps_and_mind_game(h: Node) -> void:
	# 1. Setting Trap: Block springs for 2 unblockable dmg when opponent plays Block
	h._setup_match(CharacterData.ClassType.DUELIST, 5, 4, CharacterData.ClassType.NONE, 10, 5, 3, 1)
	h._clash(h._action("Read the Room"), h._action("Basic Block"))
	var trap_armed: bool = (GameManager.state.p2_active_trap == ActionData.TrapCondition.BLOCK)
	h._clash(h._action("Basic Light"), h._action("Perfect Block"))
	h._check("Duelist Trap: Block springs through Perfect Block for 1 unblockable dmg & clears",
		trap_armed and GameManager.p2_data.current_hp == 9 and GameManager.state.p2_active_trap == ActionData.TrapCondition.NONE,
		"armed=%s p2_hp=%d trap_after=%d" % [str(trap_armed), GameManager.p2_data.current_hp, GameManager.state.p2_active_trap])

	# 2. Avoiding Trap triggers Mind Game passive (+1 SP: 2 SP - 1 Basic Light + 1 Mind Game = 2 SP)
	h._setup_match(CharacterData.ClassType.DUELIST, 5, 4, CharacterData.ClassType.NONE, 10, 5, 3, 1)
	GameManager.p1_data.current_sp = 2
	h._clash(h._action("Read the Room"), h._action("Basic Block"))
	h._clash(h._action("Basic Light"), h._action("Basic Dodge"))
	h._check("Duelist Mind Game grants +1 SP when opponent avoids Trap",
		GameManager.p1_data.current_sp == 2 and GameManager.p2_data.current_hp == 10 and GameManager.state.p2_active_trap == ActionData.TrapCondition.NONE,
		"p1_sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])

	# 3. Dodge prevents Trap from being placed
	h._setup_match(CharacterData.ClassType.DUELIST, 5, 4, CharacterData.ClassType.NONE, 10, 5, 3, 1)
	h._clash(h._action("Read the Room"), h._action("Basic Dodge"))
	h._check("Clean Dodge prevents Trap from being placed",
		GameManager.state.p2_active_trap == ActionData.TrapCondition.NONE,
		"p2_trap=%d" % GameManager.state.p2_active_trap)



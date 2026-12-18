extends RefCounted
class_name TestsAIAndReplay

const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")
const CombatEngineScript = preload("res://Scripts/Battle/CombatEngine.gd")

static func run(h: Node) -> void:
	# 8. Pure CombatEngine determinism & zero-mutation of input snapshot
	h._setup_match(CharacterData.ClassType.NONE, 10, 5, CharacterData.ClassType.NONE, 10, 5, 3, 1)
	var snap0: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var r1: Dictionary = CombatEngineScript.resolve_clash(snap0, {"card": h._action("Basic Heavy"), "rage": false}, {"card": h._action("Basic Block"), "rage": false})
	var r2: Dictionary = CombatEngineScript.resolve_clash(snap0, {"card": h._action("Basic Heavy"), "rage": false}, {"card": h._action("Basic Block"), "rage": false})
	var s1: CombatSnapshotScript = r1["snapshot"] as CombatSnapshotScript
	var s2: CombatSnapshotScript = r2["snapshot"] as CombatSnapshotScript
	h._check("CombatEngine is deterministic and never mutates input snapshot",
		int(snap0.p2["current_hp"]) == 10 and int(s1.p2["current_hp"]) == 8 and int(s2.p2["current_hp"]) == 8 and (r1["events"] as Array).size() == (r2["events"] as Array).size())

	# 9. BotDecisionMaker VERY_HARD avoids lethal Wall Crush via CombatEngine lookahead
	h._setup_match(CharacterData.ClassType.NONE, 1, 0, CharacterData.ClassType.NONE, 5, 5, 8, 2)
	GameManager.p1_data.deck = [h._action("Basic Parry"), h._action("Basic Block")]
	GameManager.p2_data.deck = [h._action("Basic Light")]
	var prev_diff: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_HARD
	var bot_pick: Dictionary = preload("res://Scripts/Battle/BotDecisionMaker.gd").choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.DEFENCE, false, 99, 0, false, 0, false, 0
	)
	GameManager.ai_difficulty = prev_diff
	var picked_c: ActionData = bot_pick.get("card", null) as ActionData
	h._check("VERY_HARD bot avoids lethal Wall Crush at Wall 8 (picks Basic Block over Basic Parry)",
		picked_c != null and picked_c.display_name == "Basic Block",
		"picked=%s" % (picked_c.display_name if picked_c else "null"))

	# 10. Quick Match Arena Hazards toggle activates/deactivates outside Circuit mode
	var prev_qm_haz: bool = GameManager.quick_match_hazards_enabled
	RunManager.is_arcade_mode = false
	GameManager.apply_environment_rules("Cage")
	GameManager.quick_match_hazards_enabled = true
	var haz_on: Dictionary = GameManager.get_active_arena_hazard()
	GameManager.quick_match_hazards_enabled = false
	var haz_off: Dictionary = GameManager.get_active_arena_hazard()
	GameManager.quick_match_hazards_enabled = prev_qm_haz
	h._check("Quick Match Arena Hazards toggle controls get_active_arena_hazard() outside Circuit",
		str(haz_on.get("id", "")) == "ELECTRIFIED_CAGE" and haz_off.is_empty())

	# 11. CombatSnapshot.compute_checksum() is deterministic and detects state changes
	var cs_a: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var cs_b: CombatSnapshotScript = cs_a.clone() as CombatSnapshotScript
	var h_a: int = cs_a.compute_checksum()
	var h_b: int = cs_b.compute_checksum()
	cs_b.p1["current_hp"] = int(cs_b.p1["current_hp"]) - 1
	var h_c: int = cs_b.compute_checksum()
	h._check("CombatSnapshot.compute_checksum() is deterministic and sensitive to state changes",
		h_a == h_b and h_a != h_c)

	# 12. Heavy bot uses Rage for a lethal Repeat kill shot when SP alone only affords 1 hit
	h._setup_match(CharacterData.ClassType.HEAVY, 6, 2, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	GameManager.p1_data.can_pay_with_hp = true
	var rage_repeat: ActionData = h._action("Basic Light")
	rage_repeat.display_name = "Test Rage Repeat"
	rage_repeat.cost = 2
	rage_repeat.damage = 1
	rage_repeat.repeat_count = 2
	rage_repeat.is_opener = true
	var basic_light: ActionData = h._action("Basic Light")
	GameManager.p1_data.deck = [basic_light, rage_repeat]
	GameManager.p2_data.deck = [h._action("Basic Light")]
	var prev_d_rage: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.HARD
	var rage_pick: Dictionary = BotDecisionMaker.choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.OFFENCE, false, 99, 0, false, 0
	)
	GameManager.ai_difficulty = prev_d_rage
	var rage_extra: Dictionary = rage_pick.get("extra", {}) as Dictionary
	var rage_card: ActionData = rage_pick.get("card", null) as ActionData
	h._check("Heavy bot uses Rage for lethal Repeat kill shot when SP alone only affords 1 hit",
		rage_card != null and rage_card.display_name == "Test Rage Repeat" and bool(rage_extra.get("rage", false)),
		"card=%s extra=%s" % [rage_card.display_name if rage_card else "null", str(rage_extra)])

	# 13. VERY_EASY Boss Phase II does not self-crush via inverted lookahead
	h._setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 4, 5, 1, 1)
	var boss_mod: BossModifierData = BossModifierData.new()
	GameManager.p2_data.equipment = [boss_mod]
	GameManager.p2_data.max_hp = 10
	GameManager.p2_data.current_hp = 4
	var fb_boss: ActionData = h._action("Basic Block")
	fb_boss.display_name = "Test Boss Fall Back"
	fb_boss.block_value = 0
	fb_boss.fall_back_value = 2
	var blk_boss: ActionData = h._action("Basic Block")
	GameManager.p2_data.deck = [fb_boss, blk_boss]
	GameManager.p1_data.deck = [h._action("Basic Light")]
	var prev_d_boss: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_EASY
	var safe_picks: int = 0
	for _trial: int in range(25):
		var boss_pick: Dictionary = BotDecisionMaker.choose_action(
			GameManager.p2_data, GameManager.p1_data, 2, ActionData.Type.DEFENCE, false, 99, 0, false, 0
		)
		var boss_card: ActionData = boss_pick.get("card", null) as ActionData
		if boss_card != null and boss_card.fall_back_value == 0:
			safe_picks += 1
	GameManager.ai_difficulty = prev_d_boss
	h._check("VERY_EASY Boss Phase II avoids Wall 1 self-crush (no inverted lookahead)",
		safe_picks >= 15,
		"safe_picks=%d/25" % safe_picks)

	# 14. Personality lookahead weights differentiate Aggressive vs Defensive
	var ai_agg: AIAggressive = AIAggressive.new()
	var ai_def: AIDefensive = AIDefensive.new()
	h._check("Personality lookahead weights differentiate Aggressive vs Defensive",
		ai_agg.sim_w_dmg > ai_def.sim_w_dmg and ai_def.sim_risk_aversion > ai_agg.sim_risk_aversion,
		"agg_dmg=%.1f def_dmg=%.1f agg_risk=%.2f def_risk=%.2f" % [ai_agg.sim_w_dmg, ai_def.sim_w_dmg, ai_agg.sim_risk_aversion, ai_def.sim_risk_aversion])

	# 15. AIAdaptive rolling habit window decays beyond 8 turns and weights repeated archetypes
	AIAdaptive.reset_habits()
	var blk_h: ActionData = h._action("Basic Block")
	var lgt_h: ActionData = h._action("Basic Light")
	for _i: int in range(4):
		AIAdaptive.record_opponent_card(1, blk_h)
	for _i: int in range(8):
		AIAdaptive.record_opponent_card(1, lgt_h)
	var habits_after: Dictionary = AIAdaptive.get_habits_for(1)
	var w_lgt: float = AIAdaptive.get_card_habit_weight(1, lgt_h)
	var w_blk: float = AIAdaptive.get_card_habit_weight(1, blk_h)
	h._check("AIAdaptive rolling 8-turn window forgets old habits and boosts current archetype weight",
		int(habits_after.get("total", 0)) == 8 and int(habits_after.get("block", 1)) == 0 and w_lgt > w_blk,
		"total=%d blk=%d w_lgt=%.2f w_blk=%.2f" % [int(habits_after.get("total", 0)), int(habits_after.get("block", -1)), w_lgt, w_blk])

	# 16. CombatEngine choreography payload classifies all 3-beat exchange outcomes accurately
	h._setup_match(CharacterData.ClassType.NONE, 10, 6, CharacterData.ClassType.NONE, 10, 6, 3, 1)
	var ch_snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript

	var c_blk: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": h._action("Basic Light"), "rage": false}, {"card": h._action("Basic Block"), "rage": false})).get("choreography", {}) as Dictionary
	var c_gb: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": h._action("Basic Technical"), "rage": false}, {"card": h._action("Basic Block"), "rage": false})).get("choreography", {}) as Dictionary
	var c_pry: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": h._action("Basic Heavy"), "rage": false}, {"card": h._action("Basic Parry"), "rage": false})).get("choreography", {}) as Dictionary
	var c_ddg: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": h._action("Basic Light"), "rage": false}, {"card": h._action("Basic Dodge"), "rage": false})).get("choreography", {}) as Dictionary

	var flurry_card: ActionData = h._action("Basic Light")
	flurry_card.display_name = "Test Flurry 3"
	flurry_card.repeat_count = 3
	var c_flurry: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": flurry_card, "rage": false}, {"card": h._action("Basic Positioning"), "rage": false})).get("choreography", {}) as Dictionary

	h._setup_match(CharacterData.ClassType.NONE, 10, 6, CharacterData.ClassType.NONE, 10, 6, 1, 1)
	var wc_snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var c_wc: Dictionary = (CombatEngineScript.resolve_clash(wc_snap, {"card": h._action("Basic Light"), "rage": false}, {"card": h._action("Basic Positioning"), "rage": false})).get("choreography", {}) as Dictionary

	h._check("CombatEngine choreography classifies block, guard_break, parry, dodge, flurry, and wall_crush",
		str(c_blk.get("outcome_kind", "")) == "block" and int(c_blk.get("initiator_id", 0)) == 1 and bool(c_blk.get("p1_blocked", false)) and int(c_blk.get("p1_dmg", -1)) == 0
		and str(c_gb.get("outcome_kind", "")) == "guard_break" and bool(c_gb.get("p1_guard_broken", false)) and int(c_gb.get("p1_dmg", 0)) > 0
		and str(c_pry.get("outcome_kind", "")) == "parry" and bool(c_pry.get("p2_parry", false)) and int(c_pry.get("post_mom", 0)) > int(c_pry.get("pre_mom", 0))
		and str(c_ddg.get("outcome_kind", "")) == "dodge" and bool(c_ddg.get("p1_dodged", false)) and int(c_ddg.get("p1_dmg", -1)) == 0
		and str(c_flurry.get("outcome_kind", "")) == "flurry" and int(c_flurry.get("p1_hits", 0)) == 3
		and str(c_wc.get("outcome_kind", "")) == "wall_crush" and int(c_wc.get("wall_crush_target", 0)) == 2,
		"blk=%s gb=%s pry=%s ddg=%s flr=%s wc=%s" % [str(c_blk), str(c_gb), str(c_pry), str(c_ddg), str(c_flurry), str(c_wc)])

	# 17. BattleStageController.compute_reveal_plan sequences Attack -> Defence -> Result and splits Supers cleanly
	var rp_off: ActionData = h._action("Basic Light")
	var rp_def: ActionData = h._action("Basic Block")
	var plan_seq: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_def, { "outcome_kind": "block", "initiator_id": 1, "winner_id": 1 }, 1.0)
	var rp_def_super: ActionData = h._action("Basic Block")
	rp_def_super.is_super = true
	var plan_def_sup: Dictionary = BattleStageController.compute_reveal_plan(rp_def_super, rp_off, { "outcome_kind": "hit", "initiator_id": 2, "winner_id": 2 }, 1.0)
	var plan_trade: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_off, { "outcome_kind": "trade", "initiator_id": 0, "winner_id": 1 }, 1.0)
	h._check("BattleStageController.compute_reveal_plan sequences Attack -> Defence -> Result",
		not bool(plan_seq.get("simultaneous_reveal", true))
		and int(plan_seq.get("first_id", 0)) == 1 and int(plan_seq.get("second_id", 0)) == 2
		and float(plan_seq.get("t_beat2_total", 0.0)) > 0.0
		and not bool(plan_def_sup.get("simultaneous_reveal", true))
		and int(plan_def_sup.get("first_id", 0)) == 2 and int(plan_def_sup.get("second_id", 0)) == 1
		and is_zero_approx(float(plan_def_sup.get("first_super_sec", 1.0)))
		and float(plan_def_sup.get("second_super_sec", 0.0)) > 0.5
		and bool(plan_trade.get("simultaneous_reveal", false))
		and is_zero_approx(float(plan_trade.get("t_beat2_total", 1.0))),
		"seq=%s sup=%s trd=%s" % [str(plan_seq), str(plan_def_sup), str(plan_trade)])

	# 18. 0.5x combat speed cycling, persistence clamp, and slower 1.0x reveal timing
	var prev_spd_test: float = SettingsManager.get_combat_speed()
	var cycle_ok: bool = (
		is_equal_approx(SettingsManager.get_next_combat_speed(0.5), 1.0)
		and is_equal_approx(SettingsManager.get_next_combat_speed(1.0), 1.5)
		and is_equal_approx(SettingsManager.get_next_combat_speed(1.5), 2.0)
		and is_equal_approx(SettingsManager.get_next_combat_speed(2.0), 0.5)
	)
	SettingsManager.update_combat_speed(0.5)
	var half_spd: float = SettingsManager.get_combat_speed()
	SettingsManager.update_combat_speed(prev_spd_test)
	var plan_1x: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_def, { "outcome_kind": "block", "initiator_id": 1, "winner_id": 1 }, 1.0)
	var plan_half: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_def, { "outcome_kind": "block", "initiator_id": 1, "winner_id": 1 }, 2.0)
	var dur_1x: float = float(plan_1x.get("total_duration", 0.0))
	var dur_half: float = float(plan_half.get("total_duration", 0.0))
	h._check("SettingsManager supports 0.5x speed cycle and compute_reveal_plan scales slower 1.0x timing",
		cycle_ok and is_equal_approx(half_spd, 0.5) and dur_1x >= 1.4 and dur_1x <= 1.8 and dur_half > dur_1x,
		"cycle=%s half=%.2f dur_1x=%.2f dur_half=%.2f" % [str(cycle_ok), half_spd, dur_1x, dur_half])

	# 19. CombatEngine outcome_banner tape_entry includes enriched replay fields
	var banner_entry: Dictionary = {}
	var ce_res: Dictionary = CombatEngineScript.resolve_clash(ch_snap, {"card": h._action("Basic Technical"), "rage": false}, {"card": h._action("Basic Block"), "rage": false})
	for ev_v: Variant in (ce_res.get("events", []) as Array):
		if ev_v is Dictionary and str((ev_v as Dictionary).get("type", "")) == "outcome_banner":
			banner_entry = (ev_v as Dictionary).get("tape_entry", {}) as Dictionary
			break
	h._check("CombatEngine outcome_banner tape_entry includes enriched replay fields",
		str(banner_entry.get("outcome", "")) == "guard_break"
		and int(banner_entry.get("initiator_id", 0)) == 1
		and int(banner_entry.get("p1_hits", 0)) == 1
		and bool(banner_entry.get("p1_guard_broken", false)),
		"entry=%s" % str(banner_entry))

	# 20. FightTapeStore.compute_compubox_stats handles mixed enriched + legacy entries
	var mix_tape: Dictionary = FightTapeStore.begin_tape("Crash", "Heavy", 8, 5, "Kaiji", "Quick", 6, 5, "Ring", 6)
	FightTapeStore.record_clash(mix_tape, {
		"p1_card": "Basic Light", "p2_card": "Basic Dodge",
		"p1_hp": 8, "p1_sp": 4, "p2_hp": 6, "p2_sp": 4,
		"pre_mom": 3, "post_mom": 4, "p1_dmg": 0, "p2_dmg": 0,
		"headline": "DODGED!", "tags": ["DODGE"],
	})
	FightTapeStore.record_clash(mix_tape, {
		"p1_card": "Basic Technical", "p2_card": "Basic Block",
		"p1_hp": 8, "p1_sp": 2, "p2_hp": 4, "p2_sp": 5,
		"pre_mom": 3, "post_mom": 2, "p1_dmg": 2, "p2_dmg": 0,
		"headline": "GUARD BROKEN!", "tags": ["GUARD BREAK"],
		"outcome": "guard_break", "initiator_id": 1, "p1_guard_broken": true,
	})
	FightTapeStore.record_clash(mix_tape, {
		"p1_card": "Basic Heavy", "p2_card": "Basic Parry",
		"p1_hp": 8, "p1_sp": 0, "p2_hp": 4, "p2_sp": 5,
		"pre_mom": 2, "post_mom": 5, "p1_dmg": 0, "p2_dmg": 0,
		"headline": "PARRIED!", "tags": ["PARRY"],
		"outcome": "parry", "initiator_id": 1, "p2_parry": true,
	})
	FightTapeStore.record_clash(mix_tape, {
		"p1_card": "Basic Positioning", "p2_card": "Basic Light",
		"p1_hp": 7, "p1_sp": 1, "p2_hp": 4, "p2_sp": 4,
		"pre_mom": 6, "post_mom": 6, "p1_dmg": 0, "p2_dmg": 1,
		"headline": "WALL CRUSH!", "tags": ["WALL CRUSH"],
		"outcome": "wall_crush", "initiator_id": 2, "wall_crush": 1,
	})
	mix_tape["winner_id"] = 2
	mix_tape["turning_point_clash"] = FightTapeStore.compute_turning_point(mix_tape)

	var cb_stats: Dictionary = FightTapeStore.compute_compubox_stats(mix_tape)
	h._check("FightTapeStore.compute_compubox_stats computes damage, ring control, stops, counters, and runs",
		int(cb_stats.get("total_clashes", 0)) == 4
		and int(cb_stats.get("p1_damage", -1)) == 2 and int(cb_stats.get("p2_damage", -1)) == 1
		and int(cb_stats.get("p1_ring_control_pct", -1)) == 25 and int(cb_stats.get("p2_ring_control_pct", -1)) == 75
		and int(cb_stats.get("p2_def_attempts", -1)) == 3 and int(cb_stats.get("p2_def_stops", -1)) == 2
		and int(cb_stats.get("p2_counters", -1)) == 2
		and int(cb_stats.get("p1_guard_breaks", -1)) == 1 and int(cb_stats.get("p2_wall_crushes", -1)) == 1
		and int(cb_stats.get("p2_best_run", -1)) >= 2,
		"cb=%s" % str(cb_stats))

	# 21. FightTapeStore.build_clash_breakdown produces analyst notes for key outcome kinds
	var bd_ddg: Dictionary = FightTapeStore.build_clash_breakdown(mix_tape, 0)
	var bd_gb: Dictionary = FightTapeStore.build_clash_breakdown(mix_tape, 1)
	var bd_pry: Dictionary = FightTapeStore.build_clash_breakdown(mix_tape, 2)
	var bd_wc: Dictionary = FightTapeStore.build_clash_breakdown(mix_tape, 3)
	h._check("FightTapeStore.build_clash_breakdown builds non-empty summaries and counterplay for all outcomes",
		str(bd_ddg.get("summary", "")) != "" and str(bd_ddg.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_gb.get("summary", "")).find("Guard") != -1 and str(bd_gb.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_pry.get("summary", "")).find("read") != -1 and str(bd_pry.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_wc.get("summary", "")).find("Wall Crush") != -1 and str(bd_wc.get("counterplay", "")).find("What Beat It") != -1)

	# 22. FightTapeViewer mounts, auto-plays reel safely in headless mode, and frees cleanly
	var ftv: FightTapeViewer = FightTapeViewer.open_in(h, mix_tape, true)
	var ftv_ok: bool = (ftv != null and is_instance_valid(ftv) and ftv._clashes.size() == 4)
	if ftv != null:
		h.remove_child(ftv)
		ftv.free()
	h._check("FightTapeViewer mounts, initializes FightTapeStage + FightTapeGraph, and frees cleanly", ftv_ok)


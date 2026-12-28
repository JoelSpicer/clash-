extends RefCounted
class_name TestsMetaAndEconomy

static func run(h: Node) -> void:
	_test_run_save_load_roundtrip(h)
	_test_match_telemetry_and_achievements(h)
	_test_custom_fighter_store_and_sandbox(h)
	_test_fight_tape_gauntlet_and_daily_challenge(h)
	_test_new_feature_suite(h)
	_test_packs_bounties_recipes_and_ftue(h)

static func _test_run_save_load_roundtrip(h: Node) -> void:
	var test_name: String = "__regression_roundtrip_test"
	var test_file: String = test_name + ".tres"
	var p: CharacterData = ClassFactory.create_character(CharacterData.ClassType.HEAVY, test_name)
	var sponsor: SponsorData = load("res://Data/Sponsors/TitanDemolitions.tres") as SponsorData

	RunManager.current_run_name = test_name
	RunManager.current_level = 4
	RunManager.current_map_index = 3
	RunManager.leagues_completed = 2
	RunManager.current_rerolls = 5
	RunManager.active_gym_buff = "iron_stance"
	RunManager.next_fight_statuses = ["Injured"]
	RunManager.is_boss_match = true
	RunManager.is_rival_match = false
	RunManager.pending_league_victory = true
	RunManager.reward_tokens_granted = true
	RunManager.active_sponsor = sponsor
	RunManager.player_run_data = p
	RunManager.player_owned_tree_ids = [76, 66]
	RunManager.tournament_map = []
	RunManager.save_run()

	var loaded: RunSaveData = RunManager.peek_save_file(test_file)
	var ok: bool = (
		loaded != null
		and loaded.run_name == test_name
		and loaded.current_level == 4
		and loaded.leagues_completed == 2
		and loaded.current_rerolls == 5
		and loaded.active_gym_buff == "iron_stance"
		and loaded.next_fight_statuses.has("Injured")
		and loaded.is_boss_match
		and loaded.pending_league_victory
		and loaded.reward_tokens_granted
		and loaded.active_sponsor != null
		and loaded.active_sponsor.item_name == sponsor.item_name
	)
	h._check("RunSaveData roundtrip preserves sponsor, league, rerolls, gym buff, statuses, boss & pending victory flags", ok)

	# Verify CACHE_MODE_IGNORE: overwriting the same file reflects updated level immediately
	RunManager.current_level = 7
	RunManager.pending_league_victory = false
	RunManager.save_run()
	var reloaded: RunSaveData = RunManager.peek_save_file(test_file)
	h._check("RunSaveManager bypasses resource cache on overwrite (level 4 -> 7)",
		reloaded != null and reloaded.current_level == 7 and not reloaded.pending_league_victory,
		"level=%s" % str(reloaded.current_level if reloaded else -1))
	RunManager.delete_save_file(test_file)


static func _test_match_telemetry_and_achievements(h: Node) -> void:
	if RunManager.meta_data == null or RunManager.telemetry == null:
		h._check("Telemetry & Meta initialized", false)
		return

	# Reset isolated in-memory meta snapshot for deterministic achievement verification
	RunManager.meta_data.career_stats = h.MatchTelemetryScript.new_stats_bucket()
	RunManager.meta_data.match_history.clear()
	RunManager.meta_data.unlocked_achievements.clear()
	RunManager.meta_data.completed_trials.clear()
	RunManager.meta_data.circuit_tokens = 0
	RunManager.meta_data.active_title = ""

	RunManager.telemetry._enabled_in_headless_tests = true
	h._setup_match(CharacterData.ClassType.HEAVY, 5, 5, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	h._clash(h._action("Basic Heavy"), h._action("Basic Reversal"))
	RunManager.telemetry._enabled_in_headless_tests = false

	var ms: Dictionary = RunManager.last_match_summary
	h._check("MatchTelemetry records clashes, damage_dealt, flawless win, and match_history",
		int(ms.get("clashes", 0)) == 1 and int(ms.get("damage_dealt", 0)) == 3 and int(ms.get("flawless_wins", 0)) == 1 and RunManager.meta_data.match_history.size() == 1,
		"ms=%s hist=%d" % [str(ms), RunManager.meta_data.match_history.size()])
	var tl: Array = ms.get("timeline", []) as Array
	var tl_bb: String = h.MatchTelemetryScript.format_timeline_bbcode(ms)
	h._check("MatchTelemetry records Key Clash timeline & formats BBCode",
		tl.size() == 1 and int(ms.get("key_clash_index", -1)) == 0 and "KEY CLASH #1" in tl_bb,
		"tl=%d key=%d" % [tl.size(), int(ms.get("key_clash_index", -1))])

	var expected_ach_tokens: int = 20 if ("custom_crafter" in RunManager.meta_data.unlocked_achievements) else 15
	h._check("AchievementManager unlocks First Blood & Untouchable and grants 15T once (no double grant)",
		"first_blood" in RunManager.meta_data.unlocked_achievements
		and "untouchable" in RunManager.meta_data.unlocked_achievements
		and RunManager.meta_data.circuit_tokens == expected_ach_tokens,
		"unlocked=%s tokens=%d" % [str(RunManager.meta_data.unlocked_achievements), RunManager.meta_data.circuit_tokens])

	var second_pass: Array[Dictionary] = h.AchievementManagerScript.evaluate(RunManager, RunManager.meta_data, 0, false)
	var titles: Array[String] = h.AchievementCatalogScript.get_unlocked_titles(RunManager.meta_data)
	h._check("AchievementManager prevents duplicate unlocks & exposes unlocked VS Titles",
		second_pass.is_empty() and "Untouchable" in titles and "Contender" in titles,
		"second=%d titles=%s" % [second_pass.size(), str(titles)])


static func _test_custom_fighter_store_and_sandbox(h: Node) -> void:
	var test_id: String = "__regression_custom_fighter"
	var class_pool: Array[ActionData] = h.CustomFighterStoreScript.get_legal_card_pool(CharacterData.ClassType.QUICK, false)
	var sandbox_pool: Array[ActionData] = h.CustomFighterStoreScript.get_legal_card_pool(CharacterData.ClassType.QUICK, true)
	h._check("CustomFighterStore Sandbox pool strictly expands beyond single-class pool",
		sandbox_pool.size() > class_pool.size() and class_pool.size() >= 8,
		"class=%d sandbox=%d" % [class_pool.size(), sandbox_pool.size()])

	# Verify Point-Buy budget clamping (Veteran = 5 pts max; passing 10+10 must clamp cleanly to 5 total)
	var payload: Dictionary = {
		"id": test_id,
		"name": "Regression Custom",
		"class_type": int(CharacterData.ClassType.QUICK),
		"point_tier": "veteran",
		"bonus_hp": 4,
		"bonus_sp": 9,
		"is_sandbox": true,
		"deck_cards": ["Basic Light", "Basic Block", "Drop Kick", "Roll Punch"],
	}
	var err: Error = h.CustomFighterStoreScript.save_fighter(payload)
	var loaded: Dictionary = h.CustomFighterStoreScript.load_fighter_file(h.CustomFighterStoreScript.CUSTOM_DIR + test_id + ".json")
	var built: CharacterData = h.CustomFighterStoreScript.build_character_data(loaded)
	var base_quick: CharacterData = ClassFactory.create_character(CharacterData.ClassType.QUICK, "Base", false)

	h._check("CustomFighterStore JSON roundtrip clamps Point-Buy tier & builds playable Sandbox fighter",
		err == OK
		and bool(loaded.get("is_sandbox", false))
		and int(loaded.get("bonus_hp", 0)) == 4
		and int(loaded.get("bonus_sp", 0)) == 1
		and built != null
		and built.max_hp == base_quick.max_hp + 4
		and built.max_sp == base_quick.max_sp + 1
		and built.deck.size() == 4
		and h.CustomFighterStoreScript.get_origin_tag(true) == "Custom · Sandbox",
		"loaded=%s" % str(loaded))

	h.CustomFighterStoreScript.delete_fighter(test_id)


static func _test_fight_tape_gauntlet_and_daily_challenge(h: Node) -> void:
	# 1. FightTapeStore: rolling cap of 5, turning point, & JSON roundtrip
	var tmp_tape_path: String = "user://__regression_fight_tapes.json"
	if FileAccess.file_exists(tmp_tape_path):
		DirAccess.remove_absolute(tmp_tape_path)
	for _i: int in range(6):
		var t: Dictionary = FightTapeStore.begin_tape("P1", "Heavy", 6, 4, "P2", "Quick", 5, 4, "Dojo", 8)
		FightTapeStore.record_clash(t, {"p1_card": "Basic Light", "p2_card": "Basic Block", "p1_hp": 6, "p1_sp": 3, "p2_hp": 5, "p2_sp": 4, "pre_mom": 0, "post_mom": 4, "p1_dmg": 0, "p2_dmg": 0, "headline": "BLOCKED", "tags": []})
		FightTapeStore.record_clash(t, {"p1_card": "Basic Heavy", "p2_card": "Basic Reversal", "p1_hp": 6, "p1_sp": 0, "p2_hp": 2, "p2_sp": 4, "pre_mom": 4, "post_mom": 1, "p1_dmg": 3, "p2_dmg": 0, "headline": "CLEAN HIT", "tags": ["WALL CRUSH"]})
		FightTapeStore.finish_and_save_tape(t, 1, tmp_tape_path)
	var loaded_tapes: Array[Dictionary] = FightTapeStore.load_tapes(tmp_tape_path)
	h._check("FightTapeStore caps rolling history at 5 & detects turning point clash",
		loaded_tapes.size() == 5 and int(loaded_tapes[0].get("turning_point_clash", 0)) == 2,
		"count=%d tp=%s" % [loaded_tapes.size(), str(loaded_tapes[0].get("turning_point_clash", 0) if not loaded_tapes.is_empty() else 0)])
	if FileAccess.file_exists(tmp_tape_path):
		DirAccess.remove_absolute(tmp_tape_path)

	# 2. GameManager live Fight Tape capture on KO
	h._setup_match(CharacterData.ClassType.HEAVY, 6, 5, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	h._clash(h._action("Basic Heavy"), h._action("Basic Reversal"))
	h._check("GameManager records live Fight Tape clashes & saves last_completed_fight_tape on KO",
		not GameManager.last_completed_fight_tape.is_empty()
		and (GameManager.last_completed_fight_tape.get("clashes", []) as Array).size() == 1
		and int(GameManager.last_completed_fight_tape.get("winner_id", 0)) == 1,
		"tape_win=%s" % str(GameManager.last_completed_fight_tape.get("winner_id", 0)))

	# 3. GauntletStore: run lifecycle, boss-every-3rd-bout, pitstop, & JSON roundtrip
	var tmp_gauntlet_path: String = "user://__regression_gauntlet.json"
	if FileAccess.file_exists(tmp_gauntlet_path):
		DirAccess.remove_absolute(tmp_gauntlet_path)
	var gstore: Dictionary = GauntletStore.load_store(tmp_gauntlet_path)
	gstore["active_run"] = GauntletStore.create_new_run(CharacterData.ClassType.PATIENT, GameManager.Difficulty.MEDIUM)
	gstore = GauntletStore.record_bout_victory(gstore, 2, tmp_gauntlet_path)
	gstore = GauntletStore.apply_pitstop_choice(gstore, "heal", "", -1, tmp_gauntlet_path)
	var reloaded_g: Dictionary = GauntletStore.load_store(tmp_gauntlet_path)
	h._check("GauntletStore tracks streak, boss-every-3rd-bout, pitstop heal, & JSON roundtrip",
		int(reloaded_g.get("best_streak", 0)) == 1
		and int((reloaded_g.get("active_run", {}) as Dictionary).get("current_hp", 0)) == 5
		and not bool((reloaded_g.get("active_run", {}) as Dictionary).get("needs_pitstop", true))
		and GauntletStore.is_boss_bout(3) and not GauntletStore.is_boss_bout(2),
		"g=%s" % str(reloaded_g.get("best_streak", 0)))
	if FileAccess.file_exists(tmp_gauntlet_path):
		DirAccess.remove_absolute(tmp_gauntlet_path)

	# 4. DailyChallengeStore: deterministic date seeding & 5-bout ladder clear
	var cfg_a: Dictionary = DailyChallengeStore.get_daily_config("2026-12-03")
	var cfg_b: Dictionary = DailyChallengeStore.get_daily_config("2026-12-03")
	h._check("DailyChallengeStore generates identical deterministic config for the same date",
		int(cfg_a.get("seed", 0)) == int(cfg_b.get("seed", -1))
		and str((cfg_a.get("mutator", {}) as Dictionary).get("id", "")) == str((cfg_b.get("mutator", {}) as Dictionary).get("id", ""))
		and (cfg_a.get("bouts", []) as Array).size() == 5,
		"seedA=%s seedB=%s" % [str(cfg_a.get("seed", 0)), str(cfg_b.get("seed", 0))])

	var tmp_daily_path: String = "user://__regression_daily.json"
	if FileAccess.file_exists(tmp_daily_path):
		DirAccess.remove_absolute(tmp_daily_path)
	var dstore: Dictionary = DailyChallengeStore.load_store(tmp_daily_path)
	dstore = DailyChallengeStore.start_attempt(dstore, "2026-12-03", CharacterData.ClassType.QUICK, tmp_daily_path)
	var final_res: Dictionary = {}
	for _b: int in range(5):
		final_res = DailyChallengeStore.record_bout_win(dstore, tmp_daily_path)
	h._check("DailyChallengeStore clears 5-bout ladder, grants first_clear_today, & increments streak",
		bool(final_res.get("cleared_daily", false))
		and bool(final_res.get("first_clear_today", false))
		and int(dstore.get("daily_streak", 0)) == 1,
		"res=%s" % str(final_res))
	if FileAccess.file_exists(tmp_daily_path):
		DirAccess.remove_absolute(tmp_daily_path)

	# 5. Live Daily Mutator (GLASS_CANNON) applies +1 dmg & -1 max HP, and does NOT leak when disabled
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	RunManager.is_daily_mode = true
	RunManager.active_daily_mutator = "GLASS_CANNON"
	GameManager.reset_combat()
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	var glass_hp_ok: bool = (GameManager.p1_data.max_hp == 4 and GameManager.p2_data.max_hp == 4)
	h._clash(h._action("Basic Light"), h._action("Basic Reversal"))
	h._check("Daily Mutator GLASS_CANNON reduces max HP by 1 and adds +1 dmg (1->2 dmg)",
		glass_hp_ok and GameManager.p2_data.current_hp == 2,
		"hp_ok=%s p2_hp=%d" % [str(glass_hp_ok), GameManager.p2_data.current_hp])

	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	h._setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	h._clash(h._action("Basic Light"), h._action("Basic Reversal"))
	h._check("Daily Mutator does NOT leak when RunManager.is_daily_mode == false",
		GameManager.p1_data.max_hp == 5 and GameManager.p2_data.current_hp == 4,
		"p1_max=%d p2_hp=%d" % [GameManager.p1_data.max_hp, GameManager.p2_data.current_hp])

	# 6. VERY_HARD AI avoids Fall Back wall-crush when pinned on own wall
	h._setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 1, 1)
	var fb_card: ActionData = h._action("Basic Block")
	fb_card.display_name = "Test Fall Back"
	fb_card.block_value = 0
	fb_card.fall_back_value = 2
	var blk_card: ActionData = h._action("Basic Block")
	GameManager.p2_data.deck = [fb_card, blk_card]
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_HARD
	GameManager.state.momentum = 1
	GameManager.state.current_combo_attacker = 1
	var vh_pick: Dictionary = BotDecisionMaker.choose_action(
		GameManager.p2_data, GameManager.p1_data, 2, ActionData.Type.DEFENCE, false, 99, 0, false, 0
	)
	var picked_card: ActionData = vh_pick.get("card") as ActionData
	h._check("VERY_HARD AI avoids Fall Back self-crush when pinned on own wall",
		picked_card != null and picked_card.fall_back_value == 0,
		"picked=%s" % (picked_card.display_name if picked_card != null else "null"))
	GameManager.ai_difficulty = GameManager.Difficulty.MEDIUM

	# 7. EventRoom expanded Circuit encounter pool
	var ev_script: Script = load("res://Scripts/EventRoom.gd") as Script
	var ev_ids: Array = ev_script.get("EVENT_IDS") if ev_script != null else []
	h._check("EventRoom registers 10+ Circuit encounter events",
		ev_ids.size() >= 10,
		"count=%d" % ev_ids.size())

	# 8. Multi-from-Multi is forbidden (prevents infinite Multi self-loop)
	h._setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	var multi_a: ActionData = h._action("Basic Light")
	multi_a.display_name = "Test Multi A"
	multi_a.cost = 0
	multi_a.multi_limit = 2
	var multi_b: ActionData = h._action("Basic Light")
	multi_b.display_name = "Test Multi B"
	multi_b.cost = 0
	multi_b.multi_limit = 2
	h._clash(multi_a, h._action("Basic Block"))
	var c_after_multi: Dictionary = CombatRules.get_player_constraints(1)
	var eval_chain: Dictionary = CombatRules.evaluate_card_legality(GameManager.p1_data, multi_b, c_after_multi)
	h._check("Multi action cannot be chained from another Multi action",
		bool(c_after_multi.get("forbid_multi", false))
		and not bool(eval_chain.get("valid", true))
		and str(eval_chain.get("reason", "")) == "no_chain_multi",
		"forbid=%s eval=%s" % [str(c_after_multi.get("forbid_multi", false)), str(eval_chain)])

	# 9. FighterAnimResolver maps all canonical archetypes accurately
	var a_light: ActionData = h._action("Basic Light")
	var a_heavy: ActionData = h._action("Basic Heavy")
	var a_block: ActionData = h._action("Basic Block")
	var a_parry: ActionData = h._action("Basic Parry")
	var a_dodge: ActionData = h._action("Basic Dodge")
	var a_super: ActionData = h._action("Basic Heavy")
	a_super.is_super = true
	var a_flurry: ActionData = h._action("Basic Light")
	a_flurry.repeat_count = 2
	h._check("FighterAnimResolver maps Light/Heavy/Block/Parry/Dodge/Super/Flurry cleanly",
		FighterAnimResolver.resolve_action_anim(a_light) == &"strike_light"
		and FighterAnimResolver.resolve_action_anim(a_heavy) == &"strike_heavy"
		and FighterAnimResolver.resolve_action_anim(a_block) == &"block"
		and FighterAnimResolver.resolve_action_anim(a_parry) == &"parry"
		and FighterAnimResolver.resolve_action_anim(a_dodge) == &"dodge"
		and FighterAnimResolver.resolve_action_anim(a_super) == &"super"
		and FighterAnimResolver.resolve_action_anim(a_flurry) == &"strike_flurry",
		"anim mapping mismatch")

	# 10. All 4 classes load SpriteFrames with all 12 canonical animations
	var all_frames_ok: bool = true
	var missing_detail: String = ""
	for ct: CharacterData.ClassType in [
		CharacterData.ClassType.HEAVY,
		CharacterData.ClassType.PATIENT,
		CharacterData.ClassType.QUICK,
		CharacterData.ClassType.TECHNICAL,
	]:
		var sf: SpriteFrames = ClassFactory.get_class_sprite_frames(ct)
		if sf == null:
			all_frames_ok = false
			missing_detail = "null frames for %d" % int(ct)
			break
		for anim_key: StringName in FighterAnimResolver.REQUIRED_ANIMS:
			if not sf.has_animation(anim_key) or sf.get_frame_count(anim_key) == 0:
				all_frames_ok = false
				missing_detail = "missing %s on class %d" % [str(anim_key), int(ct)]
				break
		if not all_frames_ok:
			break
	h._check("All 4 classes load full-body SpriteFrames with all 12 canonical poses",
		all_frames_ok, missing_detail)




static func _test_new_feature_suite(h: Node) -> void:
	# 1. Custom Fighter Base64 Share Code roundtrip & validation
	var sample_fighter: Dictionary = {
		"name": "Share Test Brawler",
		"class_type": int(CharacterData.ClassType.HEAVY),
		"point_tier": "veteran",
		"bonus_hp": 3,
		"bonus_sp": 2,
		"is_sandbox": false,
		"deck_cards": ["Basic Light", "Basic Block", "Drop Kick", "FakeIllegalCard"],
	}
	var code: String = h.CustomFighterStoreScript.encode_share_code(sample_fighter)
	var decoded: Dictionary = h.CustomFighterStoreScript.decode_share_code(code)
	var bad_dec: Dictionary = h.CustomFighterStoreScript.decode_share_code("INVALID:123")
	var dec_data: Dictionary = decoded.get("data", {}) as Dictionary
	var dec_cards: Array = dec_data.get("deck_cards", []) as Array
	h._check("CustomFighterStore Share Code roundtrips valid cards & rejects invalid cards/prefixes",
		code.begins_with(h.CustomFighterStoreScript.SHARE_PREFIX)
		and bool(decoded.get("ok", false))
		and not bool(bad_dec.get("ok", true))
		and str(dec_data.get("name", "")) == "Share Test Brawler"
		and "Drop Kick" in dec_cards
		and not ("FakeIllegalCard" in dec_cards),
		"code=%s dec=%s" % [code, str(decoded)])

	# 2. 8-Fighter Tournament Cup Bracket creation & full fast-sim progression to Champion
	var saved_cup: Dictionary = CupBracketStore.load_bracket()
	var seeds: Array[Dictionary] = []
	for i: int in range(8):
		seeds.append({
			"name": "CupBot_%d" % (i + 1),
			"kind": "cpu",
			"class_type": i % 4,
			"is_human": false,
		})
	var bracket: Dictionary = CupBracketStore.create_bracket(seeds, "Dojo", int(GameManager.Difficulty.MEDIUM))
	var played_bouts: int = 0
	while played_bouts < 8:
		var nm: Dictionary = CupBracketStore.get_next_pending_match(bracket)
		if nm.is_empty():
			break
		CupBracketStore.fast_sim_match(bracket, int(nm["round"]), int(nm["match"]))
		played_bouts += 1
	var champ: int = int(bracket.get("champion_idx", -1))
	h._check("CupBracketStore resolves all 7 single-elimination bouts and crowns a Champion",
		played_bouts == 7 and champ >= 0 and champ < 8,
		"bouts=%d champ=%d" % [played_bouts, champ])
	if saved_cup.is_empty():
		CupBracketStore.clear_bracket()
	else:
		CupBracketStore.save_bracket(saved_cup)

	# 3. FighterActor Boss & Rival variant accent resolution
	var boss_char: CharacterData = h._make_fighter("Boss", CharacterData.ClassType.HEAVY, 6, 4)
	var gm_mod: EquipmentData = load("res://Data/BossModifiers/grandmaster.tres") as EquipmentData
	if gm_mod != null:
		boss_char.equipment.append(gm_mod)
	var gm_col: Color = FighterActor.resolve_variant_accent(boss_char, false)
	var rival_col: Color = FighterActor.resolve_variant_accent(h._make_fighter("Rival", CharacterData.ClassType.QUICK, 5, 4), true)
	h._check("FighterActor resolves distinct Boss (Grandmaster gold) & Rival (magenta) variant accents",
		gm_col.a > 0.5 and gm_col.r > 0.8 and gm_col.g > 0.7 and rival_col.a > 0.5 and rival_col != gm_col,
		"gm=%s rival=%s" % [str(gm_col), str(rival_col)])

	# 4. Online Room Code sanitization & generation
	var gen_code: String = NetworkManager.generate_room_code()
	var clean_code: String = NetworkManager.sanitize_room_code("  a1-b2-z9 ")
	h._check("NetworkManager generates 4-char room codes & sanitizes input cleanly",
		gen_code.length() == 4 and clean_code == "A1B2",
		"gen=%s clean=%s" % [gen_code, clean_code])

	# 5. Class Mastery ranks & class_wins achievement evaluation
	var rank_ok: bool = (
		AchievementCatalog.get_class_mastery_rank(0) == "UNRANKED"
		and AchievementCatalog.get_class_mastery_rank(5) == "ADEPT"
		and AchievementCatalog.get_class_mastery_rank(12) == "MASTER"
		and AchievementCatalog.get_class_mastery_rank(25) == "GRANDMASTER"
	)
	var tmp_meta: GlobalSaveData = GlobalSaveData.new()
	tmp_meta.career_stats = {"wins_by_class": {"Heavy": 5}}
	var heavy_ach: Dictionary = AchievementCatalog.get_by_id("heavy_master")
	var heavy_prog: Dictionary = AchievementManager.get_progress(heavy_ach, tmp_meta)
	h._check("Class Mastery ranks & class_wins achievement progress evaluate cleanly",
		rank_ok and int(heavy_prog.get("current", 0)) == 5 and str(heavy_ach.get("title_reward", "")) == "Iron Wall",
		"rank_ok=%s prog=%s" % [str(rank_ok), str(heavy_prog)])

	# 6. Endless Boss Rush Store lifecycle (start, build boss, record wins, pitstop offer, high score)
	var tmp_br_path: String = "user://__regression_boss_rush.json"
	if FileAccess.file_exists(tmp_br_path):
		DirAccess.remove_absolute(tmp_br_path)
	var br_store: Dictionary = BossRushStore.load_store(tmp_br_path)
	br_store = BossRushStore.start_run(br_store, {"name": "RushTest", "kind": "cpu", "class_type": 0}, "Dojo", int(GameManager.Difficulty.MEDIUM), tmp_br_path)
	var br_boss1: CharacterData = BossRushStore.build_current_boss(br_store)
	br_store = BossRushStore.record_boss_win(br_store, 2, 6, tmp_br_path)
	var offers_cnt: int = ((br_store.get("active_run", {}) as Dictionary).get("pitstop_offers", []) as Array).size()
	br_store = BossRushStore.apply_pitstop_offer(br_store, 0, tmp_br_path)
	br_store = BossRushStore.record_boss_win(br_store, 3, 6, tmp_br_path)
	h._check("BossRushStore builds Bosses, heals +2 HP, offers 3 pitstop upgrades, and tracks best streak",
		br_boss1 != null and not br_boss1.equipment.is_empty()
		and int(br_store.get("best_streak", 0)) == 2
		and int(br_store.get("total_bosses_slain", 0)) == 2
		and offers_cnt == 3,
		"best=%d offers=%d" % [int(br_store.get("best_streak", 0)), offers_cnt])
	if FileAccess.file_exists(tmp_br_path):
		DirAccess.remove_absolute(tmp_br_path)

	# 7. DeckStatsBar archetype classification & No Openers warning
	var def_only: Array[ActionData] = [h._action("Basic Block"), h._action("Basic Parry"), h._action("Basic Dodge"), h._action("Basic Reversal")]
	var def_analysis: Dictionary = DeckStatsBar.analyze_deck(def_only)
	var rush_deck: Array[ActionData] = [h._action("Basic Light"), h._action("Basic Light"), h._action("Basic Light"), h._action("Basic Light"), h._action("Basic Technical")]
	var rush_analysis: Dictionary = DeckStatsBar.analyze_deck(rush_deck)
	h._check("DeckStatsBar classifies FORTRESS vs RUSHDOWN and flags No Openers warning",
		str(def_analysis.get("archetype", "")) == "FORTRESS"
		and "No Openers" in (def_analysis.get("warnings", []) as Array)
		and str(rush_analysis.get("archetype", "")) == "RUSHDOWN",
		"def=%s rush=%s" % [str(def_analysis), str(rush_analysis)])

	# 8. MatchTelemetry Clash Rule Breakdown explainer
	var gb_exp: String = MatchTelemetry.explain_clash_rule({
		"clash": 3, "p1_card": "Basic Technical", "p2_card": "Basic Block",
		"p1_dmg_taken": 0, "p2_dmg_taken": 2, "momentum": 4, "events": ["GUARD BREAK!"],
	})
	var parry_exp: String = MatchTelemetry.explain_clash_rule({
		"clash": 4, "p1_card": "Basic Heavy", "p2_card": "Basic Parry",
		"p1_dmg_taken": 0, "p2_dmg_taken": 0, "momentum": 5, "events": ["PARRIED!"],
	})
	h._check("MatchTelemetry.explain_clash_rule explains Guard Break & Parry resolution rules",
		gb_exp.find("Guard Break") != -1 and parry_exp.find("Parry") != -1,
		"gb=%s parry=%s" % [gb_exp, parry_exp])

	# 9. MatchTelemetry Rivalry Ledger aggregation
	var riv_ledger: Array[Dictionary] = MatchTelemetry.build_rivalry_ledger([
		{"opponent": "Kaiji", "won": true},
		{"opponent": "Kaiji", "won": false},
		{"opponent": "Kaiji", "won": true},
		{"opponent": "Crash", "won": false},
	])
	h._check("MatchTelemetry.build_rivalry_ledger aggregates per-opponent W/L & sorts by bouts",
		riv_ledger.size() == 2
		and str(riv_ledger[0].get("opponent", "")) == "Kaiji"
		and int(riv_ledger[0].get("wins", 0)) == 2
		and int(riv_ledger[0].get("losses", 0)) == 1,
		"ledger=%s" % str(riv_ledger))

	# 10. FightTapeStore TAPE1: Base64 replay share code roundtrip & validation
	var sample_tape: Dictionary = FightTapeStore.begin_tape("Crash", "Heavy", 6, 4, "Kaiji", "Quick", 5, 4, "Ring", 6)
	FightTapeStore.record_clash(sample_tape, {
		"p1_card": "Basic Heavy", "p2_card": "Basic Light", "p1_dmg": 0, "p2_dmg": 3,
		"pre_mom": 3, "post_mom": 4, "tags": ["GUARD BREAK"],
	})
	sample_tape["winner_id"] = 1
	var tape_code: String = FightTapeStore.encode_tape_code(sample_tape)
	var tape_dec: Dictionary = FightTapeStore.decode_tape_code(tape_code)
	var tape_bad: Dictionary = FightTapeStore.decode_tape_code("BADPREFIX:abc")
	var dec_tape: Dictionary = tape_dec.get("tape", {}) as Dictionary
	h._check("FightTapeStore TAPE1: replay code roundtrips cleanly & rejects invalid codes",
		tape_code.begins_with(FightTapeStore.TAPE_PREFIX)
		and bool(tape_dec.get("ok", false))
		and not bool(tape_bad.get("ok", true))
		and str(dec_tape.get("p1_name", "")) == "Crash"
		and (dec_tape.get("clashes", []) as Array).size() == 1,
		"code_ok=%s dec=%s" % [str(tape_code.begins_with(FightTapeStore.TAPE_PREFIX)), str(tape_dec)])

	# 11. All 7 Arenas apply exact momentum lengths (4, 6, 6, 8, 8, 10, 12) & League 2+ Hazards
	var arena_moms: Dictionary = {"Cage": 4, "Ring": 6, "Subway": 6, "Dojo": 8, "Rooftop": 8, "Street": 10, "Colosseum": 12}
	var arenas_ok: bool = true
	for an: String in arena_moms.keys():
		GameManager.apply_environment_rules(an)
		if GameManager.TOTAL_MOMENTUM_SLOTS != int(arena_moms[an]) or GameManager.get_arena_hazard_info(an).is_empty():
			arenas_ok = false
			break
	GameManager.apply_environment_rules("Dojo")
	h._check("All 7 arenas apply exact momentum lengths (4..12) and League 2+ hazard definitions",
		arenas_ok and GameManager.ALL_ARENAS.size() == 7,
		"count=%d" % GameManager.ALL_ARENAS.size())

	# 12. Circuit 2.0 EventRoom expanded to 16 encounters & 25+ Equipment resources
	var ev2_script: Script = load("res://Scripts/EventRoom.gd") as Script
	var ev2_ids: Array = ev2_script.get("EVENT_IDS") if ev2_script != null else []
	var eq_count: int = ResourceCatalog.load_dir("res://Data/Equipment/").size()
	h._check("Circuit 2.0 registers 16 EventRoom encounters and 25+ Equipment items",
		ev2_ids.size() >= 16 and eq_count >= 25,
		"events=%d eq=%d" % [ev2_ids.size(), eq_count])

	# 13. Boss intro & Phase II barks resolve distinctly across modifiers
	var bui_script: GDScript = load("res://Scripts/BattleUI.gd") as GDScript
	var b1_intro: String = str(bui_script.call("get_boss_bark", "THE GRANDMASTER", false)) if bui_script != null else ""
	var b1_p2: String = str(bui_script.call("get_boss_bark", "THE GRANDMASTER", true)) if bui_script != null else ""
	var b2_intro: String = str(bui_script.call("get_boss_bark", "THE BERSERKER", false)) if bui_script != null else ""
	h._check("Boss intro & Phase II signature barks resolve distinctly per modifier",
		b1_intro != "" and b1_p2 != "" and b1_intro != b1_p2 and b1_intro != b2_intro,
		"b1=%s / %s" % [b1_intro, b1_p2])

	# 14. SettingsManager Accessibility toggles persist & read cleanly
	var prev_rm: bool = SettingsManager.is_reduce_motion()
	var prev_cb: bool = SettingsManager.is_colorblind_markers()
	SettingsManager.update_accessibility("reduce_motion", true)
	SettingsManager.update_accessibility("colorblind_markers", true)
	var acc_ok: bool = SettingsManager.is_reduce_motion() and SettingsManager.is_colorblind_markers()
	SettingsManager.update_accessibility("reduce_motion", prev_rm)
	SettingsManager.update_accessibility("colorblind_markers", prev_cb)
	h._check("SettingsManager Accessibility flags toggle and restore cleanly", acc_ok)

	# 15. PaletteCatalog unlock, equip, and fallback
	var tmp_pal_path: String = "user://__regression_palettes.json"
	if FileAccess.file_exists(tmp_pal_path):
		DirAccess.remove_absolute(tmp_pal_path)
	var pal_meta: GlobalSaveData = GlobalSaveData.new()
	pal_meta.circuit_tokens = 30
	var unlocked_ok: bool = PaletteCatalog.unlock_palette("cyber_neon", pal_meta, tmp_pal_path)
	var eq_ok: bool = PaletteCatalog.equip_palette(CharacterData.ClassType.QUICK, "cyber_neon", tmp_pal_path)
	var active_pal: Dictionary = PaletteCatalog.get_equipped_palette(CharacterData.ClassType.QUICK, tmp_pal_path)
	h._check("PaletteCatalog unlocks, equips per class, and deducts tokens cleanly",
		unlocked_ok and eq_ok and pal_meta.circuit_tokens == 10 and str(active_pal.get("id", "")) == "cyber_neon",
		"tokens=%d active=%s" % [pal_meta.circuit_tokens, str(active_pal)])
	if FileAccess.file_exists(tmp_pal_path):
		DirAccess.remove_absolute(tmp_pal_path)

	# 16. CircuitHistoryStore record + clone_run_to_custom_fighter roundtrip
	var tmp_hof_path: String = "user://__regression_hof.json"
	if FileAccess.file_exists(tmp_hof_path):
		DirAccess.remove_absolute(tmp_hof_path)
	var champ_f: CharacterData = h._make_fighter("Circuit Champ", CharacterData.ClassType.HEAVY, 7, 5)
	champ_f.deck = [h._action("Basic Light"), h._action("Basic Block"), h._action("Drop Kick")]
	var hof_entry: Dictionary = CircuitHistoryStore.record_run(champ_f, 1, true, "Test Run", "Iron Co", tmp_hof_path)
	var cloned: Dictionary = CircuitHistoryStore.clone_run_to_custom_fighter(hof_entry)
	var cloned_id: String = str(cloned.get("id", ""))
	var cloned_ok: bool = cloned_id != "" and str(cloned.get("name", "")).find("(Clone)") != -1
	h._check("CircuitHistoryStore records runs & clones Champion cleanly to Custom Roster",
		cloned_ok and int(hof_entry.get("leagues_won", 0)) == 1,
		"cloned=%s" % str(cloned))
	if cloned_id != "":
		h.CustomFighterStoreScript.delete_fighter(cloned_id)
	if FileAccess.file_exists(tmp_hof_path):
		DirAccess.remove_absolute(tmp_hof_path)

	# 17. AIAdaptive habit tracking & scoring bonus
	AIAdaptive.reset_habits()
	var blk: ActionData = h._action("Basic Block")
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	var adaptive_ai: AIAdaptive = AIAdaptive.new()
	var p_me: CharacterData = h._make_fighter("Bot", CharacterData.ClassType.TECHNICAL, 6, 4)
	var p_opp: CharacterData = h._make_fighter("Spammer", CharacterData.ClassType.HEAVY, 6, 4)
	var gb_card: ActionData = h._action("Basic Technical")
	var normal_card: ActionData = h._action("Basic Light")
	GameManager.start_combat(p_opp, p_me)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	var s_gb: float = adaptive_ai.score_action(gb_card, p_me, p_opp, 2)
	var s_lg: float = adaptive_ai.score_action(normal_card, p_me, p_opp, 2)
	h._check("AIAdaptive boosts Guard Break score when opponent spams Block",
		s_gb > s_lg, "gb=%.1f light=%.1f" % [s_gb, s_lg])

	# 18. SealedDraftStore 8-card + 1-gear draft completion & fighter hydration
	var tmp_sd_path: String = "user://__regression_sealed.json"
	if FileAccess.file_exists(tmp_sd_path):
		DirAccess.remove_absolute(tmp_sd_path)
	var sd: Dictionary = SealedDraftStore.create_draft("1p_gauntlet", CharacterData.ClassType.QUICK, CharacterData.ClassType.HEAVY, "Dojo", 2, tmp_sd_path)
	for _pick: int in range(9):
		sd = SealedDraftStore.pick_offer(sd, 0, tmp_sd_path)
	var sd_fighter: CharacterData = SealedDraftStore.build_drafted_fighter(sd, 1)
	h._check("SealedDraftStore completes 8-card + 1-gear draft & builds valid fighter",
		str(sd.get("phase", "")) == "ready" and sd_fighter != null and sd_fighter.deck.size() == 8 and not sd_fighter.equipment.is_empty(),
		"phase=%s deck=%d eq=%d" % [str(sd.get("phase", "")), sd_fighter.deck.size() if sd_fighter != null else -1, sd_fighter.equipment.size() if sd_fighter != null else -1])
	if FileAccess.file_exists(tmp_sd_path):
		DirAccess.remove_absolute(tmp_sd_path)

	# 19. SettingsManager pinned_battle_music persistence
	var prev_pin: String = SettingsManager.get_pinned_battle_music()
	SettingsManager.update_pinned_battle_music("Street")
	var pin_ok: bool = SettingsManager.get_pinned_battle_music() == "Street"
	SettingsManager.update_pinned_battle_music(prev_pin)
	h._check("SettingsManager persists pinned_battle_music cleanly", pin_ok)

	# 20. SaveBackupStore export/import round-trip & invalid-code rejection
	var orig_backup: String = SaveBackupStore.export_backup_code()
	var prev_tokens: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data != null else 0
	if RunManager.meta_data != null:
		RunManager.meta_data.circuit_tokens = prev_tokens + 7
	var mutated_backup: String = SaveBackupStore.export_backup_code()
	var bad_res: Dictionary = SaveBackupStore.import_backup_code("INVALID_CODE")
	var good_res: Dictionary = SaveBackupStore.import_backup_code(mutated_backup)
	var restored_tokens: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data != null else -1
	SaveBackupStore.import_backup_code(orig_backup)
	h._check("SaveBackupStore round-trip & invalid-code rejection",
		orig_backup.begins_with("CLASH_SAVE1:")
		and not bool(bad_res.get("ok", true))
		and bool(good_res.get("ok", false))
		and restored_tokens == prev_tokens + 7,
		"bad=%s good=%s tokens=%d" % [str(bad_res), str(good_res), restored_tokens])

	# 21. Product version & NetworkManager protocol version configured
	var app_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	h._check("ProjectSettings version & NetworkManager.PROTOCOL_VERSION set",
		app_ver == "1.0.0" and NetworkManager.PROTOCOL_VERSION == "1.0.0",
		"app=%s net=%s" % [app_ver, NetworkManager.PROTOCOL_VERSION])

	# 22. CardCollectionStore starter ownership, dev_unlock_all toggle, open_pack & craft_card
	var tmp_cc_path: String = "user://__regression_cards.json"
	if FileAccess.file_exists(tmp_cc_path):
		DirAccess.remove_absolute(tmp_cc_path)
	CardCollectionStore.set_dev_unlock_all(false)
	var starter_owned: bool = CardCollectionStore.is_card_owned("Basic Light", tmp_cc_path)
	var nonstarter_locked: bool = not CardCollectionStore.is_card_owned("Vital Point Assault", tmp_cc_path)
	CardCollectionStore.set_dev_unlock_all(true)
	var dev_unlocked: bool = CardCollectionStore.is_card_owned("Vital Point Assault", tmp_cc_path)
	CardCollectionStore.set_dev_unlock_all(false)
	var pack_res: Dictionary = CardCollectionStore.open_pack("standard", true, tmp_cc_path)
	var cc_store: Dictionary = CardCollectionStore.load_store(tmp_cc_path)
	cc_store["dust"] = 300
	CardCollectionStore.save_store(cc_store, tmp_cc_path)
	var craft_target: String = ""
	for act_c: ActionData in CardCollectionStore.get_all_actions():
		if not CardCollectionStore.is_card_owned(act_c.display_name, tmp_cc_path):
			craft_target = act_c.display_name
			break
	var craft_res: Dictionary = CardCollectionStore.craft_card(craft_target, tmp_cc_path)
	var crafted_owned: bool = craft_target != "" and CardCollectionStore.is_card_owned(craft_target, tmp_cc_path)
	if FileAccess.file_exists(tmp_cc_path):
		DirAccess.remove_absolute(tmp_cc_path)
	h._check("CardCollectionStore starters, dev_unlock_all, pack opening & dust crafting",
		starter_owned and nonstarter_locked and dev_unlocked
		and bool(pack_res.get("ok", false))
		and (pack_res.get("cards", []) as Array).size() == 3
		and bool(craft_res.get("ok", false))
		and crafted_owned,
		"starter=%s locked=%s dev=%s pack=%s craft=%s" % [str(starter_owned), str(nonstarter_locked), str(dev_unlocked), str(pack_res.get("ok", false)), str(crafted_owned)])

	# 23. SaveBackupStore includes card_collection.json
	h._check("SaveBackupStore tracks card_collection.json",
		"user://card_collection.json" in SaveBackupStore.JSON_STORE_PATHS)

	# 24. CardCollectionStore Super Pity Timer, Daily Deal & Milestones
	var tmp_pity_path: String = "user://__regression_pity.json"
	if FileAccess.file_exists(tmp_pity_path):
		DirAccess.remove_absolute(tmp_pity_path)
	var p_store: Dictionary = CardCollectionStore.load_store(tmp_pity_path)
	p_store["packs_since_super"] = CardCollectionStore.SUPER_PITY_LIMIT - 1
	p_store["free_packs"] = 1
	CardCollectionStore.save_store(p_store, tmp_pity_path)
	var pity_res: Dictionary = CardCollectionStore.open_pack("standard", true, tmp_pity_path)
	var got_super: bool = false
	for ce_v: Variant in (pity_res.get("cards", []) as Array):
		if ce_v is Dictionary and bool((ce_v as Dictionary).get("is_super", false)):
			got_super = true
	var deal: Dictionary = CardCollectionStore.get_daily_deal(tmp_pity_path)
	var p_store2: Dictionary = CardCollectionStore.load_store(tmp_pity_path)
	p_store2["dust"] = 300
	p_store2["foil_cards"] = ["Basic Light", "Basic Heavy", "Basic Block", "Basic Dodge", "Basic Parry"]
	CardCollectionStore.save_store(p_store2, tmp_pity_path)
	var deal_res: Dictionary = CardCollectionStore.buy_daily_deal(tmp_pity_path)
	var deal_after: Dictionary = CardCollectionStore.get_daily_deal(tmp_pity_path)
	var ms_res: Array[Dictionary] = CardCollectionStore.evaluate_milestones(tmp_pity_path)
	if FileAccess.file_exists(tmp_pity_path):
		DirAccess.remove_absolute(tmp_pity_path)
	h._check("CardCollectionStore Super Pity (15), Daily Deal & Milestones",
		got_super
		and int(pity_res.get("packs_since_super", -1)) == 0
		and str(deal.get("name", "")) != ""
		and bool(deal_res.get("ok", false))
		and bool(deal_after.get("claimed", false))
		and ms_res.size() >= 1,
		"super=%s pity=%s deal=%s ms=%d" % [str(got_super), str(pity_res.get("packs_since_super", -1)), str(deal_res.get("ok", false)), ms_res.size()])

	# 25. SettingsManager Desktop Video Settings persistence
	var prev_wm: String = str(SettingsManager.settings_data.video.get("window_mode", "Windowed"))
	var prev_vs: bool = bool(SettingsManager.settings_data.video.get("vsync", true))
	var prev_fps: int = int(SettingsManager.settings_data.video.get("fps_cap", 0))
	SettingsManager.update_window_mode("Borderless")
	SettingsManager.update_vsync(false)
	SettingsManager.update_fps_cap(120)
	var vid_ok: bool = (
		str(SettingsManager.settings_data.video.get("window_mode", "")) == "Borderless"
		and not bool(SettingsManager.settings_data.video.get("vsync", true))
		and int(SettingsManager.settings_data.video.get("fps_cap", 0)) == 120
	)
	SettingsManager.update_window_mode(prev_wm)
	SettingsManager.update_vsync(prev_vs)
	SettingsManager.update_fps_cap(prev_fps)
	h._check("SettingsManager persists window_mode, vsync & fps_cap", vid_ok)



static func _test_packs_bounties_recipes_and_ftue(h: Node) -> void:
	var test_col_path: String = "user://test_fresh_collection.json"
	var test_bounty_path: String = "user://test_bounties.json"
	if FileAccess.file_exists(test_col_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_col_path))
	if FileAccess.file_exists(test_bounty_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_bounty_path))

	# 1. Fresh collection defaults & 5T/8T pack costs
	var fresh: Dictionary = CardCollectionStore.load_store(test_col_path)
	var starters: Array[String] = CardCollectionStore.get_starter_card_names()
	h._check("Fresh collection starts with STARTING_FREE_PACKS (2)", int(fresh.get("free_packs", 0)) == CardCollectionStore.STARTING_FREE_PACKS)
	h._check("Fresh collection starts with 0 dust", int(fresh.get("dust", -1)) == 0)
	h._check("Fresh collection owns exact starter set", (fresh.get("owned_cards", []) as Array).size() == starters.size())
	h._check("Standard pack costs 5T", int(CardCollectionStore.PACK_COSTS.get("standard", 0)) == 5)
	h._check("Offence pack costs 8T", int(CardCollectionStore.PACK_COSTS.get("offence", 0)) == 8)
	h._check("Defence pack costs 8T", int(CardCollectionStore.PACK_COSTS.get("defence", 0)) == 8)

	# 2. Opening a free pack grants 3 cards cleanly on isolated path
	var pack_res: Dictionary = CardCollectionStore.open_pack("standard", true, test_col_path)
	h._check("Opening free standard pack succeeds", bool(pack_res.get("ok", false)))
	var pulled: Array = pack_res.get("cards", []) as Array
	h._check("Standard pack grants 3 cards", pulled.size() == CardCollectionStore.CARDS_PER_PACK)
	var after_open: Dictionary = CardCollectionStore.load_store(test_col_path)
	h._check("Free pack count decrements by 1", int(after_open.get("free_packs", -1)) == CardCollectionStore.STARTING_FREE_PACKS - 1)

	# 3. BountyStore deterministic generation, progress & double-claim block
	var bstore: Dictionary = h.BountyStoreScript.load_store(test_bounty_path, "2026-12-09")
	var daily: Array = bstore.get("daily", []) as Array
	var weekly: Array = bstore.get("weekly", []) as Array
	h._check("BountyStore generates 3 daily bounties", daily.size() == h.BountyStoreScript.DAILY_COUNT)
	h._check("BountyStore generates 2 weekly bounties", weekly.size() == h.BountyStoreScript.WEEKLY_COUNT)

	var fake_stats: Dictionary = {
		"wins": 1,
		"matches": 1,
		"parries": 10,
		"dodges": 10,
		"guard_breaks": 10,
		"damage_dealt": 30,
		"supers_used": 10,
		"wall_crushes_inflicted": 10,
		"clashes": 40,
	}
	var completed_cnt: int = h.BountyStoreScript.record_match_progress(fake_stats, true, test_bounty_path, "2026-12-09")
	h.BountyStoreScript.record_match_progress(fake_stats, true, test_bounty_path, "2026-12-09")
	h._check("BountyStore records match progress & completes bounties", completed_cnt >= 1)
	var first_daily_id: String = str((daily[0] as Dictionary).get("id", ""))
	var claim1: Dictionary = h.BountyStoreScript.claim_bounty(first_daily_id, test_bounty_path, false, "2026-12-09")
	h._check("Claiming completed bounty succeeds with positive reward", bool(claim1.get("ok", false)) and int(claim1.get("reward", 0)) > 0)
	var claim2: Dictionary = h.BountyStoreScript.claim_bounty(first_daily_id, test_bounty_path, false, "2026-12-09")
	h._check("Double-claiming the same bounty is blocked", not bool(claim2.get("ok", true)))

	# 4. Deck Recipe evaluation against isolated collection
	var rec_cards: Array = h.CustomFighterBuilderScript.DECK_RECIPES[0].get("cards", []) as Array
	var eval: Dictionary = h.CustomFighterBuilderScript.evaluate_recipe(rec_cards, test_col_path)
	var owned_arr: Array = eval.get("owned", []) as Array
	var miss_arr: Array = eval.get("missing", []) as Array
	h._check("evaluate_recipe partitions all recipe cards into owned + missing", owned_arr.size() + miss_arr.size() == rec_cards.size())
	h._check("evaluate_recipe computes non-negative total_dust", int(eval.get("total_dust", -1)) >= 0)
	var recipes_valid: bool = h.CustomFighterBuilderScript.DECK_RECIPES.size() == 6
	for rec: Dictionary in h.CustomFighterBuilderScript.DECK_RECIPES:
		var rcards: Array = rec.get("cards", []) as Array
		if rcards.size() != ClassFactory.HAND_LIMIT:
			recipes_valid = false
		var has_c0_opener: bool = false
		for rname_v: Variant in rcards:
			var ract: ActionData = h.ContentRegistryScript.get_action(str(rname_v))
			if ract == null:
				recipes_valid = false
			elif ract.type == ActionData.Type.OFFENCE and ract.is_opener and ract.cost == 0:
				has_c0_opener = true
		if not has_c0_opener:
			recipes_valid = false
	h._check("All 6 DECK_RECIPES have 10 Core Set cards and a Cost-0 Opener", recipes_valid)

	# 5. FTUE 3-turn Interactive First Clash validation
	var ftue: Dictionary = TutorialManager.SCRIPTS.get("begin", {}) as Dictionary
	var ftue_steps: Array = ftue.get("steps", []) as Array
	h._check("FTUE begin script has exactly 3 interactive steps", ftue_steps.size() == 3)
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var action_names: Dictionary = {}
	for a: ActionData in all_actions:
		action_names[a.display_name] = true
	var all_ftue_cards_valid: bool = true
	for st: Variant in ftue_steps:
		var sd: Dictionary = st as Dictionary
		if not action_names.has(str(sd.get("player_card", ""))) or not action_names.has(str(sd.get("bot_card", ""))):
			all_ftue_cards_valid = false
	h._check("All FTUE step player_card and bot_card names exist in ActionData catalog", all_ftue_cards_valid)

	# 6. ContentRegistry ID + legacy display_name resolution + vaulted hiding + Ki & Shinobi DLC toggles
	var prev_ki_dlc: bool = SettingsManager.is_ki_dlc_enabled()
	var prev_ninja_dlc: bool = SettingsManager.is_ninja_dlc_enabled()
	SettingsManager.update_ki_dlc_enabled(false)
	SettingsManager.update_ninja_dlc_enabled(false)
	var core_count: int = h.ContentRegistryScript.get_all_actions().size()
	var classes_no_dlc: Array[CharacterData.ClassType] = ClassFactory.get_playable_classes()
	var presets_no_dlc: Array[PresetCharacter] = h.ContentRegistryScript.get_enabled_presets()
	var ki_pack_blocked: Dictionary = CardCollectionStore.open_pack("ki_booster", false, "user://__test_ki_pack.json")
	var ninja_pack_blocked: Dictionary = CardCollectionStore.open_pack("ninja_booster", false, "user://__test_ninja_pack.json")
	SettingsManager.update_ki_dlc_enabled(true)
	SettingsManager.update_ninja_dlc_enabled(true)
	var dlc_count: int = h.ContentRegistryScript.get_all_actions().size()
	var classes_with_dlc: Array[CharacterData.ClassType] = ClassFactory.get_playable_classes()
	var presets_with_dlc: Array[PresetCharacter] = h.ContentRegistryScript.get_enabled_presets()
	var ren_ok: bool = false
	var zeno_ok: bool = false
	var kuro_ok: bool = false
	var akane_ok: bool = false
	for pr: PresetCharacter in presets_with_dlc:
		if pr.character_name == "Ren Takahashi":
			var ch_r: CharacterData = ClassFactory.create_from_preset(pr, true)
			ren_ok = (ch_r != null and ch_r.deck.size() == ClassFactory.HAND_LIMIT)
		elif pr.character_name == "Zeno Kuroda":
			var ch_z: CharacterData = ClassFactory.create_from_preset(pr, true)
			zeno_ok = (ch_z != null and ch_z.deck.size() == ClassFactory.HAND_LIMIT)
		elif pr.character_name == "Kuro Hattori":
			var ch_k: CharacterData = ClassFactory.create_from_preset(pr, true)
			kuro_ok = (ch_k != null and ch_k.deck.size() == ClassFactory.HAND_LIMIT)
		elif pr.character_name == "Akane Kage":
			var ch_a: CharacterData = ClassFactory.create_from_preset(pr, true)
			akane_ok = (ch_a != null and ch_a.deck.size() == ClassFactory.HAND_LIMIT)
	var ki_actions: Array[ActionData] = h.ContentRegistryScript.get_actions_for_expansion("ki_dlc")
	var ninja_actions: Array[ActionData] = h.ContentRegistryScript.get_actions_for_expansion("ninja_dlc")
	var saved_toks: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data != null else 0
	if RunManager.meta_data != null:
		RunManager.meta_data.circuit_tokens = maxi(saved_toks, 20)
	var ki_pack_ok: Dictionary = CardCollectionStore.open_pack("ki_booster", false, "user://__test_ki_pack.json")
	var ninja_pack_ok: Dictionary = CardCollectionStore.open_pack("ninja_booster", false, "user://__test_ninja_pack.json")
	if RunManager.meta_data != null:
		RunManager.meta_data.circuit_tokens = saved_toks
		RunManager._save_global_data()
	SettingsManager.update_ki_dlc_enabled(prev_ki_dlc)
	SettingsManager.update_ninja_dlc_enabled(prev_ninja_dlc)
	# Adaptive rival sanity check
	RunManager.run_card_usage = { "Basic Heavy": 4 }
	var dummy_boss: CharacterData = ClassFactory.create_character(CharacterData.ClassType.HEAVY, "Rival", false)
	var adapt_note: String = RunManager.adapt_boss_to_player_habits(dummy_boss)
	RunManager.run_card_usage.clear()
	h._check("ContentRegistry loads 55 Core (73 w/ both DLCs), separate Ki & Shinobi toggles gate boosters/presets/classes, and Adaptive Rival counters habits",
		core_count == 55 and dlc_count == 73 and ki_actions.size() == 9 and ninja_actions.size() == 9
		and presets_no_dlc.size() == 8 and presets_with_dlc.size() == 12
		and ren_ok and zeno_ok and kuro_ok and akane_ok
		and not (CharacterData.ClassType.ASCENDANT in classes_no_dlc)
		and not (CharacterData.ClassType.SHINOBI in classes_no_dlc)
		and (CharacterData.ClassType.ASCENDANT in classes_with_dlc)
		and (CharacterData.ClassType.SHINOBI in classes_with_dlc)
		and not bool(ki_pack_blocked.get("ok", true))
		and not bool(ninja_pack_blocked.get("ok", true))
		and bool(ki_pack_ok.get("ok", false))
		and bool(ninja_pack_ok.get("ok", false))
		and adapt_note != "",
		"core=%d dlc=%d ki=%d ninja=%d p_off=%d p_on=%d adapt='%s'" % [core_count, dlc_count, ki_actions.size(), ninja_actions.size(), presets_no_dlc.size(), presets_with_dlc.size(), adapt_note])
	var by_id: ActionData = h.ContentRegistryScript.get_action(&"active_block")
	var by_name: ActionData = h.ContentRegistryScript.get_action("Guarded Parry")
	var by_case: ActionData = h.ContentRegistryScript.get_action("guarded parry")
	h._check("ContentRegistry resolves ID, display_name, and lowercase alias to same ActionData",
		by_id != null and by_id == by_name and by_id == by_case and by_id.get_id() == &"active_block")
	h._check("ContentRegistry hides vaulted actions (pummel / adept_block)",
		h.ContentRegistryScript.get_action(&"pummel") == null and h.ContentRegistryScript.get_action("Adept Block") == null)

	# 7. SaveService memory-backend isolation in headless mode
	var mem_path: String = "user://test_savesvc_mem/sample.json"
	h.SaveServiceScript.write_json(mem_path, {"ok": true, "count": 42})
	var mem_loaded: Dictionary = h.SaveServiceScript.read_json(mem_path, {}) as Dictionary
	var mem_list: PackedStringArray = h.SaveServiceScript.list_files("user://test_savesvc_mem/", ".json")
	h._check("SaveService memory backend active in headless & isolates writes from disk",
		h.SaveServiceScript.is_memory_backend_active() and int(mem_loaded.get("count", 0)) == 42 and mem_list.size() == 1 and not FileAccess.file_exists(mem_path))
	h.SaveServiceScript.remove(mem_path)

	if FileAccess.file_exists(test_col_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_col_path))
	if FileAccess.file_exists(test_bounty_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_bounty_path))

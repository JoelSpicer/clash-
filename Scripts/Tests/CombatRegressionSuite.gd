extends Node

## Headless Combat & Regression Test Suite for CLASH.
## Run via:
##   Godot_console.exe --headless --path <project> res://Scenes/Tests/CombatRegressionSuite.tscn

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const MatchTelemetryScript = preload("res://Scripts/Meta/MatchTelemetry.gd")
const AchievementCatalogScript = preload("res://Scripts/Data/AchievementCatalog.gd")
const AchievementManagerScript = preload("res://Scripts/Meta/AchievementManager.gd")
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const CustomFighterBuilderScript = preload("res://Scripts/CustomFighterBuilder.gd")
const BountyStoreScript = preload("res://Scripts/Meta/BountyStore.gd")
const ContentRegistryScript = preload("res://Scripts/Data/ContentRegistry.gd")
const SaveServiceScript = preload("res://Scripts/Meta/SaveService.gd")
const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")
const CombatEngineScript = preload("res://Scripts/Battle/CombatEngine.gd")

var _passed: int = 0
var _failed: int = 0
var _match_ended: bool = false
var _match_winner: int = 0
var _game_over_count: int = 0
var _last_banner_headline: String = ""

var _saved_tokens: int = 0
var _saved_completed: Array[String] = []
var _saved_career_stats: Dictionary = {}
var _saved_match_history: Array[Dictionary] = []
var _saved_achievements: Array[String] = []
var _saved_active_title: String = ""


func _ready() -> void:
	if RunManager.meta_data != null:
		_saved_tokens = RunManager.meta_data.circuit_tokens
		_saved_completed = RunManager.meta_data.completed_trials.duplicate()
		_saved_career_stats = RunManager.meta_data.career_stats.duplicate(true)
		_saved_match_history = RunManager.meta_data.match_history.duplicate(true)
		_saved_achievements = RunManager.meta_data.unlocked_achievements.duplicate()
		_saved_active_title = RunManager.meta_data.active_title

	GameManager.game_over.connect(func(w: int) -> void:
		_match_ended = true
		_match_winner = w
		_game_over_count += 1
	)
	GameManager.clash_outcome_banner.connect(func(headline: String, _detail: String, _accent: Color) -> void:
		_last_banner_headline = headline
	)

	print("\n============================================================")
	print("  CLASH AUTOMATED COMBAT & REGRESSION TEST SUITE")
	print("============================================================")

	_test_block_and_sp_recovery()
	_test_guard_break_ignores_block()
	_test_dodge_success_and_failure()
	_test_parry_success_and_failure()
	_test_reversal_steals_offence()
	_test_initial_clash_priority_and_tie()
	_test_wall_crush_sp_and_hp_overflow()
	_test_feint_combine_and_skip_live_path()
	_test_feint_preserves_reversal_and_recover_cures_injury()
	_test_multi_lock_and_cost_cap()
	_test_combat_rules_snapshot_roundtrip()
	_test_repeat_sp_scaling()
	_test_opening_and_opportunity()
	_test_injured_tick_and_cure()
	_test_failed_card_does_not_block_or_arm_bide()
	_test_status_death_fires_game_over_once()
	_test_retaliate_current_clash()
	_test_tiring_normal_vs_heavy()
	_test_class_passives_all_four()
	_test_super_one_use_per_match()
	_test_tier1_defence_recover_and_super_latch()
	_test_equipment_and_sponsor_modifiers()
	_test_sponsor_passives_and_mode_isolation()
	_test_class_factory_case_insensitive_and_speed()
	_test_clash_outcome_banner_signals()
	_test_run_save_load_roundtrip()
	_test_match_telemetry_and_achievements()
	_test_custom_fighter_store_and_sandbox()
	_test_fight_tape_gauntlet_and_daily_challenge()
	_test_new_feature_suite()
	_test_all_28_dojo_trials()
	_test_packs_bounties_recipes_and_ftue()

	# Restore user's meta save data cleanly
	TrialManager.clear_active_trial()
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = null
	RunManager.active_gym_buff = ""
	RunManager.next_fight_statuses.clear()
	if RunManager.meta_data != null:
		RunManager.meta_data.circuit_tokens = _saved_tokens
		RunManager.meta_data.completed_trials = _saved_completed
		RunManager.meta_data.career_stats = _saved_career_stats
		RunManager.meta_data.match_history = _saved_match_history
		RunManager.meta_data.unlocked_achievements = _saved_achievements
		RunManager.meta_data.active_title = _saved_active_title
		RunManager._save_global_data()

	print("============================================================")
	print("  SUITE SUMMARY: %d PASSED / %d FAILED" % [_passed, _failed])
	print("============================================================\n")
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--quit-after-tests"):
		get_tree().quit(0 if _failed == 0 else 1)


#region Assertion Helpers

func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		printerr("  [FAIL] ", label, (" — " + detail) if detail != "" else "")


func _action(card_name: String) -> ActionData:
	var a: ActionData = ClassFactory.find_action_resource(card_name)
	if a == null:
		for b: ActionData in ClassFactory.get_basic_actions():
			if b.display_name.to_lower() == card_name.to_lower():
				a = b
				break
	assert(a != null, "Missing test action: " + card_name)
	return a.duplicate(true) as ActionData


func _setup_match(
	p1_class: CharacterData.ClassType = CharacterData.ClassType.NONE,
	p1_hp: int = 10,
	p1_sp: int = 5,
	p2_class: CharacterData.ClassType = CharacterData.ClassType.NONE,
	p2_hp: int = 10,
	p2_sp: int = 5,
	start_mom: int = 0,
	combo_attacker: int = 0,
	priority_p: int = 1
) -> void:
	TrialManager.clear_active_trial()
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = null
	RunManager.active_gym_buff = ""
	RunManager.next_fight_statuses.clear()

	var p1: CharacterData = _make_fighter("P1", p1_class, p1_hp, p1_sp)
	var p2: CharacterData = _make_fighter("P2", p2_class, p2_hp, p2_sp)
	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules("Dojo")
	GameManager.reset_combat()
	p1.max_hp = p1_hp
	p1.current_hp = p1_hp
	p1.max_sp = p1_sp
	p1.current_sp = p1_sp
	p2.max_hp = p2_hp
	p2.current_hp = p2_hp
	p2.max_sp = p2_sp
	p2.current_sp = p2_sp
	GameManager.state.momentum = start_mom
	GameManager.state.current_combo_attacker = combo_attacker
	GameManager.state.priority_player = priority_p
	_match_ended = false
	_match_winner = 0


func _make_fighter(n: String, ctype: CharacterData.ClassType, hp: int, sp: int) -> CharacterData:
	var c: CharacterData
	if ctype != CharacterData.ClassType.NONE and ClassFactory.class_registry.has(ctype):
		c = ClassFactory.create_character(ctype, n)
	else:
		c = CharacterData.new()
		c.character_name = n
		c.class_type = ctype
	c.max_hp = hp
	c.current_hp = hp
	c.max_sp = sp
	c.current_sp = sp
	return c


func _clash(
	p1_card: ActionData,
	p2_card: ActionData,
	p1_extra: Dictionary = {},
	p2_extra: Dictionary = {},
	_p1_feint: ActionData = null
) -> void:
	_match_ended = false
	_match_winner = 0
	_game_over_count = 0
	GameManager.current_state = GameManager.State.SELECTION
	GameManager.player_select_action(1, p1_card, p1_extra)
	GameManager.state.p2_action_queue = p2_card
	GameManager.state.p2_rage_active = bool(p2_extra.get("rage", false))
	GameManager.resolve_clash()

#endregion


#region Core Mechanic Tests

func _test_block_and_sp_recovery() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 10, 5, 5, 2)
	GameManager.p1_data.current_sp = 1
	_clash(_action("Basic Block"), _action("Basic Light"))
	_check("Block stops 1 dmg & recovers +2 SP", GameManager.p1_data.current_hp == 5 and GameManager.p1_data.current_sp == 3,
		"hp=%d sp=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp])


func _test_guard_break_ignores_block() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	_clash(_action("Basic Technical"), _action("Perfect Block"))
	_check("Guard Break bypasses Block 4", GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)


func _test_dodge_success_and_failure() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Dodge"), _action("Basic Technical"))
	_check("Dodge 2 nullifies Cost 2 Guard Break + Tiring",
		GameManager.p1_data.current_hp == 5 and GameManager.p1_data.current_sp == 5 and GameManager.state.momentum == 6,
		"hp=%d sp=%d mom=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp, GameManager.state.momentum])

	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Dodge"), _action("Basic Heavy"))
	_check("Dodge 2 fails against Cost 3 Heavy", GameManager.p1_data.current_hp == 2, "hp=%d" % GameManager.p1_data.current_hp)


func _test_parry_success_and_failure() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Parry"), _action("Basic Heavy"))
	_check("Parry succeeds vs Mom 3 (0 dmg, Mom 5->4, p2_must_opener)",
		GameManager.p1_data.current_hp == 5 and GameManager.state.momentum == 4 and GameManager.state.p2_must_opener,
		"hp=%d mom=%d must_opener=%s" % [GameManager.p1_data.current_hp, GameManager.state.momentum, str(GameManager.state.p2_must_opener)])

	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Parry"), _action("Lariat"))
	_check("Parry fails vs Mom 2 (Mom == Fall Back 2 -> takes 3 dmg)",
		GameManager.p1_data.current_hp == 2 and not GameManager.state.p2_must_opener,
		"hp=%d must_opener=%s" % [GameManager.p1_data.current_hp, str(GameManager.state.p2_must_opener)])

	# Parry steals TOTAL momentum gain (including all Repeat hits)
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 3, 5, 2)
	_clash(_action("Basic Parry"), _action("Roll Punch"))
	_check("Parry succeeds vs 3-hit Roll Punch (total Mom 3 > Fall Back 2 -> 0 dmg, Mom 5->4, p2_must_opener)",
		GameManager.p1_data.current_hp == 5 and GameManager.state.momentum == 4 and GameManager.state.p2_must_opener,
		"hp=%d mom=%d must_opener=%s" % [GameManager.p1_data.current_hp, GameManager.state.momentum, str(GameManager.state.p2_must_opener)])

	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 2, 5, 2)
	_clash(_action("Basic Parry"), _action("Roll Punch"))
	_check("Parry fails vs 2-hit Roll Punch (total Mom 2 == Fall Back 2 -> takes 2 dmg)",
		GameManager.p1_data.current_hp == 3 and not GameManager.state.p2_must_opener,
		"hp=%d must_opener=%s" % [GameManager.p1_data.current_hp, str(GameManager.state.p2_must_opener)])


func _test_reversal_steals_offence() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 6, 2)
	_clash(_action("Basic Reversal"), _action("Basic Positioning"))
	_check("Reversal flips attacker to P1 on Fall Back", GameManager.get_attacker() == 1 and GameManager.state.momentum == 5,
		"attacker=%d mom=%d" % [GameManager.get_attacker(), GameManager.state.momentum])


func _test_initial_clash_priority_and_tie() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 2)
	_clash(_action("Basic Light"), _action("Haymaker"))
	_check("Initial Clash: lower Cost (1) beats higher Cost (3) despite P2 priority",
		GameManager.get_attacker() == 1 and GameManager.state.momentum == 4,
		"attacker=%d mom=%d" % [GameManager.get_attacker(), GameManager.state.momentum])

	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 2)
	_clash(_action("Basic Light"), _action("Basic Light"))
	_check("Initial Clash tie: Priority Token awards P2 & swaps to P1",
		GameManager.get_attacker() == 2 and GameManager.state.priority_player == 1,
		"attacker=%d prio=%d" % [GameManager.get_attacker(), GameManager.state.priority_player])


func _test_wall_crush_sp_and_hp_overflow() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 8, 2)
	GameManager.p1_data.current_sp = 0
	# Def +1 SP in Phase 1 -> 1 SP, then Wall Crush (Fall Back 2) drains 1 SP + 1 HP
	_clash(_action("Basic Parry"), _action("Basic Heavy"))
	_check("Wall Crush overflows SP into HP at Mom 8",
		GameManager.p1_data.current_sp == 0 and GameManager.p1_data.current_hp == 4,
		"hp=%d sp=%d" % [GameManager.p1_data.current_hp, GameManager.p1_data.current_sp])


func _test_feint_combine_and_skip_live_path() -> void:
	# Reworked Wind Up (Block 1, Opportunity 2) blocks Basic Light & banks Opportunity 2 without dealing damage
	_setup_match(CharacterData.ClassType.NONE, 1, 4, CharacterData.ClassType.NONE, 1, 4, 5, 2)
	_clash(_action("Wind Up"), _action("Basic Light"))
	_check("Reworked Wind Up blocks Basic Light & grants Opportunity 2",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp == 1 and GameManager.state.p1_opportunity_stat == 2,
		"p1_hp=%d p2_hp=%d opp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp, GameManager.state.p1_opportunity_stat])

	# Reworked Elbow Block (Block 1, Damage 1) blocks Basic Light & KOs 1 HP Sensei in 1 clash
	_setup_match(CharacterData.ClassType.NONE, 1, 4, CharacterData.ClassType.NONE, 1, 4, 5, 2)
	_clash(_action("Elbow Block"), _action("Basic Light"))
	_check("Reworked Elbow Block blocks Basic Light & KOs 1 HP Sensei in 1 clash",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp <= 0,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])

	# Reworked Read Defence (Cost 2, Guard Break, Damage 1, Create Opening 2) pierces Block & sets Opening
	_setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 3, 1)
	_clash(_action("Read Defence"), _action("Basic Block"))
	_check("Reworked Read Defence pierces Block & grants Opening 2",
		GameManager.p2_data.current_hp == 4 and GameManager.state.p1_opening_stat == 2 and GameManager.p1_data.current_sp == 2,
		"p2_hp=%d open=%d p1_sp=%d" % [GameManager.p2_data.current_hp, GameManager.state.p1_opening_stat, GameManager.p1_data.current_sp])


func _test_multi_lock_and_cost_cap() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 0, 0, 1)
	_clash(_action("Grab"), _action("Basic Reversal"))
	_check("Multi 2 locks opponent card & caps P1 next cost to 2",
		GameManager.state.p2_locked_card != null and GameManager.state.p2_locked_card.display_name == "Basic Reversal" and GameManager.state.p1_cost_limit == 2,
		"locked=%s limit=%d" % [str(GameManager.state.p2_locked_card), GameManager.state.p1_cost_limit])

	# Defence Multi locks the attacker whenever it activates
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	var def_multi: ActionData = _action("Basic Block")
	def_multi.multi_limit = 1
	_clash(_action("Basic Light"), def_multi)
	_check("Defence Multi locks attacker & caps P2 next cost to 1",
		GameManager.state.p1_locked_card != null and GameManager.state.p1_locked_card.display_name == "Basic Light" and GameManager.state.p2_cost_limit == 1,
		"locked=%s limit=%d" % [str(GameManager.state.p1_locked_card), GameManager.state.p2_cost_limit])

	# One Two has is_opener = true so Multi Offence can start combos
	var one_two: ActionData = _action("One Two")
	_check("One Two is_opener is true", one_two != null and one_two.is_opener, "is_opener=%s" % str(one_two.is_opener if one_two else false))


func _test_repeat_sp_scaling() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 2, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	_clash(_action("Roll Punch"), _action("Basic Reversal"))
	_check("Repeat 3 with 2 SP executes 2 hits (2 dmg, 0 SP left)",
		GameManager.p2_data.current_hp == 3 and GameManager.p1_data.current_sp == 0,
		"p2_hp=%d p1_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.current_sp])


func _test_opening_and_opportunity() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Resounding Parry"), _action("Basic Heavy"))
	_check("Create Opening 2 sets p1_opening_stat = 2", GameManager.state.p1_opening_stat == 2, "opening=%d" % GameManager.state.p1_opening_stat)

	# Any Opening (>= 1) unlocks Counter 2 cards (e.g. Throw), while Opening 0 still blocks them
	var throw_card: ActionData = _action("Throw")
	var legal_with_open1: Dictionary = CombatRulesScript.evaluate_card_legality(
		GameManager.p1_data, throw_card, {"opening_stat": 1, "max_cost": 99, "needs_opener": false, "can_use_super": false}
	)
	var illegal_with_open0: Dictionary = CombatRulesScript.evaluate_card_legality(
		GameManager.p1_data, throw_card, {"opening_stat": 0, "max_cost": 99, "needs_opener": false, "can_use_super": false}
	)
	_check("Any Opening (>= 1) unlocks Counter 2 cards while Opening 0 blocks them",
		bool(legal_with_open1.get("valid", false)) and not bool(illegal_with_open0.get("valid", true)),
		"open1=%s open0=%s" % [str(legal_with_open1), str(illegal_with_open0)])

	_setup_match(CharacterData.ClassType.NONE, 5, 2, CharacterData.ClassType.NONE, 5, 0, 5, 0)
	_clash(_action("Create Space"), _action("Basic Positioning"))
	_check("Opportunity 1 granted by Create Space", GameManager.state.p1_opportunity_stat == 1, "opp=%d" % GameManager.state.p1_opportunity_stat)
	_clash(_action("Drop Kick"), _action("Basic Block"))
	_check("Opportunity 1 discounts Drop Kick (3->2 SP) and lands 3 dmg",
		GameManager.p1_data.current_sp == 0 and GameManager.p2_data.current_hp == 2,
		"p1_sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])


func _test_injured_tick_and_cure() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	_clash(_action("Twist Arm"), _action("Master Block"))
	_check("Injured applied through Block without ticking on application clash",
		GameManager.has_status(2, "Injured") and GameManager.p2_data.current_hp == 5,
		"has_inj=%s p2_hp=%d" % [str(GameManager.has_status(2, "Injured")), GameManager.p2_data.current_hp])
	_clash(_action("Basic Light"), _action("Master Block"))
	_check("Injured ticks for 1 HP on subsequent clash", GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)
	_clash(_action("Basic Light"), _action("Basic Parry"))
	_check("Fall Back cures Injured cleanly", not GameManager.has_status(2, "Injured"), "still_injured")


func _test_retaliate_current_clash() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Redirect"), _action("Lariat"))
	_check("Retaliate reflects Lariat's 3 dmg in current clash",
		GameManager.p2_data.current_hp == 2 and GameManager.p1_data.current_hp == 2,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])


func _test_tiring_normal_vs_heavy() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.QUICK, 5, 0, 3, 1)
	_clash(_action("Headbutt"), _action("Perfect Block"))
	_check("Tiring drains SP only on non-Heavy fighter (clamps at 0 SP, 0 HP loss)",
		GameManager.p2_data.current_sp == 0 and GameManager.p2_data.current_hp == 5,
		"p2_hp=%d p2_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p2_data.current_sp])

	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.HEAVY, 5, 4, 3, 1)
	GameManager.p2_data.current_sp = 1
	_clash(_action("Headbutt"), _action("Master Block"))
	_check("Tiring overflows into HP damage on Heavy fighter at low SP",
		GameManager.p2_data.current_sp == 0 and GameManager.p2_data.current_hp == 4,
		"p2_hp=%d p2_sp=%d" % [GameManager.p2_data.current_hp, GameManager.p2_data.current_sp])


func _test_class_passives_all_four() -> void:
	# Heavy Rage
	_setup_match(CharacterData.ClassType.HEAVY, 4, 0, CharacterData.ClassType.NONE, 3, 0, 3, 1)
	_clash(_action("Drop Kick"), _action("Basic Block"), {"rage": true})
	_check("Heavy Passive (Rage): pays 3 HP at 0 SP and lands lethal 3 dmg",
		GameManager.p1_data.current_hp == 1 and GameManager.p2_data.current_hp <= 0,
		"p1_hp=%d p2_hp=%d" % [GameManager.p1_data.current_hp, GameManager.p2_data.current_hp])

	# Patient Bide (clean defence grants +1 Dmg, max +1, consumed only by next damaging OFFENCE action)
	_setup_match(CharacterData.ClassType.PATIENT, 5, 4, CharacterData.ClassType.NONE, 3, 4, 3, 2)
	GameManager.p1_data.current_sp = 3
	GameManager.p2_data.current_sp = 1
	_clash(_action("Guarded Parry"), _action("Basic Light"))
	_check("Patient Passive (Bide): 0 damage taken while defending arms Bide (+1)",
		GameManager.p1_data.patient_buff_active and GameManager.p1_data.patient_bide_stacks == 1,
		"bide=%s stacks=%d" % [str(GameManager.p1_data.patient_buff_active), GameManager.p1_data.patient_bide_stacks])
	_clash(_action("Basic Block"), _action("Basic Positioning"))
	_check("Patient Passive (Bide): second clean defence does NOT exceed +1 cap and deals no dmg",
		GameManager.p2_data.current_hp == 3 and GameManager.p1_data.patient_bide_stacks == 1,
		"p2_hp=%d stacks=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.patient_bide_stacks])
	_clash(_action("Haymaker"), _action("Basic Block"))
	_check("Patient Passive (Bide): consumes +1 on next damaging Offence action (2+1-1=2 dmg)",
		GameManager.p2_data.current_hp == 1 and not GameManager.p1_data.patient_buff_active and GameManager.p1_data.patient_bide_stacks == 0,
		"p2_hp=%d stacks=%d" % [GameManager.p2_data.current_hp, GameManager.p1_data.patient_bide_stacks])

	# Bide must NOT be consumed by a defensive damaging card (Counter Strike)
	_setup_match(CharacterData.ClassType.PATIENT, 5, 4, CharacterData.ClassType.NONE, 5, 4, 3, 2)
	GameManager.p1_data.current_sp = 4
	GameManager.p2_data.current_sp = 2
	_clash(_action("Guarded Parry"), _action("Basic Light"))
	_clash(_action("Counter Strike"), _action("Basic Light"))
	_check("Patient Passive (Bide): Counter Strike (defence) does NOT consume Bide",
		GameManager.p1_data.patient_bide_stacks == 1,
		"stacks=%d" % GameManager.p1_data.patient_bide_stacks)

	# Quick Relentless
	_setup_match(CharacterData.ClassType.QUICK, 5, 3, CharacterData.ClassType.NONE, 5, 0, 3, 1)
	_clash(_action("Roll Punch"), _action("Basic Reversal"))
	_check("Quick Passive (Relentless): 3-hit Repeat refunds +1 SP and keeps combo alive",
		GameManager.p1_data.current_sp == 1 and GameManager.state.current_combo_attacker == 1,
		"sp=%d combo=%d" % [GameManager.p1_data.current_sp, GameManager.state.current_combo_attacker])

	# Technical Custom Technique (+Opener)
	_setup_match(CharacterData.ClassType.TECHNICAL, 5, 4, CharacterData.ClassType.NONE, 1, 4, 0, 0, 1)
	_clash(_action("Basic Technical"), _action("Master Block"), {"technique": 1})
	_check("Technical Passive (Custom Technique +Opener): costs +1 SP and KOs through Block",
		GameManager.p1_data.current_sp == 1 and GameManager.p2_data.current_hp <= 0,
		"sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])


func _test_super_one_use_per_match() -> void:
	_setup_match(CharacterData.ClassType.NONE, 6, 6, CharacterData.ClassType.NONE, 10, 4, 1, 1)
	_clash(_action("Vital Point Assault"), _action("Perfect Block"))
	_check("Super marks has_used_super = true and deals Repeat Guard Break dmg",
		GameManager.p1_data.has_used_super and GameManager.p2_data.current_hp == 4,
		"used=%s p2_hp=%d" % [str(GameManager.p1_data.has_used_super), GameManager.p2_data.current_hp])


func _test_tier1_defence_recover_and_super_latch() -> void:
	# 1. Damaging Defence cards (Counter Strike, Resounding Counter) do NOT receive passive Defence +1 SP Recover
	_setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 5, 2)
	GameManager.p1_data.current_sp = 4
	_clash(_action("Counter Strike"), _action("Basic Light"))
	_check("Damaging Defence card (Counter Strike) does NOT gain passive Defence +1 SP",
		GameManager.p1_data.current_sp == 2 and GameManager.p2_data.current_hp == 5,
		"p1_sp=%d p2_hp=%d" % [GameManager.p1_data.current_sp, GameManager.p2_data.current_hp])

	# 2. Non-damaging Defence card (Master Block) STILL receives passive Defence +1 SP Recover
	_setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 5, 2)
	GameManager.p1_data.current_sp = 2
	_clash(_action("Master Block"), _action("Basic Light"))
	_check("Non-damaging Defence card (Master Block) still gains passive Defence +1 SP",
		GameManager.p1_data.current_sp == 2, "p1_sp=%d" % GameManager.p1_data.current_sp)

	# 3. Super Unlock Latch: reaching Wall once unlocks Super for the rest of combat (even after moving away)
	_setup_match(CharacterData.ClassType.HEAVY, 5, 4, CharacterData.ClassType.NONE, 10, 4, 2, 1)
	_clash(_action("Basic Light"), _action("Basic Block"))
	_check("Reaching Wall latches p1_super_unlocked = true",
		GameManager.state.momentum == 1 and GameManager.state.p1_super_unlocked,
		"mom=%d unlocked=%s" % [GameManager.state.momentum, str(GameManager.state.p1_super_unlocked)])

	# Push momentum back to 3 and verify Super remains legal AND Final Strike (Cost 5) is castable by Lv.1 Heavy via Rage
	GameManager.state.momentum = 3
	var c: Dictionary = CombatRulesScript.get_player_constraints(1)
	var fs: ActionData = _action("Final Strike")
	GameManager.p1_data.current_sp = 4
	GameManager.p1_data.current_hp = 5
	var ev: Dictionary = CombatRulesScript.evaluate_card_legality(GameManager.p1_data, fs, c, false, 0, false, 0)
	_check("Latched Super stays legal off-Wall & Lv.1 Heavy can cast Final Strike (Cost 5) via Rage",
		bool(c["can_use_super"]) and bool(ev["valid"]),
		"can_use_super=%s valid=%s reason=%s" % [str(c["can_use_super"]), str(ev["valid"]), str(ev["reason"])])

	# Verify MatchState dict roundtrip preserves p1_super_unlocked
	var dict_snap: Dictionary = GameManager.state.to_dict()
	var ms2: MatchState = MatchState.new()
	ms2.from_dict(dict_snap)
	_check("MatchState serialization preserves p1_super_unlocked / p2_super_unlocked",
		ms2.p1_super_unlocked and not ms2.p2_super_unlocked)

	# 4. Basic Positioning 0-SP bot escape: bot at 0 SP with no-op opener/stance chooses Struggle or valid card
	_setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 0, 0, 1)
	GameManager.p1_data.current_sp = 0
	GameManager.p1_data.deck = [_action("Basic Light")]
	var bot_choice: Dictionary = preload("res://Scripts/Battle/BotDecisionMaker.gd").choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.OFFENCE, true, 99, 0, false, 0, false, 0
	)
	var picked_card: ActionData = bot_choice.get("card", null) as ActionData
	_check("Bot at 0 SP with only Basic Light picks Struggle to recover SP (no 0-SP soft-lock)",
		picked_card != null and picked_card.is_struggle,
		"picked=%s" % (picked_card.display_name if picked_card else "null"))


func _test_equipment_and_sponsor_modifiers() -> void:
	var p1: CharacterData = _make_fighter("P1", CharacterData.ClassType.NONE, 6, 5)
	var p2: CharacterData = _make_fighter("P2", CharacterData.ClassType.NONE, 6, 5)
	var eq: EquipmentData = EquipmentData.new()
	eq.item_name = "Test Gloves"
	eq.damage_modifier = 2
	eq.starting_opportunity = 2
	p1.equipment.append(eq)

	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules("Dojo")
	GameManager.reset_combat()

	_check("Equipment starting_opportunity applies in reset_combat()",
		GameManager.state.p1_opportunity_stat == 2, "opp=%d" % GameManager.state.p1_opportunity_stat)

	# Verify +damage_modifier does NOT turn 0-dmg Basic Positioning into an attack
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	_clash(_action("Basic Positioning"), _action("Basic Reversal"))
	_check("Equipment +damage_modifier does not add dmg to 0-dmg utility cards",
		GameManager.p2_data.current_hp == 6, "p2_hp=%d" % GameManager.p2_data.current_hp)


func _test_feint_preserves_reversal_and_recover_cures_injury() -> void:
	# Reworked Go with the Flow cures Injury via Fall Back 1 and grants Opportunity 2
	_setup_match(CharacterData.ClassType.NONE, 3, 2, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	GameManager.p1_data.statuses["Injured"] = 1
	_clash(_action("Go with the Flow"), _action("Basic Block"))
	_check("Reworked Go with the Flow cures Injury via Fall Back 1 and grants Opportunity 2",
		not GameManager.has_status(1, "Injured") and GameManager.state.p1_opportunity_stat == 2,
		"has_inj=%s opp=%d" % [str(GameManager.has_status(1, "Injured")), GameManager.state.p1_opportunity_stat])

	# Reworked Read Offence (Cost 2, Dodge 1, Opening 2, Opportunity 1) dodges Cost 1 attack & grants Opening 2 + Opportunity 1
	_setup_match(CharacterData.ClassType.NONE, 5, 4, CharacterData.ClassType.NONE, 5, 4, 5, 2)
	_clash(_action("Read Offence"), _action("Basic Light"))
	_check("Reworked Read Offence dodges Cost 1 attack & grants Opening 2 + Opportunity 1",
		GameManager.p1_data.current_hp == 5 and GameManager.state.p1_opening_stat == 2 and GameManager.state.p1_opportunity_stat == 1,
		"p1_hp=%d open=%d opp=%d" % [GameManager.p1_data.current_hp, GameManager.state.p1_opening_stat, GameManager.state.p1_opportunity_stat])

	# Recover X alone (Basic Block) does NOT cure Injured (only Heal or Fall Back cures Injured)
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	GameManager.p1_data.statuses["Injured"] = 1
	_clash(_action("Basic Block"), _action("Basic Light"))
	_check("Recover X (Basic Block) does NOT passively cure Injured",
		GameManager.has_status(1, "Injured") and GameManager.p1_data.current_hp == 4,
		"has_inj=%s p1_hp=%d" % [str(GameManager.has_status(1, "Injured")), GameManager.p1_data.current_hp])


func _test_combat_rules_snapshot_roundtrip() -> void:
	var base: ActionData = _action("Basic Technical")
	var tech_card: ActionData = CombatRulesScript.apply_technique(base, 1)
	var snap: Dictionary = CombatRulesScript.serialize_action_snapshot(tech_card)
	var restored: ActionData = CombatRulesScript.deserialize_action_snapshot(snap)
	_check("CombatRules snapshot preserves Technical+ modified card (name, cost, is_opener, guard_break)",
		restored != null and restored.display_name == tech_card.display_name and restored.cost == tech_card.cost and restored.is_opener and restored.guard_break,
		"restored=%s" % str(restored))

	var struggle: ActionData = GameManager.get_struggle_action(ActionData.Type.DEFENCE)
	var s_restored: ActionData = CombatRulesScript.deserialize_action_snapshot(CombatRulesScript.serialize_action_snapshot(struggle))
	_check("CombatRules snapshot preserves Struggle card",
		s_restored != null and s_restored.is_struggle and s_restored.type == ActionData.Type.DEFENCE)


func _test_failed_card_does_not_block_or_arm_bide() -> void:
	# P2 is Patient at 0 SP, plays Crushing Block (Cost 2, Block 2) vs P1 Basic Light (1 dmg)
	# Def +1 SP gives P2 1 SP < 2 SP -> action FAILS -> P2 must take full 1 dmg (no block)
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.PATIENT, 5, 0, 3, 1)
	_clash(_action("Basic Light"), _action("Crushing Block"))
	_check("Failed defensive card (insufficient SP) does NOT block incoming damage",
		GameManager.p2_data.current_hp == 4, "p2_hp=%d" % GameManager.p2_data.current_hp)

	# Failed defensive card (insufficient SP -> takes damage) must NOT arm Patient Bide
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.PATIENT, 5, 0, 3, 1)
	var expensive_fb: ActionData = _action("Guarded Parry")
	expensive_fb.cost = 3
	_clash(_action("Basic Light"), expensive_fb)
	_check("Failed defensive card does NOT arm Patient Bide passive",
		not GameManager.p2_data.patient_buff_active and GameManager.p2_data.patient_bide_stacks == 0 and GameManager.p2_data.current_hp == 4,
		"bide=%s stacks=%d p2_hp=%d" % [str(GameManager.p2_data.patient_buff_active), GameManager.p2_data.patient_bide_stacks, GameManager.p2_data.current_hp])


func _test_status_death_fires_game_over_once() -> void:
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 1, 5, 3, 1)
	GameManager.p2_data.statuses["Injured"] = 1
	_clash(_action("Basic Light"), _action("Master Block"))
	_check("Status KO (Injured tick) fires game_over exactly once & sets State.GAME_OVER",
		_game_over_count == 1 and _match_winner == 1 and GameManager.current_state == GameManager.State.GAME_OVER,
		"count=%d winner=%d state=%d" % [_game_over_count, _match_winner, int(GameManager.current_state)])


func _test_sponsor_passives_and_mode_isolation() -> void:
	# 1. TitanDemolitions (+3 Wall Crush) activates in Arcade mode
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 1, 1)
	GameManager.p2_data.current_sp = 0
	RunManager.is_arcade_mode = true
	RunManager.active_sponsor = load("res://Data/Sponsors/TitanDemolitions.tres") as SponsorData
	# P2 is at Wall (Mom 1) with 0 SP (+1 Def SP = 1 SP), plays Basic Parry (Fall Back 2) vs Basic Positioning (0 dmg)
	# Wall Crush = 2 base + 3 TitanDemolitions = 5 -> drains 1 SP + 4 HP -> P2 goes 6 -> 2 HP!
	_clash(_action("Basic Positioning"), _action("Basic Parry"))
	_check("TitanDemolitions sponsor adds +3 Wall Crush damage in Arcade mode",
		GameManager.p2_data.current_hp == 2, "p2_hp=%d" % GameManager.p2_data.current_hp)

	# 2. PhantomSyndicate (+2 Combo SP Regen -> rate 2) activates in Arcade mode
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	GameManager.p1_data.current_sp = 2
	RunManager.is_arcade_mode = true
	RunManager.active_sponsor = load("res://Data/Sponsors/PhantomSyndicate.tres") as SponsorData
	# P1 starts with 2 SP, plays Roll Punch (2 hits = 2 SP spent) -> Hit #2 triggers Flow (+1 SP)!
	_clash(_action("Roll Punch"), _action("Basic Block"))
	_check("PhantomSyndicate sponsor activates Combo SP Regen (rate=2, +1 SP on 2nd hit) in Arcade mode",
		GameManager.get_effective_combo_sp_rate(1) == 2 and GameManager.p1_data.current_sp == 1,
		"rate=%d p1_sp=%d" % [GameManager.get_effective_combo_sp_rate(1), GameManager.p1_data.current_sp])

	# 3. Mode Isolation: when is_arcade_mode == false, active_sponsor MUST NOT leak!
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	GameManager.p1_data.current_sp = 2
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = load("res://Data/Sponsors/PhantomSyndicate.tres") as SponsorData
	_clash(_action("Roll Punch"), _action("Basic Block"))
	_check("Sponsor passives do NOT leak when RunManager.is_arcade_mode == false",
		GameManager.get_effective_combo_sp_rate(1) == 0 and GameManager.p1_data.current_sp == 0,
		"rate=%d p1_sp=%d" % [GameManager.get_effective_combo_sp_rate(1), GameManager.p1_data.current_sp])
	RunManager.active_sponsor = null


func _test_class_factory_case_insensitive_and_speed() -> void:
	_check("ClassFactory.get_id_by_name handles mixed-case 'drive forward' (65) and 'Wind Up' (35)",
		ClassFactory.get_id_by_name("drive forward") == 65 and ClassFactory.get_id_by_name("Wind Up") == 35,
		"drive_forward=%d wind_up=%d" % [ClassFactory.get_id_by_name("drive forward"), ClassFactory.get_id_by_name("Wind Up")])
	var quick_char: CharacterData = ClassFactory.create_character(CharacterData.ClassType.QUICK, "QuickCheck")
	_check("ClassFactory.create_character preserves class base_speed (Quick == 4)",
		quick_char.speed == 4, "speed=%d" % quick_char.speed)


func _test_clash_outcome_banner_signals() -> void:
	_last_banner_headline = ""
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Parry"), _action("Basic Heavy"))
	_check("Clash outcome banner emits PARRIED! on successful Parry", _last_banner_headline.begins_with("PARRIED!"), "got=" + _last_banner_headline)

	_last_banner_headline = ""
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 5, 2)
	_clash(_action("Basic Dodge"), _action("Basic Technical"))
	_check("Clash outcome banner emits DODGED! on clean Dodge", _last_banner_headline.begins_with("DODGED!"), "got=" + _last_banner_headline)

	_last_banner_headline = ""
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	_clash(_action("Basic Technical"), _action("Perfect Block"))
	_check("Clash outcome banner emits GUARD BROKEN! on Guard Break vs Block", _last_banner_headline.begins_with("GUARD BROKEN!"), "got=" + _last_banner_headline)


func _test_run_save_load_roundtrip() -> void:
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
	_check("RunSaveData roundtrip preserves sponsor, league, rerolls, gym buff, statuses, boss & pending victory flags", ok)

	# Verify CACHE_MODE_IGNORE: overwriting the same file reflects updated level immediately
	RunManager.current_level = 7
	RunManager.pending_league_victory = false
	RunManager.save_run()
	var reloaded: RunSaveData = RunManager.peek_save_file(test_file)
	_check("RunSaveManager bypasses resource cache on overwrite (level 4 -> 7)",
		reloaded != null and reloaded.current_level == 7 and not reloaded.pending_league_victory,
		"level=%s" % str(reloaded.current_level if reloaded else -1))
	RunManager.delete_save_file(test_file)


func _test_match_telemetry_and_achievements() -> void:
	if RunManager.meta_data == null or RunManager.telemetry == null:
		_check("Telemetry & Meta initialized", false)
		return

	# Reset isolated in-memory meta snapshot for deterministic achievement verification
	RunManager.meta_data.career_stats = MatchTelemetryScript.new_stats_bucket()
	RunManager.meta_data.match_history.clear()
	RunManager.meta_data.unlocked_achievements.clear()
	RunManager.meta_data.completed_trials.clear()
	RunManager.meta_data.circuit_tokens = 0
	RunManager.meta_data.active_title = ""

	RunManager.telemetry._enabled_in_headless_tests = true
	_setup_match(CharacterData.ClassType.HEAVY, 5, 5, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	_clash(_action("Basic Heavy"), _action("Basic Reversal"))
	RunManager.telemetry._enabled_in_headless_tests = false

	var ms: Dictionary = RunManager.last_match_summary
	_check("MatchTelemetry records clashes, damage_dealt, flawless win, and match_history",
		int(ms.get("clashes", 0)) == 1 and int(ms.get("damage_dealt", 0)) == 3 and int(ms.get("flawless_wins", 0)) == 1 and RunManager.meta_data.match_history.size() == 1,
		"ms=%s hist=%d" % [str(ms), RunManager.meta_data.match_history.size()])
	var tl: Array = ms.get("timeline", []) as Array
	var tl_bb: String = MatchTelemetryScript.format_timeline_bbcode(ms)
	_check("MatchTelemetry records Key Clash timeline & formats BBCode",
		tl.size() == 1 and int(ms.get("key_clash_index", -1)) == 0 and "KEY CLASH #1" in tl_bb,
		"tl=%d key=%d" % [tl.size(), int(ms.get("key_clash_index", -1))])

	var expected_ach_tokens: int = 20 if ("custom_crafter" in RunManager.meta_data.unlocked_achievements) else 15
	_check("AchievementManager unlocks First Blood & Untouchable and grants 15T once (no double grant)",
		"first_blood" in RunManager.meta_data.unlocked_achievements
		and "untouchable" in RunManager.meta_data.unlocked_achievements
		and RunManager.meta_data.circuit_tokens == expected_ach_tokens,
		"unlocked=%s tokens=%d" % [str(RunManager.meta_data.unlocked_achievements), RunManager.meta_data.circuit_tokens])

	var second_pass: Array[Dictionary] = AchievementManagerScript.evaluate(RunManager, RunManager.meta_data, 0, false)
	var titles: Array[String] = AchievementCatalogScript.get_unlocked_titles(RunManager.meta_data)
	_check("AchievementManager prevents duplicate unlocks & exposes unlocked VS Titles",
		second_pass.is_empty() and "Untouchable" in titles and "Contender" in titles,
		"second=%d titles=%s" % [second_pass.size(), str(titles)])


func _test_custom_fighter_store_and_sandbox() -> void:
	var test_id: String = "__regression_custom_fighter"
	var class_pool: Array[ActionData] = CustomFighterStoreScript.get_legal_card_pool(CharacterData.ClassType.QUICK, false)
	var sandbox_pool: Array[ActionData] = CustomFighterStoreScript.get_legal_card_pool(CharacterData.ClassType.QUICK, true)
	_check("CustomFighterStore Sandbox pool strictly expands beyond single-class pool",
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
	var err: Error = CustomFighterStoreScript.save_fighter(payload)
	var loaded: Dictionary = CustomFighterStoreScript.load_fighter_file(CustomFighterStoreScript.CUSTOM_DIR + test_id + ".json")
	var built: CharacterData = CustomFighterStoreScript.build_character_data(loaded)
	var base_quick: CharacterData = ClassFactory.create_character(CharacterData.ClassType.QUICK, "Base", false)

	_check("CustomFighterStore JSON roundtrip clamps Point-Buy tier & builds playable Sandbox fighter",
		err == OK
		and bool(loaded.get("is_sandbox", false))
		and int(loaded.get("bonus_hp", 0)) == 4
		and int(loaded.get("bonus_sp", 0)) == 1
		and built != null
		and built.max_hp == base_quick.max_hp + 4
		and built.max_sp == base_quick.max_sp + 1
		and built.deck.size() == 4
		and CustomFighterStoreScript.get_origin_tag(true) == "Custom · Sandbox",
		"loaded=%s" % str(loaded))

	CustomFighterStoreScript.delete_fighter(test_id)


func _test_fight_tape_gauntlet_and_daily_challenge() -> void:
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
	_check("FightTapeStore caps rolling history at 5 & detects turning point clash",
		loaded_tapes.size() == 5 and int(loaded_tapes[0].get("turning_point_clash", 0)) == 2,
		"count=%d tp=%s" % [loaded_tapes.size(), str(loaded_tapes[0].get("turning_point_clash", 0) if not loaded_tapes.is_empty() else 0)])
	if FileAccess.file_exists(tmp_tape_path):
		DirAccess.remove_absolute(tmp_tape_path)

	# 2. GameManager live Fight Tape capture on KO
	_setup_match(CharacterData.ClassType.HEAVY, 6, 5, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	_clash(_action("Basic Heavy"), _action("Basic Reversal"))
	_check("GameManager records live Fight Tape clashes & saves last_completed_fight_tape on KO",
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
	_check("GauntletStore tracks streak, boss-every-3rd-bout, pitstop heal, & JSON roundtrip",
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
	_check("DailyChallengeStore generates identical deterministic config for the same date",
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
	_check("DailyChallengeStore clears 5-bout ladder, grants first_clear_today, & increments streak",
		bool(final_res.get("cleared_daily", false))
		and bool(final_res.get("first_clear_today", false))
		and int(dstore.get("daily_streak", 0)) == 1,
		"res=%s" % str(final_res))
	if FileAccess.file_exists(tmp_daily_path):
		DirAccess.remove_absolute(tmp_daily_path)

	# 5. Live Daily Mutator (GLASS_CANNON) applies +1 dmg & -1 max HP, and does NOT leak when disabled
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	RunManager.is_daily_mode = true
	RunManager.active_daily_mutator = "GLASS_CANNON"
	GameManager.reset_combat()
	GameManager.state.momentum = 3
	GameManager.state.current_combo_attacker = 1
	var glass_hp_ok: bool = (GameManager.p1_data.max_hp == 4 and GameManager.p2_data.max_hp == 4)
	_clash(_action("Basic Light"), _action("Basic Reversal"))
	_check("Daily Mutator GLASS_CANNON reduces max HP by 1 and adds +1 dmg (1->2 dmg)",
		glass_hp_ok and GameManager.p2_data.current_hp == 2,
		"hp_ok=%s p2_hp=%d" % [str(glass_hp_ok), GameManager.p2_data.current_hp])

	RunManager.is_daily_mode = false
	RunManager.is_cup_mode = false
	RunManager.active_daily_mutator = ""
	_setup_match(CharacterData.ClassType.NONE, 5, 5, CharacterData.ClassType.NONE, 5, 5, 3, 1)
	_clash(_action("Basic Light"), _action("Basic Reversal"))
	_check("Daily Mutator does NOT leak when RunManager.is_daily_mode == false",
		GameManager.p1_data.max_hp == 5 and GameManager.p2_data.current_hp == 4,
		"p1_max=%d p2_hp=%d" % [GameManager.p1_data.max_hp, GameManager.p2_data.current_hp])

	# 6. VERY_HARD AI avoids Fall Back wall-crush when pinned on own wall
	_setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 1, 1)
	var fb_card: ActionData = _action("Basic Block")
	fb_card.display_name = "Test Fall Back"
	fb_card.block_value = 0
	fb_card.fall_back_value = 2
	var blk_card: ActionData = _action("Basic Block")
	GameManager.p2_data.deck = [fb_card, blk_card]
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_HARD
	GameManager.state.momentum = 1
	GameManager.state.current_combo_attacker = 1
	var vh_pick: Dictionary = BotDecisionMaker.choose_action(
		GameManager.p2_data, GameManager.p1_data, 2, ActionData.Type.DEFENCE, false, 99, 0, false, 0
	)
	var picked_card: ActionData = vh_pick.get("card") as ActionData
	_check("VERY_HARD AI avoids Fall Back self-crush when pinned on own wall",
		picked_card != null and picked_card.fall_back_value == 0,
		"picked=%s" % (picked_card.display_name if picked_card != null else "null"))
	GameManager.ai_difficulty = GameManager.Difficulty.MEDIUM

	# 7. EventRoom expanded Circuit encounter pool
	var ev_script: Script = load("res://Scripts/EventRoom.gd") as Script
	var ev_ids: Array = ev_script.get("EVENT_IDS") if ev_script != null else []
	_check("EventRoom registers 10+ Circuit encounter events",
		ev_ids.size() >= 10,
		"count=%d" % ev_ids.size())

	# 8. Multi-from-Multi is forbidden (prevents infinite Multi self-loop)
	_setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 6, 5, 3, 1)
	var multi_a: ActionData = _action("Basic Light")
	multi_a.display_name = "Test Multi A"
	multi_a.cost = 0
	multi_a.multi_limit = 2
	var multi_b: ActionData = _action("Basic Light")
	multi_b.display_name = "Test Multi B"
	multi_b.cost = 0
	multi_b.multi_limit = 2
	_clash(multi_a, _action("Basic Block"))
	var c_after_multi: Dictionary = CombatRules.get_player_constraints(1)
	var eval_chain: Dictionary = CombatRules.evaluate_card_legality(GameManager.p1_data, multi_b, c_after_multi)
	_check("Multi action cannot be chained from another Multi action",
		bool(c_after_multi.get("forbid_multi", false))
		and not bool(eval_chain.get("valid", true))
		and str(eval_chain.get("reason", "")) == "no_chain_multi",
		"forbid=%s eval=%s" % [str(c_after_multi.get("forbid_multi", false)), str(eval_chain)])

	# 9. FighterAnimResolver maps all canonical archetypes accurately
	var a_light: ActionData = _action("Basic Light")
	var a_heavy: ActionData = _action("Basic Heavy")
	var a_block: ActionData = _action("Basic Block")
	var a_parry: ActionData = _action("Basic Parry")
	var a_dodge: ActionData = _action("Basic Dodge")
	var a_super: ActionData = _action("Basic Heavy")
	a_super.is_super = true
	var a_flurry: ActionData = _action("Basic Light")
	a_flurry.repeat_count = 2
	_check("FighterAnimResolver maps Light/Heavy/Block/Parry/Dodge/Super/Flurry cleanly",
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
	_check("All 4 classes load full-body SpriteFrames with all 12 canonical poses",
		all_frames_ok, missing_detail)

#endregion


#region All 28 Dojo Trials Verification

func _test_new_feature_suite() -> void:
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
	var code: String = CustomFighterStoreScript.encode_share_code(sample_fighter)
	var decoded: Dictionary = CustomFighterStoreScript.decode_share_code(code)
	var bad_dec: Dictionary = CustomFighterStoreScript.decode_share_code("INVALID:123")
	var dec_data: Dictionary = decoded.get("data", {}) as Dictionary
	var dec_cards: Array = dec_data.get("deck_cards", []) as Array
	_check("CustomFighterStore Share Code roundtrips valid cards & rejects invalid cards/prefixes",
		code.begins_with(CustomFighterStoreScript.SHARE_PREFIX)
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
	_check("CupBracketStore resolves all 7 single-elimination bouts and crowns a Champion",
		played_bouts == 7 and champ >= 0 and champ < 8,
		"bouts=%d champ=%d" % [played_bouts, champ])
	if saved_cup.is_empty():
		CupBracketStore.clear_bracket()
	else:
		CupBracketStore.save_bracket(saved_cup)

	# 3. FighterActor Boss & Rival variant accent resolution
	var boss_char: CharacterData = _make_fighter("Boss", CharacterData.ClassType.HEAVY, 6, 4)
	var gm_mod: EquipmentData = load("res://Data/BossModifiers/grandmaster.tres") as EquipmentData
	if gm_mod != null:
		boss_char.equipment.append(gm_mod)
	var gm_col: Color = FighterActor.resolve_variant_accent(boss_char, false)
	var rival_col: Color = FighterActor.resolve_variant_accent(_make_fighter("Rival", CharacterData.ClassType.QUICK, 5, 4), true)
	_check("FighterActor resolves distinct Boss (Grandmaster gold) & Rival (magenta) variant accents",
		gm_col.a > 0.5 and gm_col.r > 0.8 and gm_col.g > 0.7 and rival_col.a > 0.5 and rival_col != gm_col,
		"gm=%s rival=%s" % [str(gm_col), str(rival_col)])

	# 4. Online Room Code sanitization & generation
	var gen_code: String = NetworkManager.generate_room_code()
	var clean_code: String = NetworkManager.sanitize_room_code("  a1-b2-z9 ")
	_check("NetworkManager generates 4-char room codes & sanitizes input cleanly",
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
	_check("Class Mastery ranks & class_wins achievement progress evaluate cleanly",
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
	_check("BossRushStore builds Bosses, heals +2 HP, offers 3 pitstop upgrades, and tracks best streak",
		br_boss1 != null and not br_boss1.equipment.is_empty()
		and int(br_store.get("best_streak", 0)) == 2
		and int(br_store.get("total_bosses_slain", 0)) == 2
		and offers_cnt == 3,
		"best=%d offers=%d" % [int(br_store.get("best_streak", 0)), offers_cnt])
	if FileAccess.file_exists(tmp_br_path):
		DirAccess.remove_absolute(tmp_br_path)

	# 7. DeckStatsBar archetype classification & No Openers warning
	var def_only: Array[ActionData] = [_action("Basic Block"), _action("Basic Parry"), _action("Basic Dodge"), _action("Basic Reversal")]
	var def_analysis: Dictionary = DeckStatsBar.analyze_deck(def_only)
	var rush_deck: Array[ActionData] = [_action("Basic Light"), _action("Basic Light"), _action("Basic Light"), _action("Basic Light"), _action("Basic Technical")]
	var rush_analysis: Dictionary = DeckStatsBar.analyze_deck(rush_deck)
	_check("DeckStatsBar classifies FORTRESS vs RUSHDOWN and flags No Openers warning",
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
	_check("MatchTelemetry.explain_clash_rule explains Guard Break & Parry resolution rules",
		gb_exp.find("Guard Break") != -1 and parry_exp.find("Parry") != -1,
		"gb=%s parry=%s" % [gb_exp, parry_exp])

	# 9. MatchTelemetry Rivalry Ledger aggregation
	var riv_ledger: Array[Dictionary] = MatchTelemetry.build_rivalry_ledger([
		{"opponent": "Kaiji", "won": true},
		{"opponent": "Kaiji", "won": false},
		{"opponent": "Kaiji", "won": true},
		{"opponent": "Crash", "won": false},
	])
	_check("MatchTelemetry.build_rivalry_ledger aggregates per-opponent W/L & sorts by bouts",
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
	_check("FightTapeStore TAPE1: replay code roundtrips cleanly & rejects invalid codes",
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
	_check("All 7 arenas apply exact momentum lengths (4..12) and League 2+ hazard definitions",
		arenas_ok and GameManager.ALL_ARENAS.size() == 7,
		"count=%d" % GameManager.ALL_ARENAS.size())

	# 12. Circuit 2.0 EventRoom expanded to 16 encounters & 25+ Equipment resources
	var ev2_script: Script = load("res://Scripts/EventRoom.gd") as Script
	var ev2_ids: Array = ev2_script.get("EVENT_IDS") if ev2_script != null else []
	var eq_count: int = ResourceCatalog.load_dir("res://Data/Equipment/").size()
	_check("Circuit 2.0 registers 16 EventRoom encounters and 25+ Equipment items",
		ev2_ids.size() >= 16 and eq_count >= 25,
		"events=%d eq=%d" % [ev2_ids.size(), eq_count])

	# 13. Boss intro & Phase II barks resolve distinctly across modifiers
	var bui_script: GDScript = load("res://Scripts/BattleUI.gd") as GDScript
	var b1_intro: String = str(bui_script.call("get_boss_bark", "THE GRANDMASTER", false)) if bui_script != null else ""
	var b1_p2: String = str(bui_script.call("get_boss_bark", "THE GRANDMASTER", true)) if bui_script != null else ""
	var b2_intro: String = str(bui_script.call("get_boss_bark", "THE BERSERKER", false)) if bui_script != null else ""
	_check("Boss intro & Phase II signature barks resolve distinctly per modifier",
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
	_check("SettingsManager Accessibility flags toggle and restore cleanly", acc_ok)

	# 15. PaletteCatalog unlock, equip, and fallback
	var tmp_pal_path: String = "user://__regression_palettes.json"
	if FileAccess.file_exists(tmp_pal_path):
		DirAccess.remove_absolute(tmp_pal_path)
	var pal_meta: GlobalSaveData = GlobalSaveData.new()
	pal_meta.circuit_tokens = 30
	var unlocked_ok: bool = PaletteCatalog.unlock_palette("cyber_neon", pal_meta, tmp_pal_path)
	var eq_ok: bool = PaletteCatalog.equip_palette(CharacterData.ClassType.QUICK, "cyber_neon", tmp_pal_path)
	var active_pal: Dictionary = PaletteCatalog.get_equipped_palette(CharacterData.ClassType.QUICK, tmp_pal_path)
	_check("PaletteCatalog unlocks, equips per class, and deducts tokens cleanly",
		unlocked_ok and eq_ok and pal_meta.circuit_tokens == 10 and str(active_pal.get("id", "")) == "cyber_neon",
		"tokens=%d active=%s" % [pal_meta.circuit_tokens, str(active_pal)])
	if FileAccess.file_exists(tmp_pal_path):
		DirAccess.remove_absolute(tmp_pal_path)

	# 16. CircuitHistoryStore record + clone_run_to_custom_fighter roundtrip
	var tmp_hof_path: String = "user://__regression_hof.json"
	if FileAccess.file_exists(tmp_hof_path):
		DirAccess.remove_absolute(tmp_hof_path)
	var champ_f: CharacterData = _make_fighter("Circuit Champ", CharacterData.ClassType.HEAVY, 7, 5)
	champ_f.deck = [_action("Basic Light"), _action("Basic Block"), _action("Drop Kick")]
	var hof_entry: Dictionary = CircuitHistoryStore.record_run(champ_f, 1, true, "Test Run", "Iron Co", tmp_hof_path)
	var cloned: Dictionary = CircuitHistoryStore.clone_run_to_custom_fighter(hof_entry)
	var cloned_id: String = str(cloned.get("id", ""))
	var cloned_ok: bool = cloned_id != "" and str(cloned.get("name", "")).find("(Clone)") != -1
	_check("CircuitHistoryStore records runs & clones Champion cleanly to Custom Roster",
		cloned_ok and int(hof_entry.get("leagues_won", 0)) == 1,
		"cloned=%s" % str(cloned))
	if cloned_id != "":
		CustomFighterStoreScript.delete_fighter(cloned_id)
	if FileAccess.file_exists(tmp_hof_path):
		DirAccess.remove_absolute(tmp_hof_path)

	# 17. AIAdaptive habit tracking & scoring bonus
	AIAdaptive.reset_habits()
	var blk: ActionData = _action("Basic Block")
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	var adaptive_ai: AIAdaptive = AIAdaptive.new()
	var p_me: CharacterData = _make_fighter("Bot", CharacterData.ClassType.TECHNICAL, 6, 4)
	var p_opp: CharacterData = _make_fighter("Spammer", CharacterData.ClassType.HEAVY, 6, 4)
	var gb_card: ActionData = _action("Basic Technical")
	var normal_card: ActionData = _action("Basic Light")
	GameManager.start_combat(p_opp, p_me)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	AIAdaptive.record_opponent_card(1, blk)
	var s_gb: float = adaptive_ai.score_action(gb_card, p_me, p_opp, 2)
	var s_lg: float = adaptive_ai.score_action(normal_card, p_me, p_opp, 2)
	_check("AIAdaptive boosts Guard Break score when opponent spams Block",
		s_gb > s_lg, "gb=%.1f light=%.1f" % [s_gb, s_lg])

	# 18. SealedDraftStore 8-card + 1-gear draft completion & fighter hydration
	var tmp_sd_path: String = "user://__regression_sealed.json"
	if FileAccess.file_exists(tmp_sd_path):
		DirAccess.remove_absolute(tmp_sd_path)
	var sd: Dictionary = SealedDraftStore.create_draft("1p_gauntlet", CharacterData.ClassType.QUICK, CharacterData.ClassType.HEAVY, "Dojo", 2, tmp_sd_path)
	for _pick: int in range(9):
		sd = SealedDraftStore.pick_offer(sd, 0, tmp_sd_path)
	var sd_fighter: CharacterData = SealedDraftStore.build_drafted_fighter(sd, 1)
	_check("SealedDraftStore completes 8-card + 1-gear draft & builds valid fighter",
		str(sd.get("phase", "")) == "ready" and sd_fighter != null and sd_fighter.deck.size() == 8 and not sd_fighter.equipment.is_empty(),
		"phase=%s deck=%d eq=%d" % [str(sd.get("phase", "")), sd_fighter.deck.size() if sd_fighter != null else -1, sd_fighter.equipment.size() if sd_fighter != null else -1])
	if FileAccess.file_exists(tmp_sd_path):
		DirAccess.remove_absolute(tmp_sd_path)

	# 19. SettingsManager pinned_battle_music persistence
	var prev_pin: String = SettingsManager.get_pinned_battle_music()
	SettingsManager.update_pinned_battle_music("Street")
	var pin_ok: bool = SettingsManager.get_pinned_battle_music() == "Street"
	SettingsManager.update_pinned_battle_music(prev_pin)
	_check("SettingsManager persists pinned_battle_music cleanly", pin_ok)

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
	_check("SaveBackupStore round-trip & invalid-code rejection",
		orig_backup.begins_with("CLASH_SAVE1:")
		and not bool(bad_res.get("ok", true))
		and bool(good_res.get("ok", false))
		and restored_tokens == prev_tokens + 7,
		"bad=%s good=%s tokens=%d" % [str(bad_res), str(good_res), restored_tokens])

	# 21. Product version & NetworkManager protocol version configured
	var app_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_check("ProjectSettings version & NetworkManager.PROTOCOL_VERSION set",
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
	_check("CardCollectionStore starters, dev_unlock_all, pack opening & dust crafting",
		starter_owned and nonstarter_locked and dev_unlocked
		and bool(pack_res.get("ok", false))
		and (pack_res.get("cards", []) as Array).size() == 3
		and bool(craft_res.get("ok", false))
		and crafted_owned,
		"starter=%s locked=%s dev=%s pack=%s craft=%s" % [str(starter_owned), str(nonstarter_locked), str(dev_unlocked), str(pack_res.get("ok", false)), str(crafted_owned)])

	# 23. SaveBackupStore includes card_collection.json
	_check("SaveBackupStore tracks card_collection.json",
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
	_check("CardCollectionStore Super Pity (15), Daily Deal & Milestones",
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
	_check("SettingsManager persists window_mode, vsync & fps_cap", vid_ok)


func _test_all_28_dojo_trials() -> void:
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

	_check("Trial roster count matches test coverage (%d trials)" % TrialManager.get_all_trials().size(),
		TrialManager.get_all_trials().size() == cases.size())

	for tc: Dictionary in cases:
		var tid: String = str(tc["id"])
		var win_res: String = _run_trial_line(tid, tc["win"])
		var trap_res: String = _run_trial_line(tid, tc["trap"])
		_check("Dojo Trial '%s' (win=CLEARED, trap!=CLEARED)" % tid,
			win_res == "CLEARED" and trap_res != "CLEARED",
			"win=%s trap=%s" % [win_res, trap_res])


func _run_trial_line(trial_id: String, steps: Array) -> String:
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
		_match_ended = false
		_match_winner = 0
		GameManager.current_state = GameManager.State.SELECTION

		var p1_card: ActionData = _find_card(p1, str(step["c"]))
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
		var eff_cost: int = maxi(0, p1_card.cost + (1 if tech_idx > 0 else 0) - GameManager.state.p1_opportunity_stat)
		if p1.current_sp < eff_cost and not bool(extra.get("rage", false)):
			return "ILLEGAL_CANNOT_AFFORD"

		var feint_name: String = str(step.get("feint", ""))
		var fcard: ActionData = _find_card(p1, feint_name) if feint_name != "" else null
		_clash(p1_card, p2_card, extra, {}, fcard)

		var outcome: Dictionary = TrialManager.evaluate_trial_outcome(_match_ended, _match_winner)
		var status: String = str(outcome.get("status", "CONTINUE"))
		if status != "CONTINUE":
			return status

	return "DID_NOT_FINISH"


func _find_card(c: CharacterData, card_name: String) -> ActionData:
	for a: ActionData in c.deck:
		if a.display_name == card_name:
			return a
	return null


func _test_packs_bounties_recipes_and_ftue() -> void:
	var test_col_path: String = "user://test_fresh_collection.json"
	var test_bounty_path: String = "user://test_bounties.json"
	if FileAccess.file_exists(test_col_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_col_path))
	if FileAccess.file_exists(test_bounty_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_bounty_path))

	# 1. Fresh collection defaults & 5T/8T pack costs
	var fresh: Dictionary = CardCollectionStore.load_store(test_col_path)
	var starters: Array[String] = CardCollectionStore.get_starter_card_names()
	_check("Fresh collection starts with STARTING_FREE_PACKS (2)", int(fresh.get("free_packs", 0)) == CardCollectionStore.STARTING_FREE_PACKS)
	_check("Fresh collection starts with 0 dust", int(fresh.get("dust", -1)) == 0)
	_check("Fresh collection owns exact starter set", (fresh.get("owned_cards", []) as Array).size() == starters.size())
	_check("Standard pack costs 5T", int(CardCollectionStore.PACK_COSTS.get("standard", 0)) == 5)
	_check("Offence pack costs 8T", int(CardCollectionStore.PACK_COSTS.get("offence", 0)) == 8)
	_check("Defence pack costs 8T", int(CardCollectionStore.PACK_COSTS.get("defence", 0)) == 8)

	# 2. Opening a free pack grants 3 cards cleanly on isolated path
	var pack_res: Dictionary = CardCollectionStore.open_pack("standard", true, test_col_path)
	_check("Opening free standard pack succeeds", bool(pack_res.get("ok", false)))
	var pulled: Array = pack_res.get("cards", []) as Array
	_check("Standard pack grants 3 cards", pulled.size() == CardCollectionStore.CARDS_PER_PACK)
	var after_open: Dictionary = CardCollectionStore.load_store(test_col_path)
	_check("Free pack count decrements by 1", int(after_open.get("free_packs", -1)) == CardCollectionStore.STARTING_FREE_PACKS - 1)

	# 3. BountyStore deterministic generation, progress & double-claim block
	var bstore: Dictionary = BountyStoreScript.load_store(test_bounty_path, "2026-12-09")
	var daily: Array = bstore.get("daily", []) as Array
	var weekly: Array = bstore.get("weekly", []) as Array
	_check("BountyStore generates 3 daily bounties", daily.size() == BountyStoreScript.DAILY_COUNT)
	_check("BountyStore generates 2 weekly bounties", weekly.size() == BountyStoreScript.WEEKLY_COUNT)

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
	var completed_cnt: int = BountyStoreScript.record_match_progress(fake_stats, true, test_bounty_path, "2026-12-09")
	BountyStoreScript.record_match_progress(fake_stats, true, test_bounty_path, "2026-12-09")
	_check("BountyStore records match progress & completes bounties", completed_cnt >= 1)
	var first_daily_id: String = str((daily[0] as Dictionary).get("id", ""))
	var claim1: Dictionary = BountyStoreScript.claim_bounty(first_daily_id, test_bounty_path, false, "2026-12-09")
	_check("Claiming completed bounty succeeds with positive reward", bool(claim1.get("ok", false)) and int(claim1.get("reward", 0)) > 0)
	var claim2: Dictionary = BountyStoreScript.claim_bounty(first_daily_id, test_bounty_path, false, "2026-12-09")
	_check("Double-claiming the same bounty is blocked", not bool(claim2.get("ok", true)))

	# 4. Deck Recipe evaluation against isolated collection
	var rec_cards: Array = CustomFighterBuilderScript.DECK_RECIPES[0].get("cards", []) as Array
	var eval: Dictionary = CustomFighterBuilderScript.evaluate_recipe(rec_cards, test_col_path)
	var owned_arr: Array = eval.get("owned", []) as Array
	var miss_arr: Array = eval.get("missing", []) as Array
	_check("evaluate_recipe partitions all recipe cards into owned + missing", owned_arr.size() + miss_arr.size() == rec_cards.size())
	_check("evaluate_recipe computes non-negative total_dust", int(eval.get("total_dust", -1)) >= 0)

	# 5. FTUE 3-turn Interactive First Clash validation
	var ftue: Dictionary = TutorialManager.SCRIPTS.get("begin", {}) as Dictionary
	var ftue_steps: Array = ftue.get("steps", []) as Array
	_check("FTUE begin script has exactly 3 interactive steps", ftue_steps.size() == 3)
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var action_names: Dictionary = {}
	for a: ActionData in all_actions:
		action_names[a.display_name] = true
	var all_ftue_cards_valid: bool = true
	for st: Variant in ftue_steps:
		var sd: Dictionary = st as Dictionary
		if not action_names.has(str(sd.get("player_card", ""))) or not action_names.has(str(sd.get("bot_card", ""))):
			all_ftue_cards_valid = false
	_check("All FTUE step player_card and bot_card names exist in ActionData catalog", all_ftue_cards_valid)

	# 6. ContentRegistry ID + legacy display_name resolution + vaulted hiding
	_check("ContentRegistry loads 55 Core Set actions", ContentRegistryScript.get_all_actions().size() == 55)
	var by_id: ActionData = ContentRegistryScript.get_action(&"active_block")
	var by_name: ActionData = ContentRegistryScript.get_action("Guarded Parry")
	var by_case: ActionData = ContentRegistryScript.get_action("guarded parry")
	_check("ContentRegistry resolves ID, display_name, and lowercase alias to same ActionData",
		by_id != null and by_id == by_name and by_id == by_case and by_id.get_id() == &"active_block")
	_check("ContentRegistry hides vaulted actions (pummel / adept_block)",
		ContentRegistryScript.get_action(&"pummel") == null and ContentRegistryScript.get_action("Adept Block") == null)

	# 7. SaveService memory-backend isolation in headless mode
	var mem_path: String = "user://test_savesvc_mem/sample.json"
	SaveServiceScript.write_json(mem_path, {"ok": true, "count": 42})
	var mem_loaded: Dictionary = SaveServiceScript.read_json(mem_path, {}) as Dictionary
	var mem_list: PackedStringArray = SaveServiceScript.list_files("user://test_savesvc_mem/", ".json")
	_check("SaveService memory backend active in headless & isolates writes from disk",
		SaveServiceScript.is_memory_backend_active() and int(mem_loaded.get("count", 0)) == 42 and mem_list.size() == 1 and not FileAccess.file_exists(mem_path))
	SaveServiceScript.remove(mem_path)

	# 8. Pure CombatEngine determinism & zero-mutation of input snapshot
	_setup_match(CharacterData.ClassType.NONE, 10, 5, CharacterData.ClassType.NONE, 10, 5, 3, 1)
	var snap0: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var r1: Dictionary = CombatEngineScript.resolve_clash(snap0, {"card": _action("Basic Heavy"), "rage": false}, {"card": _action("Basic Block"), "rage": false})
	var r2: Dictionary = CombatEngineScript.resolve_clash(snap0, {"card": _action("Basic Heavy"), "rage": false}, {"card": _action("Basic Block"), "rage": false})
	var s1: CombatSnapshotScript = r1["snapshot"] as CombatSnapshotScript
	var s2: CombatSnapshotScript = r2["snapshot"] as CombatSnapshotScript
	_check("CombatEngine is deterministic and never mutates input snapshot",
		int(snap0.p2["current_hp"]) == 10 and int(s1.p2["current_hp"]) == 8 and int(s2.p2["current_hp"]) == 8 and (r1["events"] as Array).size() == (r2["events"] as Array).size())

	# 9. BotDecisionMaker VERY_HARD avoids lethal Wall Crush via CombatEngine lookahead
	_setup_match(CharacterData.ClassType.NONE, 1, 0, CharacterData.ClassType.NONE, 5, 5, 8, 2)
	GameManager.p1_data.deck = [_action("Basic Parry"), _action("Basic Block")]
	GameManager.p2_data.deck = [_action("Basic Light")]
	var prev_diff: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_HARD
	var bot_pick: Dictionary = preload("res://Scripts/Battle/BotDecisionMaker.gd").choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.DEFENCE, false, 99, 0, false, 0, false, 0
	)
	GameManager.ai_difficulty = prev_diff
	var picked_c: ActionData = bot_pick.get("card", null) as ActionData
	_check("VERY_HARD bot avoids lethal Wall Crush at Wall 8 (picks Basic Block over Basic Parry)",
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
	_check("Quick Match Arena Hazards toggle controls get_active_arena_hazard() outside Circuit",
		str(haz_on.get("id", "")) == "ELECTRIFIED_CAGE" and haz_off.is_empty())

	# 11. CombatSnapshot.compute_checksum() is deterministic and detects state changes
	var cs_a: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var cs_b: CombatSnapshotScript = cs_a.clone() as CombatSnapshotScript
	var h_a: int = cs_a.compute_checksum()
	var h_b: int = cs_b.compute_checksum()
	cs_b.p1["current_hp"] = int(cs_b.p1["current_hp"]) - 1
	var h_c: int = cs_b.compute_checksum()
	_check("CombatSnapshot.compute_checksum() is deterministic and sensitive to state changes",
		h_a == h_b and h_a != h_c)

	# 12. Heavy bot uses Rage for a lethal Repeat kill shot when SP alone only affords 1 hit
	_setup_match(CharacterData.ClassType.HEAVY, 6, 2, CharacterData.ClassType.NONE, 2, 5, 3, 1)
	GameManager.p1_data.can_pay_with_hp = true
	var rage_repeat: ActionData = _action("Basic Light")
	rage_repeat.display_name = "Test Rage Repeat"
	rage_repeat.cost = 2
	rage_repeat.damage = 1
	rage_repeat.repeat_count = 2
	rage_repeat.is_opener = true
	var basic_light: ActionData = _action("Basic Light")
	GameManager.p1_data.deck = [basic_light, rage_repeat]
	GameManager.p2_data.deck = [_action("Basic Light")]
	var prev_d_rage: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.HARD
	var rage_pick: Dictionary = BotDecisionMaker.choose_action(
		GameManager.p1_data, GameManager.p2_data, 1, ActionData.Type.OFFENCE, false, 99, 0, false, 0
	)
	GameManager.ai_difficulty = prev_d_rage
	var rage_extra: Dictionary = rage_pick.get("extra", {}) as Dictionary
	var rage_card: ActionData = rage_pick.get("card", null) as ActionData
	_check("Heavy bot uses Rage for lethal Repeat kill shot when SP alone only affords 1 hit",
		rage_card != null and rage_card.display_name == "Test Rage Repeat" and bool(rage_extra.get("rage", false)),
		"card=%s extra=%s" % [rage_card.display_name if rage_card else "null", str(rage_extra)])

	# 13. VERY_EASY Boss Phase II does not self-crush via inverted lookahead
	_setup_match(CharacterData.ClassType.NONE, 6, 5, CharacterData.ClassType.NONE, 4, 5, 1, 1)
	var boss_mod: BossModifierData = BossModifierData.new()
	GameManager.p2_data.equipment = [boss_mod]
	GameManager.p2_data.max_hp = 10
	GameManager.p2_data.current_hp = 4
	var fb_boss: ActionData = _action("Basic Block")
	fb_boss.display_name = "Test Boss Fall Back"
	fb_boss.block_value = 0
	fb_boss.fall_back_value = 2
	var blk_boss: ActionData = _action("Basic Block")
	GameManager.p2_data.deck = [fb_boss, blk_boss]
	GameManager.p1_data.deck = [_action("Basic Light")]
	var prev_d_boss: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.VERY_EASY
	var boss_pick: Dictionary = BotDecisionMaker.choose_action(
		GameManager.p2_data, GameManager.p1_data, 2, ActionData.Type.DEFENCE, false, 99, 0, false, 0
	)
	GameManager.ai_difficulty = prev_d_boss
	var boss_card: ActionData = boss_pick.get("card", null) as ActionData
	_check("VERY_EASY Boss Phase II avoids Wall 1 self-crush (no inverted lookahead)",
		boss_card != null and boss_card.fall_back_value == 0,
		"picked=%s" % (boss_card.display_name if boss_card else "null"))

	# 14. Personality lookahead weights differentiate Aggressive vs Defensive
	var ai_agg: AIAggressive = AIAggressive.new()
	var ai_def: AIDefensive = AIDefensive.new()
	_check("Personality lookahead weights differentiate Aggressive vs Defensive",
		ai_agg.sim_w_dmg > ai_def.sim_w_dmg and ai_def.sim_risk_aversion > ai_agg.sim_risk_aversion,
		"agg_dmg=%.1f def_dmg=%.1f agg_risk=%.2f def_risk=%.2f" % [ai_agg.sim_w_dmg, ai_def.sim_w_dmg, ai_agg.sim_risk_aversion, ai_def.sim_risk_aversion])

	# 15. AIAdaptive rolling habit window decays beyond 8 turns and weights repeated archetypes
	AIAdaptive.reset_habits()
	var blk_h: ActionData = _action("Basic Block")
	var lgt_h: ActionData = _action("Basic Light")
	for _i: int in range(4):
		AIAdaptive.record_opponent_card(1, blk_h)
	for _i: int in range(8):
		AIAdaptive.record_opponent_card(1, lgt_h)
	var habits_after: Dictionary = AIAdaptive.get_habits_for(1)
	var w_lgt: float = AIAdaptive.get_card_habit_weight(1, lgt_h)
	var w_blk: float = AIAdaptive.get_card_habit_weight(1, blk_h)
	_check("AIAdaptive rolling 8-turn window forgets old habits and boosts current archetype weight",
		int(habits_after.get("total", 0)) == 8 and int(habits_after.get("block", 1)) == 0 and w_lgt > w_blk,
		"total=%d blk=%d w_lgt=%.2f w_blk=%.2f" % [int(habits_after.get("total", 0)), int(habits_after.get("block", -1)), w_lgt, w_blk])

	# 16. CombatEngine choreography payload classifies all 3-beat exchange outcomes accurately
	_setup_match(CharacterData.ClassType.NONE, 10, 6, CharacterData.ClassType.NONE, 10, 6, 3, 1)
	var ch_snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript

	var c_blk: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": _action("Basic Light"), "rage": false}, {"card": _action("Basic Block"), "rage": false})).get("choreography", {}) as Dictionary
	var c_gb: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": _action("Basic Technical"), "rage": false}, {"card": _action("Basic Block"), "rage": false})).get("choreography", {}) as Dictionary
	var c_pry: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": _action("Basic Heavy"), "rage": false}, {"card": _action("Basic Parry"), "rage": false})).get("choreography", {}) as Dictionary
	var c_ddg: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": _action("Basic Light"), "rage": false}, {"card": _action("Basic Dodge"), "rage": false})).get("choreography", {}) as Dictionary

	var flurry_card: ActionData = _action("Basic Light")
	flurry_card.display_name = "Test Flurry 3"
	flurry_card.repeat_count = 3
	var c_flurry: Dictionary = (CombatEngineScript.resolve_clash(ch_snap, {"card": flurry_card, "rage": false}, {"card": _action("Basic Positioning"), "rage": false})).get("choreography", {}) as Dictionary

	_setup_match(CharacterData.ClassType.NONE, 10, 6, CharacterData.ClassType.NONE, 10, 6, 1, 1)
	var wc_snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(GameManager, RunManager) as CombatSnapshotScript
	var c_wc: Dictionary = (CombatEngineScript.resolve_clash(wc_snap, {"card": _action("Basic Light"), "rage": false}, {"card": _action("Basic Positioning"), "rage": false})).get("choreography", {}) as Dictionary

	_check("CombatEngine choreography classifies block, guard_break, parry, dodge, flurry, and wall_crush",
		str(c_blk.get("outcome_kind", "")) == "block" and int(c_blk.get("initiator_id", 0)) == 1 and bool(c_blk.get("p1_blocked", false)) and int(c_blk.get("p1_dmg", -1)) == 0
		and str(c_gb.get("outcome_kind", "")) == "guard_break" and bool(c_gb.get("p1_guard_broken", false)) and int(c_gb.get("p1_dmg", 0)) > 0
		and str(c_pry.get("outcome_kind", "")) == "parry" and bool(c_pry.get("p2_parry", false)) and int(c_pry.get("post_mom", 0)) > int(c_pry.get("pre_mom", 0))
		and str(c_ddg.get("outcome_kind", "")) == "dodge" and bool(c_ddg.get("p1_dodged", false)) and int(c_ddg.get("p1_dmg", -1)) == 0
		and str(c_flurry.get("outcome_kind", "")) == "flurry" and int(c_flurry.get("p1_hits", 0)) == 3
		and str(c_wc.get("outcome_kind", "")) == "wall_crush" and int(c_wc.get("wall_crush_target", 0)) == 2,
		"blk=%s gb=%s pry=%s ddg=%s flr=%s wc=%s" % [str(c_blk), str(c_gb), str(c_pry), str(c_ddg), str(c_flurry), str(c_wc)])

	# 17. BattleStageController.compute_reveal_plan sequences Attack -> Defence -> Result and splits Supers cleanly
	var rp_off: ActionData = _action("Basic Light")
	var rp_def: ActionData = _action("Basic Block")
	var plan_seq: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_def, { "outcome_kind": "block", "initiator_id": 1, "winner_id": 1 }, 1.0)
	var rp_def_super: ActionData = _action("Basic Block")
	rp_def_super.is_super = true
	var plan_def_sup: Dictionary = BattleStageController.compute_reveal_plan(rp_def_super, rp_off, { "outcome_kind": "hit", "initiator_id": 2, "winner_id": 2 }, 1.0)
	var plan_trade: Dictionary = BattleStageController.compute_reveal_plan(rp_off, rp_off, { "outcome_kind": "trade", "initiator_id": 0, "winner_id": 1 }, 1.0)
	_check("BattleStageController.compute_reveal_plan sequences Attack -> Defence -> Result",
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
	_check("SettingsManager supports 0.5x speed cycle and compute_reveal_plan scales slower 1.0x timing",
		cycle_ok and is_equal_approx(half_spd, 0.5) and dur_1x >= 1.4 and dur_1x <= 1.8 and dur_half > dur_1x,
		"cycle=%s half=%.2f dur_1x=%.2f dur_half=%.2f" % [str(cycle_ok), half_spd, dur_1x, dur_half])

	# 19. CombatEngine outcome_banner tape_entry includes enriched replay fields
	var banner_entry: Dictionary = {}
	var ce_res: Dictionary = CombatEngineScript.resolve_clash(ch_snap, {"card": _action("Basic Technical"), "rage": false}, {"card": _action("Basic Block"), "rage": false})
	for ev_v: Variant in (ce_res.get("events", []) as Array):
		if ev_v is Dictionary and str((ev_v as Dictionary).get("type", "")) == "outcome_banner":
			banner_entry = (ev_v as Dictionary).get("tape_entry", {}) as Dictionary
			break
	_check("CombatEngine outcome_banner tape_entry includes enriched replay fields",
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
	_check("FightTapeStore.compute_compubox_stats computes damage, ring control, stops, counters, and runs",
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
	_check("FightTapeStore.build_clash_breakdown builds non-empty summaries and counterplay for all outcomes",
		str(bd_ddg.get("summary", "")) != "" and str(bd_ddg.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_gb.get("summary", "")).find("Guard") != -1 and str(bd_gb.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_pry.get("summary", "")).find("read") != -1 and str(bd_pry.get("counterplay", "")).find("What Beat It") != -1
		and str(bd_wc.get("summary", "")).find("Wall Crush") != -1 and str(bd_wc.get("counterplay", "")).find("What Beat It") != -1)

	# 22. FightTapeViewer mounts, auto-plays reel safely in headless mode, and frees cleanly
	var ftv: FightTapeViewer = FightTapeViewer.open_in(self, mix_tape, true)
	var ftv_ok: bool = (ftv != null and is_instance_valid(ftv) and ftv._clashes.size() == 4)
	if ftv != null:
		remove_child(ftv)
		ftv.free()
	_check("FightTapeViewer mounts, initializes FightTapeStage + FightTapeGraph, and frees cleanly", ftv_ok)

	if FileAccess.file_exists(test_col_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_col_path))
	if FileAccess.file_exists(test_bounty_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_bounty_path))

#endregion

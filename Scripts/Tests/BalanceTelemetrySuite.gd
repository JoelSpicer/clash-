extends Node

## Headless CPU vs CPU Balance Telemetry Suite for CLASH.
## Run via:
##   Godot --headless --path <project> res://Scenes/Tests/BalanceTelemetrySuite.tscn --quit-after-tests

const BotDecisionMakerScript = preload("res://Scripts/Battle/BotDecisionMaker.gd")
const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const AIBalancedScript = preload("res://Scripts/Resources/AIBalanced.gd")

const MAX_CLASHES: int = 60
const BASE_CLASS_MATCHES_PER_PAIR: int = 25
const PRESET_LV6_MATCHES_PER_SIDE: int = 40

var _match_ended: bool = false
var _match_winner: int = 0
var _saved_meta: Dictionary = {}


func _ready() -> void:
	_snapshot_meta()
	GameManager.game_over.connect(func(w: int) -> void:
		_match_ended = true
		_match_winner = w
	)

	var prev_diff: GameManager.Difficulty = GameManager.ai_difficulty
	GameManager.ai_difficulty = GameManager.Difficulty.HARD

	var report_lines: Array[String] = []
	report_lines.append("=== CLASH CPU vs CPU BALANCE TELEMETRY REPORT ===")
	report_lines.append("Difficulty: HARD | Arena: Dojo | Max Clashes: %d" % MAX_CLASHES)

	# 1. Base 4 Classes (Lv.1) Round-Robin (AIBalanced on both sides for pure kit comparison)
	var base_classes: Array[Dictionary] = [
		{"name": "Heavy", "type": CharacterData.ClassType.HEAVY},
		{"name": "Patient", "type": CharacterData.ClassType.PATIENT},
		{"name": "Quick", "type": CharacterData.ClassType.QUICK},
		{"name": "Technical", "type": CharacterData.ClassType.TECHNICAL},
	]
	_run_round_robin(
		"TIER 1: BASE CLASSES (Lv.1, AIBalanced)",
		base_classes,
		BASE_CLASS_MATCHES_PER_PAIR,
		func(entry: Dictionary, slot: int) -> CharacterData:
			var c: CharacterData = ClassFactory.create_character(
				entry["type"] as CharacterData.ClassType,
				str(entry["name"]) + "_P" + str(slot)
			)
			c.ai_profile = AIBalancedScript.new()
			return c,
		report_lines
	)

	# 2. Lv.1 Presets (with their real preset decks & profiles)
	var lv1_presets: Array[Dictionary] = [
		{"name": "Bob_Heavy", "path": "res://Data/Presets/Basic_Bob_Heavy.tres"},
		{"name": "Bob_Patient", "path": "res://Data/Presets/Basic_Bob_Patient.tres"},
		{"name": "Bob_Quick", "path": "res://Data/Presets/Basic_Bob_Quick.tres"},
		{"name": "Bob_Technical", "path": "res://Data/Presets/Basic_Bob_Technical.tres"},
		{"name": "Bastion_Lv1", "path": "res://Data/Presets/Bastion_Vance_Lv1.tres"},
		{"name": "Vesper_Lv1", "path": "res://Data/Presets/Vesper_Kaine_Lv1.tres"},
		{"name": "Volt_Lv1", "path": "res://Data/Presets/Volt_Reyes_Lv1.tres"},
		{"name": "Cipher_Lv1", "path": "res://Data/Presets/Cipher_Sato_Lv1.tres"},
	]
	_run_round_robin(
		"TIER 2: LV.1 PRESET FIGHTERS (ALL 8)",
		lv1_presets,
		10,
		func(entry: Dictionary, _slot: int) -> CharacterData:
			var preset: PresetCharacter = load(str(entry["path"])) as PresetCharacter
			var c: CharacterData = ClassFactory.create_from_preset(preset, false)
			if c.ai_profile == null:
				c.ai_profile = AIBalancedScript.new()
			return c,
		report_lines
	)

	# 3. Lv.6 Presets Head-to-Head (ALL 6)
	var lv6_presets: Array[Dictionary] = [
		{"name": "Crash_Lv6", "path": "res://Data/Presets/Crash_Johnson_Lv6.tres"},
		{"name": "Kaiji_Lv6", "path": "res://Data/Presets/Kaiji_Akagi_Lv6.tres"},
		{"name": "Bastion_Lv6", "path": "res://Data/Presets/Bastion_Vance_Lv6.tres"},
		{"name": "Vesper_Lv6", "path": "res://Data/Presets/Vesper_Kaine_Lv6.tres"},
		{"name": "Volt_Lv6", "path": "res://Data/Presets/Volt_Reyes_Lv6.tres"},
		{"name": "Cipher_Lv6", "path": "res://Data/Presets/Cipher_Sato_Lv6.tres"},
	]
	_run_round_robin(
		"TIER 3: LV.6 PRESET FIGHTERS (ALL 6)",
		lv6_presets,
		12,
		func(entry: Dictionary, _slot: int) -> CharacterData:
			var preset: PresetCharacter = load(str(entry["path"])) as PresetCharacter
			var c: CharacterData = ClassFactory.create_from_preset(preset, false)
			if c.ai_profile == null:
				c.ai_profile = AIBalancedScript.new()
			return c,
		report_lines
	)

	# 4. Lv.6 All-4-Classes Round-Robin (tests Bide & Custom Technique scaling at high level)
	var lv6_all_classes: Array[Dictionary] = [
		{
			"name": "Heavy_Lv6",
			"class_type": CharacterData.ClassType.HEAVY,
			"skills": ["Drop Kick", "Adept Block", "Adept Heavy", "Master Heavy", "Create Space", "Immovable Stance", "Draining Defence", "Guarded Parry"],
		},
		{
			"name": "Patient_Lv6",
			"class_type": CharacterData.ClassType.PATIENT,
			"skills": ["Adept Parry", "Master Parry", "Crushing Block", "Resounding Counter", "Advancing Parry", "Adept Block", "Inner Peace", "Parry Follow-Up"],
		},
		{
			"name": "Quick_Lv6",
			"class_type": CharacterData.ClassType.QUICK,
			"skills": ["Harass", "Adept Light", "Master Light", "Flying Kick", "Perfect Strike", "Adept Dodge", "Slip Behind", "Toppling Kick"],
		},
		{
			"name": "Tech_Lv6",
			"class_type": CharacterData.ClassType.TECHNICAL,
			"skills": ["Adept Tech", "Master Tech", "Adept Reversal", "Master Reversal", "Adept Positioning", "Read Offence", "Read Defence", "Vital Strike"],
		},
	]
	_run_round_robin(
		"TIER 4: LV.6 ALL 4 CLASSES (Bide & High-Level Scaling)",
		lv6_all_classes,
		20,
		func(entry: Dictionary, _slot: int) -> CharacterData:
			var p: PresetCharacter = PresetCharacter.new()
			p.character_name = str(entry["name"])
			p.class_type = entry["class_type"] as CharacterData.ClassType
			p.level = 6
			var sk: Array[String] = []
			for s_name: Variant in (entry["skills"] as Array):
				sk.append(str(s_name))
			p.extra_skills = sk
			var c: CharacterData = ClassFactory.create_from_preset(p, false)
			c.ai_profile = AIBalancedScript.new()
			return c,
		report_lines
	)

	report_lines.append("=== END TELEMETRY REPORT ===")

	GameManager.ai_difficulty = prev_diff
	_restore_meta()

	var report_text: String = "\n".join(report_lines)
	var f: FileAccess = FileAccess.open("user://balance_telemetry_report.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(report_text)
		f.close()

	print("\n" + report_text + "\n")
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--quit-after-tests"):
		get_tree().quit(0)


func _run_round_robin(
	title: String,
	roster: Array[Dictionary],
	matches_per_pair: int,
	factory: Callable,
	out: Array[String]
) -> void:
	out.append("")
	out.append("------------------------------------------------------------")
	out.append(title)
	out.append("------------------------------------------------------------")

	var n: int = roster.size()
	var wins: Dictionary = {}
	var games: Dictionary = {}
	var win_hp_sum: Dictionary = {}
	var h2h_wins: Dictionary = {}
	var h2h_games: Dictionary = {}
	var card_plays: Dictionary = {}
	var card_wins: Dictionary = {}
	var known_cards: Dictionary = {}

	for entry: Dictionary in roster:
		var nm: String = str(entry["name"])
		wins[nm] = 0
		games[nm] = 0
		win_hp_sum[nm] = 0
		var sample: CharacterData = factory.call(entry, 1) as CharacterData
		if sample != null:
			for c: ActionData in sample.deck:
				known_cards[c.display_name] = true

	var p1_wins: int = 0
	var p2_wins: int = 0
	var stalemates: int = 0
	var total_clashes: int = 0
	var total_matches: int = 0
	var struggle_plays: int = 0

	for i: int in range(n):
		for j: int in range(n):
			var name_a: String = str(roster[i]["name"])
			var name_b: String = str(roster[j]["name"])
			var pair_key: String = name_a + " vs " + name_b
			h2h_wins[pair_key] = 0
			h2h_games[pair_key] = 0

			for _m: int in range(matches_per_pair):
				var p1: CharacterData = factory.call(roster[i], 1) as CharacterData
				var p2: CharacterData = factory.call(roster[j], 2) as CharacterData
				var res: Dictionary = _simulate_match(p1, p2)

				total_matches += 1
				total_clashes += int(res["clashes"])
				struggle_plays += int(res["struggles"])

				var winner: int = int(res["winner"])
				if winner == 0:
					stalemates += 1
				else:
					games[name_a] = int(games[name_a]) + 1
					games[name_b] = int(games[name_b]) + 1
					h2h_games[pair_key] = int(h2h_games[pair_key]) + 1
					if winner == 1:
						p1_wins += 1
						wins[name_a] = int(wins[name_a]) + 1
						win_hp_sum[name_a] = int(win_hp_sum[name_a]) + int(res["p1_hp"])
						h2h_wins[pair_key] = int(h2h_wins[pair_key]) + 1
					elif winner == 2:
						p2_wins += 1
						wins[name_b] = int(wins[name_b]) + 1
						win_hp_sum[name_b] = int(win_hp_sum[name_b]) + int(res["p2_hp"])

				var p1_cards: Dictionary = res["p1_cards"] as Dictionary
				var p2_cards: Dictionary = res["p2_cards"] as Dictionary
				for cname: String in p1_cards:
					card_plays[cname] = int(card_plays.get(cname, 0)) + int(p1_cards[cname])
					if winner == 1:
						card_wins[cname] = int(card_wins.get(cname, 0)) + int(p1_cards[cname])
				for cname: String in p2_cards:
					card_plays[cname] = int(card_plays.get(cname, 0)) + int(p2_cards[cname])
					if winner == 2:
						card_wins[cname] = int(card_wins.get(cname, 0)) + int(p2_cards[cname])

	var avg_clashes: float = float(total_clashes) / float(maxi(1, total_matches))
	var decided: int = maxi(1, p1_wins + p2_wins)
	out.append("Matches: %d | Avg Clashes: %.1f | Stalemates (>%d): %d | Struggle Plays: %d" % [
		total_matches, avg_clashes, MAX_CLASHES, stalemates, struggle_plays
	])
	out.append("Side Bias: P1 %.1f%% (%d) vs P2 %.1f%% (%d)" % [
		100.0 * float(p1_wins) / float(decided), p1_wins,
		100.0 * float(p2_wins) / float(decided), p2_wins
	])

	out.append("")
	out.append("Overall Win Rates:")
	for entry: Dictionary in roster:
		var nm: String = str(entry["name"])
		var g: int = maxi(1, int(games[nm]))
		var w: int = int(wins[nm])
		var avg_hp: float = float(win_hp_sum[nm]) / float(maxi(1, w))
		out.append("  %-14s : %5.1f%% (%3d/%3d) | Avg Winning HP Left: %.1f" % [
			nm, 100.0 * float(w) / float(g), w, g, avg_hp
		])

	out.append("")
	out.append("Head-to-Head (Row vs Col, combined both sides):")
	var hdr: String = "  %-14s" % ""
	for entry: Dictionary in roster:
		hdr += " | %11s" % str(entry["name"]).left(11)
	out.append(hdr)
	for i: int in range(n):
		var row_name: String = str(roster[i]["name"])
		var row_s: String = "  %-14s" % row_name.left(14)
		for j: int in range(n):
			var col_name: String = str(roster[j]["name"])
			if i == j:
				row_s += " |      --    "
			else:
				var k1: String = row_name + " vs " + col_name
				var k2: String = col_name + " vs " + row_name
				var w_comb: int = int(h2h_wins.get(k1, 0)) + (int(h2h_games.get(k2, 0)) - int(h2h_wins.get(k2, 0)))
				var g_comb: int = int(h2h_games.get(k1, 0)) + int(h2h_games.get(k2, 0))
				var pct: float = 100.0 * float(w_comb) / float(maxi(1, g_comb))
				row_s += " |    %5.1f%%  " % pct
		out.append(row_s)

	# Card usage summary
	var sorted_cards: Array[Dictionary] = []
	for cname: String in known_cards:
		var p: int = int(card_plays.get(cname, 0))
		var cw: int = int(card_wins.get(cname, 0))
		sorted_cards.append({
			"name": cname,
			"plays": p,
			"wr": (100.0 * float(cw) / float(p)) if p > 0 else 0.0
		})
	sorted_cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["plays"]) > int(b["plays"])
	)

	out.append("")
	out.append("Card Usage & Win Rate When Played:")
	for row: Dictionary in sorted_cards:
		out.append("  %-24s : %4d plays | %5.1f%% WR" % [
			str(row["name"]).left(24), int(row["plays"]), float(row["wr"])
		])


func _simulate_match(p1: CharacterData, p2: CharacterData) -> Dictionary:
	TrialManager.clear_active_trial()
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	RunManager.active_daily_mutator = ""
	RunManager.active_sponsor = null
	RunManager.active_gym_buff = ""
	RunManager.next_fight_statuses.clear()

	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules("Dojo")
	GameManager.reset_combat()
	_match_ended = false
	_match_winner = 0

	var p1_cards: Dictionary = {}
	var p2_cards: Dictionary = {}
	var clashes: int = 0
	var struggles: int = 0

	for _step: int in range(MAX_CLASHES):
		if _match_ended:
			break
		var pick1: Dictionary = _pick_bot_move(1, p1, p2)
		var pick2: Dictionary = _pick_bot_move(2, p2, p1)
		var c1: ActionData = pick1["card"] as ActionData
		var c2: ActionData = pick2["card"] as ActionData
		var e1: Dictionary = pick1["extra"] as Dictionary
		var e2: Dictionary = pick2["extra"] as Dictionary

		if c1 != null:
			p1_cards[c1.display_name] = int(p1_cards.get(c1.display_name, 0)) + 1
			if c1.is_struggle:
				struggles += 1
		if c2 != null:
			p2_cards[c2.display_name] = int(p2_cards.get(c2.display_name, 0)) + 1
			if c2.is_struggle:
				struggles += 1

		GameManager.current_state = GameManager.State.SELECTION
		GameManager.player_select_action(1, c1, e1)
		var tech2: int = int(e2.get("technique", 0))
		GameManager.state.p2_action_queue = CombatRulesScript.apply_technique(c2, tech2)
		GameManager.state.p2_rage_active = bool(e2.get("rage", false))
		GameManager.resolve_clash()
		clashes += 1

	return {
		"winner": _match_winner if _match_ended else 0,
		"clashes": clashes,
		"struggles": struggles,
		"p1_hp": p1.current_hp,
		"p2_hp": p2.current_hp,
		"p1_cards": p1_cards,
		"p2_cards": p2_cards,
	}


func _pick_bot_move(player_id: int, me: CharacterData, opp: CharacterData) -> Dictionary:
	var locked: ActionData = GameManager.state.p1_locked_card if player_id == 1 else GameManager.state.p2_locked_card
	if locked != null:
		return { "card": locked, "extra": {} }
	var c: Dictionary = CombatRulesScript.get_player_constraints(player_id)
	return BotDecisionMakerScript.choose_action(
		me,
		opp,
		player_id,
		c["filter"],
		bool(c["needs_opener"]),
		int(c["max_cost"]),
		int(c["opening_stat"]),
		bool(c["can_use_super"]),
		int(c["opportunity_stat"]),
		false,
		0
	)


func _snapshot_meta() -> void:
	if RunManager.meta_data == null:
		return
	_saved_meta = {
		"tokens": RunManager.meta_data.circuit_tokens,
		"completed": RunManager.meta_data.completed_trials.duplicate(),
		"career": RunManager.meta_data.career_stats.duplicate(true),
		"history": RunManager.meta_data.match_history.duplicate(true),
		"ach": RunManager.meta_data.unlocked_achievements.duplicate(),
		"title": RunManager.meta_data.active_title,
	}


func _restore_meta() -> void:
	if RunManager.meta_data == null or _saved_meta.is_empty():
		return
	RunManager.meta_data.circuit_tokens = int(_saved_meta["tokens"])
	RunManager.meta_data.completed_trials = _saved_meta["completed"]
	RunManager.meta_data.career_stats = _saved_meta["career"]
	RunManager.meta_data.match_history = _saved_meta["history"]
	RunManager.meta_data.unlocked_achievements = _saved_meta["ach"]
	RunManager.meta_data.active_title = str(_saved_meta["title"])
	RunManager._save_global_data()

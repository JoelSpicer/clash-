class_name CupBracketStore
extends RefCounted
## Persistent 8-fighter Single-Elimination Tournament Cup state, roster hydration, and fast-sim engine.

const STORE_PATH: String = "user://cup_bracket.json"
const PRESETS_DIR: String = "res://Data/Presets/"
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const CombatSimulatorScript = preload("res://Scripts/Balance/CombatSimulator.gd")


static func load_bracket() -> Dictionary:
	if not FileAccess.file_exists(STORE_PATH):
		return {}
	var f: FileAccess = FileAccess.open(STORE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	return parsed as Dictionary


static func save_bracket(bracket: Dictionary) -> Error:
	var tmp_path: String = STORE_PATH + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(bracket, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp_path, STORE_PATH)


static func clear_bracket() -> void:
	if FileAccess.file_exists(STORE_PATH):
		DirAccess.remove_absolute(STORE_PATH)


static func create_bracket(
	participants: Array[Dictionary],
	arena: String = "Random",
	difficulty: int = int(GameManager.Difficulty.MEDIUM),
	cup_name: String = "CLASH GRAND CUP"
) -> Dictionary:
	var clean_p: Array[Dictionary] = []
	for i: int in range(mini(8, participants.size())):
		clean_p.append((participants[i] as Dictionary).duplicate(true))
	while clean_p.size() < 8:
		clean_p.append({
			"name": "Challenger %d" % (clean_p.size() + 1),
			"kind": "cpu",
			"class_type": clean_p.size() % 4,
			"is_human": false,
		})

	var qf: Array = [
		{ "p1_idx": 0, "p2_idx": 1, "winner_idx": -1 },
		{ "p1_idx": 2, "p2_idx": 3, "winner_idx": -1 },
		{ "p1_idx": 4, "p2_idx": 5, "winner_idx": -1 },
		{ "p1_idx": 6, "p2_idx": 7, "winner_idx": -1 },
	]
	var sf: Array = [
		{ "p1_idx": -1, "p2_idx": -1, "winner_idx": -1 },
		{ "p1_idx": -1, "p2_idx": -1, "winner_idx": -1 },
	]
	var gf: Array = [
		{ "p1_idx": -1, "p2_idx": -1, "winner_idx": -1 },
	]

	var bracket: Dictionary = {
		"active": true,
		"cup_name": cup_name,
		"arena": arena,
		"difficulty": difficulty,
		"participants": clean_p,
		"rounds": [qf, sf, gf],
		"active_match": {},
		"champion_idx": -1,
	}
	return bracket


static func get_next_pending_match(bracket: Dictionary) -> Dictionary:
	if bracket.is_empty() or int(bracket.get("champion_idx", -1)) >= 0:
		return {}
	var rounds: Array = bracket.get("rounds", []) as Array
	for r: int in range(rounds.size()):
		var matches: Array = rounds[r] as Array
		for m: int in range(matches.size()):
			var md: Dictionary = matches[m] as Dictionary
			if int(md.get("winner_idx", -1)) == -1 and int(md.get("p1_idx", -1)) >= 0 and int(md.get("p2_idx", -1)) >= 0:
				return {
					"round": r,
					"match": m,
					"p1_idx": int(md["p1_idx"]),
					"p2_idx": int(md["p2_idx"]),
				}
	return {}


static func record_match_winner(bracket: Dictionary, round_idx: int, match_idx: int, winner_idx: int) -> Dictionary:
	var rounds: Array = bracket.get("rounds", []) as Array
	if round_idx < 0 or round_idx >= rounds.size():
		return bracket
	var matches: Array = rounds[round_idx] as Array
	if match_idx < 0 or match_idx >= matches.size():
		return bracket

	var md: Dictionary = matches[match_idx] as Dictionary
	md["winner_idx"] = winner_idx
	bracket["active_match"] = {}

	if round_idx + 1 < rounds.size():
		var next_matches: Array = rounds[round_idx + 1] as Array
		var target_m: int = floori(float(match_idx) / 2.0)
		if target_m >= 0 and target_m < next_matches.size():
			var next_md: Dictionary = next_matches[target_m] as Dictionary
			if match_idx % 2 == 0:
				next_md["p1_idx"] = winner_idx
			else:
				next_md["p2_idx"] = winner_idx
	else:
		bracket["champion_idx"] = winner_idx
		var parts: Array = bracket.get("participants", []) as Array
		if winner_idx >= 0 and winner_idx < parts.size():
			var champ_slot: Dictionary = parts[winner_idx] as Dictionary
			if bool(champ_slot.get("is_human", false)) and RunManager != null and RunManager.meta_data != null:
				RunManager.meta_data.career_stats["cup_wins"] = int(RunManager.meta_data.career_stats.get("cup_wins", 0)) + 1
				RunManager.check_achievements()
	return bracket


static func build_participant_fighter(slot: Dictionary) -> CharacterData:
	var kind: String = str(slot.get("kind", "cpu"))
	if kind == "premade":
		var path: String = str(slot.get("preset_path", ""))
		if path != "" and ResourceLoader.exists(path):
			var preset: PresetCharacter = load(path) as PresetCharacter
			if preset != null:
				return ClassFactory.create_from_preset(preset, true)
	elif kind == "custom":
		var cid: String = str(slot.get("custom_id", ""))
		var loaded: Dictionary = CustomFighterStoreScript.load_fighter_file(CustomFighterStoreScript.CUSTOM_DIR + cid + ".json")
		if not loaded.is_empty():
			var c_data: CharacterData = CustomFighterStoreScript.build_character_data(loaded)
			if c_data != null:
				return c_data

	var raw_ct: int = int(slot.get("class_type", int(CharacterData.ClassType.HEAVY)))
	if raw_ct < 0 or raw_ct >= int(CharacterData.ClassType.NONE):
		raw_ct = int(CharacterData.ClassType.HEAVY)
	var ctype: CharacterData.ClassType = raw_ct as CharacterData.ClassType
	var fname: String = str(slot.get("name", "Challenger"))
	return ClassFactory.create_character(ctype, fname, true)


static func fast_sim_match(bracket: Dictionary, round_idx: int, match_idx: int) -> int:
	var rounds: Array = bracket.get("rounds", []) as Array
	if round_idx < 0 or round_idx >= rounds.size():
		return -1
	var matches: Array = rounds[round_idx] as Array
	if match_idx < 0 or match_idx >= matches.size():
		return -1
	var md: Dictionary = matches[match_idx] as Dictionary
	var p1_idx: int = int(md.get("p1_idx", -1))
	var p2_idx: int = int(md.get("p2_idx", -1))
	var parts: Array = bracket.get("participants", []) as Array
	if p1_idx < 0 or p2_idx < 0 or p1_idx >= parts.size() or p2_idx >= parts.size():
		return -1

	var f1: CharacterData = build_participant_fighter(parts[p1_idx] as Dictionary)
	var f2: CharacterData = build_participant_fighter(parts[p2_idx] as Dictionary)
	var diff: GameManager.Difficulty = int(bracket.get("difficulty", int(GameManager.Difficulty.MEDIUM))) as GameManager.Difficulty

	var prev_arcade: bool = RunManager.is_arcade_mode
	var prev_gauntlet: bool = RunManager.is_gauntlet_mode
	var prev_daily: bool = RunManager.is_daily_mode
	RunManager.is_arcade_mode = false
	RunManager.is_gauntlet_mode = false
	RunManager.is_daily_mode = false
	GameManager.is_fast_simulating = true

	var sim: CombatSimulator = CombatSimulatorScript.new()
	var res: Dictionary = sim.simulate_match(f1, f2, diff, diff)
	sim.dispose()

	GameManager.is_fast_simulating = false
	RunManager.is_arcade_mode = prev_arcade
	RunManager.is_gauntlet_mode = prev_gauntlet
	RunManager.is_daily_mode = prev_daily

	var w: int = int(res.get("winner", 0))
	var winner_idx: int = p1_idx if w == 1 else (p2_idx if w == 2 else (p1_idx if f1.current_hp >= f2.current_hp else p2_idx))
	record_match_winner(bracket, round_idx, match_idx, winner_idx)
	save_bracket(bracket)
	return winner_idx

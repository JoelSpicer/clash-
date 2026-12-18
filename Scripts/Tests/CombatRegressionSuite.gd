extends "res://Scripts/Tests/CombatTestHarness.gd"

## Headless Combat & Regression Test Suite for CLASH.
## Run via:
##   Godot_console.exe --headless --path <project> res://Scenes/Tests/CombatRegressionSuite.tscn

const TestsCombatCoreScript = preload("res://Scripts/Tests/TestsCombatCore.gd")
const TestsMetaAndEconomyScript = preload("res://Scripts/Tests/TestsMetaAndEconomy.gd")
const TestsDojoTrialsScript = preload("res://Scripts/Tests/TestsDojoTrials.gd")
const TestsAIAndReplayScript = preload("res://Scripts/Tests/TestsAIAndReplay.gd")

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

	TestsCombatCoreScript.run(self)
	TestsMetaAndEconomyScript.run(self)
	TestsDojoTrialsScript.run(self)
	TestsAIAndReplayScript.run(self)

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

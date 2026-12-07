extends Node
## Automated Live-Scene Smoke Test Suite: instantiates every major scene, verifies all 7 arenas,
## all 14 preset fighters, and exercises live CombatArena + BattleUI + BattleStageController setup.

const SCENES_TO_SMOKE: Array[String] = [
	"res://Scenes/MainMenu.tscn",
	"res://Scenes/CarouselHub.tscn",
	"res://Scenes/MenuArcade.tscn",
	"res://Scenes/MenuQuick.tscn",
	"res://Scenes/MenuDojoTrials.tscn",
	"res://Scenes/MenuGauntlet.tscn",
	"res://Scenes/MenuDailyChallenge.tscn",
	"res://Scenes/MenuCup.tscn",
	"res://Scenes/MenuBossRush.tscn",
	"res://Scenes/MenuTraining.tscn",
	"res://Scenes/ShopTerminal.tscn",
	"res://Scenes/MenuProfile.tscn",
	"res://Scenes/MenuSettings.tscn",
	"res://Scenes/compendium.tscn",
	"res://Scenes/Multi.tscn",
	"res://Scenes/CustomFighterBuilder.tscn",
	"res://Scenes/VsScreen.tscn",
	"res://Scenes/GameOverScreen.tscn",
	"res://Scenes/LeagueVictoryScreen.tscn",
	"res://Scenes/EventRoom.tscn",
	"res://Scenes/DeckEditScreen.tscn",
	"res://Scenes/CombatArena.tscn",
]

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	call_deferred("_run_all")


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		printerr("  [FAIL] %s — %s" % [label, detail])


func _run_all() -> void:
	print("=== SCENE SMOKE SUITE START ===")

	# 1. All 7 Arenas: background texture loaded + exact momentum lengths + League 2+ hazards
	var expected_mom: Dictionary = {
		"Cage": 4, "Ring": 6, "Subway": 6, "Dojo": 8,
		"Rooftop": 8, "Street": 10, "Colosseum": 12,
	}
	for arena_name: String in GameManager.ALL_ARENAS:
		GameManager.apply_environment_rules(arena_name)
		var has_tex: bool = GameManager.environment_backgrounds.has(arena_name) and GameManager.environment_backgrounds[arena_name] != null
		var mom_ok: bool = GameManager.TOTAL_MOMENTUM_SLOTS == int(expected_mom.get(arena_name, 8))
		var haz: Dictionary = GameManager.get_arena_hazard_info(arena_name)
		_check("Arena '%s' has texture, %d momentum slots, and League 2+ hazard" % [arena_name, int(expected_mom.get(arena_name, 8))],
			has_tex and mom_ok and not haz.is_empty(),
			"tex=%s mom=%d haz=%s" % [str(has_tex), GameManager.TOTAL_MOMENTUM_SLOTS, str(haz)])

	# 2. All Preset Fighters instantiate cleanly with non-empty decks
	var presets: Array[Resource] = ResourceCatalog.load_dir("res://Data/Presets/")
	var preset_ok_count: int = 0
	for res: Resource in presets:
		if res is PresetCharacter:
			var pr: PresetCharacter = res as PresetCharacter
			var ch: CharacterData = ClassFactory.create_from_preset(pr, true)
			if ch != null and not ch.deck.is_empty() and ch.max_hp > 0:
				preset_ok_count += 1
			else:
				_check("Preset '%s' instantiates cleanly" % pr.character_name, false, "null or empty deck")
	_check("All 14 Preset Fighters instantiate cleanly with valid decks",
		preset_ok_count >= 14, "ok=%d" % preset_ok_count)

	# 3. Prepare valid dummy state so scenes expecting RunManager/GameManager data can mount cleanly
	var p1: CharacterData = ClassFactory.create_character(CharacterData.ClassType.HEAVY, "SmokeP1", true)
	var p2: CharacterData = ClassFactory.create_character(CharacterData.ClassType.QUICK, "SmokeP2", true)
	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = p2
	GameManager.p1_data = p1
	GameManager.p2_data = p2
	GameManager.apply_environment_rules("Colosseum")
	RunManager.player_run_data = p1

	# 4. Instantiate and mount all 22 scenes
	for spath: String in SCENES_TO_SMOKE:
		var packed: PackedScene = load(spath) as PackedScene
		if packed == null:
			_check("Smoke mount %s" % spath.get_file(), false, "failed to load PackedScene")
			continue
		var inst: Node = packed.instantiate()
		if inst == null:
			_check("Smoke mount %s" % spath.get_file(), false, "instantiate() returned null")
			continue
		add_child(inst)
		await get_tree().process_frame
		var alive: bool = is_instance_valid(inst)
		if spath.ends_with("GameOverScreen.tscn") and alive and inst.has_method("setup"):
			inst.call("setup", p1, "Smoke log")
		inst.queue_free()
		await get_tree().process_frame
		_check("Smoke mount & teardown %s" % spath.get_file(), alive)

	RunManager.clear_active_run_state()
	print("SMOKE SUMMARY: %d PASSED / %d FAILED" % [_passed, _failed])
	if OS.get_cmdline_user_args().has("--quit-after-tests") or OS.get_cmdline_args().has("--quit-after-tests"):
		get_tree().quit(0 if _failed == 0 else 1)

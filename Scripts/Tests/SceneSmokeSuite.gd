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
	"res://Scenes/MenuSealedDraft.tscn",
	"res://Scenes/MenuCardPacks.tscn",
	"res://Scenes/MenuShopHub.tscn",
	"res://Scenes/MenuChallengesHub.tscn",
	"res://Scenes/MenuDojoHub.tscn",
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

const HUB_LAYOUT_SCENES: Array[String] = [
	"res://Scenes/MenuArcade.tscn",
	"res://Scenes/MenuQuick.tscn",
	"res://Scenes/MenuDojoTrials.tscn",
	"res://Scenes/MenuGauntlet.tscn",
	"res://Scenes/MenuDailyChallenge.tscn",
	"res://Scenes/ShopTerminal.tscn",
	"res://Scenes/MenuProfile.tscn",
	"res://Scenes/MenuSettings.tscn",
	"res://Scenes/compendium.tscn",
	"res://Scenes/Multi.tscn",
	"res://Scenes/MenuCup.tscn",
	"res://Scenes/MenuBossRush.tscn",
	"res://Scenes/MenuTraining.tscn",
	"res://Scenes/MenuSealedDraft.tscn",
	"res://Scenes/MenuCardPacks.tscn",
	"res://Scenes/MenuShopHub.tscn",
	"res://Scenes/MenuChallengesHub.tscn",
	"res://Scenes/MenuDojoHub.tscn",
]

const FULL_LAYOUT_SCENES: Array[String] = [
	"res://Scenes/MainMenu.tscn",
	"res://Scenes/CustomFighterBuilder.tscn",
	"res://Scenes/VsScreen.tscn",
	"res://Scenes/GameOverScreen.tscn",
	"res://Scenes/LeagueVictoryScreen.tscn",
	"res://Scenes/EventRoom.tscn",
	"res://Scenes/DeckEditScreen.tscn",
	"res://Scenes/RewardScreen.tscn",
	"res://Scenes/Gym.tscn",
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

	# 2. All Enabled Preset Fighters instantiate cleanly with 10-card hands
	var presets: Array[PresetCharacter] = ContentRegistry.get_enabled_presets("res://Data/Presets/")
	var preset_ok_count: int = 0
	for pr: PresetCharacter in presets:
		var ch: CharacterData = ClassFactory.create_from_preset(pr, true)
		if ch != null and ch.deck.size() == ClassFactory.HAND_LIMIT and ch.max_hp > 0:
			preset_ok_count += 1
		else:
			var deck_sz: int = ch.deck.size() if ch != null else -1
			_check("Preset '%s' instantiates cleanly with %d-card hand" % [pr.character_name, ClassFactory.HAND_LIMIT], false, "deck_size=%d" % deck_sz)
	var expected_presets: int = 8
	if SettingsManager == null or SettingsManager.is_ki_dlc_enabled():
		expected_presets += 2
	if SettingsManager == null or SettingsManager.is_ninja_dlc_enabled():
		expected_presets += 2
	_check("All %d Preset Fighters instantiate cleanly with 10-card hands" % expected_presets,
		preset_ok_count == expected_presets, "ok=%d expected=%d" % [preset_ok_count, expected_presets])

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

	# 5. Layout-bounds overflow audit across all 20 menus
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var hub_bounds: Rect2 = Rect2(61.0, 75.0, vp_size.x - 126.0, vp_size.y - 157.0)
	for spath: String in HUB_LAYOUT_SCENES:
		await _check_scene_bounds(spath, hub_bounds, p1)
	var full_bounds: Rect2 = Rect2(Vector2.ZERO, vp_size)
	for spath: String in FULL_LAYOUT_SCENES:
		await _check_scene_bounds(spath, full_bounds, p1)

	RunManager.clear_active_run_state()
	print("SMOKE SUMMARY: %d PASSED / %d FAILED" % [_passed, _failed])
	if OS.get_cmdline_user_args().has("--quit-after-tests") or OS.get_cmdline_args().has("--quit-after-tests"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check_scene_bounds(spath: String, bounds: Rect2, p1: CharacterData) -> void:
	var packed: PackedScene = load(spath) as PackedScene
	if packed == null:
		_check("Layout bounds %s" % spath.get_file(), false, "failed to load")
		return
	var host: Control = Control.new()
	host.position = bounds.position
	host.size = bounds.size
	add_child(host)
	var inst: Node = packed.instantiate()
	host.add_child(inst)
	if inst is Control:
		(inst as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	if spath.ends_with("GameOverScreen.tscn") and inst.has_method("setup"):
		inst.call("setup", p1, "Smoke log")
		await get_tree().process_frame
		await get_tree().process_frame
	elif spath.ends_with("VsScreen.tscn"):
		await get_tree().create_timer(0.48).timeout
	elif spath.ends_with("MenuSettings.tscn") and inst.has_method("_on_toggle_dev_tools"):
		inst.call("_on_toggle_dev_tools")
		await get_tree().process_frame
		await get_tree().process_frame
	elif spath.ends_with("MenuShopHub.tscn") or spath.ends_with("MenuChallengesHub.tscn") or spath.ends_with("MenuDojoHub.tscn"):
		var tab_count: int = 3 if spath.ends_with("MenuChallengesHub.tscn") else 2
		var hub_issues: Array[String] = []
		for ti: int in range(tab_count):
			if inst.has_method("select_tab"):
				inst.call("select_tab", ti)
			await get_tree().process_frame
			await get_tree().process_frame
			_walk_bounds_check(inst, bounds, hub_issues, false)
		host.queue_free()
		await get_tree().process_frame
		_check("Layout bounds %s" % spath.get_file(), hub_issues.is_empty(), ", ".join(hub_issues))
		return
	elif spath.ends_with("MenuQuick.tscn") and inst.has_method("_on_p2_mode_toggle"):
		# Check default P1 vs CPU bounds, then cycle to ONLINE_1V1 and check bounds too
		var quick_issues: Array[String] = []
		_walk_bounds_check(inst, bounds, quick_issues, false)
		for _step: int in range(3):
			inst.call("_on_p2_mode_toggle")
		await get_tree().process_frame
		await get_tree().process_frame
		_walk_bounds_check(inst, bounds, quick_issues, false)
		host.queue_free()
		await get_tree().process_frame
		_check("Layout bounds %s" % spath.get_file(), quick_issues.is_empty(), ", ".join(quick_issues))
		return
	var issues: Array[String] = []
	_walk_bounds_check(inst, bounds, issues, false)
	host.queue_free()
	await get_tree().process_frame
	_check("Layout bounds %s" % spath.get_file(), issues.is_empty(), ", ".join(issues))


func _walk_bounds_check(node: Node, bounds: Rect2, issues: Array[String], in_scroll: bool) -> void:
	if node is Control:
		var c: Control = node as Control
		if not c.visible:
			return
		var nm: String = c.name.to_lower()
		if nm.find("background") != -1 or nm.find("backdrop") != -1 or nm.find("fader") != -1 or nm.find("vignette") != -1 or nm.find("overlay") != -1:
			return
		if not in_scroll and (c is Button or c is OptionButton or c is PanelContainer or c is LineEdit or c is CheckButton or c is CheckBox or c is TabContainer):
			var r: Rect2 = c.get_global_rect()
			if r.size.x > 1.0 and r.size.y > 1.0:
				var dx_r: float = r.end.x - bounds.end.x
				var dy_b: float = r.end.y - bounds.end.y
				var dx_l: float = bounds.position.x - r.position.x
				var dy_t: float = bounds.position.y - r.position.y
				if dx_r > 4.0 or dy_b > 4.0 or dx_l > 4.0 or dy_t > 4.0:
					issues.append("%s(%s)" % [c.name, str(r)])
	var next_scroll: bool = in_scroll or (node is ScrollContainer)
	for ch: Node in node.get_children():
		_walk_bounds_check(ch, bounds, issues, next_scroll)

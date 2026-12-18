extends Node
class_name CombatTestHarness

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
	_last_banner_headline = ""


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
	_last_banner_headline = ""
	_game_over_count = 0
	GameManager.current_state = GameManager.State.SELECTION
	GameManager.player_select_action(1, p1_card, p1_extra)
	GameManager.state.p2_action_queue = p2_card
	GameManager.state.p2_rage_active = bool(p2_extra.get("rage", false))
	GameManager.resolve_clash()


func _find_card(c: CharacterData, card_name: String) -> ActionData:
	for card: ActionData in c.deck:
		if card != null and card.display_name == card_name:
			return card
	return null

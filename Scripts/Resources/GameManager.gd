extends Node

#region vars

const KEYWORD_DEFS: Dictionary = CombatGlossary.KEYWORD_DEFS
const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const CombatSnapshotScript = preload("res://Scripts/Battle/CombatSnapshot.gd")
const CombatEngineScript = preload("res://Scripts/Battle/CombatEngine.gd")
const FightTapeStoreScript = preload("res://Scripts/Meta/FightTapeStore.gd")
const ArenaCatalogScript = preload("res://Scripts/Data/ArenaCatalog.gd")
const MatchSyncServiceScript = preload("res://Scripts/Net/MatchSyncService.gd")

var current_fight_tape: Dictionary = {}
var last_completed_fight_tape: Dictionary = {}
var last_choreography: Dictionary = {}

# ==========================================
# --- ACTIVE MATCH STATE ---
# ==========================================
var state: MatchState = MatchState.new()

### --- MODERN GDSCRIPT 2.0 SIGNALS ---
signal state_changed(new_state: State)
signal clash_resolved(winner_id: int, p1_card: ActionData, p2_card: ActionData, results: Dictionary)
signal combat_log_updated(text: String)
signal game_over(winner_id: int)
signal damage_dealt(target_id: int, amount: int, is_blocked: bool)
signal healing_received(target_id: int, amount: int)
signal status_applied(target_id: int, status_name: String)
signal combat_callout(target_id: int, text: String, color: Color)
signal clash_outcome_banner(headline: String, detail: String, accent: Color)
signal request_clash_animation(p1_card: ActionData, p2_card: ActionData)
signal clash_animation_finished
signal wall_crush_occurred(player_id: int, damage_amount: int)
signal sync_advance_approved
signal snapshot_applied

# --- CONFIGURATION ---
var TOTAL_MOMENTUM_SLOTS: int = 8 
var current_environment_name: String = "Dojo"
var environment_backgrounds: Dictionary = {}
var MOMENTUM_P1_MAX: int = 4
var MOMENTUM_P2_START: int = 5

# --- MATCH SETUP CONFIG (Typed replacement for loose temp_* globals) ---
class MatchSetupConfig:
	var p1_class_selection: int = 0
	var p2_class_selection: int = 0
	var p1_name: String = ""
	var p2_name: String = ""
	var p1_preset: Resource = null
	var p2_preset: Resource = null

	func reset() -> void:
		p1_class_selection = 0
		p2_class_selection = 0
		p1_name = ""
		p2_name = ""
		p1_preset = null
		p2_preset = null

# --- STATE MACHINE ---
enum State { SETUP, SELECTION, REVEAL, RESOLUTION, POST_CLASH, GAME_OVER }
var current_state: State = State.SETUP
var match_config: MatchSetupConfig = MatchSetupConfig.new()
var editing_player_index: int = 1
var p1_is_cpu: bool = false
var p2_is_custom: bool = false
enum Difficulty { VERY_EASY, EASY, MEDIUM, HARD, VERY_HARD }
var ai_difficulty: Difficulty = Difficulty.MEDIUM

# --- PERSISTENT GAME SETUP ---
var next_match_p1_data: CharacterData
var next_match_p2_data: CharacterData

# --- CORE DATA ---
var p1_data: CharacterData
var p2_data: CharacterData

var rival_intro_override: String = ""
var is_fast_simulating: bool = false
var selected_ai_personality: String = "Auto"

# --- NETWORK VARS ---
var p1_network_id: int = 0
var p2_network_id: int = 0
var _is_sync_approved: bool = false
var _match_epoch: int = 0
#endregion

func bump_match_epoch() -> void:
	_match_epoch += 1

# ==============================================================================
# INITIALIZATION
# ==============================================================================

func _ready() -> void:
	_load_backgrounds()
	
	MOMENTUM_P1_MAX = int(TOTAL_MOMENTUM_SLOTS / 2.0)
	MOMENTUM_P2_START = MOMENTUM_P1_MAX + 1
	
	DebugLog.log("--- GAME MANAGER READY ---")
	DebugLog.log("Momentum Config: Total=" + str(TOTAL_MOMENTUM_SLOTS) + " | P1_Max=" + str(MOMENTUM_P1_MAX) + " | P2_Start=" + str(MOMENTUM_P2_START))

func start_combat(p1: CharacterData, p2: CharacterData) -> void:
	p1_data = p1
	p2_data = p2
	reset_combat()

func reset_combat() -> void:
	_match_epoch += 1
	current_state = State.SETUP
	last_choreography.clear()
	AIAdaptive.reset_habits()
	if RunManager and RunManager.has_method("notify_match_started"):
		RunManager.notify_match_started()

	# --- 1. RESET STATS ---
	var p1_maintain: bool = RunManager.is_arcade_mode and RunManager.maintain_hp_enabled
	p1_data.reset_stats(p1_maintain) 
	p2_data.reset_stats(false)
	
	# --- 2. INJECT EVENT STATUSES ---
	if RunManager.is_arcade_mode:
		for s: String in RunManager.next_fight_statuses:
			p1_data.statuses[s] = 1
		RunManager.next_fight_statuses.clear()
	
	# --- 3. THE MAGIC RESET ---
	state = MatchState.new()
	
	# --- 4. APPLY PLAYER & ENEMY EQUIPMENT / SPONSOR BONUSES ---
	var p1_speed_bonus: int = 0
	var p2_speed_bonus: int = 0
	var p1_starting_opportunity: int = 0
	var p2_starting_opportunity: int = 0
	
	var all_p1_modifiers: Array[BaseModifierData] = CombatRulesScript.get_all_modifiers_for(1)
	for mod: BaseModifierData in all_p1_modifiers:
		p1_data.current_sp = maxi(0, p1_data.current_sp + mod.starting_sp_bonus)
		if mod.starting_ki_bonus > 0:
			p1_data.current_ki = clampi(p1_data.current_ki + mod.starting_ki_bonus, 0, p1_data.max_ki)
		if mod.starting_barrier > 0:
			p1_data.current_hp += mod.starting_barrier
			DebugLog.log("Modifier Barrier Applied: +%d HP" % mod.starting_barrier)
			
		p1_speed_bonus += mod.bonus_speed
		p1_starting_opportunity += mod.starting_opportunity

	var all_p2_modifiers: Array[BaseModifierData] = CombatRulesScript.get_all_modifiers_for(2)
	for item: BaseModifierData in all_p2_modifiers:
		p2_data.current_sp = maxi(0, p2_data.current_sp + item.starting_sp_bonus)
		if item.starting_ki_bonus > 0:
			p2_data.current_ki = clampi(p2_data.current_ki + item.starting_ki_bonus, 0, p2_data.max_ki)
		if item.starting_barrier > 0:
			p2_data.current_hp += item.starting_barrier
		p2_speed_bonus += item.bonus_speed
		p2_starting_opportunity += item.starting_opportunity

	if p1_starting_opportunity > 0:
		state.p1_opportunity_stat += p1_starting_opportunity
	if p2_starting_opportunity > 0:
		state.p2_opportunity_stat += p2_starting_opportunity

	# --- 4B. LEAGUE 2+ ARENA HAZARDS ---
	var active_hazard: Dictionary = get_active_arena_hazard()
	if not active_hazard.is_empty():
		var hid: String = str(active_hazard.get("id", ""))
		if hid == "HOT_SPOTLIGHTS" or hid == "GALE_WINDS":
			state.p1_opportunity_stat += 1
			state.p2_opportunity_stat += 1
		elif hid == "THIRD_RAIL" or hid == "ROARING_CROWD":
			p1_data.current_sp += 1
			p2_data.current_sp += 1
		elif hid == "SACRED_TATAMI":
			p1_data.current_hp += 1
			p2_data.current_hp += 1

	# --- 5. NEUTRAL INITIAL CLASH ---
	# Every match starts at momentum == 0 so the Initial Clash rules are always preserved.
	_update_super_unlocks(false)
		
	# --- 6. APPLY GYM BUFFS ---
	if RunManager.is_arcade_mode and RunManager.active_gym_buff != "":
		DebugLog.log("Applying Gym Buff: " + RunManager.active_gym_buff)
		if RunManager.active_gym_buff == "iron_stance":
			state.p1_gym_block_bonus = 1
			DebugLog.log(">> Iron Stance: +1 Global Block")
		elif RunManager.active_gym_buff == "exploit_weakness":
			var damage: int = maxi(1, roundi(p2_data.max_hp * 0.2))
			p2_data.current_hp -= damage
			DebugLog.log(">> Exploit Weakness: Enemy took " + str(damage) + " dmg")
		RunManager.active_gym_buff = ""
	
	# --- 6b. APPLY DAILY CHALLENGE MUTATORS (strictly isolated to Daily mode) ---
	var daily_mut: String = RunManager.active_daily_mutator if RunManager.is_daily_mode else ""
	if daily_mut != "":
		match daily_mut:
			"GLASS_CANNON":
				p1_data.max_hp = maxi(1, p1_data.max_hp - 1)
				p1_data.current_hp = mini(p1_data.current_hp, p1_data.max_hp)
				p2_data.max_hp = maxi(1, p2_data.max_hp - 1)
				p2_data.current_hp = mini(p2_data.current_hp, p2_data.max_hp)
			"STAMINA_SURGE":
				p1_data.max_sp += 2
				p1_data.current_sp = p1_data.max_sp
				p2_data.max_sp += 2
				p2_data.current_sp = p2_data.max_sp
				state.p1_opportunity_stat += 1
				state.p2_opportunity_stat += 1
			"IRON_DEFENCE":
				p1_data.current_hp += 2
				p2_data.current_hp += 2

	# --- 7. CALCULATE PRIORITY (SPEED TIES) ---
	var p1_final_speed: int = p1_data.speed + p1_speed_bonus
	var p2_final_speed: int = p2_data.speed + p2_speed_bonus
	
	if p1_final_speed > p2_final_speed: 
		state.priority_player = 1
	elif p2_final_speed > p1_final_speed: 
		state.priority_player = 2
	else: 
		state.priority_player = randi_range(1, 2)
		
	if p1_data != null and p2_data != null:
		current_fight_tape = FightTapeStoreScript.begin_tape(
			p1_data.character_name,
			ClassFactory.class_enum_to_string(p1_data.class_type),
			p1_data.max_hp, p1_data.max_sp,
			p2_data.character_name,
			ClassFactory.class_enum_to_string(p2_data.class_type),
			p2_data.max_hp, p2_data.max_sp,
			current_environment_name, TOTAL_MOMENTUM_SLOTS
		)
	else:
		current_fight_tape = {}

	DebugLog.log("\n>>> COMBAT RESET! Starting from Initial Clash (Neutral) <<<")
	if AudioManager:
		AudioManager.set_music_intensity(1.0, 2.0)

func get_attacker() -> int:
	if state.current_combo_attacker != 0: return state.current_combo_attacker
	if state.attacker_override != 0: return state.attacker_override
	if state.momentum == 0: return 0 
	return 1 if state.momentum <= MOMENTUM_P1_MAX else 2

# ==============================================================================
# STATE MACHINE
# ==============================================================================

func change_state(new_state: State) -> void:
	var my_role: String = "Referee (Server)"
	if multiplayer.has_multiplayer_peer():
		var my_id: int = multiplayer.get_unique_id()
		if my_id == p1_network_id: my_role = "Player 1"
		elif my_id == p2_network_id: my_role = "Player 2"
		
	DebugLog.log("⏱️ [STATE SYNC] " + str(my_role) + " entering state: " + str(State.keys()[new_state]))
	
	current_state = new_state
	emit_signal("state_changed", current_state)
	
	match current_state:
		State.SELECTION:
			pass
		State.REVEAL:
			_enter_reveal_phase()
		State.RESOLUTION:
			resolve_clash()

func player_select_action(player_id: int, action: ActionData, extra_data: Dictionary = {}) -> void:
	var tech_idx: int = int(extra_data.get("technique", 0))
	var final_action: ActionData = CombatRulesScript.apply_technique(action, tech_idx)

	if player_id == 1:
		state.p1_action_queue = final_action
		state.p1_rage_active = bool(extra_data.get("rage", false))
	else:
		state.p2_action_queue = final_action
		state.p2_rage_active = bool(extra_data.get("rage", false))
		
	if current_state == State.SELECTION:
		if state.p1_action_queue and state.p2_action_queue:
			change_state(State.REVEAL)

# ==============================================================================
# REVEAL PHASE
# ==============================================================================

func _enter_reveal_phase() -> void:
	var epoch: int = _match_epoch
	_is_sync_approved = false

	if p1_data != null and p2_data != null and state.p1_action_queue != null and state.p2_action_queue != null:
		var preview_snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(self, RunManager) as CombatSnapshotScript
		var preview_res: Dictionary = CombatEngineScript.resolve_clash(
			preview_snap,
			{ "card": state.p1_action_queue, "rage": state.p1_rage_active },
			{ "card": state.p2_action_queue, "rage": state.p2_rage_active }
		)
		last_choreography = (preview_res.get("choreography", {}) as Dictionary).duplicate(true)
	else:
		last_choreography.clear()

	combat_log_updated.emit("\nREVEAL: P1 chose " + state.p1_action_queue.display_name + " | P2 chose " + state.p2_action_queue.display_name)
	request_clash_animation.emit(state.p1_action_queue, state.p2_action_queue)

	# --- 1. HEADLESS SERVER FIX & SAFETY TIMER ---
	if multiplayer.is_server() and DisplayServer.get_name() == "headless":
		var net_manager: Node = get_node("/root/NetworkManager")
		net_manager._animation_timeout = get_tree().create_timer(10.0)
		net_manager._animation_timeout.timeout.connect(net_manager._on_handshake_timeout)
	else:
		await clash_animation_finished
		if epoch != _match_epoch or current_state != State.REVEAL:
			return

	# --- 2. NETWORK SYNC CHECK ---
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		if not multiplayer.is_server():
			var net_manager: Node = get_node("/root/NetworkManager")
			net_manager.report_animation_done.rpc_id(1)
			
		if not _is_sync_approved:
			await sync_advance_approved
			if epoch != _match_epoch or current_state != State.REVEAL:
				return

	if state.p1_action_queue == null or state.p2_action_queue == null:
		return

	change_state(State.RESOLUTION)

# ==============================================================================
# RESOLUTION LOGIC
# ==============================================================================

### ==============================================================================
### RESOLUTION LOGIC (GDScript 2.0 Modernized)
### ==============================================================================

func resolve_clash() -> void:
	if state.p1_action_queue != null:
		AIAdaptive.record_opponent_card(1, state.p1_action_queue)
	if state.p2_action_queue != null:
		AIAdaptive.record_opponent_card(2, state.p2_action_queue)

	var snap: CombatSnapshotScript = CombatSnapshotScript.from_game_manager(self, RunManager) as CombatSnapshotScript
	var res: Dictionary = CombatEngineScript.resolve_clash(
		snap,
		{ "card": state.p1_action_queue, "rage": state.p1_rage_active },
		{ "card": state.p2_action_queue, "rage": state.p2_rage_active }
	)
	var next_snap: CombatSnapshotScript = res["snapshot"] as CombatSnapshotScript
	next_snap.apply_to_game_manager(self)

	for ev: Dictionary in (res.get("events", []) as Array):
		var etype: String = str(ev.get("type", ""))
		match etype:
			"log":
				combat_log_updated.emit(str(ev.get("text", "")))
			"clash_resolved":
				clash_resolved.emit(int(ev.get("winner_id", 0)), ev.get("p1_card") as ActionData, ev.get("p2_card") as ActionData, ev.get("results", {}) as Dictionary)
			"callout":
				var c_target: int = int(ev.get("target_id", 1))
				var c_text: String = str(ev.get("text", ""))
				if not is_fast_simulating and c_target == 1 and RunManager != null and RunManager.meta_data != null:
					if c_text == "ASCENDED!":
						RunManager.meta_data.career_stats["ascensions"] = int(RunManager.meta_data.career_stats.get("ascensions", 0)) + 1
					elif c_text.begins_with("DISCHARGE!"):
						RunManager.meta_data.career_stats["discharges"] = int(RunManager.meta_data.career_stats.get("discharges", 0)) + 1
					elif c_text == "SHADOW CLONE!":
						RunManager.meta_data.career_stats["clones_created"] = int(RunManager.meta_data.career_stats.get("clones_created", 0)) + 1
				combat_callout.emit(c_target, c_text, ev.get("color", Color.WHITE) as Color)
			"wall_crush":
				wall_crush_occurred.emit(int(ev.get("target_id", 1)), int(ev.get("amount", 0)))
			"heal":
				healing_received.emit(int(ev.get("target_id", 1)), int(ev.get("amount", 0)))
			"status":
				status_applied.emit(int(ev.get("target_id", 1)), str(ev.get("status", "")))
			"damage":
				damage_dealt.emit(int(ev.get("target_id", 1)), int(ev.get("amount", 0)), bool(ev.get("is_blocked", false)))
			"check_danger":
				if RunManager != null:
					RunManager.check_danger_state()
			"outcome_banner":
				clash_outcome_banner.emit(str(ev.get("headline", "")), str(ev.get("detail", "")), ev.get("accent", Color.WHITE) as Color)
				if not current_fight_tape.is_empty() and p1_data != null and p2_data != null:
					FightTapeStoreScript.record_clash(current_fight_tape, ev.get("tape_entry", {}) as Dictionary)
			"game_over":
				_update_dynamic_music()
				if current_state != State.GAME_OVER:
					current_state = State.GAME_OVER
					var gw: int = int(ev.get("winner_id", 1))
					if not is_fast_simulating and not current_fight_tape.is_empty():
						last_completed_fight_tape = FightTapeStoreScript.finish_and_save_tape(current_fight_tape, gw)
						current_fight_tape = {}
					if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
						broadcast_state_snapshot()
					emit_signal("game_over", gw)
				return
			"state_change":
				_update_dynamic_music()
				var st_val: int = int(ev.get("state", int(State.SELECTION)))
				change_state(st_val as State)
			"broadcast_snapshot":
				if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
					broadcast_state_snapshot()

## Returns true if [param player_id] has any equipment or sponsor that disables Supers.
func is_super_disabled(player_id: int) -> bool:
	for mod: BaseModifierData in CombatRulesScript.get_all_modifiers_for(player_id):
		if mod.disable_supers:
			return true
	return false

## Returns true if [param player_id] has any equipment or sponsor that reveals the enemy opener.
func has_reveal_enemy_opener(player_id: int) -> bool:
	for mod: BaseModifierData in CombatRulesScript.get_all_modifiers_for(player_id):
		if mod.reveal_enemy_opener:
			return true
	return false

## Returns the effective combo hit interval for SP recovery (0 = disabled).
func get_effective_combo_sp_rate(owner_id: int) -> int:
	var character: CharacterData = p1_data if owner_id == 1 else p2_data
	if character == null:
		return 0
	var bonus: int = 0
	for mod: BaseModifierData in CombatRulesScript.get_all_modifiers_for(owner_id):
		bonus += mod.combo_sp_regen_bonus
	if character.combo_sp_recovery_rate > 0:
		return maxi(2, character.combo_sp_recovery_rate - bonus)
	if bonus > 0:
		return maxi(2, 4 - bonus)
	return 0

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================

## Returns how many hits (0..repeat_count) [param character] can afford for [param card].
## Opportunity discounts only the first hit; subsequent Repeat hits pay card.cost each while SP lasts.
func get_effective_repeat_count(character: CharacterData, card: ActionData, opp_val: int = 0, is_free: bool = false, rage_is_on: bool = false) -> int:
	var max_reps: int = max(1, card.repeat_count)
	if is_free:
		return max_reps
	var asc_disc: int = 1 if (character != null and character.is_ascended()) else 0
	var single_cost: int = max(0, card.cost - asc_disc)
	var first_hit_cost: int = max(0, single_cost - opp_val)
	if single_cost == 0:
		return max_reps
	if rage_is_on and character.can_pay_with_hp:
		var hp_budget: int = max(0, character.current_hp - 1)
		if hp_budget < first_hit_cost:
			return 0
		return 1 + min(max_reps - 1, floori(float(hp_budget - first_hit_cost) / float(single_cost)))
	if character.current_sp >= first_hit_cost:
		return 1 + min(max_reps - 1, floori(float(character.current_sp - first_hit_cost) / float(single_cost)))
	if character.can_pay_with_hp and (character.current_sp + character.current_hp) > first_hit_cost:
		return 1
	return 0

func swap_priority() -> void:
	state.priority_player = 3 - state.priority_player

func get_player(id: int) -> CharacterData:
	return p1_data if id == 1 else p2_data

func get_opponent(id: int) -> CharacterData:
	return p2_data if id == 1 else p1_data

func is_p1_attacker() -> bool:
	if state.attacker_override == 1: return true
	if state.attacker_override == 2: return false
	if state.momentum == 0: return true
	return state.momentum <= MOMENTUM_P1_MAX

func clamp_momentum(val: int) -> int:
	return clampi(val, 1, TOTAL_MOMENTUM_SLOTS)

func get_advantage_momentum(player_id: int) -> int:
	if player_id == 1:
		return maxi(1, MOMENTUM_P1_MAX - 1)
	else:
		return mini(TOTAL_MOMENTUM_SLOTS, MOMENTUM_P2_START + 1)

func get_wall_momentum(player_id: int) -> int:
	if player_id == 1: return 1
	else: return TOTAL_MOMENTUM_SLOTS


func _update_super_unlocks(emit_feedback: bool = true) -> void:
	if state.momentum <= 0:
		return
	if state.momentum <= get_wall_momentum(1) and not state.p1_super_unlocked:
		state.p1_super_unlocked = true
		if emit_feedback and p1_data != null and not p1_data.has_used_super and not is_super_disabled(1):
			combat_callout.emit(1, "SUPER UNLOCKED!", Color(1.0, 0.85, 0.25))
			combat_log_updated.emit(">> P1 reached the Wall! Super UNLOCKED for the rest of combat.")
	if state.momentum >= get_wall_momentum(2) and not state.p2_super_unlocked:
		state.p2_super_unlocked = true
		if emit_feedback and p2_data != null and not p2_data.has_used_super and not is_super_disabled(2):
			combat_callout.emit(2, "SUPER UNLOCKED!", Color(1.0, 0.55, 0.25))
			combat_log_updated.emit(">> P2 reached the Wall! Super UNLOCKED for the rest of combat.")

const ALL_ARENAS: Array[String] = ["Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]

var quick_match_hazards_enabled: bool = false


func get_active_arena_hazard() -> Dictionary:
	var in_circuit: bool = (RunManager != null and RunManager.is_arcade_mode)
	if in_circuit and RunManager.leagues_completed >= 1:
		return get_arena_hazard_info(current_environment_name)
	if not in_circuit and quick_match_hazards_enabled:
		return get_arena_hazard_info(current_environment_name)
	return {}


func get_arena_hazard_info(env_name: String) -> Dictionary:
	return ArenaCatalogScript.get_arena_hazard_info(env_name)


func apply_environment_rules(env_type: String) -> void:
	current_environment_name = env_type
	var cfg: Dictionary = ArenaCatalogScript.get_momentum_config(env_type)
	TOTAL_MOMENTUM_SLOTS = int(cfg["total"])
	MOMENTUM_P1_MAX = int(cfg["p1_max"])
	MOMENTUM_P2_START = int(cfg["p2_start"])
	DebugLog.log(">>> ENVIRONMENT SET: " + env_type + " (Momentum: " + str(TOTAL_MOMENTUM_SLOTS) + ")")

const MAX_BIDE_STACKS: int = 1

func get_struggle_action(force_type: ActionData.Type) -> ActionData:
	var action: ActionData = ActionData.new()
	action.display_name = "Struggle"
	action.is_struggle = true
	action.description = "Offence, Defence, Recover 1, Fall Back 2"
	action.type = force_type
	action.cost = 0
	action.recover_value = 1 
	action.fall_back_value = 2
	return action

func apply_status(target_id: int, status_name: String, value: int = 1) -> void:
	var target: CharacterData = p1_data if target_id == 1 else p2_data
	target.statuses[status_name] = value
	emit_signal("status_applied", target_id, status_name)
	emit_signal("combat_log_updated", ">> P" + str(target_id) + " gained status: " + status_name)

func has_status(target_id: int, status_name: String) -> bool:
	var target: CharacterData = p1_data if target_id == 1 else p2_data
	return target.statuses.has(status_name)

func remove_status(target_id: int, status_name: String) -> void:
	var target: CharacterData = p1_data if target_id == 1 else p2_data
	if target.statuses.has(status_name):
		target.statuses.erase(status_name)
		emit_signal("status_applied", target_id, "CURED")

func _load_backgrounds() -> void:
	var loaded: Dictionary = ArenaCatalogScript.load_backgrounds()
	for key: String in loaded.keys():
		if not environment_backgrounds.has(key):
			environment_backgrounds[key] = loaded[key]

func _update_dynamic_music() -> void:
	if is_fast_simulating or AudioManager == null or GlobalCinematics == null or p1_data == null or p1_data.max_hp <= 0: return
	
	var hp_percent: float = float(p1_data.current_hp) / float(p1_data.max_hp)
	
	if hp_percent <= 0.33:
		AudioManager.set_music_intensity(0.5, 1.5) 
		if GlobalCinematics.has_method("set_danger_vignette"):
			GlobalCinematics.set_danger_vignette(true)
	else:
		AudioManager.set_music_intensity(1.0, 2.0)
		if GlobalCinematics.has_method("set_danger_vignette"):
			GlobalCinematics.set_danger_vignette(false)


### ==============================================================================
### AUTHORITATIVE STATE SYNC (GDScript 2.0)
### ==============================================================================

func broadcast_state_snapshot() -> void:
	# Only the authoritative headless server (or the host, if P2P) with connected peers broadcasts truth
	if is_fast_simulating or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or multiplayer.get_peers().is_empty():
		return
	var snapshot: Dictionary = MatchSyncServiceScript.build_snapshot_payload(self, RunManager)
	DebugLog.log("📡 [SERVER] Broadcasting Authoritative Snapshot to Clients...")
	receive_state_snapshot.rpc(snapshot)


@rpc("authority", "call_remote", "reliable")
func receive_state_snapshot(snapshot: Dictionary) -> void:
	MatchSyncServiceScript.apply_snapshot_payload(self, RunManager, snapshot)
	# Refresh HUD visuals without re-triggering SELECTION/FEINT state transitions
	snapshot_applied.emit()

extends Node2D

const BotDecisionMakerScript = preload("res://Scripts/Battle/BotDecisionMaker.gd")
const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")

@export_group("Setup")
@export var p1_resource: CharacterData
@export var p2_resource: CharacterData
@export var stop_on_game_over: bool = true

@export_group("Debug Controls")
@export var is_player_1_human: bool = true
@export var is_player_2_human: bool = false
@export var p2_debug_force_card: ActionData

var local_player_id: int = 1
var server_received_inputs: Dictionary = {}

@onready var battle_ui: CanvasLayer = $BattleUI
@onready var tutorial_layer: Node = $"../TutorialLayer"

var _simulation_active: bool = true
var _current_input_player: int = 1
var _online_turn_timer_active: bool = false
var _online_turn_remaining: float = 20.0


func _ready() -> void:
	# 1. Await a frame so BattleUI finishes its internal _ready
	await get_tree().process_frame

	var log_node: Node = battle_ui.get("combat_log") as Node
	if log_node and log_node.has_method("clear_log"):
		log_node.call("clear_log")

	# 2. Load Player Resources
	if GameManager.next_match_p1_data != null:
		p1_resource = GameManager.next_match_p1_data
	if GameManager.next_match_p2_data != null:
		p2_resource = GameManager.next_match_p2_data

	# 3. Determine Human/AI & Network Status
	is_player_1_human = true
	is_player_2_human = false
	local_player_id = 1

	var my_id: int = 1
	if multiplayer.has_multiplayer_peer():
		my_id = multiplayer.get_unique_id()

	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		is_player_2_human = true
		if my_id == GameManager.p1_network_id:
			local_player_id = 1
		elif my_id == GameManager.p2_network_id:
			local_player_id = 2
		else:
			local_player_id = 0 # Dedicated server Referee
	elif not RunManager.is_arcade_mode and not RunManager.is_gauntlet_mode and not RunManager.is_daily_mode and not TrialManager.is_trial_active and not TutorialManager.is_tutorial_active:
		is_player_1_human = not GameManager.p1_is_cpu
		is_player_2_human = GameManager.p2_is_custom

	# 4. Connect Core Signals
	if not GameManager.state_changed.is_connected(_on_state_changed):
		GameManager.state_changed.connect(_on_state_changed)
		GameManager.combat_log_updated.connect(_on_log_updated)
		GameManager.clash_resolved.connect(_on_clash_resolved)
		if DisplayServer.get_name() != "headless":
			GameManager.request_clash_animation.connect(Callable(battle_ui, "play_clash_animation"))

	if not battle_ui.is_connected("human_selected_card", _on_human_input_received):
		battle_ui.human_selected_card.connect(_on_human_input_received)
	if not battle_ui.is_connected("p1_mode_toggled", _on_p1_mode_toggled):
		battle_ui.p1_mode_toggled.connect(_on_p1_mode_toggled)
		battle_ui.p2_mode_toggled.connect(_on_p2_mode_toggled)

	# 5. Reset Match State FIRST so BattleUI snapshots true initial stats
	DebugLog.log("--- INITIALIZING MATCH ---")
	GameManager.p1_data = p1_resource
	GameManager.p2_data = p2_resource
	GameManager.reset_combat()

	if TrialManager.is_trial_active:
		TrialManager.apply_trial_initial_state()

	# 6. Initialize UI & HUD (single clean initialization pass)
	battle_ui.call("setup_match_ui", p1_resource, p2_resource, local_player_id)
	battle_ui.call("setup_toggles", is_player_1_human, is_player_2_human)
	if not is_player_1_human and not is_player_2_human and battle_ui.has_method("set_spectator_mode"):
		battle_ui.call("set_spectator_mode", true)
	if TrialManager.is_trial_active:
		battle_ui.call("setup_trial_ui")
	_update_visuals()
	if not GameManager.snapshot_applied.is_connected(_update_visuals):
		GameManager.snapshot_applied.connect(_update_visuals)

	# 7. Network Readiness Barrier
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		if multiplayer.is_server():
			NetworkManager.notify_server_arena_ready()
		else:
			DebugLog.log("Waiting for opponent to load the arena...")
			NetworkManager.client_finished_loading.rpc_id(1)
	else:
		GameManager.change_state(GameManager.State.SELECTION)

	# 8. Difficulty Suffix for AI Fighters
	var diff_suffix: String = ""
	match GameManager.ai_difficulty:
		GameManager.Difficulty.VERY_EASY: diff_suffix = " (V)"
		GameManager.Difficulty.EASY: diff_suffix = " (E)"
		GameManager.Difficulty.MEDIUM: diff_suffix = " (M)"
		GameManager.Difficulty.HARD: diff_suffix = " (H)"
		GameManager.Difficulty.VERY_HARD: diff_suffix = " (VH)"

	if not is_player_1_human:
		var p1_hud: Node = battle_ui.get("p1_hud") as Node
		if p1_hud and p1_hud.get("name_label") != null:
			(p1_hud.get("name_label") as Label).text += diff_suffix

	if not is_player_2_human:
		var p2_hud: Node = battle_ui.get("p2_hud") as Node
		if p2_hud and p2_hud.get("name_label") != null:
			(p2_hud.get("name_label") as Label).text += diff_suffix


func _exit_tree() -> void:
	if GameManager.state_changed.is_connected(_on_state_changed):
		GameManager.state_changed.disconnect(_on_state_changed)
	if GameManager.combat_log_updated.is_connected(_on_log_updated):
		GameManager.combat_log_updated.disconnect(_on_log_updated)
	if GameManager.clash_resolved.is_connected(_on_clash_resolved):
		GameManager.clash_resolved.disconnect(_on_clash_resolved)
	if GameManager.snapshot_applied.is_connected(_update_visuals):
		GameManager.snapshot_applied.disconnect(_update_visuals)
	if is_instance_valid(battle_ui):
		var anim_cb: Callable = Callable(battle_ui, "play_clash_animation")
		if GameManager.request_clash_animation.is_connected(anim_cb):
			GameManager.request_clash_animation.disconnect(anim_cb)


func _update_visuals() -> void:
	battle_ui.call("update_all_visuals", p1_resource, p2_resource, GameManager.state.momentum)


#region Debug Human/AI Toggle Logic

func _on_p1_mode_toggled(is_human: bool) -> void:
	is_player_1_human = is_human
	DebugLog.log("[DEBUG] P1 Human Mode: " + str(is_human))
	_check_mid_turn_state_change(1, is_human)


func _on_p2_mode_toggled(is_human: bool) -> void:
	is_player_2_human = is_human
	DebugLog.log("[DEBUG] P2 Human Mode: " + str(is_human))
	_check_mid_turn_state_change(2, is_human)


func _check_mid_turn_state_change(player_id: int, is_human: bool) -> void:
	if _current_input_player != player_id:
		return
	if GameManager.current_state != GameManager.State.SELECTION:
		return

	if not is_human:
		DebugLog.log(">>> TAKEOVER: Bot taking control of P" + str(player_id))
		battle_ui.call("lock_ui")
		_run_bot_turn(player_id)
	else:
		DebugLog.log(">>> TAKEOVER: Human taking control of P" + str(player_id))
		_prepare_human_turn(player_id)

#endregion

#region Game Loop & Input Funnel

func _on_state_changed(new_state: GameManager.State) -> void:
	if not _simulation_active:
		return

	match new_state:
		GameManager.State.SELECTION:
			var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
			await get_tree().create_timer(clampf(0.5 / maxf(0.5, spd), 0.25, 0.75)).timeout
			if not is_inside_tree() or GameManager.current_state != GameManager.State.SELECTION:
				return
			_start_turn_sequence()
			if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
				_check_server_funnel()

		GameManager.State.POST_CLASH:
			if TrialManager.is_trial_active:
				var outcome: Dictionary = TrialManager.evaluate_trial_outcome(false, 0)
				if str(outcome.get("status", "CONTINUE")) != "CONTINUE":
					_simulation_active = false
					battle_ui.call("lock_ui")
					battle_ui.call("show_trial_result", outcome)
					return
			if TutorialManager.is_tutorial_active:
				var tutorial_finished: bool = TutorialManager.advance_step()
				if tutorial_finished:
					_simulation_active = false
					battle_ui.call("lock_ui")
					_finish_tutorial_sequence()
					return
			if RunManager.is_training_mode:
				_apply_training_post_clash()
			_print_status_report()


func _finish_tutorial_sequence() -> void:
	await get_tree().create_timer(0.35).timeout
	var outro: Dictionary = TutorialManager.get_outro_data()
	tutorial_layer.call("show_message", str(outro.get("text", "Tutorial complete!")), null, str(outro.get("button", "Continue")), false)
	await tutorial_layer.tutorial_message_closed
	TutorialManager.end_tutorial()


func _start_turn_sequence() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		if local_player_id == 1 or local_player_id == 2:
			_prepare_human_turn(local_player_id)
	else:
		if is_player_1_human:
			_prepare_human_turn(1)
		else:
			DebugLog.log("\n| --- NEW TURN: AI P1 --- |")
			_run_bot_turn(1)


func _get_player_constraints(player_id: int) -> Dictionary:
	return CombatRulesScript.get_player_constraints(player_id)


func _is_online_match() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0


func _is_local_hotseat() -> bool:
	return not _is_online_match() and is_player_1_human and is_player_2_human


func _prepare_human_turn(player_id: int) -> void:
	_current_input_player = player_id
	var character: CharacterData = p1_resource if player_id == 1 else p2_resource

	battle_ui.call("set_active_input_player", player_id, _is_local_hotseat())
	battle_ui.call("setup_passive_toggles", character)
	battle_ui.call("load_deck", character.deck)

	var locked_card: ActionData = GameManager.state.p1_locked_card if player_id == 1 else GameManager.state.p2_locked_card
	if locked_card and GameManager.current_state == GameManager.State.SELECTION:
		DebugLog.log(">>> P" + str(player_id) + " LOCKED into: " + locked_card.display_name)
		_on_human_input_received(locked_card)
		return

	var c: Dictionary = _get_player_constraints(player_id)

	if c["required_tab"] == ActionData.Type.OFFENCE:
		DebugLog.log("[GUIDE P" + str(player_id) + "] Attack!")
	elif c["required_tab"] == ActionData.Type.DEFENCE:
		DebugLog.log("[GUIDE P" + str(player_id) + "] Defend!")
	else:
		DebugLog.log("[GUIDE P" + str(player_id) + "] Neutral.")

	_update_visuals()
	DebugLog.log("| --- WAITING FOR P" + str(player_id) + " INPUT --- |")

	var can_control_locally: bool = (player_id == local_player_id) if _is_online_match() else true
	if can_control_locally:
		_start_online_turn_timer()
		battle_ui.call(
			"unlock_for_input",
			c["required_tab"],
			character.current_sp,
			character.current_hp,
			bool(c["needs_opener"]),
			int(c["max_cost"]),
			int(c["opening_stat"]),
			bool(c["can_use_super"]),
			int(c["opportunity_stat"]),
			false
		)

		await get_tree().process_frame
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree():
			return

		if TrialManager.is_trial_active and player_id == 1:
			battle_ui.call("refresh_trial_banner")
			if TrialManager.current_turn == 0 and GameManager.current_state == GameManager.State.SELECTION:
				battle_ui.set("is_locked", true)
				await battle_ui.call("show_trial_briefing_and_wait")
				if not is_inside_tree():
					return
				battle_ui.set("is_locked", false)

		if TutorialManager.is_tutorial_active and player_id == 1:
			battle_ui.set("is_locked", true)
			if TutorialManager.current_step == 0:
				await get_tree().create_timer(1.0).timeout
				if not is_inside_tree():
					return
				await get_tree().process_frame
				if not is_inside_tree():
					return
				await get_tree().process_frame
				if not is_inside_tree():
					return

			var tut_data: Dictionary = TutorialManager.get_current_data()
			if tut_data.has("sensei_text"):
				var highlight_str: String = str(tut_data.get("highlight", ""))
				var highlight_node: Control = null

				if highlight_str == "hand":
					highlight_node = battle_ui.get("button_grid") as Control
				elif highlight_str == "momentum" or highlight_str == "wall":
					highlight_node = battle_ui.get("momentum_tracker") as Control
				elif highlight_str.begins_with("card:"):
					var target_card_name: String = highlight_str.replace("card:", "")
					highlight_node = _get_button_for_card(target_card_name)

				tutorial_layer.call("show_message", tut_data["sensei_text"], highlight_node)
				await tutorial_layer.tutorial_message_closed
				if not is_inside_tree():
					return

			battle_ui.set("is_locked", false)
	else:
		battle_ui.call("lock_ui")
		DebugLog.log("Waiting for Opponent to choose...")


func _process(delta: float) -> void:
	if not _online_turn_timer_active:
		return
	if GameManager.current_state != GameManager.State.SELECTION or not _is_online_match():
		_stop_online_turn_timer()
		return
	_online_turn_remaining -= delta
	if is_instance_valid(battle_ui) and battle_ui.has_method("update_turn_timer"):
		battle_ui.call("update_turn_timer", _online_turn_remaining, NetworkManager.turn_timer_seconds, true)
	if _online_turn_remaining <= 0.0:
		_stop_online_turn_timer()
		var actor: CharacterData = p1_resource if local_player_id == 1 else p2_resource
		var opp: CharacterData = p2_resource if local_player_id == 1 else p1_resource
		var c: Dictionary = _get_player_constraints(local_player_id)
		var fallback: Dictionary = BotDecisionMakerScript.choose_action(
			actor, opp, local_player_id,
			c["filter"], bool(c["needs_opener"]), int(c["max_cost"]),
			int(c["opening_stat"]), bool(c["can_use_super"]), int(c["opportunity_stat"])
		)
		var auto_card: ActionData = fallback.get("card", GameManager.get_struggle_action(ActionData.Type.OFFENCE)) as ActionData
		battle_ui.call("lock_ui")
		_on_human_input_received(auto_card, {})


func _start_online_turn_timer() -> void:
	if not _is_online_match() or not NetworkManager.turn_timer_enabled or (local_player_id != 1 and local_player_id != 2):
		return
	_online_turn_remaining = maxf(5.0, NetworkManager.turn_timer_seconds)
	_online_turn_timer_active = true
	if is_instance_valid(battle_ui) and battle_ui.has_method("update_turn_timer"):
		battle_ui.call("update_turn_timer", _online_turn_remaining, NetworkManager.turn_timer_seconds, true)


func _stop_online_turn_timer() -> void:
	_online_turn_timer_active = false
	if is_instance_valid(battle_ui) and battle_ui.has_method("update_turn_timer"):
		battle_ui.call("update_turn_timer", 0.0, NetworkManager.turn_timer_seconds, false)


func _on_human_input_received(card: ActionData, extra_data: Dictionary = {}) -> void:
	_stop_online_turn_timer()
	var card_name: String = card.display_name if card != null else ""

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		server_receive_input.rpc_id(1, _current_input_player, card_name, extra_data)
	else:
		server_receive_input(_current_input_player, card_name, extra_data)


@rpc("any_peer", "call_local", "reliable")
func server_receive_input(player_id: int, card_name: String, extra_data: Dictionary) -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return

	# In online multiplayer, derive authoritative player_id from the RPC sender so peers cannot spoof inputs
	var auth_player_id: int = player_id
	if _is_online_match():
		var sender_id: int = multiplayer.get_remote_sender_id()
		if sender_id == GameManager.p1_network_id:
			auth_player_id = 1
		elif sender_id == GameManager.p2_network_id:
			auth_player_id = 2
		elif sender_id != 0:
			printerr("🚨 [SERVER FUNNEL] Rejected spoofed input from unknown peer ", sender_id)
			return

	if GameManager.current_state != GameManager.State.SELECTION:
		DebugLog.log("⚠️ [SERVER FUNNEL] Ignored out-of-phase input from P" + str(auth_player_id) + " during " + str(GameManager.State.keys()[GameManager.current_state]))
		return

	var sanitized_extra: Dictionary = {}
	var final_card_name: String = card_name
	var actor: CharacterData = GameManager.p1_data if auth_player_id == 1 else GameManager.p2_data
	if _is_online_match() and actor != null:
		var rage_req: bool = bool(extra_data.get("rage", false)) and actor.can_pay_with_hp
		var tech_req: int = int(extra_data.get("technique", 0)) if actor.has_technique_dropdown else 0
		tech_req = clampi(tech_req, 0, 3)
		if rage_req:
			sanitized_extra["rage"] = true
		if tech_req > 0:
			sanitized_extra["technique"] = tech_req

		if card_name == "Struggle":
			final_card_name = "Struggle"
		else:
			var matched_card: ActionData = null
			for c_item: ActionData in actor.deck:
				if c_item != null and c_item.display_name == card_name:
					matched_card = c_item
					break
			var valid_submission: bool = false
			if matched_card != null:
				var constraints: Dictionary = CombatRulesScript.get_player_constraints(auth_player_id)
				var eval: Dictionary = CombatRulesScript.evaluate_card_legality(
					actor, matched_card, constraints, rage_req, tech_req, false, 0
				)
				valid_submission = bool(eval.get("valid", false))
			if not valid_submission:
				printerr("🚨 [SERVER FUNNEL] Rejected illegal card '", card_name, "' from P", auth_player_id)
				final_card_name = "Struggle"
				sanitized_extra.clear()
	else:
		sanitized_extra = extra_data

	var str_id: String = str(auth_player_id)
	server_received_inputs[str_id] = { "card": final_card_name, "extra": sanitized_extra }
	DebugLog.log("📥 [SERVER FUNNEL] Received P" + str(auth_player_id))

	_check_server_funnel()

	if not _is_online_match() and auth_player_id == 1:
		var needs_p2_selection: bool = (
			GameManager.current_state == GameManager.State.SELECTION
			and GameManager.state.p2_locked_card == null
			and not server_received_inputs.has("2")
		)
		if needs_p2_selection:
			if is_player_2_human:
				await get_tree().create_timer(0.2).timeout
				if not is_inside_tree():
					return
				if GameManager.current_state != GameManager.State.SELECTION:
					return
				_prepare_human_turn(2)
			else:
				_run_bot_turn(2)


func _check_server_funnel() -> void:
	var inputs_ready: bool = false
	var match_state: MatchState = GameManager.state

	if GameManager.current_state == GameManager.State.SELECTION:
		var p1_ready: bool = server_received_inputs.has("1") or match_state.p1_locked_card != null
		var p2_ready: bool = server_received_inputs.has("2") or match_state.p2_locked_card != null
		if p1_ready and p2_ready:
			inputs_ready = true

	if inputs_ready:
		DebugLog.log("🚀 [SERVER FUNNEL] Ready! Blasting to clients...")
		if match_state.p1_locked_card != null and not server_received_inputs.has("1"):
			server_received_inputs["1"] = { "card": "__LOCKED__", "extra": {} }
		if match_state.p2_locked_card != null and not server_received_inputs.has("2"):
			server_received_inputs["2"] = { "card": "__LOCKED__", "extra": {} }

		var payload: Dictionary = server_received_inputs.duplicate()
		server_received_inputs.clear()
		if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
			client_execute_turn.rpc(payload)
		else:
			client_execute_turn(payload)


@rpc("authority", "call_local", "reliable")
func client_execute_turn(inputs: Dictionary) -> void:
	DebugLog.log(">>> NETWORK SYNC: Executing Turn Data Deterministically!")
	for p_id: int in [1, 2]:
		var str_id: String = str(p_id)
		if inputs.has(str_id):
			var data: Dictionary = inputs[str_id]
			var card_name: String = str(data.get("card", ""))
			var extra: Dictionary = data.get("extra", {})
			var action: ActionData = _get_action_to_submit(p_id, card_name)
			GameManager.player_select_action(p_id, action, extra)


func _get_action_to_submit(player_id: int, card_name: String) -> ActionData:
	if card_name == "SKIP FEINT" or card_name == "":
		return null

	var locked_card: ActionData = GameManager.state.p1_locked_card if player_id == 1 else GameManager.state.p2_locked_card
	if locked_card != null and GameManager.current_state == GameManager.State.SELECTION:
		if card_name == "__LOCKED__" or card_name == locked_card.display_name:
			return locked_card

	var character: CharacterData = p1_resource if player_id == 1 else p2_resource
	if card_name == "Struggle":
		var is_offence: bool = (GameManager.get_attacker() == player_id)
		var type: ActionData.Type = ActionData.Type.OFFENCE if is_offence else ActionData.Type.DEFENCE
		return GameManager.get_struggle_action(type)
	return _find_card_by_name(character, card_name)

#endregion

#region Bot Decision Making

func _run_bot_turn(player_id: int) -> void:
	_current_input_player = player_id
	var character: CharacterData = p1_resource if player_id == 1 else p2_resource

	var locked_card: ActionData = GameManager.state.p1_locked_card if player_id == 1 else GameManager.state.p2_locked_card
	if locked_card != null and GameManager.current_state == GameManager.State.SELECTION:
		DebugLog.log(">>> BOT P" + str(player_id) + " LOCKED INTO: " + locked_card.display_name)
		server_receive_input(player_id, "__LOCKED__", {})
		return

	var c: Dictionary = _get_player_constraints(player_id)
	var card: ActionData
	var extra_data: Dictionary = {}

	if TrialManager.is_trial_active and player_id == 2:
		card = TrialManager.get_bot_card_for_turn(character)
	elif RunManager.is_training_mode and player_id == 2 and str(RunManager.training_config.get("dummy_behavior", "ALWAYS_BLOCK")) != "NORMAL_AI":
		card = _pick_training_dummy_card(character, c)
	elif TutorialManager.is_tutorial_active and player_id == 2:
		var target_card_name: String = str(TutorialManager.get_current_data().get("bot_card", ""))
		card = _find_card_by_name(character, target_card_name)
		if card == null:
			printerr("TUTORIAL ERROR: Bot missing card " + target_card_name)
			card = GameManager.get_struggle_action(ActionData.Type.OFFENCE)
	else:
		var opponent: CharacterData = p2_resource if player_id == 1 else p1_resource
		var choice: Dictionary = BotDecisionMakerScript.choose_action(
			character,
			opponent,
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
		card = choice["card"] as ActionData
		extra_data = choice["extra"] as Dictionary

	if card == null:
		DebugLog.log(">>> BOT P" + str(player_id) + " SKIPS FEINT")
		server_receive_input(player_id, "SKIP FEINT", {})
		return

	DebugLog.log(">>> BOT P" + str(player_id) + " COMMITTED: " + card.display_name)
	server_receive_input(player_id, card.display_name, extra_data)


func _pick_training_dummy_card(character: CharacterData, constraints: Dictionary) -> ActionData:
	var beh: String = str(RunManager.training_config.get("dummy_behavior", "ALWAYS_BLOCK"))
	var forced_tab: Variant = constraints.get("filter")
	if forced_tab != null and (forced_tab as ActionData.Type) == ActionData.Type.OFFENCE:
		return GameManager.get_struggle_action(ActionData.Type.OFFENCE)
	var target_name: String = ""
	match beh:
		"ALWAYS_BLOCK": target_name = "Basic Block"
		"ALWAYS_PARRY": target_name = "Basic Parry"
		"ALWAYS_DODGE": target_name = "Basic Dodge"
		"STAND_STILL": return GameManager.get_struggle_action(ActionData.Type.DEFENCE)
	if target_name != "":
		var found: ActionData = _find_card_by_name(character, target_name)
		if found != null:
			return found
		var from_lib: ActionData = ClassFactory.find_action_resource(target_name)
		if from_lib != null:
			return from_lib
	return GameManager.get_struggle_action(ActionData.Type.DEFENCE)


func _apply_training_post_clash() -> void:
	var cfg: Dictionary = RunManager.training_config
	if bool(cfg.get("auto_refill_hp", true)):
		if p1_resource != null:
			p1_resource.current_hp = p1_resource.max_hp
		if p2_resource != null:
			p2_resource.current_hp = p2_resource.max_hp
	if bool(cfg.get("auto_refill_sp", true)):
		if p1_resource != null:
			p1_resource.current_sp = p1_resource.max_sp
		if p2_resource != null:
			p2_resource.current_sp = p2_resource.max_sp
	var pinned: int = int(cfg.get("pinned_momentum", -1))
	if pinned >= 0:
		GameManager.state.momentum = clampi(pinned, 0, GameManager.TOTAL_MOMENTUM_SLOTS)
		if pinned == 0:
			GameManager.state.current_combo_attacker = 0
		elif pinned <= GameManager.MOMENTUM_P1_MAX:
			GameManager.state.current_combo_attacker = 1
		else:
			GameManager.state.current_combo_attacker = 2
	if battle_ui != null:
		battle_ui.call("update_all_visuals", p1_resource, p2_resource, GameManager.state.momentum)

#endregion

#region Logging & Lookup Helpers

func _on_clash_resolved(winner_id: int, _p1_card: ActionData, _p2_card: ActionData, _results: Dictionary) -> void:
	DebugLog.log("\n>>> Clash Winner: P" + str(winner_id))
	_update_visuals()


func _on_log_updated(text: String) -> void:
	DebugLog.log("   > " + text)


func _print_status_report() -> void:
	var p1: CharacterData = p1_resource
	var p2: CharacterData = p2_resource
	var visual: String = "[ "
	for i: int in range(1, 5):
		visual += ("P1 " if GameManager.state.momentum == i else str(i) + " ")
	visual += "| "
	for i: int in range(5, 9):
		visual += ("P2 " if GameManager.state.momentum == i else str(i) + " ")
	visual += "]"
	DebugLog.log("\n[STATUS] P1: " + str(p1.current_hp) + "HP/" + str(p1.current_sp) + "SP  vs  P2: " + str(p2.current_hp) + "HP/" + str(p2.current_sp) + "SP")
	DebugLog.log("[MOMENTUM] " + visual)


func _find_card_by_name(character: CharacterData, card_name: String) -> ActionData:
	for card: ActionData in character.deck:
		if card.display_name == card_name:
			return card
	return null


func _get_button_for_card(card_name: String) -> Control:
	var grid: Node = battle_ui.get("button_grid") as Node
	if not grid:
		return null
	for btn: Node in grid.get_children():
		var action: ActionData = btn.get("my_action") as ActionData
		if action != null and action.display_name == card_name:
			return btn as Control
	return null

#endregion

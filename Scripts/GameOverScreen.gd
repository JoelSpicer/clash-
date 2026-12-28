extends Control

@onready var main_panel: Panel = $Panel
@onready var main_margin: MarginContainer = $Panel/MarginContainer
@onready var title_label: Label = $Panel/MarginContainer/VBoxContainer/TitleLabel
@onready var winner_label: Label = $Panel/MarginContainer/VBoxContainer/WinnerLabel
@onready var main_btn: Button = $Panel/MarginContainer/VBoxContainer/RematchButton
@onready var menu_btn: Button = $Panel/MarginContainer/VBoxContainer/MenuButton
@onready var view_btn: Button = $Panel/MarginContainer/VBoxContainer/ViewBtn

const MatchTelemetryScript = preload("res://Scripts/Meta/MatchTelemetry.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const CupBracketStoreScript = preload("res://Scripts/Meta/CupBracketStore.gd")
const BossRushStoreScript = preload("res://Scripts/Meta/BossRushStore.gd")
const SealedDraftStoreScript = preload("res://Scripts/Meta/SealedDraftStore.gd")

var winner_data: CharacterData = null
var _winner_sprite_preview: FighterSpritePreview = null
var match_log_text: String = ""
var _action_committed: bool = false
var _fitting_panel: bool = false

var log_popup: Panel = null
var log_label: RichTextLabel = null
var timeline_popup: Panel = null
var timeline_label: RichTextLabel = null
var summary_panel: PanelContainer = null
var summary_label: RichTextLabel = null


func _ready() -> void:
	if main_panel:
		main_panel.clip_contents = true
	if main_margin:
		main_margin.add_theme_constant_override("margin_left", 24)
		main_margin.add_theme_constant_override("margin_right", 24)
		main_margin.add_theme_constant_override("margin_top", 28)
		main_margin.add_theme_constant_override("margin_bottom", 22)
		if not main_margin.minimum_size_changed.is_connected(_fit_panel_to_content):
			main_margin.minimum_size_changed.connect(_fit_panel_to_content)

	if not main_btn.pressed.is_connected(_on_main_action):
		main_btn.pressed.connect(_on_main_action)

	if not menu_btn.pressed.is_connected(_on_menu_pressed):
		menu_btn.pressed.connect(_on_menu_pressed)

	if view_btn:
		view_btn.text = "VIEW LOG"
		if not view_btn.pressed.is_connected(_on_view_pressed):
			view_btn.pressed.connect(_on_view_pressed)
		var btn_parent: Node = view_btn.get_parent()
		if btn_parent and btn_parent.get_node_or_null("UtilityRow") == null:
			var util_row: HBoxContainer = HBoxContainer.new()
			util_row.name = "UtilityRow"
			util_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			util_row.add_theme_constant_override("separation", 8)
			var view_idx: int = view_btn.get_index()
			btn_parent.add_child(util_row)
			btn_parent.move_child(util_row, view_idx)
			view_btn.reparent(util_row)
			view_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

			var tape_btn: Button = Button.new()
			tape_btn.name = "FightTapeBtn"
			tape_btn.text = "FIGHT TAPE"
			tape_btn.custom_minimum_size = view_btn.custom_minimum_size
			tape_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tape_btn.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
			tape_btn.pressed.connect(_on_fight_tape_pressed)
			util_row.add_child(tape_btn)

			var tl_btn: Button = Button.new()
			tl_btn.name = "TimelineBtn"
			tl_btn.text = "KEY CLASHES"
			tl_btn.custom_minimum_size = view_btn.custom_minimum_size
			tl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tl_btn.pressed.connect(_on_timeline_pressed)
			util_row.add_child(tl_btn)

	_build_summary_panel()
	_build_log_window()
	_build_timeline_window()
	call_deferred("_fit_panel_to_content")


func _on_fight_tape_pressed() -> void:
	var tape: Dictionary = GameManager.last_completed_fight_tape
	if tape.is_empty():
		tape = FightTapeStore.get_latest_tape()
	if not tape.is_empty():
		AudioManager.play_sfx("ui_click")
		FightTapeViewer.open_in(self, tape, false)


func setup(data: CharacterData, log_text: String = "") -> void:
	_action_committed = false
	main_btn.disabled = false
	menu_btn.disabled = false
	menu_btn.visible = true

	winner_data = data
	match_log_text = log_text

	if log_text == "":
		DebugLog.log("GameOverScreen: WARNING - log_text is empty!")
		match_log_text = "[center]No log data recorded.[/center]"
	else:
		DebugLog.log("GameOverScreen: Log text received. Length: " + str(log_text.length()))

	if log_label:
		log_label.text = match_log_text

	winner_label.text = "Winner: " + (data.character_name if data != null else "Unknown")
	if _winner_sprite_preview != null and data != null:
		var is_p1_loser_view: bool = (RunManager.is_arcade_mode and RunManager.player_run_data != null and not _is_arcade_player_winner())
		_winner_sprite_preview.set_fighter(data, false, &"ko" if is_p1_loser_view else &"buff")
		_winner_sprite_preview.visible = true
	elif _winner_sprite_preview != null:
		_winner_sprite_preview.visible = false

	if RunManager.is_arcade_mode and RunManager.player_run_data != null:
		_setup_arcade_mode()
	elif RunManager.is_gauntlet_mode:
		var p1_won: bool = (winner_data == GameManager.p1_data)
		menu_btn.visible = false
		title_label.text = "BOUT CLEARED!" if p1_won else "GAUNTLET ENDED"
		title_label.modulate = Color.WHITE if p1_won else Color(0.75, 0.75, 0.75)
		main_btn.text = "ENTER PITSTOP" if p1_won else "VIEW STREAK"
	elif RunManager.is_daily_mode:
		var p1_won_d: bool = (winner_data == GameManager.p1_data)
		menu_btn.visible = false
		title_label.text = "DAILY BOUT CLEARED!" if p1_won_d else "DAILY ATTEMPT ENDED"
		title_label.modulate = Color.WHITE if p1_won_d else Color(0.75, 0.75, 0.75)
		main_btn.text = "CONTINUE LADDER" if p1_won_d else "BACK TO DAILY"
	elif RunManager.is_cup_mode:
		menu_btn.visible = false
		title_label.text = "CUP BOUT COMPLETE!"
		title_label.modulate = Color(1.0, 0.88, 0.40)
		main_btn.text = "RETURN TO BRACKET"
	elif RunManager.is_boss_rush_mode:
		var p1_won_br: bool = (winner_data == GameManager.p1_data)
		menu_btn.visible = false
		title_label.text = "BOSS DEFEATED!" if p1_won_br else "BOSS RUSH ENDED"
		title_label.modulate = Color(1.0, 0.85, 0.35) if p1_won_br else Color(1.0, 0.35, 0.35)
		main_btn.text = "NEXT BOSS PITSTOP" if p1_won_br else "BACK TO BOSS RUSH"
	elif RunManager.is_sealed_mode:
		var p1_won_sd: bool = (winner_data == GameManager.p1_data)
		menu_btn.visible = false
		title_label.text = "SEALED BOUT WON!" if p1_won_sd else "SEALED RUN ENDED"
		title_label.modulate = Color(0.55, 0.92, 1.0) if p1_won_sd else Color(1.0, 0.45, 0.45)
		main_btn.text = "RETURN TO SEALED DRAFT"
	elif RunManager.is_sparring_test:
		title_label.text = "SPARRING COMPLETE"
		title_label.modulate = Color(0.55, 0.92, 1.0)
		main_btn.text = "SPARRING REMATCH"
		menu_btn.text = "BACK TO BUILDER"
		menu_btn.visible = true
	else:
		_setup_quick_match_mode()
		if not multiplayer.has_multiplayer_peer() and winner_data == GameManager.p1_data and not GameManager.p1_is_cpu and not GameManager.p2_is_custom:
			RunManager.add_circuit_tokens(1)

	_populate_summary_panel()
	call_deferred("_fit_panel_to_content")
	if main_btn != null and main_btn.visible and not main_btn.disabled:
		main_btn.call_deferred("grab_focus")


func _fit_panel_to_content() -> void:
	if _fitting_panel or main_panel == null or main_margin == null:
		return
	_fitting_panel = true
	if summary_label != null:
		summary_label.fit_content = true
		summary_label.scroll_active = false
		summary_label.custom_minimum_size = Vector2(560.0, 0.0)
	var vp_h: float = get_viewport_rect().size.y
	var max_h: float = maxf(420.0, vp_h - 32.0) if vp_h > 0.0 else 616.0
	var min_sz: Vector2 = main_margin.get_combined_minimum_size()
	if min_sz.y > max_h and summary_panel != null and summary_panel.visible and summary_label != null:
		var overflow: float = min_sz.y - max_h
		var cur_sum_h: float = summary_label.get_combined_minimum_size().y
		summary_label.fit_content = false
		summary_label.scroll_active = true
		summary_label.custom_minimum_size = Vector2(560.0, maxf(80.0, cur_sum_h - overflow))
		min_sz = main_margin.get_combined_minimum_size()
	var target_w: float = clampf(maxf(620.0, min_sz.x + 8.0), 620.0, 760.0)
	var target_h: float = clampf(maxf(340.0, min_sz.y + 8.0), 340.0, max_h)
	main_panel.offset_left = -target_w * 0.5
	main_panel.offset_right = target_w * 0.5
	main_panel.offset_top = -target_h * 0.5
	main_panel.offset_bottom = target_h * 0.5
	_fitting_panel = false


func _build_summary_panel() -> void:
	var vbox: Node = winner_label.get_parent()
	if vbox == null:
		return
	summary_panel = PanelContainer.new()
	summary_panel.name = "SummaryPanel"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	style.border_color = Color(0.0, 0.76, 0.90, 0.72)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	summary_panel.add_theme_stylebox_override("panel", style)

	summary_label = RichTextLabel.new()
	summary_label.bbcode_enabled = true
	summary_label.fit_content = true
	summary_label.scroll_active = false
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.custom_minimum_size = Vector2(560.0, 0.0)
	summary_label.add_theme_font_size_override("normal_font_size", 13)
	summary_label.minimum_size_changed.connect(_fit_panel_to_content)
	summary_panel.add_child(summary_label)

	vbox.add_child(summary_panel)
	vbox.move_child(summary_panel, winner_label.get_index() + 1)

	_winner_sprite_preview = FighterSpritePreviewScript.new()
	_winner_sprite_preview.name = "WinnerSpritePreview"
	_winner_sprite_preview.custom_minimum_size = Vector2(104, 108)
	_winner_sprite_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_winner_sprite_preview.visible = false
	vbox.add_child(_winner_sprite_preview)
	vbox.move_child(_winner_sprite_preview, winner_label.get_index() + 1)


func _populate_summary_panel() -> void:
	if summary_panel == null or summary_label == null:
		return
	var is_circuit_loss: bool = (RunManager.is_arcade_mode and RunManager.player_run_data != null and not _is_arcade_player_winner())
	var stats: Dictionary = RunManager.last_run_summary if (is_circuit_loss and not RunManager.last_run_summary.is_empty()) else RunManager.last_match_summary
	if stats.is_empty():
		summary_panel.visible = false
		return

	var txt: String = MatchTelemetryScript.format_summary_bbcode(stats, is_circuit_loss)
	if not is_circuit_loss:
		var tl: Array = stats.get("timeline", []) as Array
		var key_i: int = int(stats.get("key_clash_index", -1))
		if key_i >= 0 and key_i < tl.size():
			var ke: Dictionary = tl[key_i] as Dictionary
			var evs: Array = ke.get("events", []) as Array
			var ev_tag: String = (" [%s]" % ", ".join(evs)) if not evs.is_empty() else ""
			txt += "\n[color=#ffd966]★ Key Clash #%d:[/color] %s vs %s%s" % [
				int(ke.get("clash", key_i + 1)), str(ke.get("p1_card", "?")), str(ke.get("p2_card", "?")), ev_tag
			]
		if not GameManager.last_completed_fight_tape.is_empty():
			var decided_line: String = _build_deciding_factor_line(GameManager.last_completed_fight_tape)
			if decided_line != "":
				txt += "\n" + decided_line
	if timeline_label != null:
		timeline_label.text = MatchTelemetryScript.format_timeline_bbcode(RunManager.last_match_summary)
	if is_circuit_loss:
		var sponsor_str: String = RunManager.active_sponsor.item_name if RunManager.active_sponsor != null else "Independent"
		txt += "\n[color=#aaaaaa]League %d · Node %d / %d · Sponsor: %s[/color]" % [
			RunManager.leagues_completed + 1,
			RunManager.current_map_index + 1,
			maxi(1, RunManager.tournament_map.size()),
			sponsor_str,
		]
	if not RunManager.last_unlocked_achievements.is_empty():
		var names: Array[String] = []
		for a: Dictionary in RunManager.last_unlocked_achievements:
			names.append(str(a.get("name", "")))
		txt += "\n[color=#ffd966]★ Unlocked: " + ", ".join(names) + "[/color]"

	summary_label.text = "[center]" + txt + "[/center]"
	summary_panel.visible = true
	if DisplayServer.get_name() != "headless":
		summary_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(summary_panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_deciding_factor_line(tape: Dictionary) -> String:
	var cb: Dictionary = FightTapeStore.compute_compubox_stats(tape)
	var wid: int = int(tape.get("winner_id", 0))
	if wid != 1 and wid != 2:
		return "[color=#facc15][b]WHAT DECIDED THIS FIGHT:[/b][/color] Damage %d vs %d · Ring Control %d%% vs %d%%" % [
			int(cb["p1_damage"]), int(cb["p2_damage"]),
			int(cb["p1_ring_control_pct"]), int(cb["p2_ring_control_pct"]),
		]
	var w_prefix: String = "p1_" if wid == 1 else "p2_"
	var l_prefix: String = "p2_" if wid == 1 else "p1_"
	var w_name: String = str(tape.get(w_prefix + "name", "P1" if wid == 1 else "P2"))
	var edges: Array[Dictionary] = [
		{ "diff": int(cb[w_prefix + "wall_crushes"]) - int(cb[l_prefix + "wall_crushes"]), "scale": 3.0, "text": "Wall Crushes (%d-%d)" % [int(cb[w_prefix + "wall_crushes"]), int(cb[l_prefix + "wall_crushes"])] },
		{ "diff": int(cb[w_prefix + "guard_breaks"]) - int(cb[l_prefix + "guard_breaks"]), "scale": 2.5, "text": "Guard Breaks (%d-%d)" % [int(cb[w_prefix + "guard_breaks"]), int(cb[l_prefix + "guard_breaks"])] },
		{ "diff": int(cb[w_prefix + "counters"]) - int(cb[l_prefix + "counters"]), "scale": 2.0, "text": "Counters (%d-%d)" % [int(cb[w_prefix + "counters"]), int(cb[l_prefix + "counters"])] },
		{ "diff": int(cb[w_prefix + "sig_strikes"]) - int(cb[l_prefix + "sig_strikes"]), "scale": 1.5, "text": "Clean Hits (%d-%d)" % [int(cb[w_prefix + "sig_strikes"]), int(cb[l_prefix + "sig_strikes"])] },
		{ "diff": int(cb[w_prefix + "best_run"]) - int(cb[l_prefix + "best_run"]), "scale": 1.4, "text": "Unanswered Run (%d vs %d)" % [int(cb[w_prefix + "best_run"]), int(cb[l_prefix + "best_run"])] },
		{ "diff": int(cb[w_prefix + "ring_control_pct"]) - int(cb[l_prefix + "ring_control_pct"]), "scale": 0.15, "text": "Ring Control (%d%% vs %d%%)" % [int(cb[w_prefix + "ring_control_pct"]), int(cb[l_prefix + "ring_control_pct"])] },
	]
	var best_text: String = "Damage (%d-%d)" % [int(cb[w_prefix + "damage"]), int(cb[l_prefix + "damage"])]
	var best_score: float = 0.0
	for e: Dictionary in edges:
		var s: float = float(int(e["diff"])) * float(e["scale"])
		if s > best_score:
			best_score = s
			best_text = str(e["text"])
	var d_count: int = int(cb.get("total_discharges", 0))
	var a_count: int = int(cb.get("total_ambushes", 0))
	var extra_tag: String = ""
	if d_count > 0:
		extra_tag += " · %d Discharge%s" % [d_count, "s" if d_count != 1 else ""]
	if a_count > 0:
		extra_tag += " · %d Ambush%s" % [a_count, "es" if a_count != 1 else ""]
	return "[color=#facc15][b]WHAT DECIDED THIS FIGHT:[/b][/color] %s's %s · Damage %d vs %d%s" % [
		w_name, best_text, int(cb["p1_damage"]), int(cb["p2_damage"]), extra_tag
	]


func _setup_quick_match_mode() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		if NetworkManager.bo3_enabled:
			var w_id: int = 1 if winner_data == GameManager.p1_data else 2
			var p1_s: int = int(NetworkManager.bo3_scores.get(1, 0)) + (1 if w_id == 1 else 0)
			var p2_s: int = int(NetworkManager.bo3_scores.get(2, 0)) + (1 if w_id == 2 else 0)
			var set_done: bool = (p1_s >= 2 or p2_s >= 2)
			title_label.text = ("★ SET WINNER! (%d–%d) ★" % [p1_s, p2_s]) if set_done else ("BO3 SET: %d – %d" % [p1_s, p2_s])
			main_btn.text = "NEW BO3 SET" if set_done else "NEXT GAME (BO3)"
		else:
			main_btn.text = "ONLINE REMATCH"
		menu_btn.text = "RETURN TO LOBBY"
	else:
		main_btn.text = "REMATCH"
		menu_btn.text = "MAIN MENU"


func _is_arcade_player_winner() -> bool:
	if winner_data == null or RunManager.player_run_data == null:
		return false
	if winner_data == GameManager.p1_data:
		return true
	return winner_data.character_name == RunManager.player_run_data.character_name


func _setup_arcade_mode() -> void:
	var player_won: bool = _is_arcade_player_winner()
	menu_btn.visible = false
	if player_won:
		title_label.text = "VICTORY!"
		title_label.modulate = Color.GREEN
		main_btn.text = "CONTINUE"
	else:
		title_label.text = "RUN ENDED"
		title_label.modulate = Color.RED
		main_btn.text = "FINISH RUN"


func _on_main_action() -> void:
	if _action_committed:
		return
	_action_committed = true
	main_btn.disabled = true
	menu_btn.disabled = true
	AudioManager.play_sfx("ui_confirm")

	if RunManager.is_arcade_mode and RunManager.player_run_data != null:
		var player_won: bool = _is_arcade_player_winner()

		if player_won:
			RunManager.handle_win()
		else:
			var sp_n: String = RunManager.active_sponsor.item_name if RunManager.active_sponsor != null else ""
			CircuitHistoryStore.record_run(RunManager.player_run_data, RunManager.leagues_completed, false, RunManager.current_run_name, sp_n)
			RunManager.handle_loss()
			get_tree().paused = false
			SceneLoader.change_scene("res://Scenes/MainMenu.tscn")
	elif RunManager.is_gauntlet_mode:
		var p1_won: bool = (winner_data == GameManager.p1_data)
		var gstore: Dictionary = RunManager.gauntlet_state
		if gstore.is_empty():
			gstore = GauntletStore.load_store()
		if p1_won:
			var rem_hp: int = GameManager.p1_data.current_hp if GameManager.p1_data != null else 1
			GauntletStore.record_bout_victory(gstore, rem_hp)
			RunManager.add_circuit_tokens(5)
		else:
			GauntletStore.record_run_defeat(gstore)
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 3
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	elif RunManager.is_daily_mode:
		var p1_won_d: bool = (winner_data == GameManager.p1_data)
		var dstore: Dictionary = RunManager.daily_state
		if dstore.is_empty():
			dstore = DailyChallengeStore.load_store()
		if p1_won_d:
			var res: Dictionary = DailyChallengeStore.record_bout_win(dstore)
			RunManager.add_circuit_tokens(1)
			if bool(res.get("first_clear_today", false)):
				RunManager.add_circuit_tokens(DailyChallengeStore.FIRST_CLEAR_TOKENS)
				CardCollectionStore.grant_free_packs(1)
		else:
			DailyChallengeStore.record_attempt_loss(dstore)
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 4
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	elif RunManager.is_cup_mode:
		var bracket: Dictionary = CupBracketStoreScript.load_bracket()
		var am: Dictionary = bracket.get("active_match", {}) as Dictionary
		if not bracket.is_empty() and not am.is_empty():
			var r_i: int = int(am.get("round", 0))
			var m_i: int = int(am.get("match", 0))
			var rounds: Array = bracket.get("rounds", []) as Array
			if r_i >= 0 and r_i < rounds.size():
				var matches: Array = rounds[r_i] as Array
				if m_i >= 0 and m_i < matches.size():
					var md: Dictionary = matches[m_i] as Dictionary
					var p1_won_cup: bool = (winner_data == GameManager.p1_data)
					if p1_won_cup and not GameManager.p1_is_cpu:
						RunManager.add_circuit_tokens(1)
					var w_idx: int = int(md["p1_idx"]) if p1_won_cup else int(md["p2_idx"])
					CupBracketStoreScript.record_match_winner(bracket, r_i, m_i, w_idx)
					CupBracketStoreScript.save_bracket(bracket)
					if bool(bracket.get("ended", false)) and int(bracket.get("champion_idx", -1)) == 0:
						CardCollectionStore.grant_free_packs(1)
		GameManager.p1_is_cpu = false
		GameManager.p2_is_custom = false
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 10
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	elif RunManager.is_boss_rush_mode:
		var br_store: Dictionary = BossRushStoreScript.load_store()
		var p1_won_br: bool = (winner_data == GameManager.p1_data)
		if p1_won_br:
			var rem_hp: int = GameManager.p1_data.current_hp if GameManager.p1_data != null else 1
			var m_hp: int = GameManager.p1_data.max_hp if GameManager.p1_data != null else 6
			BossRushStoreScript.record_boss_win(br_store, rem_hp, m_hp)
			RunManager.add_circuit_tokens(2)
		else:
			BossRushStoreScript.record_boss_loss(br_store)
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 11
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	elif RunManager.is_sealed_mode:
		var sd_draft: Dictionary = SealedDraftStoreScript.load_draft()
		var p1_won_sd: bool = (winner_data == GameManager.p1_data)
		if p1_won_sd and not GameManager.p1_is_cpu:
			RunManager.add_circuit_tokens(1)
		SealedDraftStoreScript.record_bout_result(sd_draft, p1_won_sd)
		if bool(sd_draft.get("won_run", false)):
			CardCollectionStore.grant_free_packs(1)
		GameManager.p1_is_cpu = false
		GameManager.p2_is_custom = false
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 13
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	else:
		if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
			var w_id: int = 1 if winner_data == GameManager.p1_data else 2
			main_btn.text = "WAITING FOR OPPONENT..."
			menu_btn.disabled = false
			NetworkManager.request_online_rematch.rpc_id(1, w_id)
		else:
			AudioManager.reset_audio_state()
			AudioManager.play_location_music(GameManager.current_environment_name)
			get_tree().paused = false
			SceneLoader.change_scene("res://Scenes/CombatArena.tscn")


func _on_menu_pressed() -> void:
	if _action_committed:
		return
	_action_committed = true
	main_btn.disabled = true
	menu_btn.disabled = true
	AudioManager.play_sfx("ui_back")
	AudioManager.reset_audio_state()

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		NetworkManager.request_server_reset.rpc_id(1)
	elif RunManager.is_sparring_test:
		RunManager.is_sparring_test = false
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CustomFighterBuilder.tscn")
	else:
		RunManager.clear_active_run_state()
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/MainMenu.tscn")


func _on_view_pressed() -> void:
	if timeline_popup != null:
		timeline_popup.visible = false
	log_popup.visible = not log_popup.visible


func _on_timeline_pressed() -> void:
	if log_popup != null:
		log_popup.visible = false
	if timeline_popup != null:
		timeline_popup.visible = not timeline_popup.visible


func _build_timeline_window() -> void:
	timeline_popup = Panel.new()
	timeline_popup.name = "TimelinePopup"
	timeline_popup.visible = false
	timeline_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	timeline_popup.set_anchors_preset(Control.PRESET_CENTER)
	timeline_popup.offset_left = -330.0
	timeline_popup.offset_top = -210.0
	timeline_popup.offset_right = 330.0
	timeline_popup.offset_bottom = 210.0

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.97)
	style.set_border_width_all(2)
	style.border_color = Color(1.0, 0.85, 0.35, 0.95)
	style.set_corner_radius_all(8)
	timeline_popup.add_theme_stylebox_override("panel", style)
	add_child(timeline_popup)

	var hdr: Label = Label.new()
	hdr.text = "CLASH-BY-CLASH TIMELINE"
	hdr.position = Vector2(20, 12)
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	timeline_popup.add_child(hdr)

	var close_btn: Button = Button.new()
	close_btn.text = "X"
	close_btn.position = Vector2(616, 10)
	close_btn.size = Vector2(32, 30)
	close_btn.pressed.connect(_on_timeline_pressed)
	timeline_popup.add_child(close_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.position = Vector2(20, 48)
	scroll.size = Vector2(620, 270)
	timeline_popup.add_child(scroll)

	timeline_label = RichTextLabel.new()
	timeline_label.bbcode_enabled = true
	timeline_label.meta_underlined = false
	timeline_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	timeline_label.fit_content = true
	timeline_label.add_theme_font_size_override("normal_font_size", 13)
	timeline_label.text = "No timeline recorded."
	scroll.add_child(timeline_label)

	var explain_box: PanelContainer = PanelContainer.new()
	explain_box.position = Vector2(20, 326)
	explain_box.size = Vector2(620, 78)
	var est: StyleBoxFlat = StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.07, 0.11, 0.96)
	est.border_color = Color(0.45, 0.78, 1.0, 0.85)
	est.set_border_width_all(1)
	est.set_corner_radius_all(5)
	est.content_margin_left = 10
	est.content_margin_right = 10
	est.content_margin_top = 6
	est.content_margin_bottom = 6
	explain_box.add_theme_stylebox_override("panel", est)
	timeline_popup.add_child(explain_box)

	var explain_lbl: RichTextLabel = RichTextLabel.new()
	explain_lbl.bbcode_enabled = true
	explain_lbl.fit_content = true
	explain_lbl.scroll_active = false
	explain_lbl.add_theme_font_size_override("normal_font_size", 12)
	explain_lbl.text = "[color=#8899aa]Click any clash row above to inspect the exact resolution rule.[/color]"
	explain_box.add_child(explain_lbl)

	timeline_label.meta_clicked.connect(func(meta: Variant) -> void:
		var idx: int = int(str(meta))
		var tl: Array = RunManager.last_match_summary.get("timeline", []) as Array
		if idx >= 0 and idx < tl.size():
			explain_lbl.text = MatchTelemetryScript.explain_clash_rule(tl[idx] as Dictionary)
	)


func _build_log_window() -> void:
	log_popup = Panel.new()
	log_popup.visible = false
	log_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	log_popup.set_anchors_preset(Control.PRESET_CENTER)
	log_popup.offset_left = -300.0
	log_popup.offset_top = -200.0
	log_popup.offset_right = 300.0
	log_popup.offset_bottom = 200.0

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color.WHITE
	style.set_corner_radius_all(8)
	log_popup.add_theme_stylebox_override("panel", style)

	add_child(log_popup)

	var close_btn: Button = Button.new()
	close_btn.text = "X"
	close_btn.position = Vector2(560, 10)
	close_btn.size = Vector2(30, 30)
	close_btn.pressed.connect(_on_view_pressed)
	log_popup.add_child(close_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.position = Vector2(20, 50)
	scroll.size = Vector2(560, 330)
	log_popup.add_child(scroll)

	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.fit_content = true
	log_label.text = "Loading log..."

	scroll.add_child(log_label)

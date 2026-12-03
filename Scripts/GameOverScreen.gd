extends Control

@onready var main_panel: Panel = $Panel
@onready var main_margin: MarginContainer = $Panel/MarginContainer
@onready var title_label: Label = $Panel/MarginContainer/VBoxContainer/TitleLabel
@onready var winner_label: Label = $Panel/MarginContainer/VBoxContainer/WinnerLabel
@onready var main_btn: Button = $Panel/MarginContainer/VBoxContainer/RematchButton
@onready var menu_btn: Button = $Panel/MarginContainer/VBoxContainer/MenuButton
@onready var view_btn: Button = $Panel/MarginContainer/VBoxContainer/ViewBtn

const MatchTelemetryScript = preload("res://Scripts/Meta/MatchTelemetry.gd")

var winner_data: CharacterData = null
var match_log_text: String = ""
var _action_committed: bool = false

var log_popup: Panel = null
var log_label: RichTextLabel = null
var summary_panel: PanelContainer = null
var summary_label: RichTextLabel = null


func _ready() -> void:
	if main_panel:
		main_panel.clip_contents = true
	if main_margin:
		main_margin.add_theme_constant_override("margin_left", 18)
		main_margin.add_theme_constant_override("margin_right", 18)
		main_margin.add_theme_constant_override("margin_top", 16)
		main_margin.add_theme_constant_override("margin_bottom", 16)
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
			tape_btn.pressed.connect(_on_fight_tape_pressed)
			util_row.add_child(tape_btn)

	_build_summary_panel()
	_build_log_window()
	call_deferred("_fit_panel_to_content")


func _on_fight_tape_pressed() -> void:
	var tape: Dictionary = GameManager.last_completed_fight_tape
	if tape.is_empty():
		tape = FightTapeStore.get_latest_tape()
	if not tape.is_empty():
		AudioManager.play_sfx("ui_click")
		FightTapeViewer.open_in(self, tape)


func setup(data: CharacterData, log_text: String = "") -> void:
	_action_committed = false
	main_btn.disabled = false
	menu_btn.disabled = false
	menu_btn.visible = true

	winner_data = data
	match_log_text = log_text

	if log_text == "":
		print("GameOverScreen: WARNING - log_text is empty!")
		match_log_text = "[center]No log data recorded.[/center]"
	else:
		print("GameOverScreen: Log text received. Length: " + str(log_text.length()))

	if log_label:
		log_label.text = match_log_text

	winner_label.text = "Winner: " + (data.character_name if data != null else "Unknown")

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
	else:
		_setup_quick_match_mode()

	_populate_summary_panel()
	call_deferred("_fit_panel_to_content")


func _fit_panel_to_content() -> void:
	if main_panel == null or main_margin == null:
		return
	var min_sz: Vector2 = main_margin.get_combined_minimum_size()
	var target_w: float = clampf(maxf(540.0, min_sz.x + 16.0), 540.0, 760.0)
	var target_h: float = clampf(maxf(320.0, min_sz.y + 16.0), 320.0, 590.0)
	main_panel.offset_left = -target_w * 0.5
	main_panel.offset_right = target_w * 0.5
	main_panel.offset_top = -target_h * 0.5
	main_panel.offset_bottom = target_h * 0.5


func _build_summary_panel() -> void:
	var vbox: Node = winner_label.get_parent()
	if vbox == null:
		return
	summary_panel = PanelContainer.new()
	summary_panel.name = "SummaryPanel"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.067, 0.067, 0.067, 0.96)
	style.border_color = Color(0.267, 0.267, 0.267, 1.0)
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
	summary_label.add_theme_font_size_override("normal_font_size", 13)
	summary_panel.add_child(summary_label)

	vbox.add_child(summary_panel)
	vbox.move_child(summary_panel, winner_label.get_index() + 1)


func _populate_summary_panel() -> void:
	if summary_panel == null or summary_label == null:
		return
	var is_circuit_loss: bool = (RunManager.is_arcade_mode and RunManager.player_run_data != null and not _is_arcade_player_winner())
	var stats: Dictionary = RunManager.last_run_summary if (is_circuit_loss and not RunManager.last_run_summary.is_empty()) else RunManager.last_match_summary
	if stats.is_empty():
		summary_panel.visible = false
		return

	var txt: String = MatchTelemetryScript.format_summary_bbcode(stats, is_circuit_loss)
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


func _setup_quick_match_mode() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		main_btn.text = "RETURN TO LOBBY"
		menu_btn.text = "MAIN MENU"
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
			if bool(res.get("first_clear_today", false)):
				RunManager.add_circuit_tokens(DailyChallengeStore.FIRST_CLEAR_TOKENS)
		else:
			DailyChallengeStore.record_attempt_loss(dstore)
		RunManager.clear_active_run_state()
		RunManager.return_to_carousel_slide = 4
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	else:
		if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
			NetworkManager.rpc_id(1, "request_server_reset")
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
		NetworkManager.cancel_connection()
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/MainMenu.tscn")
	else:
		RunManager.clear_active_run_state()
		get_tree().paused = false
		SceneLoader.change_scene("res://Scenes/MainMenu.tscn")


func _on_view_pressed() -> void:
	log_popup.visible = not log_popup.visible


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

extends Control

@onready var card_grid: GridContainer = $ScrollContainer/CardGrid
@onready var count_label: Label = $CountLabel
@onready var fight_btn: Button = $FightBtn

const CARD_DISPLAY_SCENE: PackedScene = preload("res://Scenes/CardDisplay.tscn")
const OVERLAY_SCENE: PackedScene = preload("res://Scenes/RunStatusOverlay.tscn")
const DeckStatsBarScript = preload("res://Scripts/UI/DeckStatsBar.gd")

var _active_filter: String = "ALL"
var _filter_buttons: Dictionary = {}
var _summary_label: Label = null
var _deck_stats_bar: DeckStatsBar = null


func _ready() -> void:
	AudioManager.play_music("menu_theme")
	var bg: ColorRect = get_node_or_null("Background") as ColorRect
	if bg != null:
		bg.color = Color(UITheme.get_color("bg"), 1.0)
	var title_lbl: Label = get_node_or_null("Title") as Label
	if title_lbl != null:
		UITheme.apply_display_font(title_lbl, 24)
		title_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		title_lbl.offset_top = 8.0
		title_lbl.offset_bottom = 38.0
	var overlay: Node = OVERLAY_SCENE.instantiate()
	add_child(overlay)

	if count_label != null:
		count_label.anchor_left = 1.0
		count_label.anchor_right = 1.0
		count_label.anchor_top = 1.0
		count_label.anchor_bottom = 1.0
		count_label.offset_left = -280.0
		count_label.offset_right = -136.0
		count_label.offset_top = -38.0
		count_label.offset_bottom = -12.0
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UITheme.apply_display_font(count_label, 14)

	fight_btn.pressed.connect(_on_fight_pressed)
	fight_btn.text = "CONTINUE"
	UITheme.apply_primary_cta(fight_btn, UITheme.accent(), 15)
	_build_filter_bar()
	_refresh_grid()


func _build_filter_bar() -> void:
	var scroll: ScrollContainer = get_node_or_null("ScrollContainer") as ScrollContainer
	if scroll != null:
		scroll.offset_top = 104.0
		scroll.offset_bottom = -48.0
		scroll.offset_left = 24.0
		scroll.offset_right = -24.0
	if card_grid != null:
		card_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_grid.add_theme_constant_override("h_separation", 14)
		card_grid.add_theme_constant_override("v_separation", 10)

	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "DeckFilterBar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_top = 42.0
	bar.offset_bottom = 70.0
	add_child(bar)

	for f_key: String in ["ALL", "EQUIPPED", "OFFENCE", "DEFENCE"]:
		var btn: Button = Button.new()
		btn.text = f_key
		btn.custom_minimum_size = Vector2(96, 26)
		UITheme.apply_sf6_tab(btn, f_key == _active_filter, UITheme.accent(), 12)
		var cap: String = f_key
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_active_filter = cap
			_refresh_grid()
		)
		bar.add_child(btn)
		_filter_buttons[f_key] = btn

	var smart_btn: Button = Button.new()
	smart_btn.name = "SmartHandBtn"
	smart_btn.text = "CREATE SMART HAND"
	smart_btn.custom_minimum_size = Vector2(154, 26)
	UITheme.apply_sf6_button(smart_btn, UITheme.get_color("border_subtle"), 11, 8, 2)
	smart_btn.pressed.connect(_on_smart_hand_pressed)
	bar.add_child(smart_btn)

	_summary_label = Label.new()
	_summary_label.name = "DeckSummaryLabel"
	_summary_label.add_theme_font_size_override("font_size", 13)
	_summary_label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	bar.add_child(_summary_label)

	_deck_stats_bar = DeckStatsBarScript.new()
	_deck_stats_bar.anchor_left = 0.08
	_deck_stats_bar.anchor_right = 0.92
	_deck_stats_bar.anchor_top = 0.0
	_deck_stats_bar.anchor_bottom = 0.0
	_deck_stats_bar.offset_top = 74.0
	_deck_stats_bar.offset_bottom = 100.0
	add_child(_deck_stats_bar)


func _on_smart_hand_pressed() -> void:
	var player: CharacterData = RunManager.player_run_data
	if player == null or player.unlocked_actions.is_empty():
		AudioManager.play_sfx("error")
		return
	player.deck = ClassFactory.build_smart_hand(player.unlocked_actions)
	AudioManager.play_sfx("ui_confirm")
	_refresh_grid()


func _refresh_grid() -> void:
	for c: Node in card_grid.get_children():
		c.queue_free()

	for k: String in _filter_buttons.keys():
		var fb: Button = _filter_buttons[k] as Button
		if fb != null:
			fb.text = k
			UITheme.apply_sf6_tab(fb, k == _active_filter, UITheme.accent(), 12)

	if RunManager.player_run_data == null:
		return
	var deck: Array[ActionData] = RunManager.player_run_data.deck
	var unlocked: Array[ActionData] = RunManager.player_run_data.unlocked_actions

	count_label.text = "HAND: " + str(deck.size()) + " / " + str(ClassFactory.HAND_LIMIT)
	count_label.modulate = Color(0.7, 1.0, 0.7) if deck.size() == ClassFactory.HAND_LIMIT else Color.WHITE
	_update_deck_summary(deck)
	_update_deck_warnings(deck)
	if _deck_stats_bar != null:
		_deck_stats_bar.update_from_cards(deck)

	for action: ActionData in unlocked:
		if action == null:
			continue
		var is_equipped: bool = RunManager.player_run_data.has_card_in_deck(action.display_name)
		if _active_filter == "EQUIPPED" and not is_equipped:
			continue
		if _active_filter == "OFFENCE" and action.type != ActionData.Type.OFFENCE:
			continue
		if _active_filter == "DEFENCE" and action.type != ActionData.Type.DEFENCE:
			continue

		var wrapper: Control = Control.new()
		wrapper.custom_minimum_size = Vector2(174, 224)
		wrapper.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var disp: Control = CARD_DISPLAY_SCENE.instantiate() as Control
		wrapper.add_child(disp)
		disp.call("set_card_data", action)
		disp.scale = Vector2(0.70, 0.70)
		disp.position = Vector2(10, 6)
		disp.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if is_equipped:
			disp.modulate = Color(1, 1, 1, 1)
			_add_equipped_badge(wrapper)
		else:
			disp.modulate = Color(0.55, 0.55, 0.55, 0.85)

		var cap_disp: Control = disp
		wrapper.mouse_entered.connect(func() -> void:
			if is_instance_valid(cap_disp):
				cap_disp.scale = Vector2(0.74, 0.74)
		)
		wrapper.mouse_exited.connect(func() -> void:
			if is_instance_valid(cap_disp):
				cap_disp.scale = Vector2(0.70, 0.70)
		)
		wrapper.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_toggle_card(action)
		)

		card_grid.add_child(wrapper)


func _update_deck_summary(deck: Array[ActionData]) -> void:
	if _summary_label == null:
		return
	var off_cnt: int = 0
	var def_cnt: int = 0
	var opener_cnt: int = 0
	for card: ActionData in deck:
		if card == null:
			continue
		if card.type == ActionData.Type.OFFENCE:
			off_cnt += 1
			if card.is_opener:
				opener_cnt += 1
		else:
			def_cnt += 1
	_summary_label.text = "   OFF: %d  ·  DEF: %d  ·  OPENERS: %d" % [off_cnt, def_cnt, opener_cnt]


func _toggle_card(action: ActionData) -> void:
	var player: CharacterData = RunManager.player_run_data
	if player == null:
		return

	if player.has_card_in_deck(action.display_name):
		player.remove_card_from_deck(action.display_name)
		AudioManager.play_sfx("ui_back")
	else:
		if player.deck.size() < ClassFactory.HAND_LIMIT:
			player.deck.append(action)
			AudioManager.play_sfx("ui_click")
		else:
			AudioManager.play_sfx("error")

	_refresh_grid()


func _add_equipped_badge(parent: Control) -> void:
	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.06, 0.075, 0.11, 0.96), UITheme.accent(), 2, 0, 6, 2))
	pill.position = Vector2(46, 0)
	pill.z_index = 5
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl: Label = Label.new()
	lbl.text = "IN HAND"
	UITheme.apply_display_font(lbl, 10)
	lbl.add_theme_color_override("font_color", UITheme.accent())
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	parent.add_child(pill)


func _on_fight_pressed() -> void:
	if RunManager.player_run_data == null or RunManager.player_run_data.deck.size() < 1:
		return
	fight_btn.disabled = true
	AudioManager.play_sfx("ui_confirm")
	RunManager.exit_deck_editor()


func _update_deck_warnings(deck: Array[ActionData]) -> void:
	var warn_lbl: Label = get_node_or_null("DeckWarningLabel") as Label
	if warn_lbl == null:
		warn_lbl = Label.new()
		warn_lbl.name = "DeckWarningLabel"
		warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn_lbl.add_theme_font_size_override("font_size", 15)
		warn_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.3))
		warn_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		warn_lbl.add_theme_constant_override("outline_size", 2)
		warn_lbl.anchor_left = 0.18
		warn_lbl.anchor_right = 0.82
		warn_lbl.anchor_top = 0.0
		warn_lbl.anchor_bottom = 0.0
		warn_lbl.offset_top = 82.0
		warn_lbl.offset_bottom = 112.0
		add_child(warn_lbl)

	var warnings: Array[String] = []
	var has_opener: bool = false
	var has_defence: bool = false
	var max_opening: int = 0
	for card: ActionData in deck:
		if card == null:
			continue
		if card.type == ActionData.Type.OFFENCE and card.is_opener:
			has_opener = true
		if card.type == ActionData.Type.DEFENCE:
			has_defence = true
		if card.create_opening > max_opening:
			max_opening = card.create_opening

	if not deck.is_empty():
		if not has_opener:
			warnings.append("No Opener card in hand (hard to start combos)")
		if not has_defence:
			warnings.append("No Defence cards in hand")
		for card: ActionData in deck:
			if card and card.counter_value > 0 and max_opening < card.counter_value:
				warnings.append("%s needs Create Opening %d" % [card.display_name, card.counter_value])

	warn_lbl.visible = not warnings.is_empty()
	warn_lbl.text = "⚠ " + "  |  ".join(warnings) if not warnings.is_empty() else ""

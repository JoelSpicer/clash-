extends Node
class_name BattleHandController

const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")

signal card_selected(action_card: ActionData, extra_data: Dictionary)
signal card_hovered(card: ActionData, effective_cost: int)
signal card_right_clicked(card: ActionData, effective_cost: int)
signal card_exited()

var host_layer: CanvasLayer
var button_grid: GridContainer
var btn_offence: Button
var btn_defence: Button
var card_button_scene: PackedScene

var rage_toggle: CheckButton
var tech_dropdown: OptionButton

var current_deck: Array[ActionData] = []
var current_tab: ActionData.Type = ActionData.Type.OFFENCE
var skip_action: ActionData

var active_character: CharacterData = null
var active_player_id: int = 1
var current_sp_limit: int = 0
var current_hp_limit: int = 0
var my_opportunity_val: int = 0
var my_opening_value: int = 0
var turn_cost_limit: int = 99
var opener_restriction: bool = false
var super_allowed: bool = false
var feint_mode: bool = false
var base_feint_cost: int = 0
var is_locked: bool = false


func setup(
	p_host_layer: CanvasLayer,
	p_button_grid: GridContainer,
	p_btn_offence: Button,
	p_btn_defence: Button,
	p_card_button_scene: PackedScene
) -> void:
	host_layer = p_host_layer
	button_grid = p_button_grid
	btn_offence = p_btn_offence
	btn_defence = p_btn_defence
	card_button_scene = p_card_button_scene

	btn_offence.pressed.connect(func() -> void: switch_tab(ActionData.Type.OFFENCE))
	btn_defence.pressed.connect(func() -> void: switch_tab(ActionData.Type.DEFENCE))
	btn_offence.tooltip_text = "Switch to Offence Actions [Q]"
	btn_defence.tooltip_text = "Switch to Defence Actions [E]"

	skip_action = ActionData.new()
	skip_action.display_name = "SKIP FEINT"
	skip_action.description = "Stop combining and use your original action."
	skip_action.cost = 0

	button_grid.visible = false
	_create_passive_toggles()


func _create_passive_toggles() -> void:
	var container: HBoxContainer = HBoxContainer.new()
	container.name = "PassiveToggles"
	host_layer.add_child(container)
	container.anchor_left = 0.0
	container.anchor_right = 0.0
	container.anchor_top = 1.0
	container.anchor_bottom = 1.0
	container.offset_left = 12.0
	container.offset_top = -192.0
	container.offset_right = 240.0
	container.offset_bottom = -156.0

	rage_toggle = CheckButton.new()
	rage_toggle.text = "[R] RAGE (Pay HP)"
	rage_toggle.tooltip_text = "RAGE [R]: Pay HP instead of SP when low. Tiring also drains HP when you are out of SP."
	rage_toggle.visible = false
	rage_toggle.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.OFFENCE_COL, UITheme.BG_PANEL, 8, 4))
	rage_toggle.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.OFFENCE_COL, UITheme.BG_BTN_HOVER, 8, 4))
	rage_toggle.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	rage_toggle.toggled.connect(func(_on: bool) -> void: refresh_grid())
	container.add_child(rage_toggle)

	tech_dropdown = OptionButton.new()
	tech_dropdown.tooltip_text = "Cycle Technical Stance [T]"
	tech_dropdown.add_item("[T] Tech: None")
	tech_dropdown.add_item("+Opener (1 SP)")
	tech_dropdown.add_item("+Tiring 1 (1 SP)")
	tech_dropdown.add_item("+Momentum 1 (1 SP)")
	tech_dropdown.selected = 0
	tech_dropdown.visible = false
	tech_dropdown.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 8, 4))
	tech_dropdown.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.ACCENT_CYAN, UITheme.BG_BTN_HOVER, 8, 4))
	tech_dropdown.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	tech_dropdown.item_selected.connect(func(_idx: int) -> void: refresh_grid())
	container.add_child(tech_dropdown)


func setup_passive_toggles(character: CharacterData) -> void:
	active_character = character
	if rage_toggle == null or tech_dropdown == null or character == null:
		return
	rage_toggle.visible = character.can_pay_with_hp
	tech_dropdown.visible = character.has_technique_dropdown
	tech_dropdown.selected = 0
	rage_toggle.button_pressed = false


func load_deck(deck: Array[ActionData]) -> void:
	current_deck = deck
	refresh_grid()


func unlock_for_input(
	player_id: int,
	forced_tab: Variant,
	player_current_sp: int,
	player_current_hp: int,
	must_be_opener: bool = false,
	max_cost: int = 99,
	opening_val: int = 0,
	can_use_super: bool = false,
	opportunity_val: int = 0,
	is_feint_mode: bool = false
) -> void:
	if OS.get_cmdline_args().has("--server") or DisplayServer.get_name() == "headless":
		return

	active_player_id = player_id
	active_character = GameManager.p1_data if player_id == 1 else GameManager.p2_data
	button_grid.visible = true
	is_locked = false
	current_sp_limit = player_current_sp
	current_hp_limit = player_current_hp
	opener_restriction = must_be_opener
	turn_cost_limit = max_cost
	my_opening_value = opening_val
	super_allowed = can_use_super and not GameManager.is_super_disabled(player_id)
	my_opportunity_val = opportunity_val
	feint_mode = is_feint_mode

	var base_card: ActionData = (GameManager.state.p1_action_queue if player_id == 1 else GameManager.state.p2_action_queue) if is_feint_mode else null
	base_feint_cost = base_card.cost if base_card != null else 0

	if forced_tab != null:
		var tab_enum: ActionData.Type = forced_tab as ActionData.Type
		switch_tab(tab_enum)
		btn_offence.disabled = (tab_enum != ActionData.Type.OFFENCE)
		btn_defence.disabled = (tab_enum != ActionData.Type.DEFENCE)
		btn_offence.modulate = Color.WHITE if not btn_offence.disabled else Color(0.3, 0.3, 0.3)
		btn_defence.modulate = Color.WHITE if not btn_defence.disabled else Color(0.3, 0.3, 0.3)
	else:
		btn_offence.disabled = false
		btn_defence.disabled = false
		switch_tab(current_tab)


func lock_ui() -> void:
	is_locked = true
	button_grid.visible = false
	card_exited.emit()


func switch_tab(type: ActionData.Type) -> void:
	current_tab = type
	refresh_grid()
	_apply_tab_style(btn_offence, type == ActionData.Type.OFFENCE, UITheme.OFFENCE_COL)
	_apply_tab_style(btn_defence, type == ActionData.Type.DEFENCE, UITheme.DEFENCE_COL)


func _apply_tab_style(btn: Button, is_active: bool, accent: Color) -> void:
	if btn == null:
		return
	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	UITheme.apply_display_font(btn, 13 if c else 16)
	var empty_st: StyleBoxFlat = UITheme.make_sf6_box(Color(0, 0, 0, 0), accent if is_active else Color(0, 0, 0, 0), 2 if is_active else 0, 0, 12, 3)
	var hover_st: StyleBoxFlat = UITheme.make_sf6_box(Color(0, 0, 0, 0), accent, 2, 0, 12, 3)
	if btn.disabled:
		btn.modulate = Color(0.38, 0.40, 0.46)
		btn.add_theme_stylebox_override("disabled", empty_st)
		return
	btn.modulate = Color.WHITE
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("hover", hover_st)
	btn.add_theme_stylebox_override("pressed", hover_st)
	btn.add_theme_stylebox_override("focus", empty_st)
	btn.add_theme_color_override("font_color", accent if is_active else UITheme.TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func toggle_tab_if_allowed() -> bool:
	if is_locked or btn_offence.disabled or btn_defence.disabled:
		return false
	var next_tab: ActionData.Type = ActionData.Type.DEFENCE if current_tab == ActionData.Type.OFFENCE else ActionData.Type.OFFENCE
	switch_tab(next_tab)
	AudioManager.play_sfx("ui_hover", 0.1)
	return true


func trigger_hotkey_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or is_locked or not button_grid.visible:
		return false
	if slot_idx >= button_grid.get_child_count():
		return false
	var btn: BaseButton = button_grid.get_child(slot_idx) as BaseButton
	if btn == null or btn.disabled:
		return false
	if btn.has_method("_pressed"):
		btn.call("_pressed")
	else:
		btn.emit_signal("pressed")
	return true


func refresh_grid() -> void:
	# Detach before freeing so hotkeys 1-9 never index doomed nodes on the same frame
	var old_children: Array[Node] = button_grid.get_children()
	for child: Node in old_children:
		button_grid.remove_child(child)
		child.queue_free()

	if OS.get_cmdline_args().has("--server") or DisplayServer.get_name() == "headless":
		return
	if current_deck == null or current_deck.is_empty():
		return
	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	button_grid.columns = 5
	button_grid.add_theme_constant_override("h_separation", 10 if c else 14)
	button_grid.add_theme_constant_override("v_separation", 8 if c else 10)

	# Update live tab counts (exact SF6 mockup: "OFFENCE  [5]" / "DEFENCE  [4]")
	var off_cnt: int = 0
	var def_cnt: int = 0
	for dc: ActionData in current_deck:
		if dc == null:
			continue
		if dc.type == ActionData.Type.OFFENCE:
			off_cnt += 1
		elif dc.type == ActionData.Type.DEFENCE:
			def_cnt += 1
	if btn_offence != null:
		btn_offence.text = "OFFENCE  [%d]" % off_cnt
	if btn_defence != null:
		btn_defence.text = "DEFENCE  [%d]" % def_cnt

	var tech_idx: int = tech_dropdown.selected if (tech_dropdown != null and tech_dropdown.visible) else 0
	var rage_on: bool = rage_toggle.button_pressed if (rage_toggle != null and rage_toggle.visible) else false
	var constraints: Dictionary = {
		"filter": current_tab,
		"needs_opener": opener_restriction,
		"max_cost": turn_cost_limit,
		"opening_stat": my_opening_value,
		"can_use_super": super_allowed,
		"opportunity_stat": my_opportunity_val,
		"forbid_multi": (GameManager.state.p1_from_multi if active_player_id == 1 else GameManager.state.p2_from_multi),
	}

	var entries: Array[Dictionary] = []
	for card: ActionData in current_deck:
		if card == null or card.type != current_tab:
			continue
		var eval: Dictionary = _evaluate_ui_card(card, constraints, rage_on, tech_idx)
		entries.append({
			"card": card,
			"cost": int(eval["effective_cost"]),
			"valid": bool(eval["valid"]),
			"reason": str(eval.get("reason", "")),
		})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_valid: bool = bool(a["valid"])
		var b_valid: bool = bool(b["valid"])
		if a_valid != b_valid:
			return a_valid
		var a_cost: int = int(a["cost"])
		var b_cost: int = int(b["cost"])
		if a_cost != b_cost:
			return a_cost < b_cost
		var a_card: ActionData = a["card"] as ActionData
		var b_card: ActionData = b["card"] as ActionData
		if a_card.cost != b_card.cost:
			return a_card.cost < b_card.cost
		return a_card.display_name < b_card.display_name
	)

	var hotkey_idx: int = 1
	for entry: Dictionary in entries:
		_spawn_card_button(entry["card"] as ActionData, int(entry["cost"]), bool(entry["valid"]), Color.WHITE, hotkey_idx, str(entry.get("reason", "")))
		hotkey_idx += 1

	var hide_struggle: bool = false
	if TutorialManager.is_tutorial_active:
		var required_card_name: String = str(TutorialManager.get_current_data().get("player_card", ""))
		if required_card_name != "Struggle":
			hide_struggle = true

	if not feint_mode and not hide_struggle:
		var struggle: ActionData = GameManager.get_struggle_action(current_tab)
		_spawn_card_button(struggle, 0, true, Color(0.9, 0.9, 0.9), hotkey_idx)
		hotkey_idx += 1

	if feint_mode:
		skip_action.type = current_tab
		_spawn_card_button(skip_action, 0, true, Color(0.9, 0.9, 1.0), hotkey_idx)

	_wire_grid_focus()

	# A4: Single crisp horizontal card row — auto-fit 6+ cards cleanly without vertical scroll!
	var total_cards: int = button_grid.get_child_count()
	if total_cards > 0:
		var sep: float = 8.0 if (total_cards > 5) else (10.0 if c else 14.0)
		button_grid.columns = total_cards
		button_grid.add_theme_constant_override("h_separation", int(sep))
		var avail_w: float = 1090.0
		var base_w: float = 168.0 if c else 204.0
		var card_w: float = clampf(floorf((avail_w - sep * float(total_cards - 1)) / float(total_cards)), 120.0, base_w)
		for child: Node in button_grid.get_children():
			if child.has_method("set_compact_card_width"):
				child.call("set_compact_card_width", card_w)


func _wire_grid_focus() -> void:
	var btns: Array[Control] = []
	for child: Node in button_grid.get_children():
		if child is BaseButton:
			var b: BaseButton = child as BaseButton
			b.focus_mode = Control.FOCUS_ALL if not b.disabled else Control.FOCUS_NONE
			if not b.disabled:
				btns.append(b)
	var cols: int = maxi(1, button_grid.columns)
	for i: int in range(btns.size()):
		var cur: Control = btns[i]
		if i > 0:
			cur.focus_neighbor_left = cur.get_path_to(btns[i - 1])
		if i + 1 < btns.size():
			cur.focus_neighbor_right = cur.get_path_to(btns[i + 1])
		if i - cols >= 0:
			cur.focus_neighbor_top = cur.get_path_to(btns[i - cols])
		if i + cols < btns.size():
			cur.focus_neighbor_bottom = cur.get_path_to(btns[i + cols])


func _unhandled_input(event: InputEvent) -> void:
	if is_locked or button_grid == null or not button_grid.visible or DisplayServer.get_name() == "headless":
		return
	if get_tree().paused:
		return
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	var kc: Key = ke.keycode
	if kc == KEY_Q and btn_offence != null and not btn_offence.disabled:
		switch_tab(ActionData.Type.OFFENCE)
		get_viewport().set_input_as_handled()
		return
	if kc == KEY_E and btn_defence != null and not btn_defence.disabled:
		switch_tab(ActionData.Type.DEFENCE)
		get_viewport().set_input_as_handled()
		return
	if kc == KEY_R and rage_toggle != null and rage_toggle.visible:
		rage_toggle.button_pressed = not rage_toggle.button_pressed
		get_viewport().set_input_as_handled()
		return
	if kc == KEY_T and tech_dropdown != null and tech_dropdown.visible:
		tech_dropdown.selected = (tech_dropdown.selected + 1) % tech_dropdown.item_count
		refresh_grid()
		get_viewport().set_input_as_handled()
		return
	if kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_KP_ENTER:
		if focus_owner is BaseButton and not (focus_owner as BaseButton).disabled and button_grid.is_ancestor_of(focus_owner):
			(focus_owner as BaseButton).pressed.emit()
			get_viewport().set_input_as_handled()
		return

	var digit_idx: int = -1
	if kc >= KEY_1 and kc <= KEY_8:
		digit_idx = int(kc - KEY_1)
	elif kc >= KEY_KP_1 and kc <= KEY_KP_8:
		digit_idx = int(kc - KEY_KP_1)
	if digit_idx >= 0 and digit_idx < button_grid.get_child_count():
		var child: Node = button_grid.get_child(digit_idx)
		if child is BaseButton and not (child as BaseButton).disabled:
			(child as BaseButton).pressed.emit()
			get_viewport().set_input_as_handled()


func focus_first_available_card() -> bool:
	if is_locked or not button_grid.visible:
		return false
	for child: Node in button_grid.get_children():
		if child is BaseButton and not (child as BaseButton).disabled:
			(child as Control).grab_focus()
			return true
	return false


func get_hover_context(card: ActionData) -> Dictionary:
	var tech_idx: int = tech_dropdown.selected if (tech_dropdown != null and tech_dropdown.visible) else 0
	var rage_on: bool = rage_toggle.button_pressed if (rage_toggle != null and rage_toggle.visible) else false
	var is_special: bool = (card != null and (card.is_struggle or card == skip_action))
	return {
		"player_id": active_player_id,
		"rage": rage_on,
		"tech_idx": tech_idx,
		"opportunity": my_opportunity_val,
		"feint_mode": feint_mode,
		"base_feint_cost": base_feint_cost,
		"is_special": is_special,
	}


func _evaluate_ui_card(card: ActionData, constraints: Dictionary, rage_on: bool, tech_idx: int) -> Dictionary:
	# Technical "+Opener" is Offence-only
	if tech_idx == 1 and card.type == ActionData.Type.DEFENCE:
		var eff_cost: int = CombatRulesScript.get_display_cost(card, my_opportunity_val, tech_idx, feint_mode, base_feint_cost)
		return { "valid": false, "effective_cost": eff_cost }

	var eval: Dictionary = CombatRulesScript.evaluate_card_legality(
		active_character, card, constraints, rage_on, tech_idx, feint_mode, base_feint_cost
	)
	if not bool(eval["valid"]):
		return eval

	if TutorialManager.is_tutorial_active:
		var required_card: String = str(TutorialManager.get_current_data().get("player_card", ""))
		if required_card != "" and card.display_name != required_card:
			eval["valid"] = false
	return eval


func _format_disabled_reason(reason_code: String) -> String:
	match reason_code:
		"needs_opener": return "NEEDS OPENER"
		"counter_req": return "NEEDS OPENING"
		"cost_limit": return "COST LIMIT ≤ %d" % turn_cost_limit
		"no_chain_multi": return "NO MULTI CHAIN"
		"super_locked": return "SUPER LOCKED"
		"wrong_type": return "WRONG PHASE"
		"tutorial_locked": return "FOLLOW TUTORIAL"
		"tech_offence_only": return "OFFENCE ONLY"
		_: return "NOT ENOUGH SP"


func _spawn_card_button(card: ActionData, cost_display: int, available: bool, tint: Color, hotkey_num: int = 0, disabled_reason: String = "") -> void:
	var btn: Control = card_button_scene.instantiate() as Control
	button_grid.add_child(btn)
	btn.call("setup", card)
	btn.call("update_cost_display", cost_display)
	btn.call("set_available", available)
	if not available and btn.has_method("set_disabled_reason"):
		btn.call("set_disabled_reason", _format_disabled_reason(disabled_reason))
	if btn.has_method("set_hotkey_hint"):
		btn.call("set_hotkey_hint", hotkey_num)
	btn.modulate = tint
	if btn.has_method("play_entry_stagger"):
		btn.call("play_entry_stagger", float(maxi(0, hotkey_num - 1)) * 0.025)
	if btn.has_method("set_passive_highlight"):
		var bide_glow: bool = available and active_character != null and active_character.has_bide_mechanic and active_character.patient_bide_stacks > 0 and card.damage > 0 and card.type == ActionData.Type.OFFENCE
		var super_glow: bool = available and card.is_super
		btn.call("set_passive_highlight", bide_glow or super_glow)
	btn.card_hovered.connect(_on_button_hovered)
	btn.card_right_clicked.connect(_on_button_right_clicked)
	btn.card_exited.connect(func() -> void: card_exited.emit())
	btn.card_selected.connect(_on_button_selected)


func _on_button_right_clicked(card: ActionData) -> void:
	if card == null:
		return
	var is_special: bool = (card.is_struggle or card.feint)
	var tech_idx: int = tech_dropdown.selected if (tech_dropdown != null and tech_dropdown.visible) else 0
	var effective_cost: int = 0 if is_special else CombatRulesScript.get_display_cost(card, my_opportunity_val, tech_idx, feint_mode, base_feint_cost)
	card_right_clicked.emit(card, effective_cost)


func _on_button_hovered(card: ActionData) -> void:
	if card == null:
		return
	var tech_idx: int = tech_dropdown.selected if (tech_dropdown != null and tech_dropdown.visible) else 0
	var is_special: bool = card.is_struggle or card == skip_action
	var effective_cost: int = 0 if is_special else CombatRulesScript.get_display_cost(card, my_opportunity_val, tech_idx, feint_mode, base_feint_cost)
	card_hovered.emit(card, effective_cost)


func _on_button_selected(card: ActionData) -> void:
	if is_locked:
		return
	var extra_data: Dictionary = {
		"rage": rage_toggle.button_pressed if (rage_toggle != null and rage_toggle.visible) else false,
		"technique": tech_dropdown.selected if (tech_dropdown != null and tech_dropdown.visible) else 0,
	}
	card_selected.emit(card, extra_data)
	lock_ui()

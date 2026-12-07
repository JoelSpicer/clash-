class_name TrainingLabOverlay
extends PanelContainer
## Live Training Room / Lab Mode side control panel: Dummy behavior, HP/SP refill, Momentum pin, Reset, and Clash Math Inspector.

const DUMMY_BEHAVIORS: Array[Array] = [
	["ALWAYS_BLOCK", "Dummy: Always Block"],
	["ALWAYS_PARRY", "Dummy: Always Parry"],
	["ALWAYS_DODGE", "Dummy: Always Dodge"],
	["STAND_STILL", "Dummy: Stand Still"],
	["NORMAL_AI", "Dummy: Normal AI"],
]

var _battle_ui: Node = null
var _dummy_opt: OptionButton = null
var _refill_hp_cb: CheckBox = null
var _refill_sp_cb: CheckBox = null
var _pin_mom_opt: OptionButton = null
var _math_lbl: RichTextLabel = null
var _body_vb: VBoxContainer = null
var _collapse_btn: Button = null


func setup(p_battle_ui: Node) -> void:
	_battle_ui = p_battle_ui
	name = "TrainingLabOverlay"
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -286.0
	offset_right = -10.0
	offset_top = 128.0
	offset_bottom = 472.0
	z_index = 68

	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.09, 0.94)
	st.border_color = Color(0.35, 0.85, 1.0, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	add_theme_stylebox_override("panel", st)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 6)
	add_child(root_vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	root_vb.add_child(hdr_hb)

	var hdr: Label = Label.new()
	hdr.text = "TRAINING LAB"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	hdr_hb.add_child(hdr)

	_collapse_btn = Button.new()
	_collapse_btn.text = "–"
	_collapse_btn.custom_minimum_size = Vector2(26, 24)
	_collapse_btn.pressed.connect(_on_toggle_collapse)
	hdr_hb.add_child(_collapse_btn)

	_body_vb = VBoxContainer.new()
	_body_vb.add_theme_constant_override("separation", 6)
	root_vb.add_child(_body_vb)

	_dummy_opt = OptionButton.new()
	var cur_beh: String = str(RunManager.training_config.get("dummy_behavior", "ALWAYS_BLOCK"))
	var sel_idx: int = 0
	for i: int in range(DUMMY_BEHAVIORS.size()):
		_dummy_opt.add_item(str(DUMMY_BEHAVIORS[i][1]))
		if str(DUMMY_BEHAVIORS[i][0]) == cur_beh:
			sel_idx = i
	_dummy_opt.selected = sel_idx
	_dummy_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < DUMMY_BEHAVIORS.size():
			RunManager.training_config["dummy_behavior"] = str(DUMMY_BEHAVIORS[idx][0])
	)
	_body_vb.add_child(_dummy_opt)

	_refill_hp_cb = CheckBox.new()
	_refill_hp_cb.text = "Auto-Refill HP (No KO)"
	_refill_hp_cb.button_pressed = bool(RunManager.training_config.get("auto_refill_hp", true))
	_refill_hp_cb.toggled.connect(func(on: bool) -> void:
		RunManager.training_config["auto_refill_hp"] = on
	)
	_body_vb.add_child(_refill_hp_cb)

	_refill_sp_cb = CheckBox.new()
	_refill_sp_cb.text = "Auto-Refill SP"
	_refill_sp_cb.button_pressed = bool(RunManager.training_config.get("auto_refill_sp", true))
	_refill_sp_cb.toggled.connect(func(on: bool) -> void:
		RunManager.training_config["auto_refill_sp"] = on
	)
	_body_vb.add_child(_refill_sp_cb)

	_pin_mom_opt = OptionButton.new()
	_pin_mom_opt.add_item("Momentum: Free")
	_pin_mom_opt.add_item("Pin: 0 (Neutral)")
	var total_m: int = maxi(4, GameManager.TOTAL_MOMENTUM_SLOTS)
	for slot: int in range(1, total_m + 1):
		var tag: String = " (P1 Wall)" if slot == 1 else (" (P2 Wall)" if slot == total_m else "")
		_pin_mom_opt.add_item("Pin: Slot %d%s" % [slot, tag])
	_pin_mom_opt.selected = 0
	_pin_mom_opt.item_selected.connect(_on_pin_momentum_selected)
	_body_vb.add_child(_pin_mom_opt)

	var btn_hb: HBoxContainer = HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 6)
	_body_vb.add_child(btn_hb)

	var reset_btn: Button = Button.new()
	reset_btn.text = "RESET NEUTRAL"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(_on_reset_neutral)
	btn_hb.add_child(reset_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "EXIT LAB"
	exit_btn.custom_minimum_size = Vector2(84, 0)
	exit_btn.pressed.connect(_on_exit_lab)
	btn_hb.add_child(exit_btn)

	_body_vb.add_child(HSeparator.new())

	_math_lbl = RichTextLabel.new()
	_math_lbl.bbcode_enabled = true
	_math_lbl.fit_content = true
	_math_lbl.scroll_active = false
	_math_lbl.add_theme_font_size_override("normal_font_size", 11)
	_math_lbl.text = "[color=#99bbcc]Play a clash to inspect live Priority, Damage, & Momentum math.[/color]"
	_body_vb.add_child(_math_lbl)

	if not GameManager.clash_resolved.is_connected(_on_clash_resolved):
		GameManager.clash_resolved.connect(_on_clash_resolved)


func _exit_tree() -> void:
	if GameManager.clash_resolved.is_connected(_on_clash_resolved):
		GameManager.clash_resolved.disconnect(_on_clash_resolved)


func _on_toggle_collapse() -> void:
	if _body_vb == null:
		return
	_body_vb.visible = not _body_vb.visible
	_collapse_btn.text = "–" if _body_vb.visible else "+"
	offset_bottom = 472.0 if _body_vb.visible else 168.0


func _on_pin_momentum_selected(idx: int) -> void:
	var pinned: int = -1 if idx == 0 else (idx - 1)
	RunManager.training_config["pinned_momentum"] = pinned
	if pinned >= 0:
		GameManager.state.momentum = clampi(pinned, 0, GameManager.TOTAL_MOMENTUM_SLOTS)
		if pinned == 0:
			GameManager.state.current_combo_attacker = 0
		elif pinned <= GameManager.MOMENTUM_P1_MAX:
			GameManager.state.current_combo_attacker = 1
		else:
			GameManager.state.current_combo_attacker = 2
		if _battle_ui != null and _battle_ui.has_method("update_all_visuals"):
			_battle_ui.call("update_all_visuals", GameManager.p1_data, GameManager.p2_data, GameManager.state.momentum)


func _on_reset_neutral() -> void:
	if GameManager.p1_data != null:
		GameManager.p1_data.current_hp = GameManager.p1_data.max_hp
		GameManager.p1_data.current_sp = GameManager.p1_data.max_sp
		GameManager.p1_data.statuses.clear()
		GameManager.p1_data.has_used_super = false
	if GameManager.p2_data != null:
		GameManager.p2_data.current_hp = GameManager.p2_data.max_hp
		GameManager.p2_data.current_sp = GameManager.p2_data.max_sp
		GameManager.p2_data.statuses.clear()
		GameManager.p2_data.has_used_super = false
	GameManager.state.momentum = 0
	GameManager.state.current_combo_attacker = 0
	if _pin_mom_opt != null:
		_pin_mom_opt.selected = 0
	RunManager.training_config["pinned_momentum"] = -1
	AudioManager.play_sfx("ui_click")
	if _battle_ui != null and _battle_ui.has_method("update_all_visuals"):
		_battle_ui.call("update_all_visuals", GameManager.p1_data, GameManager.p2_data, 0)


func _on_exit_lab() -> void:
	AudioManager.play_sfx("ui_back")
	RunManager.clear_active_run_state()
	RunManager.return_to_carousel_slide = 12
	get_tree().paused = false
	SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")


func _on_clash_resolved(_winner_id: int, p1_card: ActionData, p2_card: ActionData, results: Dictionary) -> void:
	if _math_lbl == null:
		return
	var entry: Dictionary = {
		"clash": GameManager.state.turn_number,
		"p1_card": p1_card.display_name if p1_card != null else "?",
		"p2_card": p2_card.display_name if p2_card != null else "?",
		"p1_dmg_taken": int(results.get("p1_dmg", 0)),
		"p2_dmg_taken": int(results.get("p2_dmg", 0)),
		"momentum": GameManager.state.momentum,
		"events": results.get("events", []) if results.has("events") else [],
	}
	_math_lbl.text = MatchTelemetry.explain_clash_rule(entry)

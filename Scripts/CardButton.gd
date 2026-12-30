extends SoundButton

signal card_hovered(action: ActionData)
signal card_exited()
signal card_selected(action: ActionData)
signal card_right_clicked(action: ActionData)

# --- NODES ---
@onready var title_label: Label = $InnerMargin/VBox/TitleLabel
@onready var cost_label: Label = $InnerMargin/VBox/CostPanel/CostLabel
@onready var type_icon: Label = $InnerMargin/VBox/IconContainer/TypeIcon
@onready var card_border: Panel = $CardBorder
@onready var card_background: Control = $CardBackground

var my_action: ActionData
var current_ghost: Control = null
var _hotkey_label: Label = null
var _art_frame: PanelContainer = null
var _icon_rect: TextureRect = null
var _sf6_root: VBoxContainer = null
var _sf6_title: Label = null
var _sf6_cost: Label = null
var _sf6_flow: HFlowContainer = null
var _card_accent: Color = Color("ff2a6d")
var _normal_box: StyleBoxFlat = null
var _hover_box: StyleBoxFlat = null

# --- STYLING CONSTANTS ---
const IconRegistryScript = preload("res://Scripts/UI/IconRegistry.gd")
const COL_OFFENCE: Color = Color(0.96, 0.20, 0.46, 1.0)
const COL_DEFENCE: Color = Color(0.0, 0.76, 0.96, 1.0)
const COL_SUPER: Color = Color(1.0, 0.86, 0.28, 1.0)
const FOIL_SHADER: Shader = preload("res://Data/Shaders/foil_sheen.gdshader")


func _ready() -> void:
	super._ready()
	clip_contents = true
	var compact: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	custom_minimum_size = Vector2(168, 114) if compact else Vector2(204, 152)
	pivot_offset = custom_minimum_size / 2.0
	# Strip DarkTheme.tres Button borders so there is NEVER a double border around SF6 cards
	var empty_btn: StyleBoxEmpty = StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty_btn)
	add_theme_stylebox_override("hover", empty_btn)
	add_theme_stylebox_override("pressed", empty_btn)
	add_theme_stylebox_override("disabled", empty_btn)
	add_theme_stylebox_override("focus", empty_btn)
	if has_node("InnerMargin"):
		($InnerMargin as Control).visible = false
	if card_border != null:
		card_border.visible = false
	if card_background != null:
		card_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_sf6_face(compact)
	if not focus_entered.is_connected(_on_focus_entered):
		focus_entered.connect(_on_focus_entered)
	if not focus_exited.is_connected(_on_focus_exited):
		focus_exited.connect(_on_focus_exited)


func _build_sf6_face(compact: bool) -> void:
	var pad_x: int = 8 if compact else 10
	var pad_y: int = 6 if compact else 8
	var m: MarginContainer = MarginContainer.new()
	m.name = "SF6Margin"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", pad_x)
	m.add_theme_constant_override("margin_right", pad_x)
	m.add_theme_constant_override("margin_top", pad_y)
	m.add_theme_constant_override("margin_bottom", pad_y)
	add_child(m)

	_sf6_root = VBoxContainer.new()
	_sf6_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_root.add_theme_constant_override("separation", 4 if compact else 6)
	m.add_child(_sf6_root)

	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	_sf6_root.add_child(top)

	_sf6_title = Label.new()
	_sf6_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sf6_title.clip_text = true
	_sf6_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sf6_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_display_font(_sf6_title, 12 if compact else 14)
	top.add_child(_sf6_title)

	_sf6_cost = Label.new()
	_sf6_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_display_font(_sf6_cost, 11 if compact else 13)
	top.add_child(_sf6_cost)

	var mid: HBoxContainer = HBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 6 if compact else 8)
	_sf6_root.add_child(mid)

	var icon_sz: float = 40.0 if compact else 54.0
	_art_frame = PanelContainer.new()
	_art_frame.name = "ArtIconFrame"
	_art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_frame.custom_minimum_size = Vector2(icon_sz, icon_sz)
	_art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(_art_frame)

	_icon_rect = TextureRect.new()
	_icon_rect.name = "CustomIcon"
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.custom_minimum_size = Vector2(icon_sz, icon_sz)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_frame.add_child(_icon_rect)

	_sf6_flow = HFlowContainer.new()
	_sf6_flow.name = "TraitPills"
	_sf6_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sf6_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sf6_flow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sf6_flow.add_theme_constant_override("h_separation", 3)
	_sf6_flow.add_theme_constant_override("v_separation", 3)
	mid.add_child(_sf6_flow)


func _exit_tree() -> void:
	if _reason_tween != null and _reason_tween.is_valid():
		_reason_tween.kill()
		_reason_tween = null
	if _reject_tween != null and _reject_tween.is_valid():
		_reject_tween.kill()
		_reject_tween = null
	if _passive_pulse_tween != null and _passive_pulse_tween.is_valid():
		_passive_pulse_tween.kill()
		_passive_pulse_tween = null
	if is_instance_valid(current_ghost):
		current_ghost.queue_free()
		current_ghost = null


func setup(action: ActionData) -> void:
	my_action = action
	if _sf6_title != null:
		_sf6_title.text = action.display_name.to_upper()
	update_cost_display(action.cost)

	_card_accent = UITheme.FOIL_GOLD if action.is_super else (UITheme.OFFENCE_COL if action.type == ActionData.Type.OFFENCE else UITheme.DEFENCE_COL)
	var is_foil: bool = CardCollectionStore.is_card_foil(action.display_name)
	if is_foil:
		_card_accent = UITheme.FOIL_GOLD
		if _sf6_title != null:
			_sf6_title.modulate = Color(1.0, 0.94, 0.65)
		if card_background != null and DisplayServer.get_name() != "headless":
			var fmat: ShaderMaterial = ShaderMaterial.new()
			fmat.shader = FOIL_SHADER
			fmat.set_shader_parameter("sheen_speed", 0.0 if (SettingsManager != null and SettingsManager.is_reduce_motion()) else 0.9)
			card_background.material = fmat
	else:
		if _sf6_title != null:
			_sf6_title.modulate = UITheme.TEXT_PRIMARY
		if card_background != null:
			card_background.material = null

	_normal_box = UITheme.make_sf6_box(Color(0.075, 0.090, 0.132, 0.96), _card_accent, 3, 0, 0, 0)
	_hover_box = UITheme.make_sf6_box(Color(0.115, 0.138, 0.200, 0.99), UITheme.accent(), 4, 0, 0, 0)
	if card_background is Panel:
		(card_background as Panel).add_theme_stylebox_override("panel", _normal_box)
	if _art_frame != null:
		_art_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if _icon_rect != null:
		_icon_rect.texture = IconRegistryScript.get_action_icon(action)
	_populate_sf6_pills(action)


func _populate_sf6_pills(action: ActionData) -> void:
	if _sf6_flow == null:
		return
	for ch: Node in _sf6_flow.get_children():
		_sf6_flow.remove_child(ch)
		ch.queue_free()

	var compact: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var pills: Array[Array] = []
	if action.is_super: pills.append(["SUPER", UITheme.FOIL_GOLD])
	if action.is_opener: pills.append(["OPENER", Color("ffd036")])
	if action.damage > 0: pills.append(["DMG %d" % action.damage, UITheme.OFFENCE_COL])
	if action.block_value > 0: pills.append(["BLK %d" % action.block_value, UITheme.DEFENCE_COL])
	if action.dodge_value > 0: pills.append(["DDG %d" % action.dodge_value, Color("66e5ff")])
	if action.momentum_gain > 0: pills.append(["MOM +%d" % action.momentum_gain, UITheme.ACCENT_VOLT])
	if action.fall_back_value > 0: pills.append(["FB %d" % action.fall_back_value, Color("9ab3d4")])
	if action.recover_value > 0: pills.append(["REC +%d" % action.recover_value, Color("70d8ff")])
	if action.heal_value > 0: pills.append(["HEAL +%d" % action.heal_value, Color("56f296")])
	if action.tiring > 0: pills.append(["TIRE %d" % action.tiring, Color("ff9e38")])
	if action.guard_break: pills.append(["G-BRK", Color("ff802e")])
	if action.is_parry: pills.append(["PARRY", Color("ffd036")])
	if action.reversal: pills.append(["REV", Color("52ffd9")])
	if action.retaliate: pills.append(["RET", Color("ff66b8")])
	if action.counter_value > 0: pills.append(["CTR %d" % action.counter_value, Color("66f2ff")])
	if action.create_opening > 0: pills.append(["OPEN %d" % action.create_opening, Color("ffae47")])
	if action.opportunity > 0: pills.append(["OPP +%d" % action.opportunity, Color("ffe055")])
	if action.multi_limit > 0: pills.append(["MULTI %d" % action.multi_limit, Color("c4cbd6")])
	if action.repeat_count > 1: pills.append(["×%d" % action.repeat_count, Color("ff6ea8")])
	if action.charge_value > 0: pills.append(["KI +%d" % action.charge_value, Color("40ecff")])
	if action.discharge_target != ActionData.DischargeTarget.NONE:
		pills.append([action.get_discharge_label().to_upper().replace("DISCHARGE: ", "DIS:"), Color("ffd036")])
	if action.is_smoke: pills.append(["SMOKE", Color("b26bff")])
	if action.is_ambush: pills.append(["AMBUSH", Color("cf8bff")])
	if action.trap_condition != ActionData.TrapCondition.NONE:
		pills.append([action.get_trap_label().to_upper().replace("TRAP: ", "TRAP:"), Color("ff4d6d")])
	for s: Dictionary in action.statuses_to_apply:
		var sn: String = str(s.get("name", "FX"))
		pills.append(["INJURE" if sn == "Injured" else sn.to_upper(), Color("f25ee0")])

	for p: Array in pills:
		var p_col: Color = p[1] as Color
		var pc: PanelContainer = PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(p_col.r * 0.16, p_col.g * 0.16, p_col.b * 0.16, 0.95), p_col, 1, 2, 4 if compact else 5, 1))
		var lbl: Label = Label.new()
		lbl.text = str(p[0])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.apply_display_font(lbl, 9 if compact else 10)
		lbl.add_theme_color_override("font_color", p_col.lerp(Color.WHITE, 0.25))
		pc.add_child(lbl)
		_sf6_flow.add_child(pc)


func set_compact_card_width(target_w: float) -> void:
	var compact: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var target_h: float = 114.0 if compact else 148.0
	custom_minimum_size = Vector2(target_w, target_h)
	pivot_offset = custom_minimum_size * 0.5
	if _sf6_title != null:
		UITheme.apply_display_font(_sf6_title, 11 if target_w < 148.0 else (12 if compact else 14))
	if _icon_rect != null:
		var isz: float = 30.0 if target_w < 142.0 else (40.0 if compact else 52.0)
		_icon_rect.custom_minimum_size = Vector2(isz, isz)
		if _art_frame != null:
			_art_frame.custom_minimum_size = Vector2(isz, isz)


func set_hotkey_hint(key_num: int) -> void:
	if key_num < 1 or key_num > 9:
		if _hotkey_label != null:
			_hotkey_label.visible = false
		return

	if _hotkey_label == null:
		_hotkey_label = Label.new()
		_hotkey_label.name = "HotkeyHint"
		_hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hotkey_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_hotkey_label.offset_left = -22.0
		_hotkey_label.offset_right = -5.0
		_hotkey_label.offset_top = -17.0
		_hotkey_label.offset_bottom = -4.0
		_hotkey_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UITheme.apply_display_font(_hotkey_label, 9)
		_hotkey_label.add_theme_color_override("font_color", Color(0.60, 0.65, 0.74, 0.75))
		add_child(_hotkey_label)

	_hotkey_label.text = "[%d]" % key_num
	_hotkey_label.visible = true


func set_available(is_affordable: bool) -> void:
	disabled = not is_affordable
	if is_affordable:
		modulate = Color(1, 1, 1, 1)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_background.self_modulate = Color(1, 1, 1)
	else:
		modulate = Color(0.7, 0.7, 0.7, 0.8)
		mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		card_background.self_modulate = Color(0.3, 0.3, 0.3)


func update_cost_display(new_cost: int) -> void:
	var txt: String = "%d SP" % new_cost
	var col: Color = UITheme.ACCENT_VOLT if (new_cost == 0 or (my_action != null and new_cost < my_action.cost)) else _card_accent
	if cost_label:
		cost_label.text = txt
		cost_label.modulate = col
	if _sf6_cost != null:
		_sf6_cost.text = txt
		_sf6_cost.add_theme_color_override("font_color", col)


# --- SF6 HOVER LIFT (clean -8px lift + Volt Lime bottom bar, no tilted duplicate ghost) ---
var _lift_tween: Tween = null

func _on_mouse_entered() -> void:
	if disabled:
		return
	if card_background is Panel and _hover_box != null:
		(card_background as Panel).add_theme_stylebox_override("panel", _hover_box)
	card_hovered.emit(my_action)
	_play_hover_lift(true)


func _on_mouse_exited() -> void:
	if has_focus():
		return
	_clear_hover_state()


func _on_focus_entered() -> void:
	if disabled:
		return
	if card_background is Panel and _hover_box != null:
		(card_background as Panel).add_theme_stylebox_override("panel", _hover_box)
	card_hovered.emit(my_action)
	_play_hover_lift(true)


func _on_focus_exited() -> void:
	_clear_hover_state()


func _clear_hover_state() -> void:
	if card_background is Panel and _normal_box != null:
		(card_background as Panel).add_theme_stylebox_override("panel", _normal_box)
	card_exited.emit()
	_play_hover_lift(false)
	self.modulate.a = 1.0


func _play_hover_lift(up: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _lift_tween != null and _lift_tween.is_valid():
		_lift_tween.kill()
	var ty: float = -8.0 if up else 0.0
	var sf6_m: Control = get_node_or_null("SF6Margin") as Control
	_lift_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO if up else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if card_background != null:
		_lift_tween.tween_property(card_background, "position:y", ty, 0.12 if up else 0.14)
	if sf6_m != null:
		_lift_tween.tween_property(sf6_m, "position:y", ty, 0.12 if up else 0.14)


var _passive_pulse_tween: Tween = null
var _reject_tween: Tween = null
var _reason_tween: Tween = null
var _disabled_reason: String = ""
var _reason_label: Label = null


func set_disabled_reason(reason: String) -> void:
	_disabled_reason = reason


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			if my_action != null:
				card_right_clicked.emit(my_action)
			accept_event()
		elif disabled and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			play_reject_shake()


func play_entry_stagger(delay: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target_alpha: float = modulate.a
	modulate.a = 0.0
	var tw: Tween = create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(self, "modulate:a", target_alpha, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_reject_shake() -> void:
	if DisplayServer.get_name() == "headless":
		return
	AudioManager.play_sfx("error", 0.06)
	if _reject_tween != null and _reject_tween.is_valid():
		_reject_tween.kill()
	pivot_offset = size / 2.0
	var base_rot: float = 0.0
	rotation = base_rot
	_reject_tween = create_tween()
	_reject_tween.tween_property(self, "rotation", deg_to_rad(-4.0), 0.04)
	_reject_tween.tween_property(self, "rotation", deg_to_rad(4.0), 0.05)
	_reject_tween.tween_property(self, "rotation", deg_to_rad(-2.5), 0.04)
	_reject_tween.tween_property(self, "rotation", base_rot, 0.05)

	if _disabled_reason != "":
		_show_reason_callout(_disabled_reason)


func _show_reason_callout(msg: String) -> void:
	if _reason_tween != null and _reason_tween.is_valid():
		_reason_tween.kill()
		_reason_tween = null
	if is_instance_valid(_reason_label):
		_reason_label.queue_free()
		_reason_label = null

	var lbl: Label = Label.new()
	lbl.text = msg
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.z_index = 20
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 5)

	var pill_style: StyleBoxFlat = StyleBoxFlat.new()
	pill_style.bg_color = Color(0.06, 0.06, 0.06, 0.92)
	pill_style.border_color = Color(0.75, 0.75, 0.75, 0.95)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(4)
	pill_style.content_margin_left = 6
	pill_style.content_margin_right = 6
	pill_style.content_margin_top = 3
	pill_style.content_margin_bottom = 3
	lbl.add_theme_stylebox_override("normal", pill_style)

	var card_w: float = maxf(size.x, 120.0)
	var card_h: float = maxf(size.y, 140.0)
	lbl.custom_minimum_size = Vector2(card_w - 12.0, 26.0)
	lbl.size = Vector2(card_w - 12.0, 26.0)
	var start_y: float = (card_h - 26.0) * 0.5
	lbl.position = Vector2(6.0, start_y)
	add_child(lbl)
	_reason_label = lbl

	_reason_tween = create_tween().set_parallel(true)
	_reason_tween.tween_property(lbl, "position:y", start_y - 12.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reason_tween.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.35)
	_reason_tween.chain().tween_callback(lbl.queue_free)


func set_passive_highlight(active: bool) -> void:
	if _passive_pulse_tween != null and _passive_pulse_tween.is_valid():
		_passive_pulse_tween.kill()
		_passive_pulse_tween = null
	if not active or disabled or DisplayServer.get_name() == "headless":
		if card_background:
			card_background.self_modulate = Color(1, 1, 1) if not disabled else Color(0.3, 0.3, 0.3)
		return
	if card_background:
		_passive_pulse_tween = create_tween().set_loops()
		_passive_pulse_tween.tween_property(card_background, "self_modulate", Color(1.38, 1.38, 1.38, 1.0), 0.55).set_trans(Tween.TRANS_SINE)
		_passive_pulse_tween.tween_property(card_background, "self_modulate", Color(0.92, 0.92, 0.92, 1.0), 0.55).set_trans(Tween.TRANS_SINE)


func _pressed() -> void:
	if not disabled:
		AudioManager.play_sfx("card_place", 0.05)
		if current_ghost:
			var tween: Tween = create_tween()
			tween.tween_property(current_ghost, "scale", Vector2(0.92, 0.92), 0.04)
			tween.tween_property(current_ghost, "scale", Vector2(1.12, 1.12), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		card_selected.emit(my_action)


func _create_ghost() -> void:
	var ui_layer: Node = _get_ui_layer()
	if not ui_layer:
		return

	current_ghost = self.duplicate(0) as Control
	_make_ghost_ignore_mouse(current_ghost)
	ui_layer.add_child(current_ghost)

	current_ghost.global_position = self.global_position
	current_ghost.size = self.size
	current_ghost.pivot_offset = self.pivot_offset
	current_ghost.z_index = 100

	self.modulate.a = 0.0

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(current_ghost, "scale", Vector2(1.16, 1.16), 0.14)
	tween.tween_property(current_ghost, "global_position:y", self.global_position.y - 16.0, 0.14)
	tween.tween_property(current_ghost, "rotation_degrees", randf_range(-2.5, 2.5), 0.14)

	var ghost_border: CanvasItem = current_ghost.get_node_or_null("CardBorder") as CanvasItem
	if ghost_border:
		ghost_border.modulate = Color(1.3, 1.3, 1.3)


func _make_ghost_ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	for child: Node in node.get_children():
		_make_ghost_ignore_mouse(child)


func _get_ui_layer() -> Node:
	var parent: Node = get_parent()
	while parent:
		if parent is CanvasLayer:
			return parent
		parent = parent.get_parent()
	return get_tree().current_scene

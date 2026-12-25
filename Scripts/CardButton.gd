extends SoundButton

signal card_hovered(action: ActionData)
signal card_exited()
signal card_selected(action: ActionData)

# --- NODES ---
@onready var title_label: Label = $InnerMargin/VBox/TitleLabel
@onready var cost_label: Label = $InnerMargin/VBox/CostPanel/CostLabel
@onready var type_icon: Label = $InnerMargin/VBox/IconContainer/TypeIcon
@onready var card_border: Panel = $CardBorder
@onready var card_background: Control = $CardBackground

var my_action: ActionData
var current_ghost: Control = null
var _hotkey_label: Label = null

# --- STYLING CONSTANTS ---
const COL_OFFENCE: Color = Color(0.95, 0.18, 0.45, 1.0)
const COL_DEFENCE: Color = Color(0.0, 0.74, 0.95, 1.0)
const FOIL_SHADER: Shader = preload("res://Data/Shaders/foil_sheen.gdshader")


func _ready() -> void:
	super._ready()
	pivot_offset = size / 2.0
	if title_label != null:
		title_label.clip_text = true
		title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not focus_entered.is_connected(_on_focus_entered):
		focus_entered.connect(_on_focus_entered)
	if not focus_exited.is_connected(_on_focus_exited):
		focus_exited.connect(_on_focus_exited)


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
	title_label.text = action.display_name
	title_label.add_theme_font_size_override("font_size", 12 if action.display_name.length() > 13 else 14)
	update_cost_display(action.cost)

	var style: StyleBoxFlat = card_border.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if action.type == ActionData.Type.OFFENCE:
		style.border_color = COL_OFFENCE
		type_icon.text = "⚔️"
		if action.damage > 3:
			type_icon.text = "💥"
	elif action.type == ActionData.Type.DEFENCE:
		style.border_color = COL_DEFENCE
		type_icon.text = "🛡️"
		if action.dodge_value > 0:
			type_icon.text = "💨"

	if action.heal_value > 0:
		type_icon.text = "❤️"
	if action.statuses_to_apply.size() > 0:
		type_icon.text = "☠️"

	var is_foil: bool = CardCollectionStore.is_card_foil(action.display_name)
	if is_foil:
		style.border_color = Color(1.0, 0.85, 0.25)
		style.set_border_width_all(3)
		title_label.modulate = Color(1.0, 0.94, 0.65)
		if card_background != null and DisplayServer.get_name() != "headless":
			var fmat: ShaderMaterial = ShaderMaterial.new()
			fmat.shader = FOIL_SHADER
			fmat.set_shader_parameter("sheen_speed", 0.0 if (SettingsManager != null and SettingsManager.is_reduce_motion()) else 0.9)
			card_background.material = fmat
	else:
		title_label.modulate = Color.WHITE
		if card_background != null:
			card_background.material = null

	style.shadow_color = Color(style.border_color.r, style.border_color.g, style.border_color.b, 0.30)
	style.shadow_size = 5
	card_border.add_theme_stylebox_override("panel", style)

	var cost_style: StyleBoxFlat = UITheme.make_pill_style(
		Color(style.border_color.r, style.border_color.g, style.border_color.b, 0.65),
		UITheme.BG_ALT,
		4,
		4,
		1
	)
	$InnerMargin/VBox/CostPanel.add_theme_stylebox_override("panel", cost_style)


func set_hotkey_hint(key_num: int) -> void:
	if key_num < 1 or key_num > 9:
		if _hotkey_label != null:
			_hotkey_label.visible = false
		return

	if _hotkey_label == null:
		_hotkey_label = Label.new()
		_hotkey_label.name = "HotkeyHint"
		_hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hotkey_label.position = Vector2(6.0, 4.0)
		_hotkey_label.add_theme_font_size_override("font_size", 11)
		_hotkey_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.78))
		_hotkey_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_hotkey_label.add_theme_constant_override("outline_size", 3)
		add_child(_hotkey_label)

	_hotkey_label.text = "[" + str(key_num) + "]"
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
	if not cost_label:
		return
	cost_label.text = str(new_cost) + " SP"
	if new_cost == 0 or (my_action != null and new_cost < my_action.cost):
		cost_label.modulate = Color(0.5, 1.0, 0.5)
	else:
		cost_label.modulate = Color.WHITE


# --- GHOST LOGIC ---

func _on_mouse_entered() -> void:
	if disabled:
		return
	card_hovered.emit(my_action)
	if not is_instance_valid(current_ghost):
		_create_ghost()


func _on_mouse_exited() -> void:
	if has_focus():
		return
	_clear_hover_state()


func _on_focus_entered() -> void:
	if disabled:
		return
	card_hovered.emit(my_action)
	if not is_instance_valid(current_ghost):
		_create_ghost()


func _on_focus_exited() -> void:
	_clear_hover_state()


func _clear_hover_state() -> void:
	card_exited.emit()

	if is_instance_valid(current_ghost):
		current_ghost.queue_free()
		current_ghost = null

	self.modulate.a = 1.0


var _passive_pulse_tween: Tween = null
var _reject_tween: Tween = null
var _reason_tween: Tween = null
var _disabled_reason: String = ""
var _reason_label: Label = null


func set_disabled_reason(reason: String) -> void:
	_disabled_reason = reason


func _gui_input(event: InputEvent) -> void:
	if disabled and event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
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

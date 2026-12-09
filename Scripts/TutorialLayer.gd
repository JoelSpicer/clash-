extends CanvasLayer

@onready var darkener: ColorRect = $Darkener
@onready var message_box: Control = $MessageBox
@onready var sensei_text: RichTextLabel = $MessageBox/MarginContainer/VBoxContainer/SenseiText
@onready var continue_btn: Button = $MessageBox/MarginContainer/VBoxContainer/ContinueButton

var skip_btn: Button
var _hint_label: Label = null
var _spotlight_tween: Tween = null
var _box_tween: Tween = null
var _allow_skip: bool = true

signal tutorial_message_closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	continue_btn.pressed.connect(_on_continue_pressed)

	# Build a clean top-right Skip Tutorial button
	skip_btn = Button.new()
	skip_btn.text = "Skip Tutorial [Esc]"
	skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_btn.offset_left = -180.0
	skip_btn.offset_top = 18.0
	skip_btn.offset_right = -18.0
	skip_btn.offset_bottom = 52.0
	skip_btn.pressed.connect(_on_skip_pressed)
	add_child(skip_btn)

	# Polish MessageBox framing & add keyboard hint
	if message_box != null:
		message_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 16, 12))
	if skip_btn != null:
		skip_btn.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.BORDER_CYAN, UITheme.BG_BTN, 10, 6))
		skip_btn.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.ACCENT_CYAN, UITheme.BG_BTN_HOVER, 10, 6))

	var vb: VBoxContainer = get_node_or_null("MessageBox/MarginContainer/VBoxContainer") as VBoxContainer
	if vb != null:
		_hint_label = Label.new()
		_hint_label.text = "[Space / Enter] Continue   ·   [Esc] Skip"
		_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint_label.add_theme_font_size_override("font_size", 11)
		_hint_label.add_theme_color_override("font_color", Color(0.68, 0.68, 0.68))
		vb.add_child(_hint_label)

	# Initialize Shader default values
	if darkener.material:
		darkener.material.set_shader_parameter("center", Vector2(0.5, 0.5))
		darkener.material.set_shader_parameter("radius_px", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			_on_continue_pressed()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_ESCAPE and _allow_skip:
			_on_skip_pressed()
			get_viewport().set_input_as_handled()


func show_message(
	text: String,
	target_node: Control = null,
	button_text: String = "Continue",
	allow_skip: bool = true
) -> void:
	visible = true
	_allow_skip = allow_skip
	sensei_text.text = "[center]" + text + "[/center]"
	continue_btn.text = button_text
	if skip_btn:
		skip_btn.visible = allow_skip
	if _hint_label:
		_hint_label.text = "[Space / Enter] Continue   ·   [Esc] Skip" if allow_skip else "[Space / Enter] Continue"

	# Pause the background action so the player can read
	get_tree().paused = true

	if DisplayServer.get_name() != "headless" and message_box != null:
		if _box_tween != null and _box_tween.is_valid():
			_box_tween.kill()
		message_box.modulate.a = 0.0
		_box_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_box_tween.tween_property(message_box, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	continue_btn.grab_focus()

	if darkener.material:
		var screen_size: Vector2 = get_viewport().get_visible_rect().size
		darkener.material.set_shader_parameter("screen_size", screen_size)

		if target_node != null:
			_move_spotlight(target_node)
		else:
			if _spotlight_tween and _spotlight_tween.is_valid():
				_spotlight_tween.kill()
			_spotlight_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_spotlight_tween.tween_method(_set_spotlight_radius, darkener.material.get_shader_parameter("radius_px"), 0.0, 0.5)


func _move_spotlight(target_node: Control) -> void:
	var target_radius: float = 200.0

	if target_node.name == "ButtonGrid":
		target_radius = 280.0

	var center_pos: Vector2 = target_node.global_position + (target_node.size / 2.0)
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	var target_uv: Vector2 = center_pos / screen_size

	var start_uv: Vector2 = darkener.material.get_shader_parameter("center")
	var start_rad: float = darkener.material.get_shader_parameter("radius_px")

	if _spotlight_tween and _spotlight_tween.is_valid():
		_spotlight_tween.kill()
	_spotlight_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_spotlight_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_spotlight_tween.tween_method(_set_spotlight_center, start_uv, target_uv, 0.6)
	_spotlight_tween.tween_method(_set_spotlight_radius, start_rad, target_radius, 0.6)


func _set_spotlight_center(uv: Vector2) -> void:
	darkener.material.set_shader_parameter("center", uv)


func _set_spotlight_radius(r: float) -> void:
	darkener.material.set_shader_parameter("radius_px", r)


func _on_continue_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if _spotlight_tween and _spotlight_tween.is_valid():
		_spotlight_tween.kill()
	visible = false
	get_tree().paused = false

	if darkener.material:
		darkener.material.set_shader_parameter("radius_px", 0.0)

	emit_signal("tutorial_message_closed")


func _on_skip_pressed() -> void:
	AudioManager.play_sfx("ui_back")
	if _spotlight_tween and _spotlight_tween.is_valid():
		_spotlight_tween.kill()
	visible = false
	get_tree().paused = false
	if darkener.material:
		darkener.material.set_shader_parameter("radius_px", 0.0)
	TutorialManager.end_tutorial(true)

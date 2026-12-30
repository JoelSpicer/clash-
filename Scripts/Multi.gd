extends Control

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

@onready var host_button: Button = $HostButton
@onready var room_code_label: Label = $RoomCodeLabel
@onready var join_code_input: LineEdit = $JoinCodeInput
@onready var join_button: Button = $JoinButton
@onready var character_dropdown: OptionButton = $CharacterDropdown

var status_label: Label
var local_server_toggle: CheckButton
var _room_input: LineEdit = null
var _gen_room_btn: Button = null
var _timer_toggle: CheckButton = null
var _bo3_toggle: CheckButton = null
var character_roster: Array[String] = []
var _preview_portrait: TextureRect = null
var _preview_sprite: FighterSpritePreview = null
var _preview_name_lbl: Label = null
var _preview_stats_lbl: Label = null
var _header_status_lbl: Label = null
var _last_server_notice: String = ""


func _ready() -> void:
	host_button.hide()
	join_code_input.hide()
	room_code_label.hide()

	join_button.text = "FIND MATCH"
	join_button.pressed.connect(_on_join_pressed)

	_build_modern_lobby_layout()

	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	if not NetworkManager.server_notice_received.is_connected(_on_server_notice_received):
		NetworkManager.server_notice_received.connect(_on_server_notice_received)

	_load_presets_from_folder()
	if character_dropdown != null:
		character_dropdown.item_selected.connect(func(_idx: int) -> void: _update_fighter_preview())
	_update_fighter_preview()

	if OS.get_cmdline_args().has("--server"):
		hide_lobby_ui()
	else:
		_set_status("Ready (" + NetworkManager.get_server_url() + ")", Color(0.8, 0.8, 0.8))


func _make_dark_panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.get_color("surface")
	s.border_color = UITheme.get_color("border_subtle")
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_modern_lobby_layout() -> void:
	var saved_pos: Vector2 = position
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = saved_pos
	clip_contents = true

	var legacy_lbl: Control = get_node_or_null("Label") as Control
	if legacy_lbl != null:
		legacy_lbl.visible = false

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "LobbyMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(root_vb)

	# Header bar
	var hdr_panel: PanelContainer = _make_dark_panel()
	root_vb.add_child(hdr_panel)
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_panel.add_child(hdr_hb)
	var title: Label = Label.new()
	title.text = "ONLINE MULTIPLAYER"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color.WHITE)
	hdr_hb.add_child(title)

	_header_status_lbl = Label.new()
	_header_status_lbl.text = "BETA · v%s · PRESET FIGHTERS ONLY" % NetworkManager.PROTOCOL_VERSION
	_header_status_lbl.add_theme_font_size_override("font_size", 13)
	_header_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	hdr_hb.add_child(_header_status_lbl)

	# 2-column body
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 16)
	root_vb.add_child(body_hb)

	# Left column: Fighter Preview
	var left_panel: PanelContainer = _make_dark_panel()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.clip_contents = true
	body_hb.add_child(left_panel)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vb.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_vb)

	var left_hdr: Label = Label.new()
	left_hdr.text = "SELECTED FIGHTER"
	left_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_hdr.add_theme_font_size_override("font_size", 13)
	left_hdr.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
	left_vb.add_child(left_hdr)

	var active_title: String = RunManager.get_active_title() if RunManager != null else ""
	if active_title != "":
		var title_badge: Label = Label.new()
		title_badge.text = "« %s »" % active_title.to_upper()
		title_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_badge.add_theme_font_size_override("font_size", 13)
		title_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		left_vb.add_child(title_badge)

	_preview_sprite = FighterSpritePreviewScript.new()
	_preview_sprite.custom_minimum_size = Vector2(150, 160)
	_preview_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_vb.add_child(_preview_sprite)

	_preview_portrait = TextureRect.new()
	_preview_portrait.visible = false
	left_vb.add_child(_preview_portrait)

	_preview_name_lbl = Label.new()
	_preview_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_name_lbl.add_theme_font_size_override("font_size", 20)
	_preview_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	left_vb.add_child(_preview_name_lbl)

	_preview_stats_lbl = Label.new()
	_preview_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_stats_lbl.add_theme_font_size_override("font_size", 14)
	_preview_stats_lbl.add_theme_color_override("font_color", Color(0.80, 0.80, 0.80))
	left_vb.add_child(_preview_stats_lbl)

	# Right column: Matchmaking controls
	var right_panel: PanelContainer = _make_dark_panel()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.clip_contents = true
	body_hb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vb)

	var pick_lbl: Label = Label.new()
	pick_lbl.text = "CHOOSE YOUR FIGHTER"
	pick_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_lbl.add_theme_font_size_override("font_size", 13)
	pick_lbl.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
	right_vb.add_child(pick_lbl)

	character_dropdown.reparent(right_vb)
	character_dropdown.custom_minimum_size = Vector2(260, 34)
	character_dropdown.fit_to_longest_item = false
	character_dropdown.clip_text = true
	character_dropdown.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	character_dropdown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	# Private Room Code row
	var room_row: HBoxContainer = HBoxContainer.new()
	room_row.alignment = BoxContainer.ALIGNMENT_CENTER
	room_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(room_row)

	_room_input = LineEdit.new()
	_room_input.placeholder_text = "PUBLIC (OR 4-CHAR ROOM)"
	_room_input.max_length = 4
	_room_input.custom_minimum_size = Vector2(180, 32)
	_room_input.text = NetworkManager.pending_room_code
	room_row.add_child(_room_input)

	_gen_room_btn = Button.new()
	_gen_room_btn.text = "NEW CODE"
	_gen_room_btn.custom_minimum_size = Vector2(88, 32)
	_gen_room_btn.pressed.connect(func() -> void:
		var code: String = NetworkManager.generate_room_code()
		_room_input.text = code
		NetworkManager.pending_room_code = code
		if DisplayServer.get_name() != "headless":
			DisplayServer.clipboard_set(code)
		AudioManager.play_sfx("ui_click")
		_set_status("Room code %s copied to clipboard!" % code, Color(0.55, 1.0, 0.7))
	)
	room_row.add_child(_gen_room_btn)

	# Online rule toggles (Turn Timer + Best-of-3)
	var opt_row: HBoxContainer = HBoxContainer.new()
	opt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	opt_row.add_theme_constant_override("separation", 12)
	right_vb.add_child(opt_row)

	_timer_toggle = CheckButton.new()
	_timer_toggle.text = "20s Timer"
	_timer_toggle.button_pressed = NetworkManager.turn_timer_enabled
	_timer_toggle.toggled.connect(func(on: bool) -> void: NetworkManager.turn_timer_enabled = on)
	opt_row.add_child(_timer_toggle)

	_bo3_toggle = CheckButton.new()
	_bo3_toggle.text = "Best-of-3"
	_bo3_toggle.button_pressed = NetworkManager.bo3_enabled
	_bo3_toggle.toggled.connect(func(on: bool) -> void: NetworkManager.bo3_enabled = on)
	opt_row.add_child(_bo3_toggle)

	join_button.reparent(right_vb)
	join_button.custom_minimum_size = Vector2(260, 42)
	join_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 14)
	right_vb.add_child(status_label)

	local_server_toggle = CheckButton.new()
	local_server_toggle.name = "LocalServerToggle"
	local_server_toggle.text = "Use Local Server (ws://localhost:8080)"
	local_server_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	local_server_toggle.button_pressed = NetworkManager.use_local_server
	local_server_toggle.toggled.connect(_on_local_server_toggled)
	right_vb.add_child(local_server_toggle)


func _update_fighter_preview() -> void:
	if _preview_portrait == null or character_dropdown == null or character_roster.is_empty():
		return
	var idx: int = clampi(character_dropdown.selected, 0, character_roster.size() - 1)
	var preset: PresetCharacter = load(character_roster[idx]) as PresetCharacter
	if preset == null:
		return
	var char_data: CharacterData = ClassFactory.create_from_preset(preset, false)
	if char_data != null:
		if _preview_sprite != null:
			_preview_sprite.set_fighter(char_data, false, &"idle")
		else:
			_preview_portrait.texture = char_data.portrait
		_preview_name_lbl.text = preset.character_name.to_upper()
		var cls_s: String = ClassFactory.class_enum_to_string(char_data.class_type)
		var sig: String = ("\nSignature: " + ", ".join(preset.extra_skills)) if not preset.extra_skills.is_empty() else ""
		_preview_stats_lbl.text = "%s  ·  Lv.%d\nHP: %d  ·  SP: %d  ·  %d Cards%s" % [
			cls_s, preset.level, char_data.max_hp, char_data.max_sp, char_data.deck.size(), sig
		]


func _set_status(message: String, color: Color = Color.WHITE) -> void:
	if status_label:
		status_label.text = message
		status_label.modulate = color


func _set_controls_enabled(enabled: bool) -> void:
	join_button.disabled = not enabled
	character_dropdown.disabled = not enabled
	if local_server_toggle:
		local_server_toggle.disabled = not enabled
	if _room_input:
		_room_input.editable = enabled
	if _gen_room_btn:
		_gen_room_btn.disabled = not enabled
	if _timer_toggle:
		_timer_toggle.disabled = not enabled
	if _bo3_toggle:
		_bo3_toggle.disabled = not enabled


func _on_local_server_toggled(toggled_on: bool) -> void:
	NetworkManager.use_local_server = toggled_on
	_set_status("Ready (" + NetworkManager.get_server_url() + ")", Color.LIGHT_GRAY)


func _load_presets_from_folder() -> void:
	if not character_dropdown:
		return
	character_dropdown.clear()
	character_roster.clear()

	var paths: Array[String] = ContentRegistry.get_enabled_preset_paths("res://Data/Presets")
	if paths.is_empty():
		printerr("ERROR: Could not find character presets in res://Data/Presets")
		_set_status("Error: Could not load character presets.", Color.SALMON)
		return

	for full_path: String in paths:
		var preset: PresetCharacter = load(full_path) as PresetCharacter
		if preset:
			character_roster.append(full_path)
			var drop_text: String = preset.character_name + " (Lv." + str(preset.level) + ")"
			character_dropdown.add_item(drop_text)


func _on_join_pressed() -> void:
	if character_roster.is_empty():
		_set_status("No playable character presets found.", Color.SALMON)
		return

	DebugLog.log("Attempting to connect to the server...")
	_last_server_notice = ""
	_set_controls_enabled(false)
	_set_status("Connecting to " + NetworkManager.get_server_url() + "...", Color.KHAKI)

	var err: Error = NetworkManager.join_server()
	if err != OK:
		_set_controls_enabled(true)
		_set_status("Failed to start connection (Error " + str(err) + ").", Color.SALMON)


func hide_lobby_ui() -> void:
	join_button.hide()
	character_dropdown.hide()
	if local_server_toggle:
		local_server_toggle.hide()


func show_lobby_ui() -> void:
	join_button.show()
	character_dropdown.show()
	if local_server_toggle:
		local_server_toggle.show()
	_set_controls_enabled(true)


# ==========================================
# --- NATIVE MULTIPLAYER SIGNALS ---
# ==========================================

func _on_connected_to_server() -> void:
	DebugLog.log("Boom! We successfully joined the server!")
	hide_lobby_ui()
	NetworkManager.server_verify_protocol.rpc_id(1, NetworkManager.PROTOCOL_VERSION)
	var room_code: String = NetworkManager.sanitize_room_code(_room_input.text if _room_input != null else "")
	NetworkManager.pending_room_code = room_code
	var room_tag: String = ("Room " + room_code) if room_code != "" else "Public Queue"
	_set_status("Connected (%s)! Waiting for opponent..." % room_tag, Color.LIGHT_GREEN)

	var idx: int = clampi(character_dropdown.selected, 0, character_roster.size() - 1)
	var my_char_path: String = character_roster[idx]

	NetworkManager.register_player_in_room.rpc_id(
		1, my_char_path, room_code, NetworkManager.turn_timer_enabled, NetworkManager.bo3_enabled
	)


func _on_server_notice_received(message: String, is_error: bool) -> void:
	_last_server_notice = message
	_set_status(message, Color(1.0, 0.45, 0.45) if is_error else Color(0.85, 0.9, 1.0))


func _on_connection_failed() -> void:
	DebugLog.log("ERROR: Could not reach the server. Is it running?")
	NetworkManager.cancel_connection()
	show_lobby_ui()
	_set_status("Connection failed: could not reach " + NetworkManager.get_server_url(), Color.SALMON)


func _on_server_disconnected() -> void:
	DebugLog.log("ERROR: The server closed the connection.")
	show_lobby_ui()
	if _last_server_notice != "":
		_set_status(_last_server_notice, Color.SALMON)
	else:
		_set_status("Disconnected from server. Click Find Match to retry.", Color.ORANGE)

extends Control

@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var container: HBoxContainer = $ScrollContainer/HBoxContainer

const NODE_SCENE: PackedScene = preload("res://Scenes/UI/MapNode.tscn")


var _node_committed: bool = false
var _map_nodes: Array[Control] = []
var _active_node_btn: Button = null
var _scroll_tween: Tween = null


func _ready() -> void:
	var bg: ColorRect = get_node_or_null("ColorRect") as ColorRect
	if bg != null:
		bg.color = Color(UITheme.BG_ALT, 1.0)
	if scroll_container != null:
		scroll_container.clip_contents = true
		if container != null and container.get_parent() == scroll_container:
			var pad: MarginContainer = MarginContainer.new()
			pad.name = "BracketPad"
			pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pad.add_theme_constant_override("margin_left", 24)
			pad.add_theme_constant_override("margin_right", 24)
			pad.add_theme_constant_override("margin_top", 18)
			pad.add_theme_constant_override("margin_bottom", 18)
			scroll_container.add_child(pad)
			container.reparent(pad)
	_add_run_status_bar()
	_add_nav_hint()
	_generate_map_visuals()


func _add_run_status_bar() -> void:
	var title_lbl: Label = get_node_or_null("Label") as Label
	if title_lbl != null:
		title_lbl.offset_top = 60.0
		title_lbl.offset_bottom = 96.0

	var bar: PanelContainer = PanelContainer.new()
	bar.name = "RunStatusBar"
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_bottom = 52.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.055, 0.055, 0.96)
	st.border_color = Color(0.32, 0.32, 0.32, 1.0)
	st.border_width_bottom = 2
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", st)
	add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	bar.add_child(hb)

	var p: CharacterData = RunManager.player_run_data
	var left_lbl: Label = Label.new()
	if p != null:
		var cls_s: String = ClassFactory.class_enum_to_string(p.class_type).to_upper()
		left_lbl.text = "%s (%s)   ·   HP %d/%d   ·   SP %d/%d" % [
			p.character_name.to_upper(), cls_s, p.current_hp, p.max_hp, p.current_sp, p.max_sp
		]
	else:
		left_lbl.text = "THE CIRCUIT"
	left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_lbl.add_theme_font_size_override("font_size", 16)
	left_lbl.add_theme_color_override("font_color", Color.WHITE)
	hb.add_child(left_lbl)

	var sponsor_name: String = RunManager.active_sponsor.item_name if RunManager.active_sponsor != null else "Independent"
	var eq_count: int = p.equipment.size() if p != null else 0
	var tokens: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data != null else 0
	var right_lbl: Label = Label.new()
	right_lbl.text = "LEAGUE %d  ·  NODE %d/%d  ·  %s  ·  EQ %d  ·  %dT" % [
		RunManager.leagues_completed + 1,
		mini(RunManager.current_map_index + 1, maxi(1, RunManager.tournament_map.size())),
		maxi(1, RunManager.tournament_map.size()),
		sponsor_name,
		eq_count,
		tokens,
	]
	right_lbl.add_theme_font_size_override("font_size", 14)
	right_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	hb.add_child(right_lbl)


func _add_nav_hint() -> void:
	var hint: Label = Label.new()
	hint.name = "MapNavHint"
	hint.text = "◀ / ▶ Scroll Bracket   ·   Enter / Space: Enter Current Node"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -30.0
	hint.offset_bottom = -8.0
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.78, 0.78, 0.78, 0.85))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 3)
	add_child(hint)


func _generate_map_visuals() -> void:
	for child: Node in container.get_children():
		child.queue_free()
	_map_nodes.clear()
	_active_node_btn = null

	var target_node_control: Control = null
	var focusable_buttons: Array[Button] = []

	for i: int in range(RunManager.tournament_map.size()):
		var data: MapNodeData = RunManager.tournament_map[i]
		var node_instance: Control = NODE_SCENE.instantiate() as Control
		container.add_child(node_instance)
		_map_nodes.append(node_instance)

		node_instance.call("setup", data, i)
		node_instance.node_clicked.connect(_on_node_clicked)
		if node_instance.has_signal("node_focused"):
			node_instance.node_focused.connect(_on_node_focused)

		var btn: Button = node_instance.call("get_focus_button") as Button if node_instance.has_method("get_focus_button") else null
		if btn != null and not btn.disabled:
			focusable_buttons.append(btn)
			if i == RunManager.current_map_index:
				_active_node_btn = btn

		if i == RunManager.current_map_index:
			target_node_control = node_instance

	for j: int in range(focusable_buttons.size()):
		var b: Button = focusable_buttons[j]
		if j > 0:
			b.focus_neighbor_left = b.get_path_to(focusable_buttons[j - 1])
		if j + 1 < focusable_buttons.size():
			b.focus_neighbor_right = b.get_path_to(focusable_buttons[j + 1])

	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return

	_draw_connections()

	if target_node_control:
		_scroll_to_node(target_node_control)
	if is_instance_valid(_active_node_btn):
		_active_node_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _node_committed or Pausemenu.visible:
		return
	if event.is_action_pressed("ui_left"):
		scroll_container.scroll_horizontal = maxi(0, scroll_container.scroll_horizontal - 220)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		scroll_container.scroll_horizontal += 220
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused == null and is_instance_valid(_active_node_btn):
			_active_node_btn.grab_focus()
			_on_node_clicked(RunManager.current_map_index)
			get_viewport().set_input_as_handled()


func _on_node_focused(node_control: Control) -> void:
	if is_instance_valid(node_control):
		_scroll_to_node(node_control, 0.3)


func _scroll_to_node(target: Control, duration: float = 0.8) -> void:
	var node_center_x: float = target.position.x + (target.size.x / 2.0)
	var screen_center_x: float = scroll_container.size.x / 2.0
	var final_scroll_x: float = maxf(0.0, node_center_x - screen_center_x)

	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = create_tween()
	_scroll_tween.set_trans(Tween.TRANS_CUBIC)
	_scroll_tween.set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_property(scroll_container, "scroll_horizontal", int(final_scroll_x), duration)


func _draw_connections() -> void:
	var bg_line: Line2D = Line2D.new()
	bg_line.width = 4.0
	bg_line.default_color = Color(0.28, 0.28, 0.28, 0.9)
	container.add_child(bg_line)
	container.move_child(bg_line, 0)

	var prog_line: Line2D = Line2D.new()
	prog_line.width = 6.0
	prog_line.default_color = Color(0.92, 0.92, 0.92, 0.95)
	container.add_child(prog_line)
	container.move_child(prog_line, 1)

	for i: int in range(_map_nodes.size()):
		var ctrl: Control = _map_nodes[i]
		if not is_instance_valid(ctrl):
			continue
		var center: Vector2 = ctrl.position + (ctrl.size / 2.0)
		bg_line.add_point(center)
		if i <= RunManager.current_map_index:
			prog_line.add_point(center)


func _on_node_clicked(index: int) -> void:
	if _node_committed or index < 0 or index >= RunManager.tournament_map.size():
		return
	var data: MapNodeData = RunManager.tournament_map[index]
	if data.is_locked or data.is_completed:
		return
	_node_committed = true
	match data.type:
		MapNodeData.Type.FIGHT, MapNodeData.Type.BOSS:
			_start_fight(data)
		MapNodeData.Type.GYM:
			_enter_gym(data)
		MapNodeData.Type.EVENT:
			_enter_event(data)


func _start_fight(data: MapNodeData) -> void:
	RunManager.start_map_fight(data)


func _enter_gym(_data: MapNodeData) -> void:
	DebugLog.log("Entering Gym...")
	SceneLoader.change_scene("res://Scenes/Gym.tscn")


func _enter_event(_data: MapNodeData) -> void:
	DebugLog.log("Entering Event Room...")
	SceneLoader.change_scene("res://Scenes/EventRoom.tscn")

extends Node
class_name BattleInspectPanel

var inspect_btn: Button
var inspect_popup: Panel
var inspect_grid: GridContainer
var env_button: Button
var env_popup: PanelContainer
var env_title: Label
var env_details: RichTextLabel
var close_env_button: Button
var card_display_scene: PackedScene
var compendium_scene: PackedScene
var overlay_parent: Node
var _active_compendium: Node = null
var _compendium_layer: CanvasLayer = null
var _header_title: Label = null


func setup(
	p_overlay_parent: Node,
	p_inspect_btn: Button,
	p_inspect_popup: Panel,
	p_inspect_grid: GridContainer,
	p_env_button: Button,
	p_env_popup: PanelContainer,
	p_env_title: Label,
	p_env_details: RichTextLabel,
	p_close_env_button: Button,
	p_card_display_scene: PackedScene,
	p_compendium_scene: PackedScene
) -> void:
	overlay_parent = p_overlay_parent
	inspect_btn = p_inspect_btn
	inspect_popup = p_inspect_popup
	inspect_grid = p_inspect_grid
	env_button = p_env_button
	env_popup = p_env_popup
	env_title = p_env_title
	env_details = p_env_details
	close_env_button = p_close_env_button
	card_display_scene = p_card_display_scene
	compendium_scene = p_compendium_scene

	if env_button and env_popup:
		env_button.pressed.connect(toggle_env_popup)
		if close_env_button:
			close_env_button.pressed.connect(func() -> void: env_popup.visible = false)
		if env_details:
			env_details.bbcode_enabled = true
			env_details.fit_content = true
		env_button.text = "LOCATION: " + GameManager.current_environment_name.to_upper()

	if inspect_btn:
		inspect_btn.pressed.connect(toggle_inspect)

	_configure_popup_chrome()


func _configure_popup_chrome() -> void:
	if not inspect_popup:
		return
	inspect_popup.offset_left = -490.0
	inspect_popup.offset_right = 490.0
	inspect_popup.offset_top = -304.0
	inspect_popup.offset_bottom = 304.0
	inspect_popup.pivot_offset = Vector2(490.0, 304.0)

	var header: HBoxContainer = inspect_popup.get_node_or_null("InspectHeader") as HBoxContainer
	if header == null:
		header = HBoxContainer.new()
		header.name = "InspectHeader"
		header.anchor_left = 0.0
		header.anchor_right = 1.0
		header.anchor_top = 0.0
		header.anchor_bottom = 0.0
		header.offset_left = 14.0
		header.offset_top = 10.0
		header.offset_right = -14.0
		header.offset_bottom = 44.0
		header.add_theme_constant_override("separation", 10)
		inspect_popup.add_child(header)

		_header_title = Label.new()
		_header_title.name = "InspectHeaderTitle"
		_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_header_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_header_title.add_theme_font_size_override("font_size", 16)
		_header_title.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
		header.add_child(_header_title)

		var close_btn: Button = Button.new()
		close_btn.name = "InspectCloseBtn"
		close_btn.text = "CLOSE [I]"
		close_btn.custom_minimum_size = Vector2(110.0, 30.0)
		close_btn.pressed.connect(toggle_inspect)
		header.add_child(close_btn)
	else:
		_header_title = header.get_node_or_null("InspectHeaderTitle") as Label


func toggle_inspect() -> void:
	if not inspect_popup or not inspect_btn:
		return
	inspect_popup.visible = not inspect_popup.visible
	_sync_breadcrumb_visibility()
	if inspect_popup.visible:
		inspect_btn.text = "CLOSE INSPECT"
		populate_enemy_deck()
	else:
		inspect_btn.text = "INSPECT OPPONENT"


func toggle_env_popup() -> void:
	if not env_popup:
		return
	env_popup.visible = not env_popup.visible
	_sync_breadcrumb_visibility()
	if env_popup.visible:
		if env_title:
			env_title.text = "ENVIRONMENT: " + GameManager.current_environment_name.to_upper()
		if env_details:
			var txt: String = "[b]Momentum Tracker:[/b] " + str(GameManager.TOTAL_MOMENTUM_SLOTS) + " Slots\n"
			var haz: Dictionary = GameManager.get_active_arena_hazard()
			if not haz.is_empty():
				txt += "[color=#ffd966][b]LEAGUE 2+ HAZARD — %s:[/b][/color] %s\n" % [str(haz["name"]), str(haz["desc"])]
			env_details.text = txt


func _sync_breadcrumb_visibility() -> void:
	if overlay_parent == null:
		return
	var any_open: bool = (inspect_popup != null and inspect_popup.visible) or (env_popup != null and env_popup.visible)
	var bc: Control = overlay_parent.get_node_or_null("ClashBreadcrumbPill") as Control
	if bc != null and any_open:
		bc.visible = false
	var explain_panel: Control = overlay_parent.get_node_or_null("ClashRuleExplainPanel") as Control
	if explain_panel != null and any_open:
		explain_panel.visible = false


func open_compendium() -> void:
	if not compendium_scene or not overlay_parent:
		return
	if is_instance_valid(_active_compendium):
		return
	_compendium_layer = CanvasLayer.new()
	_compendium_layer.name = "HelpCompendiumLayer"
	_compendium_layer.layer = 115
	overlay_parent.add_child(_compendium_layer)
	_active_compendium = compendium_scene.instantiate()
	_active_compendium.set("is_overlay", true)
	var layer_ref: CanvasLayer = _compendium_layer
	_active_compendium.tree_exited.connect(func() -> void:
		if is_instance_valid(layer_ref):
			layer_ref.queue_free()
		if _compendium_layer == layer_ref:
			_compendium_layer = null
		_active_compendium = null
	)
	_compendium_layer.add_child(_active_compendium)


func populate_enemy_deck() -> void:
	if not inspect_grid:
		return
	for child: Node in inspect_grid.get_children():
		child.queue_free()

	var opponent_data: CharacterData = GameManager.p2_data
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		if not multiplayer.is_server():
			var my_id: int = multiplayer.get_unique_id()
			if my_id == GameManager.p2_network_id:
				opponent_data = GameManager.p1_data
	elif overlay_parent and int(overlay_parent.get("active_input_player")) == 2:
		opponent_data = GameManager.p1_data

	if opponent_data == null:
		return

	_configure_popup_chrome()
	var has_banner: bool = _update_inspect_traits_banner(opponent_data)

	var sorted_deck: Array[ActionData] = []
	for card: ActionData in opponent_data.deck:
		if card != null:
			sorted_deck.append(card)
	sorted_deck.sort_custom(func(a: ActionData, b: ActionData) -> bool:
		if int(a.type) != int(b.type):
			return int(a.type) < int(b.type)
		var a_sup: int = 1 if a.is_super else 0
		var b_sup: int = 1 if b.is_super else 0
		if a_sup != b_sup:
			return a_sup < b_sup
		if a.cost != b.cost:
			return a.cost < b.cost
		return a.display_name < b.display_name
	)

	if _header_title != null:
		_header_title.text = "OPPONENT DECK — %s (%d Actions)" % [opponent_data.character_name, sorted_deck.size()]

	var deck_count: int = sorted_deck.size()
	var cols: int = 5
	if deck_count <= 5:
		cols = maxi(1, deck_count)
	elif deck_count == 6:
		cols = 3
	elif deck_count <= 8:
		cols = 4
	else:
		cols = 5

	inspect_grid.columns = cols
	inspect_grid.add_theme_constant_override("h_separation", 14)
	inspect_grid.add_theme_constant_override("v_separation", 12)
	inspect_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var card_w: float = 176.0 if cols >= 5 else 190.0
	var card_h: float = 220.0 if has_banner else 242.0

	for card: ActionData in sorted_deck:
		var card_disp: Control = card_display_scene.instantiate() as Control
		inspect_grid.add_child(card_disp)
		card_disp.call("set_card_data", card)
		card_disp.custom_minimum_size = Vector2(card_w, card_h)
		card_disp.scale = Vector2.ONE
		card_disp.mouse_entered.connect(func() -> void: AudioManager.play_sfx("ui_hover", 0.1))


func _update_inspect_traits_banner(opponent_data: CharacterData) -> bool:
	if not inspect_popup:
		return false
	var scroll: Control = inspect_popup.get_node_or_null("ScrollContainer") as Control
	if scroll:
		scroll.offset_left = 12.0
		scroll.offset_right = -12.0
		scroll.offset_bottom = -12.0
	var banner: PanelContainer = inspect_popup.get_node_or_null("EnemyTraitsBanner") as PanelContainer

	var trait_lines: Array[String] = []
	var has_boss_trait: bool = false
	for eq: EquipmentData in opponent_data.equipment:
		if eq == null:
			continue
		var epithet: Variant = eq.get("boss_epithet")
		if epithet != null and str(epithet) != "":
			has_boss_trait = true
			trait_lines.append("[%s] %s — %s" % [str(epithet), eq.item_name, eq.description])
		else:
			trait_lines.append("%s — %s" % [eq.item_name, eq.description])

	if trait_lines.is_empty():
		if banner:
			banner.visible = false
		if scroll:
			scroll.offset_top = 48.0
		return false

	if banner == null:
		banner = PanelContainer.new()
		banner.name = "EnemyTraitsBanner"
		banner.anchor_left = 0.0
		banner.anchor_right = 1.0
		banner.anchor_top = 0.0
		banner.anchor_bottom = 0.0
		banner.offset_left = 14.0
		banner.offset_top = 48.0
		banner.offset_right = -14.0
		var style: StyleBoxFlat = UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 10, 6)
		banner.add_theme_stylebox_override("panel", style)
		var lbl: Label = Label.new()
		lbl.name = "TraitsText"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		banner.add_child(lbl)
		inspect_popup.add_child(banner)

	var text_lbl: Label = banner.get_node("TraitsText") as Label
	var header: String = "BOSS TRAITS:\n" if has_boss_trait else "OPPONENT EQUIPMENT:\n"
	text_lbl.text = header + "\n".join(trait_lines)
	text_lbl.modulate = Color(1.0, 0.85, 0.55) if has_boss_trait else Color(0.75, 0.9, 1.0)
	var banner_height: float = clampf(34.0 + float(trait_lines.size()) * 22.0, 52.0, 116.0)
	banner.offset_top = 48.0
	banner.offset_bottom = 48.0 + banner_height
	banner.visible = true
	if scroll:
		scroll.offset_top = banner.offset_bottom + 6.0
	return true

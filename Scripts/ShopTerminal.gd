extends Control

@onready var token_label: Label = $MarginContainer/HBoxContainer/LeftPanel/TokenBankLabel
@onready var inventory_list: VBoxContainer = $MarginContainer/HBoxContainer/LeftPanel/ItemList/InventoryList
@onready var item_icon: TextureRect = $MarginContainer/HBoxContainer/RightPanel/ItemIcon
@onready var item_name_label: Label = $MarginContainer/HBoxContainer/RightPanel/ItemName
@onready var item_desc_label: RichTextLabel = $MarginContainer/HBoxContainer/RightPanel/ItemDesc
@onready var buy_btn: Button = $MarginContainer/HBoxContainer/RightPanel/BuyButton

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

@export var resource_catalog: Array[Resource] = []

var selected_index: int = -1
var _item_buttons: Array[Button] = []
var _palette_mode: bool = false
var _selected_palette_idx: int = -1
var _palette_class: CharacterData.ClassType = CharacterData.ClassType.HEAVY
var _mode_toggle_btn: Button = null
var _palette_class_opt: OptionButton = null
var _palette_preview: FighterSpritePreview = null


func _ready() -> void:
	clip_contents = true
	var item_scroll: ScrollContainer = get_node_or_null("MarginContainer/HBoxContainer/LeftPanel/ItemList") as ScrollContainer
	if item_scroll:
		item_scroll.clip_contents = true
		item_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if buy_btn and not buy_btn.pressed.is_connected(_on_buy_pressed):
		buy_btn.pressed.connect(_on_buy_pressed)
	_apply_modern_panel_chrome()
	_refresh_ui()


func _make_dark_card() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = UITheme.get_color("surface")
	st.border_color = UITheme.get_color("border_subtle")
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", st)
	return panel


func _apply_modern_panel_chrome() -> void:
	var outer_margin: MarginContainer = get_node_or_null("MarginContainer") as MarginContainer
	if outer_margin != null:
		outer_margin.add_theme_constant_override("margin_left", 36)
		outer_margin.add_theme_constant_override("margin_right", 36)
		outer_margin.add_theme_constant_override("margin_top", 12)
		outer_margin.add_theme_constant_override("margin_bottom", 16)

	var hbox: HBoxContainer = get_node_or_null("MarginContainer/HBoxContainer") as HBoxContainer
	if hbox == null:
		return
	hbox.add_theme_constant_override("separation", 18)

	var vsep: Control = hbox.get_node_or_null("VSeparator") as Control
	if vsep != null:
		vsep.visible = false

	var left_panel: VBoxContainer = hbox.get_node_or_null("LeftPanel") as VBoxContainer
	var right_panel: VBoxContainer = hbox.get_node_or_null("RightPanel") as VBoxContainer

	if left_panel != null:
		var left_idx: int = left_panel.get_index()
		var left_card: PanelContainer = _make_dark_card()
		left_card.name = "CatalogCard"
		left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left_card.size_flags_stretch_ratio = 1.0
		hbox.add_child(left_card)
		hbox.move_child(left_card, left_idx)
		left_panel.reparent(left_card)
		left_panel.add_theme_constant_override("separation", 10)

		var left_hdr: HBoxContainer = HBoxContainer.new()
		var shop_title: Label = Label.new()
		shop_title.text = "NETWORK TERMINAL"
		shop_title.add_theme_font_size_override("font_size", 16)
		shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_hdr.add_child(shop_title)

		if token_label != null:
			token_label.reparent(left_hdr)
			token_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			token_label.add_theme_font_size_override("font_size", 14)
			token_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))

		_mode_toggle_btn = Button.new()
		_mode_toggle_btn.text = "PALETTES"
		_mode_toggle_btn.custom_minimum_size = Vector2(96, 28)
		_mode_toggle_btn.pressed.connect(func() -> void:
			_palette_mode = not _palette_mode
			_mode_toggle_btn.text = "UNLOCKS" if _palette_mode else "PALETTES"
			if _palette_class_opt != null:
				_palette_class_opt.visible = _palette_mode
			selected_index = -1
			_selected_palette_idx = -1
			AudioManager.play_sfx("ui_click")
			_refresh_ui()
		)
		left_hdr.add_child(_mode_toggle_btn)

		left_panel.add_child(left_hdr)
		left_panel.move_child(left_hdr, 0)

		_palette_class_opt = OptionButton.new()
		_palette_class_opt.visible = false
		_palette_class_opt.add_item("Equip for: Heavy", int(CharacterData.ClassType.HEAVY))
		_palette_class_opt.add_item("Equip for: Patient", int(CharacterData.ClassType.PATIENT))
		_palette_class_opt.add_item("Equip for: Quick", int(CharacterData.ClassType.QUICK))
		_palette_class_opt.add_item("Equip for: Technical", int(CharacterData.ClassType.TECHNICAL))
		if ClassFactory.is_class_enabled(CharacterData.ClassType.ASCENDANT):
			_palette_class_opt.add_item("Equip for: Ascendant", int(CharacterData.ClassType.ASCENDANT))
		if ClassFactory.is_class_enabled(CharacterData.ClassType.SHINOBI):
			_palette_class_opt.add_item("Equip for: Shinobi", int(CharacterData.ClassType.SHINOBI))
		if ClassFactory.is_class_enabled(CharacterData.ClassType.DUELIST):
			_palette_class_opt.add_item("Equip for: Duelist", int(CharacterData.ClassType.DUELIST))
		_palette_class_opt.item_selected.connect(func(idx: int) -> void:
			_palette_class = _palette_class_opt.get_item_id(idx) as CharacterData.ClassType
			_refresh_ui()
		)
		left_panel.add_child(_palette_class_opt)
		left_panel.move_child(_palette_class_opt, 1)

		var sep_l: HSeparator = HSeparator.new()
		left_panel.add_child(sep_l)
		left_panel.move_child(sep_l, 1)

		if inventory_list != null:
			inventory_list.add_theme_constant_override("separation", 8)

	if right_panel != null:
		var right_idx: int = right_panel.get_index()
		var right_card: PanelContainer = _make_dark_card()
		right_card.name = "InspectorCard"
		right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_card.size_flags_stretch_ratio = 1.15
		hbox.add_child(right_card)
		hbox.move_child(right_card, right_idx)
		right_panel.reparent(right_card)
		right_panel.alignment = BoxContainer.ALIGNMENT_BEGIN
		right_panel.add_theme_constant_override("separation", 12)

		var detail_hdr: Label = Label.new()
		detail_hdr.text = "DATA PACKET INSPECTOR"
		detail_hdr.add_theme_font_size_override("font_size", 13)
		detail_hdr.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
		right_panel.add_child(detail_hdr)
		right_panel.move_child(detail_hdr, 0)

		var sep_r: HSeparator = HSeparator.new()
		right_panel.add_child(sep_r)
		right_panel.move_child(sep_r, 1)

		if item_icon != null:
			item_icon.custom_minimum_size = Vector2(140, 140)
			item_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_palette_preview = FighterSpritePreviewScript.new()
			_palette_preview.custom_minimum_size = Vector2(150, 150)
			_palette_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_palette_preview.visible = false
			right_panel.add_child(_palette_preview)
			right_panel.move_child(_palette_preview, item_icon.get_index() + 1)
		if item_name_label != null:
			item_name_label.add_theme_font_size_override("font_size", 24)
		if buy_btn != null:
			buy_btn.custom_minimum_size = Vector2(0, 44)


func _refresh_ui() -> void:
	if RunManager.meta_data == null:
		return
	token_label.text = "CIRCUIT TOKENS: " + str(RunManager.meta_data.circuit_tokens)

	for child: Node in inventory_list.get_children():
		inventory_list.remove_child(child)
		child.queue_free()
	_item_buttons.clear()

	if _palette_mode:
		if item_icon != null:
			item_icon.visible = false
		if _palette_preview != null:
			_palette_preview.visible = true
		var eq_id: String = PaletteCatalog.get_equipped_palette_id(_palette_class)
		for i: int in range(PaletteCatalog.PALETTES.size()):
			var pal: Dictionary = PaletteCatalog.PALETTES[i]
			var pid: String = str(pal["id"])
			var owned: bool = PaletteCatalog.is_unlocked(pid)
			var is_eq: bool = (pid == eq_id)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(0, 44)
			btn.text = "%s [%s]" % [str(pal["name"]), "EQUIPPED" if is_eq else ("OWNED" if owned else "%dT" % int(pal["cost"]))]
			btn.focus_mode = Control.FOCUS_ALL
			var cap_i: int = i
			btn.pressed.connect(func() -> void: _select_palette(cap_i, true))
			inventory_list.add_child(btn)
			_item_buttons.append(btn)
		if _selected_palette_idx < 0 or _selected_palette_idx >= PaletteCatalog.PALETTES.size():
			_selected_palette_idx = 0
		_select_palette(_selected_palette_idx, false)
		return

	if item_icon != null:
		item_icon.visible = true
	if _palette_preview != null:
		_palette_preview.visible = false

	var first_unowned_idx: int = -1
	for i: int in range(resource_catalog.size()):
		var res: Resource = resource_catalog[i]
		if not res:
			continue

		var display_name: String = _get_res_name(res)
		var cost: int = int(res.get("shop_cost")) if "shop_cost" in res else 0
		var is_owned: bool = _check_if_owned(res)
		if not is_owned and first_unowned_idx == -1:
			first_unowned_idx = i

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 50)
		btn.text = display_name + (" [OWNED]" if is_owned else " [" + str(cost) + "T]")
		btn.modulate = Color(0.65, 0.85, 0.65, 0.85) if is_owned else Color.WHITE
		btn.focus_mode = Control.FOCUS_ALL

		var item_idx: int = i
		btn.pressed.connect(func() -> void: _select_item(item_idx, true))
		btn.focus_entered.connect(func() -> void: _select_item(item_idx, false))
		inventory_list.add_child(btn)
		_item_buttons.append(btn)

	for j: int in range(_item_buttons.size()):
		var b: Button = _item_buttons[j]
		if j > 0:
			b.focus_neighbor_top = b.get_path_to(_item_buttons[j - 1])
		if j + 1 < _item_buttons.size():
			b.focus_neighbor_bottom = b.get_path_to(_item_buttons[j + 1])
		if buy_btn:
			b.focus_neighbor_right = b.get_path_to(buy_btn)

	if selected_index == -1:
		var auto_idx: int = first_unowned_idx if first_unowned_idx != -1 else (0 if not resource_catalog.is_empty() else -1)
		if auto_idx != -1:
			_select_item(auto_idx, false)
		else:
			_clear_preview()


func _unhandled_input(event: InputEvent) -> void:
	if Pausemenu.visible or not is_visible_in_tree():
		return
	if event is InputEventJoypadButton:
		var joy: InputEventJoypadButton = event as InputEventJoypadButton
		if joy.pressed and joy.button_index == JOY_BUTTON_X and buy_btn and not buy_btn.disabled:
			_on_buy_pressed()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_B and buy_btn and not buy_btn.disabled:
		_on_buy_pressed()
		get_viewport().set_input_as_handled()
	elif (key_event.keycode == KEY_UP or key_event.keycode == KEY_DOWN) and get_viewport().gui_get_focus_owner() == null and not _item_buttons.is_empty():
		_item_buttons[0].grab_focus()
		get_viewport().set_input_as_handled()


func _get_res_name(res: Resource) -> String:
	if "item_name" in res:
		return str(res.get("item_name"))
	if "class_type" in res:
		var ctype: int = int(res.get("class_type"))
		return str(CharacterData.ClassType.keys()[ctype]).capitalize()
	return "Unknown Item"


func _check_if_owned(res: Resource) -> bool:
	if RunManager.meta_data == null:
		return false
	var id: String = _get_res_name(res)
	if res is SponsorData:
		return id in RunManager.meta_data.unlocked_sponsors
	if "class_type" in res:
		return id in RunManager.meta_data.unlocked_classes
	return false


func _select_item(index: int, play_sfx: bool = true) -> void:
	if index < 0 or index >= resource_catalog.size() or RunManager.meta_data == null:
		return
	if play_sfx:
		AudioManager.play_sfx("ui_click")
	selected_index = index
	if buy_btn and index >= 0 and index < _item_buttons.size():
		buy_btn.focus_neighbor_left = buy_btn.get_path_to(_item_buttons[index])
	var res: Resource = resource_catalog[index]

	item_name_label.text = _get_res_name(res)

	if "description" in res:
		item_desc_label.text = str(res.get("description"))
	elif "passive_description" in res:
		item_desc_label.text = str(res.get("passive_description"))
	else:
		item_desc_label.text = ""

	if "icon" in res:
		item_icon.texture = res.get("icon") as Texture2D
	elif "portrait" in res:
		item_icon.texture = res.get("portrait") as Texture2D
	else:
		item_icon.texture = null

	var cost: int = int(res.get("shop_cost")) if "shop_cost" in res else 0

	if _check_if_owned(res):
		buy_btn.disabled = true
		buy_btn.text = "ALREADY OWNED"
	elif RunManager.meta_data.circuit_tokens >= cost:
		buy_btn.disabled = false
		buy_btn.text = "AUTHORIZE TRANSFER (" + str(cost) + "T)"
	else:
		buy_btn.disabled = true
		buy_btn.text = "INSUFFICIENT FUNDS"


func _select_palette(index: int, play_sfx: bool = true) -> void:
	if index < 0 or index >= PaletteCatalog.PALETTES.size() or RunManager.meta_data == null:
		return
	if play_sfx:
		AudioManager.play_sfx("ui_click")
	_selected_palette_idx = index
	var pal: Dictionary = PaletteCatalog.PALETTES[index]
	var pid: String = str(pal["id"])
	item_name_label.text = str(pal["name"])
	item_desc_label.text = str(pal.get("desc", ""))
	if _palette_preview != null:
		var preview_col: Color = PaletteCatalog.to_color(pal.get("rim", []) as Array)
		_palette_preview.set_class_sprite(_palette_class, false, &"idle", null, preview_col)
	var owned: bool = PaletteCatalog.is_unlocked(pid)
	var is_eq: bool = (pid == PaletteCatalog.get_equipped_palette_id(_palette_class))
	if is_eq:
		buy_btn.disabled = true
		buy_btn.text = "EQUIPPED"
	elif owned:
		buy_btn.disabled = false
		buy_btn.text = "EQUIP PALETTE"
	elif RunManager.meta_data.circuit_tokens >= int(pal["cost"]):
		buy_btn.disabled = false
		buy_btn.text = "UNLOCK PALETTE (%dT)" % int(pal["cost"])
	else:
		buy_btn.disabled = true
		buy_btn.text = "INSUFFICIENT FUNDS"


func _on_buy_pressed() -> void:
	if _palette_mode:
		if _selected_palette_idx < 0 or _selected_palette_idx >= PaletteCatalog.PALETTES.size() or RunManager.meta_data == null:
			return
		var pal: Dictionary = PaletteCatalog.PALETTES[_selected_palette_idx]
		var pid: String = str(pal["id"])
		if not PaletteCatalog.is_unlocked(pid):
			if PaletteCatalog.unlock_palette(pid, RunManager.meta_data):
				PaletteCatalog.equip_palette(_palette_class, pid)
				AudioManager.play_sfx("coin_spend", 0.04)
		else:
			PaletteCatalog.equip_palette(_palette_class, pid)
			AudioManager.play_sfx("ui_confirm")
		_refresh_ui()
		return
	if selected_index < 0 or selected_index >= resource_catalog.size() or RunManager.meta_data == null:
		return
	var res: Resource = resource_catalog[selected_index]
	if _check_if_owned(res):
		return
	var cost: int = int(res.get("shop_cost")) if "shop_cost" in res else 0
	var id: String = _get_res_name(res)

	if RunManager.meta_data.circuit_tokens >= cost:
		AudioManager.play_sfx("coin_spend", 0.04)
		RunManager.meta_data.circuit_tokens -= cost

		if res is SponsorData:
			RunManager.meta_data.unlocked_sponsors.append(id)
		else:
			RunManager.meta_data.unlocked_classes.append(id)

		RunManager._save_global_data()
		RunManager.check_achievements()
		selected_index = -1
		_refresh_ui()


func _clear_preview() -> void:
	item_name_label.text = "SELECT DATA PACKET"
	item_desc_label.text = ""
	item_icon.texture = null
	buy_btn.disabled = true
	buy_btn.text = "AWAITING SELECTION"

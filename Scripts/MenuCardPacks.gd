extends Control

var _tokens_lbl: Label = null
var _dust_lbl: Label = null
var _owned_lbl: Label = null
var _free_lbl: Label = null
var _std_btn: Button = null
var _off_btn: Button = null
var _def_btn: Button = null
var _reveal_status_lbl: Label = null
var _reveal_hb: HBoxContainer = null
var _collection_vb: VBoxContainer = null
var _filter_btns: Array[Button] = []
var _filter_mode: String = "ALL"


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_all()


func _make_panel(border_col: Color = Color(0.28, 0.28, 0.34, 1.0)) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.067, 0.067, 0.08, 0.96)
	s.border_color = border_col
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 6)
	margin.add_child(root_vb)

	# Header bar
	var hdr_panel: PanelContainer = _make_panel()
	root_vb.add_child(hdr_panel)
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 14)
	hdr_panel.add_child(hdr_hb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "CARD PACKS & COLLECTION"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 16)
	hdr_hb.add_child(title_lbl)

	_owned_lbl = Label.new()
	_owned_lbl.add_theme_font_size_override("font_size", 12)
	_owned_lbl.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	hdr_hb.add_child(_owned_lbl)

	_dust_lbl = Label.new()
	_dust_lbl.add_theme_font_size_override("font_size", 12)
	_dust_lbl.add_theme_color_override("font_color", Color(0.65, 0.95, 0.78))
	hdr_hb.add_child(_dust_lbl)

	_tokens_lbl = Label.new()
	_tokens_lbl.add_theme_font_size_override("font_size", 13)
	_tokens_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	hdr_hb.add_child(_tokens_lbl)

	# 2-column body
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(body_hb)

	# Left column: Pack Shop & 3-Card Reveal
	var left_panel: PanelContainer = _make_panel()
	left_panel.custom_minimum_size = Vector2(360, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(left_panel)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_vb)

	var pack_hdr: Label = Label.new()
	pack_hdr.text = "OPEN BOOSTER PACKS (3 CARDS)"
	pack_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pack_hdr.add_theme_font_size_override("font_size", 13)
	pack_hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	left_vb.add_child(pack_hdr)

	_free_lbl = Label.new()
	_free_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_free_lbl.add_theme_font_size_override("font_size", 11)
	_free_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.7))
	left_vb.add_child(_free_lbl)

	_std_btn = Button.new()
	_std_btn.custom_minimum_size = Vector2(0, 32)
	_std_btn.add_theme_font_size_override("font_size", 12)
	_std_btn.pressed.connect(func() -> void: _on_buy_pack("standard"))
	left_vb.add_child(_std_btn)

	_off_btn = Button.new()
	_off_btn.custom_minimum_size = Vector2(0, 32)
	_off_btn.add_theme_font_size_override("font_size", 12)
	_off_btn.pressed.connect(func() -> void: _on_buy_pack("offence"))
	left_vb.add_child(_off_btn)

	_def_btn = Button.new()
	_def_btn.custom_minimum_size = Vector2(0, 32)
	_def_btn.add_theme_font_size_override("font_size", 12)
	_def_btn.pressed.connect(func() -> void: _on_buy_pack("defence"))
	left_vb.add_child(_def_btn)

	var rates_lbl: Label = Label.new()
	rates_lbl.text = "Super: 6% · Foil: 3% (All Cards) · Dupes = Dust (4:1 Craft)"
	rates_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rates_lbl.add_theme_font_size_override("font_size", 10)
	rates_lbl.add_theme_color_override("font_color", Color(0.7, 0.75, 0.82))
	left_vb.add_child(rates_lbl)

	left_vb.add_child(HSeparator.new())

	_reveal_status_lbl = Label.new()
	_reveal_status_lbl.text = "Select a pack above to reveal 3 cards."
	_reveal_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reveal_status_lbl.add_theme_font_size_override("font_size", 11)
	left_vb.add_child(_reveal_status_lbl)

	_reveal_hb = HBoxContainer.new()
	_reveal_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reveal_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_reveal_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(_reveal_hb)

	# Right column: Collection & Dust Crafting
	var right_panel: PanelContainer = _make_panel()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vb)

	var filter_hb: HBoxContainer = HBoxContainer.new()
	filter_hb.add_theme_constant_override("separation", 4)
	right_vb.add_child(filter_hb)

	for fkey: String in ["ALL", "OWNED", "MISSING", "FOIL", "OFF", "DEF"]:
		var fb: Button = Button.new()
		fb.text = fkey
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 26)
		fb.add_theme_font_size_override("font_size", 11)
		var cap_key: String = fkey
		fb.pressed.connect(func() -> void:
			_filter_mode = cap_key
			AudioManager.play_sfx("ui_click")
			_refresh_collection()
		)
		filter_hb.add_child(fb)
		_filter_btns.append(fb)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(scroll)

	_collection_vb = VBoxContainer.new()
	_collection_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_vb.add_theme_constant_override("separation", 4)
	scroll.add_child(_collection_vb)


func _on_buy_pack(pack_type: String) -> void:
	var res: Dictionary = CardCollectionStore.open_pack(pack_type, true)
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx("error")
		if _reveal_status_lbl != null:
			_reveal_status_lbl.text = str(res.get("error", "Cannot open pack."))
			_reveal_status_lbl.modulate = Color(1.0, 0.45, 0.45)
		return

	AudioManager.play_sfx("ui_confirm")
	_show_revealed_cards(res)
	_refresh_all()


func _show_revealed_cards(res: Dictionary) -> void:
	for c: Node in _reveal_hb.get_children():
		c.queue_free()

	var cards: Array = res.get("cards", []) as Array
	var dust_gain: int = int(res.get("total_dust_gained", 0))
	var bonus_t: int = int(res.get("total_bonus_tokens", 0))
	if _reveal_status_lbl != null:
		var extra: String = ""
		if dust_gain > 0:
			extra += " · +%d Dust" % dust_gain
		if bonus_t > 0:
			extra += " · +%dT Foil Bonus!" % bonus_t
		_reveal_status_lbl.text = "Opened %d cards%s" % [cards.size(), extra]
		_reveal_status_lbl.modulate = Color(0.85, 0.95, 1.0)

	for i: int in range(cards.size()):
		var entry: Dictionary = cards[i] as Dictionary
		var is_foil: bool = bool(entry.get("is_foil", false))
		var is_off: bool = bool(entry.get("is_offence", true))
		var bcol: Color = Color(1.0, 0.85, 0.25) if is_foil else (Color(1.0, 0.45, 0.45) if is_off else Color(0.45, 0.7, 1.0))
		var card_panel: PanelContainer = _make_panel(bcol)
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_reveal_hb.add_child(card_panel)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 4)
		card_panel.add_child(cvb)

		var tag_lbl: Label = Label.new()
		var tags: Array[String] = []
		if is_foil:
			tags.append("✦ FOIL")
		if bool(entry.get("is_super", false)):
			tags.append("★ SUPER")
		if bool(entry.get("is_new", false)):
			tags.append("NEW!")
		else:
			tags.append("+%dD" % int(entry.get("dust_gained", 0)))
		tag_lbl.text = " ".join(tags)
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35) if is_foil else Color(0.65, 1.0, 0.75))
		cvb.add_child(tag_lbl)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(entry.get("name", "Card"))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 11)
		cvb.add_child(name_lbl)

		card_panel.modulate.a = 0.0
		card_panel.scale = Vector2(0.85, 0.85)
		var tw: Tween = card_panel.create_tween()
		tw.tween_interval(float(i) * 0.09)
		tw.tween_property(card_panel, "modulate:a", 1.0, 0.18)
		tw.parallel().tween_property(card_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_all() -> void:
	var store: Dictionary = CardCollectionStore.load_store()
	var tokens: int = RunManager.meta_data.circuit_tokens if (RunManager != null and RunManager.meta_data != null) else 0
	var dust: int = int(store.get("dust", 0))
	var free_p: int = int(store.get("free_packs", 0))
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var owned_count: int = 0
	var foil_count: int = 0
	for a: ActionData in all_actions:
		if CardCollectionStore.is_card_owned(a.display_name):
			owned_count += 1
		if CardCollectionStore.is_card_foil(a.display_name):
			foil_count += 1

	if _tokens_lbl:
		_tokens_lbl.text = "TOKENS: %dT" % tokens
	if _dust_lbl:
		_dust_lbl.text = "DUST: %d" % dust
	if _owned_lbl:
		var dev_tag: String = " [DEV ALL]" if CardCollectionStore.is_dev_unlock_all_active() else ""
		_owned_lbl.text = "OWNED: %d/%d · FOIL: %d%s" % [owned_count, all_actions.size(), foil_count, dev_tag]
	if _free_lbl:
		_free_lbl.text = "FREE STARTER PACKS AVAILABLE: %d" % free_p if free_p > 0 else "Earn Circuit Tokens in any mode to buy packs"

	if _std_btn:
		_std_btn.text = "STANDARD PACK (FREE!)" if free_p > 0 else "STANDARD PACK (2T)"
	if _off_btn:
		_off_btn.text = "OFFENCE PACK (3T)"
	if _def_btn:
		_def_btn.text = "DEFENCE PACK (3T)"

	_refresh_collection()


func _refresh_collection() -> void:
	for fb: Button in _filter_btns:
		fb.modulate = Color(1.0, 0.88, 0.35) if fb.text == _filter_mode else Color.WHITE

	for c: Node in _collection_vb.get_children():
		c.queue_free()

	var store: Dictionary = CardCollectionStore.load_store()
	var dust: int = int(store.get("dust", 0))
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()

	for a: ActionData in all_actions:
		var owned: bool = CardCollectionStore.is_card_owned(a.display_name)
		var foil: bool = CardCollectionStore.is_card_foil(a.display_name)
		if _filter_mode == "OWNED" and not owned:
			continue
		if _filter_mode == "MISSING" and owned:
			continue
		if _filter_mode == "FOIL" and not foil:
			continue
		if _filter_mode == "OFF" and a.type != ActionData.Type.OFFENCE:
			continue
		if _filter_mode == "DEF" and a.type != ActionData.Type.DEFENCE:
			continue

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_collection_vb.add_child(row)

		var name_lbl: Label = Label.new()
		var prefix: String = "✦ " if foil else ("★ " if a.is_super else "")
		name_lbl.text = prefix + a.display_name
		name_lbl.custom_minimum_size = Vector2(175, 0)
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 12)
		if foil:
			name_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
		elif not owned:
			name_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		row.add_child(name_lbl)

		var info_lbl: Label = Label.new()
		var kind_s: String = "OFF" if a.type == ActionData.Type.OFFENCE else "DEF"
		var stat_s: String = "DMG %d" % a.damage if a.type == ActionData.Type.OFFENCE else "BLK %d/DDG %d" % [a.block_value, a.dodge_value]
		info_lbl.text = "%s · %dSP · %s" % [kind_s, a.cost, stat_s]
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.clip_text = true
		info_lbl.add_theme_font_size_override("font_size", 11)
		info_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
		row.add_child(info_lbl)

		if owned:
			var own_lbl: Label = Label.new()
			own_lbl.text = "FOIL" if foil else "OWNED"
			own_lbl.custom_minimum_size = Vector2(96, 0)
			own_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			own_lbl.add_theme_font_size_override("font_size", 11)
			own_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35) if foil else Color(0.55, 0.95, 0.65))
			row.add_child(own_lbl)
		else:
			var craft_cost: int = CardCollectionStore.get_craft_cost(a)
			var craft_btn: Button = Button.new()
			craft_btn.text = "CRAFT (%dD)" % craft_cost
			craft_btn.custom_minimum_size = Vector2(96, 24)
			craft_btn.disabled = dust < craft_cost
			craft_btn.add_theme_font_size_override("font_size", 11)
			var cap_name: String = a.display_name
			craft_btn.pressed.connect(func() -> void:
				var cres: Dictionary = CardCollectionStore.craft_card(cap_name)
				if bool(cres.get("ok", false)):
					AudioManager.play_sfx("ui_confirm")
					_refresh_all()
				else:
					AudioManager.play_sfx("error")
			)
			row.add_child(craft_btn)

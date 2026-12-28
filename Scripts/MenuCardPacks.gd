extends Control

var _tokens_lbl: Label = null
var _dust_lbl: Label = null
var _owned_lbl: Label = null
var _free_lbl: Label = null
var _std_btn: Button = null
var _off_btn: Button = null
var _def_btn: Button = null
var _ki_btn: Button = null
var _ninja_btn: Button = null
var _rates_lbl: Label = null
var _reveal_status_lbl: Label = null
var _reveal_all_btn: Button = null
var _reveal_hb: HBoxContainer = null
var _deal_lbl: Label = null
var _deal_btn: Button = null
var _collection_vb: VBoxContainer = null
var _filter_btns: Array[Button] = []
var _filter_mode: String = "ALL"
var _pending_flips: Array[Callable] = []
var _unrevealed_count: int = 0


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_all()


func _make_panel(border_col: Color = Color(0.0, 0.76, 0.90, 0.72)) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.038, 0.050, 0.095, 0.94)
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
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 5)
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
	title_lbl.add_theme_font_size_override("font_size", 15)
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

	# Left column: Pack Shop & 3-Card Click-to-Flip Reveal
	var left_panel: PanelContainer = _make_panel()
	left_panel.custom_minimum_size = Vector2(360, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(left_panel)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 5)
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
	_std_btn.custom_minimum_size = Vector2(0, 30)
	_std_btn.add_theme_font_size_override("font_size", 12)
	_std_btn.pressed.connect(func() -> void: _on_buy_pack("standard"))
	left_vb.add_child(_std_btn)

	_off_btn = Button.new()
	_off_btn.custom_minimum_size = Vector2(0, 30)
	_off_btn.add_theme_font_size_override("font_size", 12)
	_off_btn.pressed.connect(func() -> void: _on_buy_pack("offence"))
	left_vb.add_child(_off_btn)

	_def_btn = Button.new()
	_def_btn.custom_minimum_size = Vector2(0, 30)
	_def_btn.add_theme_font_size_override("font_size", 12)
	_def_btn.pressed.connect(func() -> void: _on_buy_pack("defence"))
	left_vb.add_child(_def_btn)

	_ki_btn = Button.new()
	_ki_btn.name = "KiBoosterPackBtn"
	_ki_btn.custom_minimum_size = Vector2(0, 30)
	_ki_btn.add_theme_font_size_override("font_size", 12)
	_ki_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_ki_btn.pressed.connect(func() -> void: _on_buy_pack("ki_booster"))
	left_vb.add_child(_ki_btn)

	_ninja_btn = Button.new()
	_ninja_btn.name = "NinjaBoosterPackBtn"
	_ninja_btn.custom_minimum_size = Vector2(0, 30)
	_ninja_btn.add_theme_font_size_override("font_size", 12)
	_ninja_btn.add_theme_color_override("font_color", Color(0.80, 0.56, 1.0))
	_ninja_btn.pressed.connect(func() -> void: _on_buy_pack("ninja_booster"))
	left_vb.add_child(_ninja_btn)

	_rates_lbl = Label.new()
	_rates_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rates_lbl.add_theme_font_size_override("font_size", 10)
	_rates_lbl.add_theme_color_override("font_color", Color(0.7, 0.75, 0.82))
	left_vb.add_child(_rates_lbl)

	left_vb.add_child(HSeparator.new())

	var rev_row: HBoxContainer = HBoxContainer.new()
	rev_row.add_theme_constant_override("separation", 6)
	left_vb.add_child(rev_row)

	_reveal_status_lbl = Label.new()
	_reveal_status_lbl.text = "Select a pack above to open 3 cards."
	_reveal_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reveal_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reveal_status_lbl.add_theme_font_size_override("font_size", 11)
	rev_row.add_child(_reveal_status_lbl)

	_reveal_all_btn = Button.new()
	_reveal_all_btn.text = "REVEAL ALL"
	_reveal_all_btn.custom_minimum_size = Vector2(84, 24)
	_reveal_all_btn.add_theme_font_size_override("font_size", 10)
	_reveal_all_btn.visible = false
	_reveal_all_btn.pressed.connect(_on_reveal_all_pressed)
	rev_row.add_child(_reveal_all_btn)

	_reveal_hb = HBoxContainer.new()
	_reveal_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reveal_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_reveal_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(_reveal_hb)

	# Right column: Daily Featured Deal + Collection & Dust Crafting
	var right_panel: PanelContainer = _make_panel()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 5)
	right_panel.add_child(right_vb)

	var deal_hb: HBoxContainer = HBoxContainer.new()
	deal_hb.name = "DailyDealRow"
	deal_hb.add_theme_constant_override("separation", 8)
	right_vb.add_child(deal_hb)

	_deal_lbl = Label.new()
	_deal_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deal_lbl.clip_text = true
	_deal_lbl.add_theme_font_size_override("font_size", 12)
	_deal_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	deal_hb.add_child(_deal_lbl)

	_deal_btn = Button.new()
	_deal_btn.custom_minimum_size = Vector2(118, 24)
	_deal_btn.add_theme_font_size_override("font_size", 11)
	_deal_btn.pressed.connect(_on_buy_daily_deal)
	deal_hb.add_child(_deal_btn)

	var filter_hb: HBoxContainer = HBoxContainer.new()
	filter_hb.add_theme_constant_override("separation", 4)
	right_vb.add_child(filter_hb)

	for fkey: String in ["ALL", "OWNED", "MISSING", "FOIL", "OFF", "DEF"]:
		var fb: Button = Button.new()
		fb.text = fkey
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 24)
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
	if _unrevealed_count > 0:
		AudioManager.play_sfx("error")
		return
	var res: Dictionary = CardCollectionStore.open_pack(pack_type, true)
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx("error")
		if _reveal_status_lbl != null:
			_reveal_status_lbl.text = str(res.get("error", "Cannot open pack."))
			_reveal_status_lbl.modulate = Color(1.0, 0.45, 0.45)
		return

	AudioManager.play_sfx("card_shuffle", 0.04)
	var milestones: Array[Dictionary] = CardCollectionStore.evaluate_milestones()
	_show_revealed_cards(res, milestones)
	_refresh_all()


func _on_buy_daily_deal() -> void:
	var res: Dictionary = CardCollectionStore.buy_daily_deal()
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx("error")
		if _reveal_status_lbl != null:
			_reveal_status_lbl.text = str(res.get("error", "Cannot claim deal."))
			_reveal_status_lbl.modulate = Color(1.0, 0.45, 0.45)
		return
	AudioManager.play_sfx("coin_spend", 0.04)
	var milestones: Array[Dictionary] = CardCollectionStore.evaluate_milestones()
	if _reveal_status_lbl != null:
		var msg: String = "Claimed Daily Deal: %s!" % str(res.get("name", ""))
		if not milestones.is_empty():
			msg += " · Milestone: +%d Pack!" % int(milestones[0].get("packs", 1))
		_reveal_status_lbl.text = msg
		_reveal_status_lbl.modulate = Color(0.65, 1.0, 0.78)
	_refresh_all()


func _show_revealed_cards(res: Dictionary, milestones: Array[Dictionary]) -> void:
	_pending_flips.clear()
	for c: Node in _reveal_hb.get_children():
		c.queue_free()

	var cards: Array = res.get("cards", []) as Array
	_unrevealed_count = cards.size()
	_update_pack_buttons_locked()
	var dust_gain: int = int(res.get("total_dust_gained", 0))
	var bonus_t: int = int(res.get("total_bonus_tokens", 0))
	if _reveal_status_lbl != null:
		var extra: String = ""
		if dust_gain > 0:
			extra += " · +%d Dust" % dust_gain
		if bonus_t > 0:
			extra += " · +%dT Foil!" % bonus_t
		if not milestones.is_empty():
			extra += " · Milestone +%d Pack!" % int(milestones[0].get("packs", 1))
		_reveal_status_lbl.text = "Click cards to flip!%s" % extra
		_reveal_status_lbl.modulate = Color(0.85, 0.95, 1.0)
	if _reveal_all_btn != null:
		_reveal_all_btn.visible = true

	for i: int in range(cards.size()):
		var entry: Dictionary = cards[i] as Dictionary
		var is_foil: bool = bool(entry.get("is_foil", false))
		var is_super: bool = bool(entry.get("is_super", false))
		var is_off: bool = bool(entry.get("is_offence", true))
		var hint_col: Color = Color(1.0, 0.85, 0.25) if is_foil else (Color.WHITE if is_super else Color(0.4, 0.42, 0.5))

		var card_btn: Button = Button.new()
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var back_style: StyleBoxFlat = StyleBoxFlat.new()
		back_style.bg_color = Color(0.11, 0.12, 0.16, 0.96)
		back_style.border_color = hint_col
		back_style.set_border_width_all(3 if (is_foil or is_super) else 2)
		back_style.set_corner_radius_all(5)
		card_btn.add_theme_stylebox_override("normal", back_style)
		card_btn.text = "✦ ?" if is_foil else ("★ ?" if is_super else "?")
		card_btn.add_theme_font_size_override("font_size", 22)
		_reveal_hb.add_child(card_btn)

		var flipped: Array[bool] = [false]
		var do_flip: Callable = func() -> void:
			if flipped[0] or not is_instance_valid(card_btn):
				return
			flipped[0] = true
			_unrevealed_count = maxi(0, _unrevealed_count - 1)
			if _unrevealed_count == 0:
				_pending_flips.clear()
				if _reveal_all_btn != null:
					_reveal_all_btn.visible = false
				_update_pack_buttons_locked()
			if is_foil or is_super:
				AudioManager.play_sfx("foil_reveal", 0.04)
			else:
				AudioManager.play_sfx("card_take", 0.05)
			var bcol: Color = Color(1.0, 0.85, 0.25) if is_foil else (Color(1.0, 0.45, 0.45) if is_off else Color(0.45, 0.7, 1.0))
			var tw: Tween = card_btn.create_tween()
			card_btn.pivot_offset = card_btn.size / 2.0
			tw.tween_property(card_btn, "scale:x", 0.05, 0.09)
			tw.tween_callback(func() -> void:
				var face_st: StyleBoxFlat = StyleBoxFlat.new()
				face_st.bg_color = Color(0.038, 0.050, 0.095, 0.94)
				face_st.border_color = bcol
				face_st.set_border_width_all(3 if (is_foil or is_super) else 2)
				face_st.set_corner_radius_all(5)
				card_btn.add_theme_stylebox_override("normal", face_st)
				var tags: Array[String] = []
				if is_foil: tags.append("✦ FOIL")
				if is_super: tags.append("★ SUPER")
				tags.append("NEW!" if bool(entry.get("is_new", false)) else "+%dD" % int(entry.get("dust_gained", 0)))
				card_btn.add_theme_font_size_override("font_size", 11)
				card_btn.text = "%s\n\n%s" % [" ".join(tags), str(entry.get("name", "Card"))]
			)
			tw.tween_property(card_btn, "scale:x", 1.0, 0.11)

		card_btn.pressed.connect(do_flip)
		_pending_flips.append(do_flip)


func _on_reveal_all_pressed() -> void:
	for cb: Callable in _pending_flips:
		cb.call()
	_pending_flips.clear()
	_unrevealed_count = 0
	if _reveal_all_btn != null:
		_reveal_all_btn.visible = false
	_update_pack_buttons_locked()


func _update_pack_buttons_locked() -> void:
	var locked: bool = _unrevealed_count > 0
	if _std_btn != null:
		_std_btn.disabled = locked
	if _off_btn != null:
		_off_btn.disabled = locked
	if _def_btn != null:
		_def_btn.disabled = locked
	if _ki_btn != null:
		_ki_btn.disabled = locked
	if _ninja_btn != null:
		_ninja_btn.disabled = locked


func _refresh_all() -> void:
	var store: Dictionary = CardCollectionStore.load_store()
	var tokens: int = RunManager.meta_data.circuit_tokens if (RunManager != null and RunManager.meta_data != null) else 0
	var dust: int = int(store.get("dust", 0))
	var free_p: int = int(store.get("free_packs", 0))
	var pity: int = int(store.get("packs_since_super", 0))
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()
	var dev_all: bool = CardCollectionStore.is_dev_unlock_all_active()
	var owned_arr: Array = store.get("owned_cards", []) as Array
	var foil_arr: Array = store.get("foil_cards", []) as Array
	var owned_count: int = all_actions.size() if dev_all else owned_arr.size()
	var foil_count: int = foil_arr.size()

	if _tokens_lbl:
		_tokens_lbl.text = "TOKENS: %dT" % tokens
	if _dust_lbl:
		_dust_lbl.text = "DUST: %d" % dust
	if _owned_lbl:
		var dev_tag: String = " [DEV ALL]" if CardCollectionStore.is_dev_unlock_all_active() else ""
		_owned_lbl.text = "OWNED: %d/%d · FOIL: %d%s" % [owned_count, all_actions.size(), foil_count, dev_tag]
	if _free_lbl:
		_free_lbl.text = "FREE STARTER PACKS AVAILABLE: %d" % free_p if free_p > 0 else "Earn Circuit Tokens in any mode to buy packs"
	if _rates_lbl:
		_rates_lbl.text = "Super Pity: %d/%d · Foil: 3%% · Dupes = Dust (4:1 Craft)" % [pity, CardCollectionStore.SUPER_PITY_LIMIT]

	if _std_btn:
		_std_btn.text = "STANDARD PACK (FREE!)" if free_p > 0 else "STANDARD PACK (%dT)" % int(CardCollectionStore.PACK_COSTS["standard"])
	if _off_btn:
		_off_btn.text = "OFFENCE PACK (%dT)" % int(CardCollectionStore.PACK_COSTS["offence"])
	if _def_btn:
		_def_btn.text = "DEFENCE PACK (%dT)" % int(CardCollectionStore.PACK_COSTS["defence"])
	if _ki_btn:
		_ki_btn.visible = true if SettingsManager == null else SettingsManager.is_ki_dlc_enabled()
		_ki_btn.text = "KI EXPANSION PACK (%dT)" % int(CardCollectionStore.PACK_COSTS["ki_booster"])
	if _ninja_btn:
		_ninja_btn.visible = true if SettingsManager == null else SettingsManager.is_ninja_dlc_enabled()
		_ninja_btn.text = "SHINOBI EXPANSION PACK (%dT)" % int(CardCollectionStore.PACK_COSTS["ninja_booster"])
	_update_pack_buttons_locked()

	var deal: Dictionary = CardCollectionStore.get_daily_deal()
	if _deal_lbl != null and _deal_btn != null:
		var d_name: String = str(deal.get("name", ""))
		var d_cost: int = int(deal.get("cost", 75))
		var d_claimed: bool = bool(deal.get("claimed", false))
		_deal_lbl.text = "DAILY DEAL (25%% OFF): %s" % d_name
		_deal_btn.text = "CLAIMED TODAY" if d_claimed else "BUY (%dD)" % d_cost
		_deal_btn.disabled = d_claimed or dust < d_cost

	_refresh_collection()


func _refresh_collection() -> void:
	for fb: Button in _filter_btns:
		fb.modulate = Color(1.0, 0.88, 0.35) if fb.text == _filter_mode else Color.WHITE

	for c: Node in _collection_vb.get_children():
		c.queue_free()

	var store: Dictionary = CardCollectionStore.load_store()
	var dust: int = int(store.get("dust", 0))
	var dev_all: bool = CardCollectionStore.is_dev_unlock_all_active()
	var owned_map: Dictionary = {}
	for cn_v: Variant in (store.get("owned_cards", []) as Array):
		owned_map[str(cn_v)] = true
	var foil_map: Dictionary = {}
	for fn_v: Variant in (store.get("foil_cards", []) as Array):
		foil_map[str(fn_v)] = true
	var all_actions: Array[ActionData] = CardCollectionStore.get_all_actions()

	for a: ActionData in all_actions:
		var aid: String = String(a.get_id())
		var owned: bool = dev_all or owned_map.has(aid) or owned_map.has(a.display_name)
		var foil: bool = foil_map.has(aid) or foil_map.has(a.display_name)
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
					CardCollectionStore.evaluate_milestones()
					_refresh_all()
				else:
					AudioManager.play_sfx("error")
			)
			row.add_child(craft_btn)

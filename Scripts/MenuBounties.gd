extends Control

const BountyStoreScript = preload("res://Scripts/Meta/BountyStore.gd")

var _token_lbl: Label = null
var _list_vbox: VBoxContainer = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 16)
	root.add_child(margin)

	var inner: VBoxContainer = VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	margin.add_child(inner)

	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 14, 10))
	inner.add_child(header)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	header.add_child(hb)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(title_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "CIRCUIT BOUNTIES"
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	title_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Complete Daily & Weekly combat objectives in any mode to earn Circuit Tokens."
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	title_vb.add_child(sub_lbl)

	_token_lbl = Label.new()
	_token_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_token_lbl.add_theme_font_size_override("font_size", 18)
	_token_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
	hb.add_child(_token_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_vbox)


func _refresh() -> void:
	var tokens: int = RunManager.meta_data.circuit_tokens if (RunManager != null and RunManager.meta_data != null) else 0
	if _token_lbl != null:
		_token_lbl.text = "Tokens: %dT" % tokens

	if _list_vbox == null:
		return
	for ch: Node in _list_vbox.get_children():
		_list_vbox.remove_child(ch)
		ch.queue_free()

	var store: Dictionary = BountyStoreScript.load_store()
	_add_section("DAILY BOUNTIES  ·  RESETS DAILY (UTC)", store.get("daily", []) as Array, UITheme.ACCENT_CYAN)
	_add_section("WEEKLY BOUNTIES  ·  RESETS WEEKLY (UTC)", store.get("weekly", []) as Array, UITheme.FOIL_GOLD)


func _add_section(heading: String, bounties: Array, accent: Color) -> void:
	var hdr: Label = Label.new()
	hdr.text = heading
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", accent)
	_list_vbox.add_child(hdr)

	for item: Variant in bounties:
		if not (item is Dictionary):
			continue
		var b: Dictionary = item as Dictionary
		var bid: String = str(b.get("id", ""))
		var prog: int = int(b.get("progress", 0))
		var target: int = maxi(1, int(b.get("target", 1)))
		var reward: int = int(b.get("reward", 0))
		var claimed: bool = bool(b.get("claimed", false))
		var is_ready: bool = (not claimed) and prog >= target

		var card: PanelContainer = PanelContainer.new()
		var border_col: Color = UITheme.FOIL_GOLD if is_ready else (UITheme.TEXT_MUTED if claimed else accent)
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(border_col, UITheme.BG_PANEL, 14, 10))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		row.add_child(info_vb)

		var title_hb: HBoxContainer = HBoxContainer.new()
		title_hb.add_theme_constant_override("separation", 8)
		info_vb.add_child(title_hb)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(b.get("title", "Bounty"))
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		title_hb.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = "— %s" % str(b.get("desc", ""))
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		title_hb.add_child(desc_lbl)

		var bar_hb: HBoxContainer = HBoxContainer.new()
		bar_hb.add_theme_constant_override("separation", 10)
		info_vb.add_child(bar_hb)

		var bar: ProgressBar = ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = float(target)
		bar.value = float(mini(prog, target))
		bar.show_percentage = false
		bar.modulate = UITheme.FOIL_GOLD if is_ready else accent
		bar_hb.add_child(bar)

		var prog_lbl: Label = Label.new()
		prog_lbl.text = "%d / %d" % [mini(prog, target), target]
		prog_lbl.custom_minimum_size = Vector2(64, 0)
		prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		prog_lbl.add_theme_font_size_override("font_size", 13)
		prog_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		bar_hb.add_child(prog_lbl)

		var reward_lbl: Label = Label.new()
		reward_lbl.text = "+%dT" % reward
		reward_lbl.custom_minimum_size = Vector2(54, 0)
		reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reward_lbl.add_theme_font_size_override("font_size", 16)
		reward_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
		row.add_child(reward_lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(124, 34)
		if claimed:
			btn.text = "CLAIMED"
			btn.disabled = true
			btn.add_theme_stylebox_override("disabled", UITheme.make_button_style(UITheme.TEXT_MUTED, UITheme.BG_ALT, 10, 4))
		elif is_ready:
			btn.text = "CLAIM +%dT" % reward
			btn.add_theme_stylebox_override("normal", UITheme.make_button_style(UITheme.FOIL_GOLD, UITheme.BG_BTN_HOVER, 10, 4))
			btn.add_theme_stylebox_override("hover", UITheme.make_button_style(UITheme.FOIL_GOLD, UITheme.BG_BTN_HOVER, 10, 4))
			btn.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
			btn.pressed.connect(func() -> void:
				var res: Dictionary = BountyStoreScript.claim_bounty(bid)
				if bool(res.get("ok", false)):
					AudioManager.play_sfx("ui_confirm")
					_refresh()
					var hub: Node = get_parent().get_parent().get_parent() if get_parent() != null and get_parent().get_parent() != null else null
					if hub != null and hub.has_method("refresh_bounty_badge"):
						hub.call("refresh_bounty_badge")
			)
		else:
			btn.text = "IN PROGRESS"
			btn.disabled = true
			btn.add_theme_stylebox_override("disabled", UITheme.make_button_style(UITheme.BORDER_CYAN, UITheme.BG_ALT, 10, 4))
		row.add_child(btn)

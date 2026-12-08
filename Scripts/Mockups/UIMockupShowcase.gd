extends Control

@export_enum("NeoArcade", "StreetZine", "CyberDojo") var style_preset: int = 0

const BG_PATHS: Array[String] = [
	"res://Art/Background/Ring.png",
	"res://Art/Background/Street.png",
	"res://Art/Background/Subway.png",
]
const PRESET_NAMES: Array[String] = [
	"1. NEO-ARCADE FIGHT BROADCAST",
	"2. STREET ZINE / COMIC INK",
	"3. CYBER-DOJO / TACTICAL GLASS",
]

var _root_container: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rebuild_mockup()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_1:
		style_preset = 0
		_rebuild_mockup()
	elif ke.keycode == KEY_2:
		style_preset = 1
		_rebuild_mockup()
	elif ke.keycode == KEY_3:
		style_preset = 2
		_rebuild_mockup()


func _get_palette() -> Dictionary:
	match style_preset:
		1:
			# Street Zine / Comic Ink
			return {
				"name": "STREET ZINE",
				"bg_scrim": Color(0.05, 0.05, 0.07, 0.72),
				"panel_bg": Color(0.95, 0.94, 0.91, 0.98),
				"panel_alt": Color(0.08, 0.08, 0.10, 0.98),
				"border": Color(0.04, 0.04, 0.05, 1.0),
				"border_w": 3,
				"radius": 2,
				"shadow_col": Color(0.04, 0.04, 0.05, 1.0),
				"shadow_sz": 5,
				"shadow_off": Vector2(4, 4),
				"accent": Color(1.0, 0.84, 0.04, 1.0),
				"offence": Color(1.0, 0.23, 0.19, 1.0),
				"defence": Color(0.12, 0.42, 1.0, 1.0),
				"foil": Color(1.0, 0.84, 0.04, 1.0),
				"text": Color(0.06, 0.06, 0.08, 1.0),
				"text_on_dark": Color(0.96, 0.95, 0.92, 1.0),
				"muted": Color(0.32, 0.34, 0.38, 1.0),
				"btn_bg": Color(0.10, 0.10, 0.12, 1.0),
				"btn_hover": Color(0.20, 0.20, 0.24, 1.0),
			}
		2:
			# Cyber-Dojo / Tactical Glass (Darker Obsidian-Glass)
			return {
				"name": "CYBER-DOJO",
				"bg_scrim": Color(0.015, 0.020, 0.045, 0.86),
				"panel_bg": Color(0.038, 0.050, 0.095, 0.92),
				"panel_alt": Color(0.022, 0.030, 0.060, 0.96),
				"border": Color(0.0, 0.78, 0.92, 0.72),
				"border_w": 2,
				"radius": 4,
				"shadow_col": Color(0.0, 0.70, 0.90, 0.14),
				"shadow_sz": 8,
				"shadow_off": Vector2(0, 0),
				"accent": Color(0.0, 0.86, 0.98, 1.0),
				"offence": Color(0.95, 0.18, 0.45, 1.0),
				"defence": Color(0.0, 0.74, 0.95, 1.0),
				"foil": Color(0.98, 0.72, 0.10, 1.0),
				"text": Color(0.90, 0.94, 0.99, 1.0),
				"text_on_dark": Color(0.90, 0.94, 0.99, 1.0),
				"muted": Color(0.50, 0.62, 0.74, 1.0),
				"btn_bg": Color(0.045, 0.065, 0.12, 0.95),
				"btn_hover": Color(0.08, 0.12, 0.21, 0.98),
			}
		_:
			# Neo-Arcade Fight Broadcast
			return {
				"name": "NEO-ARCADE",
				"bg_scrim": Color(0.04, 0.045, 0.065, 0.76),
				"panel_bg": Color(0.09, 0.105, 0.15, 0.96),
				"panel_alt": Color(0.055, 0.062, 0.09, 0.98),
				"border": Color(0.24, 0.27, 0.36, 1.0),
				"border_w": 2,
				"radius": 5,
				"shadow_col": Color(0.0, 0.0, 0.0, 0.55),
				"shadow_sz": 10,
				"shadow_off": Vector2(0, 4),
				"accent": Color(0.96, 0.72, 0.18, 1.0),
				"offence": Color(0.91, 0.23, 0.29, 1.0),
				"defence": Color(0.18, 0.55, 1.0, 1.0),
				"foil": Color(0.96, 0.72, 0.18, 1.0),
				"text": Color(0.96, 0.96, 0.98, 1.0),
				"text_on_dark": Color(0.96, 0.96, 0.98, 1.0),
				"muted": Color(0.65, 0.70, 0.80, 1.0),
				"btn_bg": Color(0.13, 0.15, 0.22, 1.0),
				"btn_hover": Color(0.20, 0.23, 0.32, 1.0),
			}


func _make_box(pal: Dictionary, bg: Color, border: Color, border_w: int = -1) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w if border_w >= 0 else int(pal["border_w"]))
	s.set_corner_radius_all(int(pal["radius"]))
	s.shadow_color = pal["shadow_col"] as Color
	s.shadow_size = int(pal["shadow_sz"])
	s.shadow_offset = pal["shadow_off"] as Vector2
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _style_btn(btn: Button, pal: Dictionary, bg: Color, border: Color, fg: Color) -> void:
	var n: StyleBoxFlat = _make_box(pal, bg, border)
	var h: StyleBoxFlat = _make_box(pal, bg.lightened(0.12), pal["accent"] as Color)
	var p: StyleBoxFlat = _make_box(pal, bg.darkened(0.12), Color.WHITE)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)


func _rebuild_mockup() -> void:
	if _root_container != null:
		_root_container.queue_free()
		_root_container = null

	var pal: Dictionary = _get_palette()
	var is_zine: bool = (style_preset == 1)

	_root_container = Control.new()
	_root_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root_container)

	# Arena Background
	var bg_tex: Texture2D = load(BG_PATHS[clampi(style_preset, 0, BG_PATHS.size() - 1)]) as Texture2D
	if bg_tex != null:
		var bg_rect: TextureRect = TextureRect.new()
		bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_rect.texture = bg_tex
		bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_root_container.add_child(bg_rect)

	var scrim: ColorRect = ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = pal["bg_scrim"] as Color
	_root_container.add_child(scrim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_root_container.add_child(margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 14)
	margin.add_child(main_vb)

	# 1. Top Bar + Live Theme Switcher
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _make_box(pal, pal["panel_alt"] as Color, pal["accent"] as Color))
	main_vb.add_child(top_panel)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	top_panel.add_child(top_hb)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "CLASH  ·  " + PRESET_NAMES[clampi(style_preset, 0, PRESET_NAMES.size() - 1)]
	brand_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_lbl.add_theme_font_size_override("font_size", 18)
	brand_lbl.add_theme_color_override("font_color", pal["accent"] as Color)
	top_hb.add_child(brand_lbl)

	var bank_lbl: Label = Label.new()
	bank_lbl.text = "14T   ·   225 DUST   ·   2 FREE PACKS"
	bank_lbl.add_theme_font_size_override("font_size", 13)
	bank_lbl.add_theme_color_override("font_color", pal["text_on_dark"] as Color)
	top_hb.add_child(bank_lbl)

	for ti: int in range(3):
		var sw: Button = Button.new()
		sw.text = ["1: NEO-ARCADE", "2: STREET ZINE", "3: CYBER-DOJO"][ti]
		sw.custom_minimum_size = Vector2(128, 30)
		sw.add_theme_font_size_override("font_size", 11)
		var active: bool = (ti == style_preset)
		_style_btn(
			sw, pal,
			(pal["accent"] as Color) if active else (pal["btn_bg"] as Color),
			(pal["border"] as Color) if active else (pal["border"] as Color),
			Color(0.05, 0.05, 0.07) if active else (pal["text_on_dark"] as Color)
		)
		var cap_ti: int = ti
		sw.pressed.connect(func() -> void:
			style_preset = cap_ti
			_rebuild_mockup()
		)
		top_hb.add_child(sw)

	# 2. Category & Submode Tabs Mockup
	var nav_hb: HBoxContainer = HBoxContainer.new()
	nav_hb.add_theme_constant_override("separation", 8)
	main_vb.add_child(nav_hb)

	for ci: int in range(3):
		var cb: Button = Button.new()
		cb.text = ["PLAY", "DOJO & CODEX", "META & SETTINGS"][ci]
		cb.custom_minimum_size = Vector2(150, 32)
		cb.add_theme_font_size_override("font_size", 12)
		var is_act: bool = (ci == 0)
		_style_btn(
			cb, pal,
			(pal["accent"] as Color) if is_act else (pal["btn_bg"] as Color),
			pal["border"] as Color,
			Color(0.05, 0.05, 0.07) if is_act else (pal["text_on_dark"] as Color)
		)
		nav_hb.add_child(cb)

	nav_hb.add_child(VSeparator.new())
	for si: int in range(5):
		var sb: Button = Button.new()
		sb.text = ["CIRCUIT", "QUICK MATCH", "CHALLENGES •", "CUP", "SEALED DRAFT"][si]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 32)
		sb.add_theme_font_size_override("font_size", 12)
		var is_sub_act: bool = (si == 1)
		_style_btn(
			sb, pal,
			(pal["defence"] as Color) if is_sub_act else (pal["btn_bg"] as Color),
			(pal["accent"] as Color) if is_sub_act else (pal["border"] as Color),
			Color.WHITE
		)
		nav_hb.add_child(sb)

	# 3. Three-Column Showcase Body
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	main_vb.add_child(cols)

	# Left Column: Fighter Card
	var left_p: PanelContainer = PanelContainer.new()
	left_p.custom_minimum_size = Vector2(310, 0)
	left_p.add_theme_stylebox_override("panel", _make_box(pal, pal["panel_bg"] as Color, pal["border"] as Color))
	cols.add_child(left_p)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 8)
	left_p.add_child(lvb)

	var f_hdr: Label = Label.new()
	f_hdr.text = "PLAYER 1  ·  BASTION (Lv.3)"
	f_hdr.add_theme_font_size_override("font_size", 15)
	f_hdr.add_theme_color_override("font_color", pal["text"] as Color)
	lvb.add_child(f_hdr)

	var port_tex: Texture2D = load("res://Art/Portraits/heavy.png") as Texture2D
	if port_tex != null:
		var port: TextureRect = TextureRect.new()
		port.texture = port_tex
		port.custom_minimum_size = Vector2(0, 175)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lvb.add_child(port)

	var hp_lbl: Label = Label.new()
	hp_lbl.text = "HP: 8 / 8   ·   SP: 5 / 5   ·   HEAVY CLASS"
	hp_lbl.add_theme_font_size_override("font_size", 12)
	hp_lbl.add_theme_color_override("font_color", pal["offence"] as Color)
	lvb.add_child(hp_lbl)

	var passive_lbl: Label = Label.new()
	passive_lbl.text = "Passive (Rage): Taking HP damage empowers your next attack (+1 DMG)."
	passive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passive_lbl.add_theme_font_size_override("font_size", 12)
	passive_lbl.add_theme_color_override("font_color", pal["muted"] as Color)
	lvb.add_child(passive_lbl)

	var mode_btn: Button = Button.new()
	mode_btn.text = "MODE: PLAYER vs CPU"
	mode_btn.custom_minimum_size = Vector2(0, 34)
	_style_btn(mode_btn, pal, pal["btn_bg"] as Color, pal["accent"] as Color, pal["text_on_dark"] as Color)
	lvb.add_child(mode_btn)

	# Center Column: Combat Cards & CTA
	var mid_p: PanelContainer = PanelContainer.new()
	mid_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_p.add_theme_stylebox_override("panel", _make_box(pal, pal["panel_bg"] as Color, pal["accent"] as Color))
	cols.add_child(mid_p)

	var mvb: VBoxContainer = VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	mid_p.add_child(mvb)

	var mom_lbl: Label = Label.new()
	mom_lbl.text = "MOMENTUM TRACK  ·  ARENA: RING (6 SLOTS)"
	mom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mom_lbl.add_theme_font_size_override("font_size", 13)
	mom_lbl.add_theme_color_override("font_color", pal["text"] as Color)
	mvb.add_child(mom_lbl)

	var mom_bar: HBoxContainer = HBoxContainer.new()
	mom_bar.add_theme_constant_override("separation", 6)
	mvb.add_child(mom_bar)
	for slot: int in range(6):
		var pip: PanelContainer = PanelContainer.new()
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.custom_minimum_size = Vector2(0, 22)
		var pip_col: Color = (pal["accent"] as Color) if slot == 2 else ((pal["offence"] as Color) if slot < 2 else (pal["defence"] as Color))
		pip.add_theme_stylebox_override("panel", _make_box(pal, pip_col if slot == 2 else pip_col.darkened(0.55), pal["border"] as Color, 1))
		mom_bar.add_child(pip)

	var card_row: HBoxContainer = HBoxContainer.new()
	card_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_row.add_theme_constant_override("separation", 10)
	mvb.add_child(card_row)

	var sample_cards: Array[Dictionary] = [
		{ "name": "HAYMAKER", "tag": "OFFENCE · 2 SP", "desc": "DMG 3 · Mom +2\nHigh-impact strike.", "col": pal["offence"] },
		{ "name": "RESOUNDING PARRY", "tag": "DEFENCE · 1 SP", "desc": "Parry · Mom -2\nSteals initiative.", "col": pal["defence"] },
		{ "name": "✦ VITAL ASSAULT", "tag": "FOIL SUPER · 3 SP", "desc": "DMG 5 · Guard Break\n1x per match.", "col": pal["foil"] },
	]
	for sc: Dictionary in sample_cards:
		var cp: PanelContainer = PanelContainer.new()
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cbg: Color = (pal["panel_alt"] as Color) if is_zine else (pal["btn_bg"] as Color)
		cp.add_theme_stylebox_override("panel", _make_box(pal, cbg, sc["col"] as Color, 3))
		card_row.add_child(cp)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 8)
		cp.add_child(cvb)

		var t_lbl: Label = Label.new()
		t_lbl.text = str(sc["tag"])
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", sc["col"] as Color)
		cvb.add_child(t_lbl)

		var n_lbl: Label = Label.new()
		n_lbl.text = str(sc["name"])
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.add_theme_font_size_override("font_size", 15)
		n_lbl.add_theme_color_override("font_color", pal["text_on_dark"] as Color)
		cvb.add_child(n_lbl)

		var d_lbl: Label = Label.new()
		d_lbl.text = str(sc["desc"])
		d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
		cvb.add_child(d_lbl)

	var fight_cta: Button = Button.new()
	fight_cta.text = "FIGHT!  (ENTER CLASH)"
	fight_cta.custom_minimum_size = Vector2(0, 44)
	fight_cta.add_theme_font_size_override("font_size", 16)
	_style_btn(fight_cta, pal, pal["offence"] as Color, pal["border"] as Color, Color.WHITE)
	mvb.add_child(fight_cta)

	# Right Column: Shop & Controls Mockup
	var right_p: PanelContainer = PanelContainer.new()
	right_p.custom_minimum_size = Vector2(300, 0)
	right_p.add_theme_stylebox_override("panel", _make_box(pal, pal["panel_bg"] as Color, pal["border"] as Color))
	cols.add_child(right_p)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 10)
	right_p.add_child(rvb)

	var s_hdr: Label = Label.new()
	s_hdr.text = "SHOP & CONTROLS PREVIEW"
	s_hdr.add_theme_font_size_override("font_size", 14)
	s_hdr.add_theme_color_override("font_color", pal["text"] as Color)
	rvb.add_child(s_hdr)

	var pack_btn: Button = Button.new()
	pack_btn.text = "OPEN STANDARD PACK (2T)"
	pack_btn.custom_minimum_size = Vector2(0, 38)
	_style_btn(pack_btn, pal, pal["accent"] as Color, pal["border"] as Color, Color(0.05, 0.05, 0.07))
	rvb.add_child(pack_btn)

	var deal_box: PanelContainer = PanelContainer.new()
	deal_box.add_theme_stylebox_override("panel", _make_box(pal, pal["panel_alt"] as Color, pal["accent"] as Color, 2))
	rvb.add_child(deal_box)
	var deal_lbl: Label = Label.new()
	deal_lbl.text = "DAILY DEAL (25% OFF): GUARDED PARRY  [75 DUST]"
	deal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deal_lbl.add_theme_font_size_override("font_size", 12)
	deal_lbl.add_theme_color_override("font_color", pal["accent"] as Color)
	deal_box.add_child(deal_lbl)

	var le: LineEdit = LineEdit.new()
	le.placeholder_text = "Search cards or enter Room Code..."
	le.add_theme_stylebox_override("normal", _make_box(pal, pal["panel_alt"] as Color, pal["border"] as Color))
	le.add_theme_color_override("font_color", pal["text_on_dark"] as Color)
	rvb.add_child(le)

	var cb_opt: CheckButton = CheckButton.new()
	cb_opt.text = "20s Online Turn Timer"
	cb_opt.button_pressed = true
	cb_opt.add_theme_color_override("font_color", pal["text"] as Color)
	rvb.add_child(cb_opt)

	var vol_lbl: Label = Label.new()
	vol_lbl.text = "Master Volume"
	vol_lbl.add_theme_font_size_override("font_size", 12)
	vol_lbl.add_theme_color_override("font_color", pal["muted"] as Color)
	rvb.add_child(vol_lbl)

	var sl: HSlider = HSlider.new()
	sl.value = 75.0
	rvb.add_child(sl)

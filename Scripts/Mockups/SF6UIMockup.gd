extends Control

const COL_BG: Color = Color("0d0f14")
const COL_SURFACE: Color = Color("141821")
const COL_SURFACE_ALT: Color = Color("1b202c")
const COL_WHITE: Color = Color("f5f7fa")
const COL_MUTED: Color = Color("8b95a5")
const COL_VOLT: Color = Color("c8ff2e")
const COL_OFF: Color = Color("ff2a6d")
const COL_DEF: Color = Color("00e5ff")
const COL_GOLD: Color = Color("ffd036")
const COL_PURPLE: Color = Color("b26bff")

const FONT_DISPLAY_PATH: String = "res://Art/Fonts/Oswald-VariableFont_wght.ttf"
const FONT_BODY_PATH: String = "res://Art/Fonts/OpenSans-VariableFont_wdth,wght.ttf"

const ROSTER: Array[Dictionary] = [
	{ "name": "HEAVY", "sub": "PRESSURE BRUISER", "hp": 6, "sp": 4, "spd": 1, "accent": Color("ff4d2e"), "passive": "Pay SP costs with HP using Rage.", "portrait": "res://Art/Portraits/Heavy.png" },
	{ "name": "PATIENT", "sub": "COUNTER SPECIALIST", "hp": 5, "sp": 4, "spd": 2, "accent": Color("47b8ff"), "passive": "Clean Defence arms Bide (+1 Dmg).", "portrait": "res://Art/Portraits/Patient.png" },
	{ "name": "QUICK", "sub": "COMBO RUSHDOWN", "hp": 5, "sp": 4, "spd": 4, "accent": Color("33f0a0"), "passive": "Refund +1 SP every 3rd combo hit.", "portrait": "res://Art/Portraits/Quick.png" },
	{ "name": "TECHNICAL", "sub": "CONTROL TACTICIAN", "hp": 5, "sp": 4, "spd": 3, "accent": Color("a6b8ff"), "passive": "Modify cards with Technique upgrades.", "portrait": "res://Art/Portraits/Technical.png" },
	{ "name": "ASCENDANT", "sub": "KI CHARGER", "hp": 5, "sp": 3, "spd": 3, "accent": Color("ffd036"), "passive": "At 3 Ki: -1 SP cost and +1 Momentum.", "portrait": "res://Art/Portraits/Ascendant.png" },
	{ "name": "SHINOBI", "sub": "DECOY ASSASSIN", "hp": 5, "sp": 4, "spd": 4, "accent": Color("b26bff"), "passive": "Clean Dodge spawns a 1-dmg decoy Clone.", "portrait": "res://Art/Portraits/Shinobi.png" },
	{ "name": "DUELIST", "sub": "TRAP MASTER", "hp": 5, "sp": 4, "spd": 3, "accent": Color("c8ff2e"), "passive": "Avoided Traps grant +1 SP (Mind Game).", "portrait": "res://Art/Portraits/Duelist.png" },
]

const SAMPLE_CARDS: Array[Dictionary] = [
	{ "name": "READ THE ROOM", "cost": 0, "type": "off", "icon": "res://Art/Icons/icon_trap.png", "pills": [["OPENER", Color("ffd036")], ["DMG 1", Color("ff2a6d")], ["TRAP: BLOCK", Color("ff4d6d")]], "desc": "Opener. Deal 1 Damage and set a 1-clash Trap: Block (1 unblockable damage if they Block)." },
	{ "name": "CHECKMATE JAB", "cost": 1, "type": "off", "icon": "res://Art/Icons/icon_strike.png", "pills": [["OPENER", Color("ffd036")], ["DMG 2", Color("ff2a6d")], ["MOM +1", Color("c8ff2e")], ["TRAP: BLOCK", Color("ff4d6d")]], "desc": "Opener. Fast jab that pushes Momentum and punishes hesitant blocking." },
	{ "name": "GRAND GAMBIT", "cost": 2, "type": "off", "icon": "res://Art/Icons/icon_guard_break.png", "pills": [["DMG 2", Color("ff2a6d")], ["GUARD BREAK", Color("ff8c2e")], ["MOM +1", Color("c8ff2e")], ["TRAP: COST 0", Color("ff4d6d")]], "desc": "Shatters any Block value and punishes free follow-ups." },
	{ "name": "SPIRIT AMBUSH", "cost": 2, "type": "off", "icon": "res://Art/Icons/icon_ki.png", "pills": [["DMG 1", Color("ff2a6d")], ["AMBUSH", Color("b26bff")], ["DISCHARGE: DMG", Color("00e5ff")]], "desc": "Cross-trait finisher. Gains Guard Break with a Clone and spends all Ki for +Damage." },
	{ "name": "FINAL COUNTDOWN", "cost": 2, "type": "super", "icon": "res://Art/Icons/icon_super.png", "pills": [["SUPER", Color("ffd036")], ["DMG 4", Color("ff2a6d")], ["GUARD BREAK", Color("ff8c2e")], ["MOM +3", Color("c8ff2e")]], "desc": "Ultimate Art. Unlocked once you pin your opponent to their Wall." },
]

const HUB_MODES: Array[Dictionary] = [
	{ "title": "THE CIRCUIT", "sub": "CLIMB 3 LEAGUES · SPONSOR & DRAFT RUN", "tag": "SOLO", "accent": Color("c8ff2e"), "hero": "res://Art/Portraits/Duelist.png", "sprite": "res://Art/Sprites/Duelist/counter.png" },
	{ "title": "QUICK MATCH", "sub": "INSTANT 1V1 CLASH · CUSTOM ARENA & AI", "tag": "VS CPU", "accent": Color("ff2a6d"), "hero": "res://Art/Portraits/Heavy.png", "sprite": "res://Art/Sprites/Heavy/idle.png" },
	{ "title": "DOJO TRIALS", "sub": "36 PUZZLES & EXPANSION MECHANICS", "tag": "LEARN", "accent": Color("00e5ff"), "hero": "res://Art/Portraits/Shinobi.png", "sprite": "res://Art/Sprites/Shinobi/parry.png" },
	{ "title": "CARD PACKS", "sub": "BOOSTERS · CRAFTING · FOIL COLLECTION", "tag": "DECK", "accent": Color("ffd036"), "hero": "res://Art/Portraits/Ascendant.png", "sprite": "res://Art/Sprites/Ascendant/idle.png" },
	{ "title": "ONLINE VERSUS", "sub": "RANKED LOBBY · FIGHT TAPE REPLAYS", "tag": "PVP", "accent": Color("b26bff"), "hero": "res://Art/Portraits/Quick.png", "sprite": "res://Art/Sprites/Quick/idle.png" },
]


class SkewBar extends Control:
	var ratio: float = 1.0
	var fill_color: Color = Color("c8ff2e")
	var bg_color: Color = Color(0.06, 0.07, 0.10, 0.90)
	var skew_px: float = 12.0
	var drain_from_left: bool = false
	var border_color: Color = Color(1.0, 1.0, 1.0, 0.14)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sk: float = skew_px
		var bg_pts: PackedVector2Array = PackedVector2Array([
			Vector2(sk, 0.0), Vector2(w, 0.0), Vector2(w - sk, h), Vector2(0.0, h)
		])
		draw_colored_polygon(bg_pts, bg_color)

		var r: float = clampf(ratio, 0.0, 1.0)
		if r > 0.001:
			var fw: float = (w - sk) * r
			var f_pts: PackedVector2Array
			if drain_from_left:
				var x0: float = (w - sk) - fw
				f_pts = PackedVector2Array([
					Vector2(x0 + sk, 0.0), Vector2(w, 0.0), Vector2(w - sk, h), Vector2(x0, h)
				])
			else:
				f_pts = PackedVector2Array([
					Vector2(sk, 0.0), Vector2(sk + fw, 0.0), Vector2(fw, h), Vector2(0.0, h)
				])
			draw_colored_polygon(f_pts, fill_color)
			var sh_pts: PackedVector2Array = PackedVector2Array([
				f_pts[0], f_pts[1], Vector2(f_pts[1].x - sk * 0.25, h * 0.25), Vector2(f_pts[0].x - sk * 0.25, h * 0.25)
			])
			draw_colored_polygon(sh_pts, Color(1.0, 1.0, 1.0, 0.22))

		bg_pts.append(bg_pts[0])
		draw_polyline(bg_pts, border_color, 1.5, true)


class PipsBar extends Control:
	var count: int = 4
	var filled: int = 3
	var fill_color: Color = Color("00e5ff")
	var empty_color: Color = Color(0.10, 0.12, 0.18, 0.85)
	var skew_px: float = 7.0
	var gap_px: float = 5.0
	var align_right: bool = false

	func _draw() -> void:
		if count <= 0:
			return
		var w: float = size.x
		var h: float = size.y
		var seg_w: float = (w - skew_px - gap_px * float(count - 1)) / float(count)
		for i: int in range(count):
			var idx: int = (count - 1 - i) if align_right else i
			var x: float = float(i) * (seg_w + gap_px)
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(x + skew_px, 0.0),
				Vector2(x + skew_px + seg_w, 0.0),
				Vector2(x + seg_w, h),
				Vector2(x, h),
			])
			draw_colored_polygon(pts, fill_color if idx < filled else empty_color)
			pts.append(pts[0])
			draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.18), 1.0, true)


class MomentumStrip extends Control:
	var active_slot: int = 3
	var total_slots: int = 8

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var gap: float = 4.0
		var seg_w: float = (w - gap * float(total_slots - 1)) / float(total_slots)
		for i: int in range(total_slots):
			var slot_num: int = i + 1
			var x: float = float(i) * (seg_w + gap)
			var is_active: bool = (slot_num == active_slot)
			var col: Color
			if is_active:
				col = Color("c8ff2e")
			elif slot_num <= total_slots / 2:
				col = Color(1.0, 0.16, 0.43, 0.30)
			else:
				col = Color(0.0, 0.90, 1.0, 0.30)
			draw_rect(Rect2(x, 0.0 if is_active else 2.0, seg_w, h if is_active else h - 4.0), col, true)
			if is_active:
				draw_rect(Rect2(x, 0.0, seg_w, h), Color.WHITE, false, 1.5)


var _font_display: Font = null
var _font_body: Font = null
var _content_root: Control = null
var _tab_btns: Array[Button] = []
var _scale_btn: Button = null
var _pages: Array[Control] = []
var _active_tab: int = 0
var _ui_scale_mode: String = "pc" # "pc" (compact) or "mobile" (large)
var _selected_hub_idx: int = 0
var _selected_roster_idx: int = 6

var _glossary_drawer: PanelContainer = null
var _glossary_title: Label = null
var _glossary_body: Label = null
var _glossary_card_name: String = ""

var _hub_hero: TextureRect = null
var _hub_sprite: TextureRect = null
var _hub_title: Label = null
var _hub_sub: Label = null
var _hub_accent_bar: ColorRect = null
var _hub_tile_btns: Array[Button] = []

var _sel_portrait: TextureRect = null
var _sel_name: Label = null
var _sel_sub: Label = null
var _sel_passive: Label = null
var _sel_hp_bar: SkewBar = null
var _sel_sp_bar: SkewBar = null
var _sel_spd_bar: SkewBar = null
var _sel_hp_lbl: Label = null
var _sel_sp_lbl: Label = null
var _sel_spd_lbl: Label = null
var _sel_accent_line: ColorRect = null
var _roster_btns: Array[Button] = []


func _is_compact() -> bool:
	return _ui_scale_mode == "pc"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font_display = load(FONT_DISPLAY_PATH) as Font if ResourceLoader.exists(FONT_DISPLAY_PATH) else null
	_font_body = load(FONT_BODY_PATH) as Font if ResourceLoader.exists(FONT_BODY_PATH) else null

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	_content_root = Control.new()
	_content_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content_root)

	_build_top_switcher()
	_rebuild_pages()


func _rebuild_pages() -> void:
	for ch: Node in _content_root.get_children():
		_content_root.remove_child(ch)
		ch.queue_free()
	_hub_tile_btns.clear()
	_roster_btns.clear()

	var p_battle: Control = _build_battle_mockup()
	var p_hub: Control = _build_hub_mockup()
	var p_select: Control = _build_select_mockup()
	_pages = [p_battle, p_hub, p_select]
	for p: Control in _pages:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_content_root.add_child(p)
	_switch_tab(_active_tab)
	if _scale_btn != null:
		_scale_btn.text = "SCALE: PC COMPACT [S]" if _is_compact() else "SCALE: MOBILE LARGE [S]"


func _toggle_scale_mode() -> void:
	_ui_scale_mode = "mobile" if _is_compact() else "pc"
	_rebuild_pages()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = (event as InputEventKey).keycode
		if k == KEY_1: _switch_tab(0)
		elif k == KEY_2: _switch_tab(1)
		elif k == KEY_3: _switch_tab(2)
		elif k == KEY_S: _toggle_scale_mode()
		elif k == KEY_ESCAPE and _glossary_drawer != null:
			_glossary_drawer.visible = false


func _make_label(txt: String, sz: int, col: Color, display: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	var f: Font = _font_display if display else _font_body
	if f != null:
		l.add_theme_font_override("font", f)
	return l


func _make_flat_box(bg: Color, border: Color = Color(0, 0, 0, 0), b_bottom: int = 0, b_left: int = 0, pad_x: int = 10, pad_y: int = 6) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_bottom = b_bottom
	s.border_width_left = b_left
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _build_top_switcher() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 38.0
	bar.z_index = 100
	bar.add_theme_stylebox_override("panel", _make_flat_box(Color(0.03, 0.035, 0.055, 0.90), Color(1, 1, 1, 0.10), 1, 0, 18, 4))
	add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	bar.add_child(hb)

	hb.add_child(_make_label("CLASH // SF6 UI MOCKUP", 15, COL_VOLT, true))

	var labels: Array[String] = ["01 / BATTLE HUD", "02 / MAIN HUB", "03 / FIGHTER SELECT"]
	for i: int in range(labels.size()):
		var b: Button = Button.new()
		b.text = labels[i]
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if _font_display != null:
			b.add_theme_font_override("font", _font_display)
		b.add_theme_font_size_override("font_size", 14)
		var ci: int = i
		b.pressed.connect(func() -> void: _switch_tab(ci))
		hb.add_child(b)
		_tab_btns.append(b)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	_scale_btn = Button.new()
	_scale_btn.focus_mode = Control.FOCUS_NONE
	_scale_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _font_display != null:
		_scale_btn.add_theme_font_override("font", _font_display)
	_scale_btn.add_theme_font_size_override("font_size", 12)
	_scale_btn.add_theme_color_override("font_color", COL_VOLT)
	_scale_btn.add_theme_stylebox_override("normal", _make_flat_box(Color(0.10, 0.12, 0.17, 0.95), COL_VOLT, 2, 0, 10, 3))
	_scale_btn.pressed.connect(_toggle_scale_mode)
	hb.add_child(_scale_btn)

	hb.add_child(_make_label("1-3 TABS · R-CLICK CARD GLOSSARY", 10, COL_MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT))


func _switch_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, _pages.size() - 1)
	for i: int in range(_pages.size()):
		_pages[i].visible = (i == _active_tab)
	for i: int in range(_tab_btns.size()):
		var active: bool = (i == _active_tab)
		_tab_btns[i].add_theme_color_override("font_color", COL_VOLT if active else COL_MUTED)
		_tab_btns[i].add_theme_stylebox_override("normal", _make_flat_box(Color(0, 0, 0, 0), COL_VOLT if active else Color(0, 0, 0, 0), 2 if active else 0, 0, 8, 3))


# =============================================================================
# TAB 1: BATTLE HUD
# =============================================================================
func _build_battle_mockup() -> Control:
	var c: bool = _is_compact()
	var port_sz: float = 84.0 if c else 116.0
	var bar_w: float = 310.0 if c else 410.0
	var hp_h: float = 18.0 if c else 24.0
	var sp_w: float = 210.0 if c else 270.0
	var sp_h: float = 10.0 if c else 14.0
	var mom_w: float = 310.0 if c else 420.0
	var mom_h: float = 10.0 if c else 14.0
	var dock_h: float = 174.0 if c else 232.0
	var name_sz: int = 19 if c else 24
	var role_sz: int = 11 if c else 14

	var root: Control = Control.new()

	var arena: TextureRect = TextureRect.new()
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.texture = load("res://Art/Background/Dojo.png") as Texture2D
	arena.modulate = Color(0.88, 0.90, 0.95, 1.0)
	root.add_child(arena)

	var bot_grad: ColorRect = ColorRect.new()
	bot_grad.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_grad.offset_top = -(dock_h + 24.0)
	bot_grad.color = Color(0.04, 0.05, 0.08, 0.80)
	root.add_child(bot_grad)

	var spr_sz: float = 260.0 if c else 290.0
	var p1_spr: TextureRect = TextureRect.new()
	p1_spr.texture = load("res://Art/Sprites/Duelist/idle.png") as Texture2D
	p1_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p1_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p1_spr.set_anchors_preset(Control.PRESET_CENTER)
	p1_spr.position = Vector2(-310, -135 if c else -150)
	p1_spr.size = Vector2(spr_sz, spr_sz)
	root.add_child(p1_spr)

	var p2_spr: TextureRect = TextureRect.new()
	p2_spr.texture = load("res://Art/Sprites/Shinobi/idle.png") as Texture2D
	p2_spr.flip_h = true
	p2_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p2_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p2_spr.set_anchors_preset(Control.PRESET_CENTER)
	p2_spr.position = Vector2(50, -135 if c else -150)
	p2_spr.size = Vector2(spr_sz, spr_sz)
	root.add_child(p2_spr)

	# Top SF6 Broadcast HUD
	var hud_top: Control = Control.new()
	hud_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_top.offset_top = 48.0
	hud_top.offset_bottom = 160.0
	root.add_child(hud_top)

	# P1
	var p1_port: TextureRect = TextureRect.new()
	p1_port.texture = load("res://Art/Portraits/Duelist.png") as Texture2D
	p1_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p1_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p1_port.position = Vector2(20, 0)
	p1_port.size = Vector2(port_sz, port_sz)
	hud_top.add_child(p1_port)

	var p1_info: VBoxContainer = VBoxContainer.new()
	p1_info.position = Vector2(26.0 + port_sz, 4.0)
	p1_info.size = Vector2(bar_w, port_sz)
	p1_info.add_theme_constant_override("separation", 4 if c else 6)
	hud_top.add_child(p1_info)

	var p1_hdr: HBoxContainer = HBoxContainer.new()
	p1_hdr.add_child(_make_label("DUELIST", name_sz, COL_WHITE, true))
	p1_hdr.add_child(_make_label("  ·  OFFENCE", role_sz, COL_OFF, true))
	var sp1: Control = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_hdr.add_child(sp1)
	p1_hdr.add_child(_make_label("4 / 5 HP", role_sz, COL_WHITE, true))
	p1_info.add_child(p1_hdr)

	var p1_hp: SkewBar = SkewBar.new()
	p1_hp.custom_minimum_size = Vector2(bar_w, hp_h)
	p1_hp.ratio = 0.80
	p1_hp.fill_color = COL_VOLT
	p1_info.add_child(p1_hp)

	var p1_sp: PipsBar = PipsBar.new()
	p1_sp.custom_minimum_size = Vector2(sp_w, sp_h)
	p1_sp.count = 4
	p1_sp.filled = 3
	p1_sp.fill_color = COL_DEF
	p1_info.add_child(p1_sp)

	# P2
	var p2_port: TextureRect = TextureRect.new()
	p2_port.texture = load("res://Art/Portraits/Shinobi.png") as Texture2D
	p2_port.flip_h = true
	p2_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p2_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p2_port.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p2_port.offset_left = -(20.0 + port_sz)
	p2_port.offset_right = -20.0
	p2_port.offset_top = 0.0
	p2_port.offset_bottom = port_sz
	hud_top.add_child(p2_port)

	var p2_info: VBoxContainer = VBoxContainer.new()
	p2_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p2_info.offset_left = -(26.0 + port_sz + bar_w)
	p2_info.offset_right = -(26.0 + port_sz)
	p2_info.offset_top = 4.0
	p2_info.offset_bottom = 4.0 + port_sz
	p2_info.add_theme_constant_override("separation", 4 if c else 6)
	hud_top.add_child(p2_info)

	var p2_hdr: HBoxContainer = HBoxContainer.new()
	p2_hdr.add_child(_make_label("3 / 5 HP", role_sz, COL_WHITE, true))
	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_hdr.add_child(sp2)
	p2_hdr.add_child(_make_label("DEFENCE  ·  ", role_sz, COL_DEF, true))
	p2_hdr.add_child(_make_label("SHINOBI", name_sz, COL_WHITE, true))
	p2_info.add_child(p2_hdr)

	var p2_hp: SkewBar = SkewBar.new()
	p2_hp.custom_minimum_size = Vector2(bar_w, hp_h)
	p2_hp.ratio = 0.60
	p2_hp.drain_from_left = true
	p2_hp.fill_color = COL_PURPLE
	p2_info.add_child(p2_hp)

	var p2_sp_wrap: HBoxContainer = HBoxContainer.new()
	p2_sp_wrap.alignment = BoxContainer.ALIGNMENT_END
	var p2_sp: PipsBar = PipsBar.new()
	p2_sp.custom_minimum_size = Vector2(sp_w, sp_h)
	p2_sp.count = 4
	p2_sp.filled = 2
	p2_sp.align_right = true
	p2_sp.fill_color = COL_DEF
	p2_sp_wrap.add_child(p2_sp)
	p2_info.add_child(p2_sp_wrap)

	# Unified Center Momentum Strip
	var mom_box: VBoxContainer = VBoxContainer.new()
	mom_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mom_box.offset_left = -mom_w * 0.5
	mom_box.offset_right = mom_w * 0.5
	mom_box.offset_top = 56.0 if c else 82.0
	mom_box.offset_bottom = (56.0 if c else 82.0) + 34.0
	mom_box.add_theme_constant_override("separation", 3)
	hud_top.add_child(mom_box)
	mom_box.add_child(_make_label("MOMENTUM · SLOT 3 / 8", 10 if c else 12, COL_VOLT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var mom_strip: MomentumStrip = MomentumStrip.new()
	mom_strip.custom_minimum_size = Vector2(mom_w, mom_h)
	mom_box.add_child(mom_strip)

	# Bottom Command Deck
	var deck_area: VBoxContainer = VBoxContainer.new()
	deck_area.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deck_area.offset_left = 36.0
	deck_area.offset_right = -36.0
	deck_area.offset_top = -dock_h
	deck_area.offset_bottom = -14.0
	deck_area.add_theme_constant_override("separation", 8 if c else 12)
	root.add_child(deck_area)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 22)
	tab_row.add_child(_make_label("OFFENCE  [5]", 13 if c else 16, COL_OFF, true))
	tab_row.add_child(_make_label("DEFENCE  [4]", 13 if c else 16, COL_MUTED, true))
	deck_area.add_child(tab_row)

	var card_row: HBoxContainer = HBoxContainer.new()
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 10 if c else 16)
	deck_area.add_child(card_row)

	for card_d: Dictionary in SAMPLE_CARDS:
		card_row.add_child(_make_sf6_card(card_d, c))

	# Right-click Glossary Drawer
	_glossary_drawer = PanelContainer.new()
	_glossary_drawer.visible = false
	_glossary_drawer.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_glossary_drawer.offset_left = -330.0
	_glossary_drawer.offset_right = -24.0
	_glossary_drawer.offset_top = -100.0
	_glossary_drawer.offset_bottom = 70.0
	_glossary_drawer.z_index = 90
	_glossary_drawer.add_theme_stylebox_override("panel", _make_flat_box(Color(0.06, 0.075, 0.11, 0.96), COL_VOLT, 0, 4, 16, 14))
	root.add_child(_glossary_drawer)

	var gvb: VBoxContainer = VBoxContainer.new()
	gvb.add_theme_constant_override("separation", 6)
	_glossary_drawer.add_child(gvb)
	_glossary_title = _make_label("", 18, COL_VOLT, true)
	gvb.add_child(_glossary_title)
	_glossary_body = _make_label("", 12, COL_WHITE, false)
	_glossary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gvb.add_child(_glossary_body)
	gvb.add_child(_make_label("Right-click again or press ESC to close.", 10, COL_MUTED, false))

	return root


func _make_sf6_card(c: Dictionary, compact: bool) -> PanelContainer:
	var ctype: String = str(c["type"])
	var accent: Color = COL_GOLD if ctype == "super" else (COL_OFF if ctype == "off" else COL_DEF)
	var cw: float = 168.0 if compact else 208.0
	var ch: float = 118.0 if compact else 162.0
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(cw, ch)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.pivot_offset = Vector2(cw * 0.5, ch * 0.5)
	var normal_st: StyleBoxFlat = _make_flat_box(Color(0.08, 0.095, 0.14, 0.95), accent, 3 if compact else 4, 0, 9 if compact else 12, 7 if compact else 10)
	var hover_st: StyleBoxFlat = _make_flat_box(Color(0.12, 0.145, 0.21, 0.98), COL_VOLT, 4 if compact else 5, 0, 9 if compact else 12, 7 if compact else 10)
	card.add_theme_stylebox_override("panel", normal_st)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 5 if compact else 8)
	card.add_child(vb)

	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t_lbl: Label = _make_label(str(c["name"]), 13 if compact else 16, COL_WHITE, true)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.clip_text = true
	top.add_child(t_lbl)
	top.add_child(_make_label("%d SP" % int(c["cost"]), 11 if compact else 13, accent, true))
	vb.add_child(top)

	var mid: HBoxContainer = HBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 7 if compact else 10)
	vb.add_child(mid)

	var icon_sz: float = 40.0 if compact else 56.0
	var icon_tex: TextureRect = TextureRect.new()
	icon_tex.texture = load(str(c["icon"])) as Texture2D
	icon_tex.custom_minimum_size = Vector2(icon_sz, icon_sz)
	icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(icon_tex)

	var flow: HFlowContainer = HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 3)
	flow.add_theme_constant_override("v_separation", 3)
	mid.add_child(flow)

	for p: Array in (c["pills"] as Array):
		var p_col: Color = p[1] as Color
		var pc: PanelContainer = PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_theme_stylebox_override("panel", _make_flat_box(Color(p_col.r * 0.16, p_col.g * 0.16, p_col.b * 0.16, 0.95), p_col, 1, 2, 4 if compact else 6, 1 if compact else 2))
		pc.add_child(_make_label(str(p[0]), 9 if compact else 10, p_col.lerp(Color.WHITE, 0.25), true))
		flow.add_child(pc)

	card.mouse_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", hover_st)
		var tw: Tween = create_tween()
		tw.tween_property(card, "position:y", -8.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func() -> void:
		card.add_theme_stylebox_override("panel", normal_st)
		var tw: Tween = create_tween()
		tw.tween_property(card, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	var cap_c: Dictionary = c
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			if _glossary_drawer.visible and _glossary_card_name == str(cap_c["name"]):
				_glossary_drawer.visible = false
			else:
				_glossary_card_name = str(cap_c["name"])
				_glossary_title.text = str(cap_c["name"])
				_glossary_body.text = str(cap_c["desc"])
				_glossary_drawer.visible = true
	)
	return card


# =============================================================================
# TAB 2: MAIN HUB (SF6 FIGHTING GROUND STYLE)
# =============================================================================
func _build_hub_mockup() -> Control:
	var c: bool = _is_compact()
	var root: Control = Control.new()

	var bg_tex: TextureRect = TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = load("res://Art/Background/Dojo.png") as Texture2D
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.modulate = Color(0.16, 0.18, 0.24, 1.0)
	root.add_child(bg_tex)

	_hub_accent_bar = ColorRect.new()
	_hub_accent_bar.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_hub_accent_bar.offset_left = -460.0 if c else -520.0
	_hub_accent_bar.offset_right = -444.0 if c else -496.0
	_hub_accent_bar.color = COL_VOLT
	root.add_child(_hub_accent_bar)

	_hub_hero = TextureRect.new()
	_hub_hero.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var hero_sz: float = 470.0 if c else 560.0
	_hub_hero.offset_left = -hero_sz
	_hub_hero.offset_right = 16.0
	_hub_hero.offset_top = -hero_sz
	_hub_hero.offset_bottom = 16.0
	_hub_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(_hub_hero)

	_hub_sprite = TextureRect.new()
	_hub_sprite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hub_sprite.offset_left = -640.0 if c else -740.0
	_hub_sprite.offset_right = -380.0 if c else -420.0
	_hub_sprite.offset_top = -300.0 if c else -360.0
	_hub_sprite.offset_bottom = -30.0
	_hub_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(_hub_sprite)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.position = Vector2(52 if c else 64, 78 if c else 96)
	left_vb.size = Vector2(400 if c else 540, 480)
	left_vb.add_theme_constant_override("separation", 8 if c else 12)
	root.add_child(left_vb)

	left_vb.add_child(_make_label("FIGHTING GROUND", 34 if c else 44, COL_WHITE, true))
	_hub_title = _make_label("", 20 if c else 26, COL_VOLT, true)
	left_vb.add_child(_hub_title)
	_hub_sub = _make_label("", 12 if c else 14, COL_MUTED, false)
	left_vb.add_child(_hub_sub)

	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 6 if c else 12)
	left_vb.add_child(gap)

	for i: int in range(HUB_MODES.size()):
		var m: Dictionary = HUB_MODES[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(350 if c else 460, 46 if c else 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "  %s   [%s]" % [str(m["title"]), str(m["tag"])]
		if _font_display != null:
			btn.add_theme_font_override("font", _font_display)
		btn.add_theme_font_size_override("font_size", 18 if c else 24)
		var ci: int = i
		btn.mouse_entered.connect(func() -> void: _select_hub_mode(ci))
		btn.pressed.connect(func() -> void: _select_hub_mode(ci))
		left_vb.add_child(btn)
		_hub_tile_btns.append(btn)

	_select_hub_mode(_selected_hub_idx)
	return root


func _select_hub_mode(idx: int) -> void:
	_selected_hub_idx = clampi(idx, 0, HUB_MODES.size() - 1)
	var m: Dictionary = HUB_MODES[_selected_hub_idx]
	var acc: Color = m["accent"] as Color
	_hub_title.text = str(m["title"])
	_hub_title.add_theme_color_override("font_color", acc)
	_hub_sub.text = str(m["sub"])
	_hub_accent_bar.color = acc
	_hub_hero.texture = load(str(m["hero"])) as Texture2D
	_hub_sprite.texture = load(str(m["sprite"])) as Texture2D
	for i: int in range(_hub_tile_btns.size()):
		var active: bool = (i == _selected_hub_idx)
		var b_acc: Color = HUB_MODES[i]["accent"] as Color
		_hub_tile_btns[i].add_theme_stylebox_override("normal", _make_flat_box(COL_SURFACE_ALT if active else Color(0.08, 0.095, 0.14, 0.72), b_acc if active else Color(1, 1, 1, 0.12), 0, 7 if active else 2, 16, 6))
		_hub_tile_btns[i].add_theme_color_override("font_color", COL_WHITE if active else COL_MUTED)


# =============================================================================
# TAB 3: FIGHTER SELECT
# =============================================================================
func _build_select_mockup() -> Control:
	var c: bool = _is_compact()
	var root: Control = Control.new()

	_sel_accent_line = ColorRect.new()
	_sel_accent_line.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_sel_accent_line.offset_left = 0.0
	_sel_accent_line.offset_right = 10.0 if c else 14.0
	_sel_accent_line.color = COL_VOLT
	root.add_child(_sel_accent_line)

	_sel_portrait = TextureRect.new()
	_sel_portrait.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	var p_sz: float = 410.0 if c else 500.0
	_sel_portrait.offset_left = 60.0
	_sel_portrait.offset_right = 60.0 + p_sz
	_sel_portrait.offset_top = -p_sz * 0.5 - 24.0
	_sel_portrait.offset_bottom = p_sz * 0.5 - 24.0
	_sel_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sel_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(_sel_portrait)

	var bar_w: float = 320.0 if c else 420.0
	var bar_h: float = 14.0 if c else 18.0
	var info: VBoxContainer = VBoxContainer.new()
	info.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	info.offset_left = -(bar_w + 110.0)
	info.offset_right = -70.0
	info.offset_top = -175.0 if c else -210.0
	info.offset_bottom = 140.0
	info.add_theme_constant_override("separation", 8 if c else 12)
	root.add_child(info)

	_sel_name = _make_label("", 46 if c else 64, COL_WHITE, true)
	info.add_child(_sel_name)
	_sel_sub = _make_label("", 15 if c else 20, COL_VOLT, true)
	info.add_child(_sel_sub)
	_sel_passive = _make_label("", 13 if c else 15, COL_MUTED, false)
	_sel_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_sel_passive)

	var stat_grid: VBoxContainer = VBoxContainer.new()
	stat_grid.add_theme_constant_override("separation", 6 if c else 10)
	info.add_child(stat_grid)

	_sel_hp_lbl = _make_label("HP", 11 if c else 13, COL_WHITE, true)
	_sel_hp_bar = SkewBar.new()
	_sel_hp_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	stat_grid.add_child(_sel_hp_lbl)
	stat_grid.add_child(_sel_hp_bar)

	_sel_sp_lbl = _make_label("SP", 11 if c else 13, COL_WHITE, true)
	_sel_sp_bar = SkewBar.new()
	_sel_sp_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	_sel_sp_bar.fill_color = COL_DEF
	stat_grid.add_child(_sel_sp_lbl)
	stat_grid.add_child(_sel_sp_bar)

	_sel_spd_lbl = _make_label("SPEED", 11 if c else 13, COL_WHITE, true)
	_sel_spd_bar = SkewBar.new()
	_sel_spd_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	_sel_spd_bar.fill_color = COL_GOLD
	stat_grid.add_child(_sel_spd_lbl)
	stat_grid.add_child(_sel_spd_bar)

	# Bottom 7-Fighter Roster Strip
	var strip_h: float = 104.0 if c else 142.0
	var strip_panel: PanelContainer = PanelContainer.new()
	strip_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip_panel.offset_top = -(strip_h + 14.0)
	strip_panel.offset_bottom = -14.0
	strip_panel.offset_left = 48.0
	strip_panel.offset_right = -48.0
	strip_panel.add_theme_stylebox_override("panel", _make_flat_box(Color(0.06, 0.075, 0.11, 0.90), Color(1, 1, 1, 0.10), 0, 0, 12, 8))
	root.add_child(strip_panel)

	var r_row: HBoxContainer = HBoxContainer.new()
	r_row.alignment = BoxContainer.ALIGNMENT_CENTER
	r_row.add_theme_constant_override("separation", 10 if c else 12)
	strip_panel.add_child(r_row)

	var tile_w: float = 108.0 if c else 138.0
	var tile_h: float = 80.0 if c else 104.0
	var img_sz: float = 52.0 if c else 68.0
	for i: int in range(ROSTER.size()):
		var f: Dictionary = ROSTER[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(tile_w, tile_h)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var ci: int = i
		btn.pressed.connect(func() -> void: _select_roster_fighter(ci))
		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var p_img: TextureRect = TextureRect.new()
		p_img.texture = load(str(f["portrait"])) as Texture2D
		p_img.custom_minimum_size = Vector2(img_sz, img_sz)
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.add_child(p_img)
		bvb.add_child(_make_label(str(f["name"]), 11 if c else 13, COL_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
		btn.add_child(bvb)
		r_row.add_child(btn)
		_roster_btns.append(btn)

	_select_roster_fighter(_selected_roster_idx)
	return root


func _select_roster_fighter(idx: int) -> void:
	_selected_roster_idx = clampi(idx, 0, ROSTER.size() - 1)
	var f: Dictionary = ROSTER[_selected_roster_idx]
	var acc: Color = f["accent"] as Color
	_sel_portrait.texture = load(str(f["portrait"])) as Texture2D
	_sel_name.text = str(f["name"])
	_sel_sub.text = str(f["sub"])
	_sel_sub.add_theme_color_override("font_color", acc)
	_sel_passive.text = str(f["passive"])
	_sel_accent_line.color = acc
	_sel_hp_lbl.text = "HP  %d / 6" % int(f["hp"])
	_sel_hp_bar.ratio = float(f["hp"]) / 6.0
	_sel_hp_bar.fill_color = acc
	_sel_hp_bar.queue_redraw()
	_sel_sp_lbl.text = "SP  %d / 5" % int(f["sp"])
	_sel_sp_bar.ratio = float(f["sp"]) / 5.0
	_sel_sp_bar.queue_redraw()
	_sel_spd_lbl.text = "SPEED  %d / 4" % int(f["spd"])
	_sel_spd_bar.ratio = float(f["spd"]) / 4.0
	_sel_spd_bar.queue_redraw()

	for i: int in range(_roster_btns.size()):
		var active: bool = (i == _selected_roster_idx)
		var b_acc: Color = ROSTER[i]["accent"] as Color
		_roster_btns[i].add_theme_stylebox_override("normal", _make_flat_box(COL_SURFACE_ALT if active else Color(0.08, 0.095, 0.14, 0.72), b_acc if active else Color(1, 1, 1, 0.12), 4 if active else 0, 0, 6, 4))

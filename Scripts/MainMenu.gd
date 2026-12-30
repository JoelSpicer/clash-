extends Control

@onready var title_label: Control = get_node_or_null("TitleLabel") as Control
@onready var start_button: BaseButton = get_node_or_null("VBoxContainer/StartButton") as BaseButton
@onready var quit_button: BaseButton = get_node_or_null("VBoxContainer/QuitButton") as BaseButton
@onready var bg_container: Control = get_node_or_null("BackgroundContainer") as Control
@onready var layers: Array[TextureRect] = [
	get_node_or_null("BackgroundContainer/Layer1") as TextureRect,
	get_node_or_null("BackgroundContainer/Layer2") as TextureRect,
]

var bg_list: Array[Texture2D] = []
var current_layer_idx: int = 0
var active_bg_index: int = 0

var max_parallax: float = 18.0
var parallax_smoothness: float = 4.0
var base_bg_pos: Vector2 = Vector2.ZERO

const HUB_MODES: Array[Dictionary] = [
	{
		"title": "THE CIRCUIT",
		"sub": "CLIMB 3 LEAGUES · SPONSOR & DRAFT RUN",
		"tag": "SOLO",
		"accent": Color("c8ff2e"),
		"hero": "res://Art/Portraits/Duelist.png",
		"sprite": "res://Art/Sprites/Duelist/counter.png",
		"slide": 0,
		"check_intro": true,
	},
	{
		"title": "VERSUS",
		"sub": "LOCAL 2P · VS CPU · ONLINE 1V1",
		"tag": "PVP / CPU",
		"accent": Color("ff2a6d"),
		"hero": "res://Art/Portraits/Heavy.png",
		"sprite": "res://Art/Sprites/Heavy/idle.png",
		"slide": 1,
		"check_intro": false,
	},
	{
		"title": "DOJO",
		"sub": "36 TRIALS · TRAINING LAB & EXPANSION MECHANICS",
		"tag": "LEARN",
		"accent": Color("00e5ff"),
		"hero": "res://Art/Portraits/Shinobi.png",
		"sprite": "res://Art/Sprites/Shinobi/parry.png",
		"slide": 2,
		"check_intro": false,
	},
	{
		"title": "CHALLENGES",
		"sub": "DAILY CHALLENGE · IRON GAUNTLET · BOSS RUSH",
		"tag": "MODES",
		"accent": Color("ffd036"),
		"hero": "res://Art/Portraits/Ascendant.png",
		"sprite": "res://Art/Sprites/Ascendant/idle.png",
		"slide": 3,
		"check_intro": false,
	},
	{
		"title": "SHOP & PACKS",
		"sub": "BOOSTERS · CRAFTING · PALETTES & UNLOCKS",
		"tag": "DECK",
		"accent": Color("b26bff"),
		"hero": "res://Art/Portraits/Quick.png",
		"sprite": "res://Art/Sprites/Quick/idle.png",
		"slide": 5,
		"check_intro": false,
	},
]

var _sf6_root: Control = null
var _hub_accent_bar: ColorRect = null
var _hub_hero: TextureRect = null
var _hub_sprite: TextureRect = null
var _hub_title: Label = null
var _hub_sub: Label = null
var _hub_tile_btns: Array[Button] = []
var _selected_mode_idx: int = 0
var _hero_tween: Tween = null
var _credits_layer: CanvasLayer = null


func _ready() -> void:
	# Hide legacy scene layout nodes while keeping @onready refs intact
	if title_label != null:
		title_label.visible = false
	var legacy_vb: Control = get_node_or_null("VBoxContainer") as Control
	if legacy_vb != null:
		legacy_vb.visible = false

	# Darken background slideshow layers to match SF6 mockup backdrop
	for l: TextureRect in layers:
		if l != null:
			l.modulate = Color(0.16, 0.18, 0.24, 1.0)
	var scrim: ColorRect = ColorRect.new()
	scrim.name = "SF6BackdropTint"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.051, 0.059, 0.078, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	if bg_container != null:
		move_child(scrim, bg_container.get_index() + 1)

	_sf6_root = Control.new()
	_sf6_root.name = "SF6MainMenuRoot"
	_sf6_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sf6_root)

	_build_sf6_main_menu()

	if AudioManager != null:
		AudioManager.play_music("menu_theme")

	_init_slideshow()

	await get_tree().process_frame
	if not is_inside_tree():
		return
	var screen_size: Vector2 = get_viewport_rect().size
	if bg_container != null:
		bg_container.pivot_offset = screen_size / 2.0
		bg_container.scale = Vector2(1.05, 1.05)
		base_bg_pos = bg_container.position


func _process(delta: float) -> void:
	if bg_container == null:
		return
	var screen_size: Vector2 = get_viewport_rect().size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var center: Vector2 = screen_size / 2.0
	var offset_x: float = (mouse_pos.x - center.x) / maxf(1.0, center.x)
	var offset_y: float = (mouse_pos.y - center.y) / maxf(1.0, center.y)
	var target_pos: Vector2 = base_bg_pos - (Vector2(offset_x, offset_y) * max_parallax)
	bg_container.position = bg_container.position.lerp(target_pos, delta * parallax_smoothness)


func _unhandled_input(event: InputEvent) -> void:
	if _credits_layer != null and _credits_layer.visible:
		if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_credits_layer.visible = false
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_DOWN or ke.keycode == KEY_S:
		_select_hub_mode((_selected_mode_idx + 1) % HUB_MODES.size(), true)
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_UP or ke.keycode == KEY_W:
		_select_hub_mode((_selected_mode_idx - 1 + HUB_MODES.size()) % HUB_MODES.size(), true)
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
		_activate_hub_mode(_selected_mode_idx)
		get_viewport().set_input_as_handled()


func _make_label(txt: String, sz: int, col: Color, display: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", col)
	if display:
		UITheme.apply_display_font(l, sz)
	else:
		l.add_theme_font_size_override("font_size", sz)
	return l


func _build_sf6_main_menu() -> void:
	for ch: Node in _sf6_root.get_children():
		_sf6_root.remove_child(ch)
		ch.queue_free()
	_hub_tile_btns.clear()

	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()

	# 1. Right Vertical Accent Bar (exact mockup layout)
	_hub_accent_bar = ColorRect.new()
	_hub_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_accent_bar.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_hub_accent_bar.offset_left = -460.0 if c else -520.0
	_hub_accent_bar.offset_right = -444.0 if c else -496.0
	_hub_accent_bar.color = UITheme.accent()
	_sf6_root.add_child(_hub_accent_bar)

	# 2. Right Hero Portrait
	_hub_hero = TextureRect.new()
	_hub_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_hero.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var hero_sz: float = 470.0 if c else 560.0
	_hub_hero.offset_left = -hero_sz
	_hub_hero.offset_right = 16.0
	_hub_hero.offset_top = -hero_sz
	_hub_hero.offset_bottom = 16.0
	_hub_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sf6_root.add_child(_hub_hero)

	# 3. Foreground Action Sprite beside portrait
	_hub_sprite = TextureRect.new()
	_hub_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_sprite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hub_sprite.offset_left = -640.0 if c else -740.0
	_hub_sprite.offset_right = -380.0 if c else -420.0
	_hub_sprite.offset_top = -300.0 if c else -360.0
	_hub_sprite.offset_bottom = -30.0
	_hub_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sf6_root.add_child(_hub_sprite)

	# 4. Single sleek 38px SF6 Top Broadcast Bar (keeps left column pure mockup)
	_build_top_status_strip(c)

	# 5. Left Fighting Ground Column — ONLY Heading + Active Mode Info + 5 Big Mode Tiles
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.position = Vector2(52.0 if c else 64.0, 78.0 if c else 96.0)
	left_vb.size = Vector2(400.0 if c else 540.0, 480.0)
	left_vb.add_theme_constant_override("separation", 8 if c else 12)
	_sf6_root.add_child(left_vb)

	left_vb.add_child(_make_label("FIGHTING GROUND", 34 if c else 44, UITheme.TEXT_PRIMARY, true))
	_hub_title = _make_label("", 20 if c else 26, UITheme.accent(), true)
	left_vb.add_child(_hub_title)
	_hub_sub = _make_label("", 12 if c else 14, UITheme.TEXT_MUTED, false)
	left_vb.add_child(_hub_sub)

	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 6 if c else 12)
	left_vb.add_child(gap)

	for i: int in range(HUB_MODES.size()):
		var m: Dictionary = HUB_MODES[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(350.0 if c else 460.0, 46.0 if c else 62.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "  %s   [%s]" % [str(m["title"]), str(m["tag"])]
		UITheme.apply_display_font(btn, 18 if c else 24)
		var ci: int = i
		btn.mouse_entered.connect(func() -> void: _select_hub_mode(ci, true))
		btn.pressed.connect(func() -> void: _activate_hub_mode(ci))
		left_vb.add_child(btn)
		_hub_tile_btns.append(btn)

	_select_hub_mode(_selected_mode_idx, false)


func _build_top_status_strip(c: bool) -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.name = "SF6TopNavBar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 38.0
	bar.z_index = 100
	bar.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.03, 0.035, 0.055, 0.92), Color(1.0, 1.0, 1.0, 0.12), 1, 0, 16, 4))
	_sf6_root.add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)

	hb.add_child(_make_label("CLASH", 15, UITheme.accent(), true))

	var shortcuts: Array[Dictionary] = [
		{ "label": "PROFILE", "slide": 6 },
		{ "label": "CODEX", "slide": 8 },
		{ "label": "SETTINGS", "slide": 7 },
	]
	for sc: Dictionary in shortcuts:
		var b: Button = Button.new()
		b.text = str(sc["label"])
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UITheme.apply_display_font(b, 12)
		b.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		b.add_theme_color_override("font_hover_color", UITheme.TEXT_PRIMARY)
		var target_slide: int = int(sc["slide"])
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			RunManager.return_to_carousel_slide = target_slide
			SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		)
		hb.add_child(b)

	var credits_btn: Button = Button.new()
	credits_btn.text = "CREDITS"
	credits_btn.flat = true
	credits_btn.focus_mode = Control.FOCUS_NONE
	credits_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UITheme.apply_display_font(credits_btn, 12)
	credits_btn.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	credits_btn.add_theme_color_override("font_hover_color", UITheme.TEXT_PRIMARY)
	credits_btn.pressed.connect(_open_credits_popup)
	hb.add_child(credits_btn)

	if not OS.has_feature("web"):
		var qb: Button = Button.new()
		qb.text = "QUIT"
		qb.flat = true
		qb.focus_mode = Control.FOCUS_NONE
		qb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UITheme.apply_display_font(qb, 12)
		qb.add_theme_color_override("font_color", UITheme.OFFENCE_COL)
		qb.add_theme_color_override("font_hover_color", Color.WHITE)
		qb.pressed.connect(_on_quit_pressed)
		hb.add_child(qb)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	# Quick Resume pill if a save or active gauntlet exists
	var saves: Array[String] = RunSaveManager.get_save_files()
	if not saves.is_empty():
		var latest_file: String = saves[0]
		var latest_ts: String = ""
		for sf: String in saves:
			var sd: RunSaveData = RunSaveManager.load_run_data(sf)
			if sd != null and sd.timestamp >= latest_ts:
				latest_ts = sd.timestamp
				latest_file = sf
		var resume_btn: Button = Button.new()
		resume_btn.text = "RESUME RUN"
		resume_btn.focus_mode = Control.FOCUS_NONE
		UITheme.apply_sf6_button(resume_btn, UITheme.accent(), 11, 8, 2)
		var cap_file: String = latest_file
		resume_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			RunManager.load_run(cap_file)
		)
		hb.add_child(resume_btn)

	var dstore: Dictionary = DailyChallengeStore.load_store()
	var dcfg: Dictionary = DailyChallengeStore.get_daily_config()
	var date_key: String = str(dcfg.get("date", ""))
	if not (date_key in (dstore.get("completed_dates", []) as Array)):
		var daily_btn: Button = Button.new()
		daily_btn.text = "DAILY +%dT" % DailyChallengeStore.FIRST_CLEAR_TOKENS
		daily_btn.focus_mode = Control.FOCUS_NONE
		UITheme.apply_sf6_button(daily_btn, UITheme.FOIL_GOLD, 11, 8, 2)
		daily_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			RunManager.return_to_carousel_slide = 3
			RunManager.return_to_subtab = "daily"
			SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		)
		hb.add_child(daily_btn)

	var tokens: int = 0
	if RunManager != null and RunManager.meta_data != null:
		tokens = RunManager.meta_data.circuit_tokens
	var cc_store: Dictionary = CardCollectionStore.load_store()
	var total_cards: int = CardCollectionStore.get_all_actions().size()
	var owned_cards: int = total_cards if CardCollectionStore.is_dev_unlock_all_active() else (cc_store.get("owned_cards", []) as Array).size()
	var free_packs: int = int(cc_store.get("free_packs", 0))

	hb.add_child(_make_label("%dT" % tokens, 12, UITheme.FOIL_GOLD, true))
	hb.add_child(_make_label("%d/%d" % [owned_cards, total_cards], 11, UITheme.TEXT_MUTED, true))

	if free_packs > 0:
		var pack_btn: Button = Button.new()
		pack_btn.text = "PACKS (%d!)" % free_packs
		UITheme.apply_sf6_button(pack_btn, UITheme.FOIL_GOLD, 11, 8, 2)
		pack_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			RunManager.return_to_carousel_slide = 5
			RunManager.return_to_subtab = "packs"
			SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		)
		hb.add_child(pack_btn)

	var scale_btn: Button = Button.new()
	scale_btn.name = "MainUiScaleToggle"
	scale_btn.text = "UI: PC" if c else "UI: MOB"
	scale_btn.focus_mode = Control.FOCUS_NONE
	scale_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UITheme.apply_sf6_button(scale_btn, UITheme.accent() if c else UITheme.DEFENCE_COL, 11, 8, 2)
	scale_btn.pressed.connect(func() -> void:
		if SettingsManager != null:
			var next_mode: String = "mobile" if SettingsManager.is_compact_ui() else "pc"
			SettingsManager.update_ui_scale_mode(next_mode)
		AudioManager.play_sfx("ui_click")
		_build_sf6_main_menu()
	)
	hb.add_child(scale_btn)


func _build_resume_and_daily_row(parent_vb: VBoxContainer, c: bool) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent_vb.add_child(row)

	var saves: Array[String] = RunSaveManager.get_save_files()
	if not saves.is_empty():
		var latest_file: String = saves[0]
		var latest_ts: String = ""
		var latest_label: String = latest_file.get_basename()
		for sf: String in saves:
			var sd: RunSaveData = RunSaveManager.load_run_data(sf)
			if sd != null and sd.timestamp >= latest_ts:
				latest_ts = sd.timestamp
				latest_file = sf
				latest_label = sd.run_name if sd.run_name != "" else sf.get_basename()
		var resume_btn: Button = Button.new()
		resume_btn.text = "RESUME: %s" % latest_label.to_upper()
		resume_btn.custom_minimum_size = Vector2(0, 32 if c else 38)
		resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_primary_cta(resume_btn, UITheme.accent(), 12 if c else 14)
		var cap_file: String = latest_file
		resume_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm")
			RunManager.load_run(cap_file)
		)
		row.add_child(resume_btn)
	else:
		var gstore: Dictionary = GauntletStore.load_store()
		var grun: Dictionary = gstore.get("active_run", {})
		if not grun.is_empty():
			var bout_num: int = int(grun.get("streak", 0)) + 1
			var resume_g: Button = Button.new()
			resume_g.text = "RESUME GAUNTLET #%d" % bout_num
			resume_g.custom_minimum_size = Vector2(0, 32 if c else 38)
			resume_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UITheme.apply_primary_cta(resume_g, UITheme.accent(), 12 if c else 14)
			resume_g.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm")
				RunManager.return_to_carousel_slide = 3
				RunManager.return_to_subtab = "gauntlet"
				SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
			)
			row.add_child(resume_g)

	var dstore: Dictionary = DailyChallengeStore.load_store()
	var dcfg: Dictionary = DailyChallengeStore.get_daily_config()
	var date_key: String = str(dcfg.get("date", ""))
	var cleared_today: bool = date_key in (dstore.get("completed_dates", []) as Array)
	var daily_btn: Button = Button.new()
	daily_btn.text = "DAILY: %s" % ("CLEARED" if cleared_today else "+%dT" % DailyChallengeStore.FIRST_CLEAR_TOKENS)
	daily_btn.custom_minimum_size = Vector2(128, 32 if c else 38)
	UITheme.apply_sf6_button(daily_btn, UITheme.FOIL_GOLD if not cleared_today else UITheme.get_color("border_subtle"), 12 if c else 14, 10, 4)
	daily_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		RunManager.return_to_carousel_slide = 3
		RunManager.return_to_subtab = "daily"
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
	)
	row.add_child(daily_btn)


func _build_utility_row(c: bool) -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.name = "UtilityBar"
	hb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hb.offset_left = 48.0 if c else 60.0
	hb.offset_right = 620.0
	hb.offset_top = -48.0
	hb.offset_bottom = -16.0
	hb.add_theme_constant_override("separation", 8)
	_sf6_root.add_child(hb)

	var shortcuts: Array[Dictionary] = [
		{ "label": "PROFILE", "slide": 6 },
		{ "label": "COMPENDIUM", "slide": 8 },
		{ "label": "SETTINGS", "slide": 7 },
	]
	for sc: Dictionary in shortcuts:
		var b: Button = Button.new()
		b.text = str(sc["label"])
		b.focus_mode = Control.FOCUS_NONE
		UITheme.apply_sf6_button(b, UITheme.get_color("border_subtle"), 11, 10, 4)
		var target_slide: int = int(sc["slide"])
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			RunManager.return_to_carousel_slide = target_slide
			SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		)
		hb.add_child(b)

	var credits_btn: Button = Button.new()
	credits_btn.text = "CREDITS"
	credits_btn.focus_mode = Control.FOCUS_NONE
	UITheme.apply_sf6_button(credits_btn, UITheme.get_color("border_subtle"), 11, 10, 4)
	credits_btn.pressed.connect(_open_credits_popup)
	hb.add_child(credits_btn)

	if not OS.has_feature("web"):
		var qb: Button = Button.new()
		qb.text = "QUIT"
		qb.focus_mode = Control.FOCUS_NONE
		UITheme.apply_sf6_button(qb, UITheme.OFFENCE_COL, 11, 10, 4)
		qb.pressed.connect(_on_quit_pressed)
		hb.add_child(qb)

	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var ver_lbl: Label = _make_label("v" + ver, 11, UITheme.TEXT_MUTED, false)
	ver_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(ver_lbl)


func _select_hub_mode(idx: int, play_sfx: bool) -> void:
	_selected_mode_idx = clampi(idx, 0, HUB_MODES.size() - 1)
	if play_sfx and AudioManager != null:
		AudioManager.play_sfx("ui_hover", 0.08)
	var m: Dictionary = HUB_MODES[_selected_mode_idx]
	var acc: Color = m["accent"] as Color
	if _hub_title != null:
		_hub_title.text = str(m["title"])
		_hub_title.add_theme_color_override("font_color", acc)
	if _hub_sub != null:
		_hub_sub.text = str(m["sub"])
	if _hub_accent_bar != null:
		_hub_accent_bar.color = acc
	if _hub_hero != null:
		_hub_hero.texture = load(str(m["hero"])) as Texture2D
	if _hub_sprite != null:
		_hub_sprite.texture = load(str(m["sprite"])) as Texture2D

	if DisplayServer.get_name() != "headless" and _hub_hero != null:
		if _hero_tween != null and _hero_tween.is_valid():
			_hero_tween.kill()
		_hub_hero.modulate.a = 0.65
		_hero_tween = create_tween()
		_hero_tween.tween_property(_hub_hero, "modulate:a", 1.0, 0.16)

	for i: int in range(_hub_tile_btns.size()):
		var active: bool = (i == _selected_mode_idx)
		var b_acc: Color = HUB_MODES[i]["accent"] as Color
		var bg_col: Color = UITheme.get_color("surface_alt") if active else Color(0.08, 0.095, 0.14, 0.72)
		var bd_col: Color = b_acc if active else Color(1.0, 1.0, 1.0, 0.12)
		var st: StyleBoxFlat = UITheme.make_sf6_box(bg_col, bd_col, 0, 7 if active else 2, 16, 6)
		_hub_tile_btns[i].add_theme_stylebox_override("normal", st)
		_hub_tile_btns[i].add_theme_stylebox_override("hover", st)
		_hub_tile_btns[i].add_theme_stylebox_override("pressed", st)
		_hub_tile_btns[i].add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if active else UITheme.TEXT_MUTED)


func _activate_hub_mode(idx: int) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_confirm")
	var m: Dictionary = HUB_MODES[clampi(idx, 0, HUB_MODES.size() - 1)]
	if bool(m.get("check_intro", false)):
		_on_start_pressed()
		return
	RunManager.return_to_carousel_slide = int(m["slide"])
	SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")


func _init_slideshow() -> void:
	if GameManager != null and GameManager.environment_backgrounds.size() > 0:
		bg_list.assign(GameManager.environment_backgrounds.values())
		bg_list.shuffle()
		if layers[0] != null:
			layers[0].texture = bg_list[0]
			_animate_pan_zoom(layers[0])
		get_tree().create_timer(7.0).timeout.connect(_cycle_background)


func _cycle_background() -> void:
	if not is_inside_tree() or bg_list.is_empty():
		return
	active_bg_index = (active_bg_index + 1) % bg_list.size()
	var next_texture: Texture2D = bg_list[active_bg_index]
	var front_layer: TextureRect = layers[1 - current_layer_idx]
	var back_layer: TextureRect = layers[current_layer_idx]
	if front_layer == null or back_layer == null:
		return

	front_layer.texture = next_texture
	front_layer.modulate = Color(0.16, 0.18, 0.24, 0.0)
	front_layer.show()
	_animate_pan_zoom(front_layer)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(front_layer, "modulate:a", 1.0, 1.5)
	tween.tween_property(back_layer, "modulate:a", 0.0, 1.5)
	current_layer_idx = 1 - current_layer_idx
	tween.chain().tween_callback(func() -> void:
		if is_inside_tree():
			get_tree().create_timer(5.0).timeout.connect(_cycle_background)
	)


func _animate_pan_zoom(layer: TextureRect) -> void:
	layer.pivot_offset = layer.size / 2
	layer.scale = Vector2(1.05, 1.05)
	layer.rotation_degrees = 0
	var tween: Tween = create_tween()
	tween.set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(layer, "scale", Vector2(1.15, 1.15), 9.0)
	tween.tween_property(layer, "rotation_degrees", randf_range(-2.0, 2.0), 9.0)


func _on_start_pressed() -> void:
	if not RunManager.meta_data:
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")
		return
	if not RunManager.meta_data.seen_menu_tutorials.has("intro_begin"):
		RunManager.meta_data.seen_menu_tutorials["intro_begin"] = true
		RunManager._save_global_data()
		TutorialManager.setup_and_start_tutorial("begin")
	else:
		RunManager.return_to_carousel_slide = 0
		SceneLoader.change_scene("res://Scenes/CarouselHub.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _open_credits_popup() -> void:
	AudioManager.play_sfx("ui_click")
	if _credits_layer != null:
		_credits_layer.visible = true
		return
	var ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "MainMenuCreditsLayer"
	layer.layer = 120
	add_child(layer)
	_credits_layer = layer

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(UITheme.get_color("surface"), UITheme.accent(), 2, 4, 20, 16))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr: Label = _make_label("CLASH v%s — CREDITS & LICENSES" % ver, 18, UITheme.accent(), true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(hdr)

	var body: Label = Label.new()
	body.text = (
		"CLASH — Tactical Card Fighter\n\n"
		+ "Engine: Godot Engine 4.5 (MIT License — godotengine.org)\n"
		+ "Music & Audio Integration: Ovani Audio HipHop Vol. 3 & OvaniPlugin\n\n"
		+ "Controls: Mouse/Touch · Keys 1–8 (Cards) · R-Click (Glossary) · Esc (Pause)"
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 13)
	vb.add_child(body)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	UITheme.apply_primary_cta(close_btn, UITheme.accent(), 14)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		layer.visible = false
	)
	vb.add_child(close_btn)

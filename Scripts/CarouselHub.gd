extends Control

# --- CONFIGURATION ---
var slides: Array[Dictionary] = []
var current_index: int = 0
var is_transitioning: bool = false

# --- NODES ---
@onready var bg_current: TextureRect = $Background
@onready var bg_fader: TextureRect = $BackgroundFader
@onready var content_container: Control = $ContentContainer
@onready var title_label: Label = $UI_Layer/TitleLabel
@onready var btn_left: BaseButton = $UI_Layer/LeftArrow
@onready var btn_right: BaseButton = $UI_Layer/RightArrow
@onready var btn_back: BaseButton = $UI_Layer/BackButton

# --- PARALLAX SETTINGS ---
var max_parallax: float = 25.0        # How many pixels it can move in any direction
var parallax_smoothness: float = 4.0  # How "heavy/smooth" the movement feels
var base_bg_pos: Vector2 = Vector2.ZERO

# Tutorial Dynamic Nodes
var tut_layer: CanvasLayer
var tut_overlay: ColorRect
var tut_title: Label
var tut_panel: PanelContainer
var tut_desc: RichTextLabel
var help_btn: Button
var _tut_tween: Tween = null
var _submode_box: HBoxContainer = null
var _mute_btn: Button = null
var _top_tab_btns: Dictionary = {}
var _top_back_btn: Button = null
var _ui_scale_btn: Button = null
var _onboarding_overlay: Control = null

const TOP_BAR_TABS: Array[Dictionary] = [
	{ "label": "CIRCUIT", "idx": 0 },
	{ "label": "VERSUS", "idx": 1 },
	{ "label": "DOJO", "idx": 2 },
	{ "label": "CHALLENGES", "idx": 3 },
	{ "label": "SHOP", "idx": 5 },
	{ "label": "PROFILE", "idx": 6 },
	{ "label": "CODEX", "idx": 8 },
	{ "label": "SETTINGS", "idx": 7 },
]

const ONBOARDING_FLAG_PATH: String = "user://onboarding_seen.flag"

const HUB_CATEGORIES: Array[Dictionary] = [
	{ "name": "PLAY", "indices": [0, 1, 3] },
	{ "name": "DOJO & CODEX", "indices": [2, 8] },
	{ "name": "META & SETTINGS", "indices": [5, 6, 7] },
]
const ACTIVE_SLIDE_ORDER: Array[int] = [0, 1, 3, 2, 8, 5, 6, 7]
const SLIDE_SHORT_NAMES: Array[String] = [
	"CIRCUIT", "VERSUS", "DOJO", "CHALLENGES", "DAILY",
	"SHOP & PACKS", "PROFILE", "SETTINGS", "COMPENDIUM", "VERSUS", "CUP", "BOSS RUSH", "TRAINING LAB", "SEALED DRAFT", "CARD PACKS"
]


func is_tutorial_popup_visible() -> bool:
	return tut_overlay != null and tut_overlay.visible


func _ready() -> void:
	slides = [
		{
			"title": "THE CIRCUIT",
			"scene_path": "res://Scenes/MenuArcade.tscn",
			"bg_path": "res://Art/Background/LockerRoom.png",
			"tut_title": "WELCOME TO THE CIRCUIT",
			"tut_text": "This is the main roguelike mode. Choose your fighter's class, set your difficulty, optionally select a sponsor to alter your stats and gameplay, and battle your way through a gauntlet of opponents. Draft new Actions, Equipment and Buffs as you climb the ranks, gaining circuit tokens to unlock more classes and sponsors!",
		},
		{
			"title": "VERSUS",
			"scene_path": "res://Scenes/MenuVersusHub.tscn",
			"bg_path": "res://Art/Background/Dojo.png",
			"tut_title": "VERSUS (QUICK · ONLINE · CUP)",
			"tut_text": "Jump straight into a clash or run a bracket! Switch between Quick Match & Online (P1 vs CPU, Local 2P, CPU vs CPU, Online 1v1) and the 8-fighter Tournament Cup.",
		},
		{
			"title": "DOJO",
			"scene_path": "res://Scenes/MenuDojoHub.tscn",
			"bg_path": "res://Art/Background/Dojo.png",
			"tut_title": "DOJO TRIALS & TRAINING LAB",
			"tut_text": "Switch between structured Dojo Trials puzzles (earn first-time Circuit Tokens) and the free-form Training Lab sandbox with Auto-Refill HP/SP and live Clash Math inspection.",
		},
		{
			"title": "CHALLENGES",
			"scene_path": "res://Scenes/MenuChallengesHub.tscn",
			"bg_path": "res://Art/Background/Ring.png",
			"tut_title": "CHALLENGES (DAILY · GAUNTLET · BOSS RUSH · DRAFT)",
			"tut_text": "Take on seeded Daily Challenges, climb the endless Iron Gauntlet ladder, battle the Boss Rush, enter a Sealed Draft showdown, or claim Bounties!",
		},
		{
			"title": "DAILY CHALLENGE",
			"scene_path": "res://Scenes/MenuDailyChallenge.tscn",
			"bg_path": "res://Art/Background/Street.png",
			"tut_title": "DAILY CHALLENGE",
			"tut_text": "A deterministic 5-bout ladder seeded by today's calendar date with a rotating global combat mutator. Clear all 5 bouts to earn +25 bonus Circuit Tokens and extend your Daily Streak!",
		},
		{
			"title": "SHOP & PACKS",
			"scene_path": "res://Scenes/MenuShopHub.tscn",
			"bg_path": "res://Art/Background/Library.png",
			"tut_title": "SHOP & CARD PACKS",
			"tut_text": "Spend Circuit Tokens on Booster Packs, craft missing cards with Dust (4:1), or unlock new Classes, Sponsors, and Fighter Palettes!",
		},
		{
			"title": "CAREER & TROPHIES",
			"scene_path": "res://Scenes/MenuProfile.tscn",
			"bg_path": "res://Art/Background/LockerRoom.png",
			"tut_title": "CAREER & TROPHIES",
			"tut_text": "Review your lifetime combat telemetry, browse your last 30 matches in Match History, track 18 meta-progression Achievements for bonus Circuit Tokens, and equip unlocked Titles that appear on the VS Screen across every mode!",
		},
		{
			"title": "GAME SETTINGS",
			"scene_path": "res://Scenes/MenuSettings.tscn",
			"bg_path": "res://Art/Background/Dojo.png",
			"tut_title": "GAME SETTINGS",
			"tut_text": "Adjust your Audio, Visual, and Combat Speed preferences here.",
		},
		{
			"title": "COMPENDIUM",
			"scene_path": "res://Scenes/compendium.tscn",
			"bg_path": "res://Art/Background/Street.png",
			"tut_title": "COMPENDIUM",
			"tut_text": "Your ultimate knowledge base. Review the core rules of combat, look up what specific traits do, and browse the entire library of available Action cards.",
		},
		{
			"title": "MULTIPLAYER",
			"scene_path": "res://Scenes/Multi.tscn",
			"bg_path": "res://Art/Background/Ring.png",
			"tut_title": "MULTIPLAYER",
			"tut_text": "Fight your friends online with preset characters, if Joel has the server running!",
		},
		{
			"title": "TOURNAMENT CUP",
			"scene_path": "res://Scenes/MenuCup.tscn",
			"bg_path": "res://Art/Background/Ring.png",
			"tut_title": "8-FIGHTER TOURNAMENT CUP",
			"tut_text": "Build an 8-fighter single-elimination bracket from Premade and Custom fighters! Play your own matches, Spectate CPU vs CPU bouts live, or Fast-Sim to crown a Cup Champion.",
		},
		{
			"title": "BOSS RUSH",
			"scene_path": "res://Scenes/MenuBossRush.tscn",
			"bg_path": "res://Art/Background/Street.png",
			"tut_title": "ENDLESS BOSS RUSH",
			"tut_text": "Face all 12 Circuit Bosses back-to-back with your favorite Premade or Custom fighter! Recover +2 HP and claim a Gear or Full Recovery pitstop reward after every boss.",
		},
		{
			"title": "TRAINING LAB",
			"scene_path": "res://Scenes/MenuTraining.tscn",
			"bg_path": "res://Art/Background/Dojo.png",
			"tut_title": "TRAINING ROOM / LAB",
			"tut_text": "Practice combos, Parries, Guard Breaks, Wall Crushes, and Supers against a customizable Dummy with Auto-Refill HP/SP, Momentum Pinning, and a live Clash Math Inspector.",
		},
		{
			"title": "SEALED DRAFT",
			"scene_path": "res://Scenes/MenuSealedDraft.tscn",
			"bg_path": "res://Art/Background/LockerRoom.png",
			"tut_title": "SEALED DRAFT SHOWDOWN",
			"tut_text": "Draft an 8-card fighter from scratch (1 of 3 random cards × 8 rounds, plus 1 Equipment) and battle in a 5-bout 1P gauntlet or 2P alternating couch draft duel!",
		},
		{
			"title": "CARD PACKS",
			"scene_path": "res://Scenes/MenuCardPacks.tscn",
			"bg_path": "res://Art/Background/Library.png",
			"tut_title": "CARD PACKS & COLLECTION",
			"tut_text": "Spend Circuit Tokens on Standard, Offence, or Defence booster packs! Unowned cards unlock permanently, duplicates convert to Dust for 4:1 crafting, and every card has a 3% Foil chance.",
		},
	]
	
	btn_left.pressed.connect(func() -> void: _change_slide(-1))
	btn_right.pressed.connect(func() -> void: _change_slide(1))
	btn_back.pressed.connect(_on_back_pressed)
	
	# --- SETUP PARALLAX VISUALS ---
	# Wait one frame to ensure Godot has calculated the screen size
	await get_tree().process_frame
	if not is_inside_tree():
		return 
	var screen_size: Vector2 = get_viewport_rect().size
	
	# Set the pivot to the center so it scales outward uniformly
	bg_current.pivot_offset = screen_size / 2.0
	bg_fader.pivot_offset = screen_size / 2.0
	
	# Scale it up slightly so when it moves, we don't see the edges!
	bg_current.scale = Vector2(1.05, 1.05)
	bg_fader.scale = Vector2(1.05, 1.05)
	
	# Store the baseline position (usually 0,0)
	base_bg_pos = bg_current.position
	# ------------------------------
	
	
	_setup_tutorial_ui()
	_build_mode_strip()
	_build_audio_mute_toggle()
	if title_label != null:
		title_label.visible = false
	if btn_back != null:
		btn_back.visible = false
	if btn_left != null:
		btn_left.visible = false
	if btn_right != null:
		btn_right.visible = false
	if content_container:
		content_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		content_container.offset_left = 0.0
		content_container.offset_right = 0.0
		content_container.offset_top = 38.0
		content_container.offset_bottom = 0.0
		content_container.clip_contents = true
	
	var start_idx: int = 0
	if RunManager.return_to_carousel_slide >= 0:
		var raw_slide: int = RunManager.return_to_carousel_slide
		RunManager.return_to_carousel_slide = -1
		match raw_slide:
			3:
				start_idx = 3
				if RunManager.return_to_subtab == "":
					RunManager.return_to_subtab = "gauntlet"
			4:
				start_idx = 3
				RunManager.return_to_subtab = "daily"
			10:
				start_idx = 1
				RunManager.return_to_subtab = "cup"
			11:
				start_idx = 3
				RunManager.return_to_subtab = "boss_rush"
			12:
				start_idx = 2
				RunManager.return_to_subtab = "training"
			13:
				start_idx = 3
				RunManager.return_to_subtab = "draft"
			14:
				start_idx = 5
				RunManager.return_to_subtab = "packs"
			9:
				start_idx = 1
				if NetworkManager != null:
					NetworkManager.pending_online_lobby = true
			_:
				start_idx = clampi(raw_slide, 0, slides.size() - 1)
	elif TrialManager.return_to_dojo_slide:
		TrialManager.return_to_dojo_slide = false
		RunManager.return_to_subtab = "trials"
		start_idx = 2
	current_index = start_idx
	
	_load_slide_content(start_idx)
	_snap_background(start_idx)
	_refresh_mode_strip()
	
	# Check for first-launch onboarding or tutorial on the very first screen load
	if not _check_and_show_onboarding():
		_check_and_show_tutorial(start_idx)

func _process(delta: float) -> void:
	# 1. Get current screen size and mouse position
	var screen_size: Vector2 = get_viewport_rect().size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var center: Vector2 = screen_size / 2.0
	
	# 2. Calculate offset (Returns a value between -1.0 and 1.0)
	var offset_x: float = (mouse_pos.x - center.x) / center.x
	var offset_y: float = (mouse_pos.y - center.y) / center.y
	var mouse_offset: Vector2 = Vector2(offset_x, offset_y)
	
	# 3. Multiply by max distance and invert it (Negative moves OPPOSITE the mouse)
	var target_pos: Vector2 = base_bg_pos - (mouse_offset * max_parallax)
	
	# 4. Smoothly interpolate (lerp) to the target position
	bg_current.position = bg_current.position.lerp(target_pos, delta * parallax_smoothness)
	bg_fader.position = bg_fader.position.lerp(target_pos, delta * parallax_smoothness)

func _unhandled_input(event: InputEvent) -> void:
	if Pausemenu.visible:
		return

	if event is InputEventJoypadButton:
		var joy: InputEventJoypadButton = event as InputEventJoypadButton
		if not joy.pressed:
			return
		if tut_overlay and tut_overlay.visible:
			if joy.button_index == JOY_BUTTON_A or joy.button_index == JOY_BUTTON_B:
				_hide_tutorial()
				get_viewport().set_input_as_handled()
			return
		if joy.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_change_slide(-1)
			get_viewport().set_input_as_handled()
		elif joy.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_change_slide(1)
			get_viewport().set_input_as_handled()
		elif joy.button_index == JOY_BUTTON_Y:
			_show_current_tutorial()
			get_viewport().set_input_as_handled()
		return

	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if tut_overlay and tut_overlay.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or key_event.keycode == KEY_H:
			_hide_tutorial()
			get_viewport().set_input_as_handled()
		return

	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit or focused is OptionButton:
		return

	if event.is_action_pressed("ui_left") or key_event.keycode == KEY_Q:
		_change_slide(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or key_event.keycode == KEY_E:
		_change_slide(1)
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_H:
		_show_current_tutorial()
		get_viewport().set_input_as_handled()


func _change_slide(direction: int) -> void:
	if is_transitioning: return
	var pos: int = ACTIVE_SLIDE_ORDER.find(current_index)
	if pos < 0:
		pos = 0
	var next_pos: int = (pos + direction + ACTIVE_SLIDE_ORDER.size()) % ACTIVE_SLIDE_ORDER.size()
	_jump_to_slide(ACTIVE_SLIDE_ORDER[next_pos], direction)


func _jump_to_slide(target_idx: int, direction: int = 1) -> void:
	if is_transitioning or target_idx == current_index:
		return
	is_transitioning = true
	AudioManager.play_sfx("ui_hover", 0.08)

	current_index = clampi(target_idx, 0, slides.size() - 1)
	var slide_data: Dictionary = slides[current_index]
	title_label.text = str(slide_data["title"])
	if DisplayServer.get_name() != "headless":
		title_label.pivot_offset = title_label.size / 2.0
		title_label.scale = Vector2(1.08, 1.08)
		var ttw: Tween = create_tween()
		ttw.tween_property(title_label, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_mode_strip()
	
	# A + B. Crossfade Background & Slide Content IN PARALLEL (snappy 0.22s)
	var new_bg: Texture2D = load(str(slide_data["bg_path"])) as Texture2D
	var old_content: Control = content_container.get_child(0) as Control if content_container.get_child_count() > 0 else null
	var packed: PackedScene = load(str(slide_data["scene_path"])) as PackedScene
	var new_scene: Control = packed.instantiate() as Control
	
	var screen_width: float = get_viewport_rect().size.x
	var enter_pos: Vector2 = Vector2(screen_width, 0) if direction > 0 else Vector2(-screen_width, 0)
	var exit_pos: Vector2 = Vector2(-screen_width, 0) if direction > 0 else Vector2(screen_width, 0)
	
	new_scene.position = enter_pos
	content_container.add_child(new_scene)
	
	var t_slide: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t_slide.tween_property(new_scene, "position", Vector2.ZERO, 0.22)
	if old_content:
		t_slide.tween_property(old_content, "position", exit_pos, 0.22)
	if new_bg:
		bg_fader.texture = new_bg
		bg_fader.modulate.a = 0.0
		bg_fader.visible = true
		t_slide.tween_property(bg_fader, "modulate:a", 1.0, 0.22)
	
	await t_slide.finished
	if new_bg:
		bg_current.texture = new_bg
		bg_fader.modulate.a = 0.0
	if old_content: old_content.queue_free()
	is_transitioning = false
	
	# Check for tutorial AFTER the slide finishes moving
	_check_and_show_tutorial(current_index)

func _load_slide_content(idx: int) -> void:
	var data: Dictionary = slides[idx]
	title_label.text = str(data["title"])
	for child in content_container.get_children():
		child.queue_free()
	var packed: PackedScene = load(str(data["scene_path"])) as PackedScene
	var scene: Node = packed.instantiate()
	content_container.add_child(scene)

func _snap_background(idx: int) -> void:
	var tex: Texture2D = load(str(slides[idx]["bg_path"])) as Texture2D
	if tex: bg_current.texture = tex

func _on_back_pressed() -> void:
	SceneLoader.change_scene("res://Scenes/MainMenu.tscn")

# =========================================================
# TUTORIAL SYSTEM
# =========================================================

func _build_mode_strip() -> void:
	var ui_layer: Node = get_node_or_null("UI_Layer")
	if ui_layer == null:
		return
	var bar: PanelContainer = PanelContainer.new()
	bar.name = "SF6TopNavBar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 38.0
	bar.z_index = 50
	bar.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.03, 0.035, 0.055, 0.94), Color(1.0, 1.0, 1.0, 0.12), 1, 0, 12, 4))
	ui_layer.add_child(bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	bar.add_child(hb)

	_top_back_btn = Button.new()
	_top_back_btn.text = "← TITLE"
	_top_back_btn.focus_mode = Control.FOCUS_NONE
	_top_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UITheme.apply_sf6_button(_top_back_btn, Color(1.0, 1.0, 1.0, 0.14), 11, 8, 2)
	_top_back_btn.pressed.connect(_on_back_pressed)
	hb.add_child(_top_back_btn)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(1, 20)
	div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div.color = Color(1.0, 1.0, 1.0, 0.16)
	hb.add_child(div)

	_top_tab_btns.clear()
	for td: Dictionary in TOP_BAR_TABS:
		var tidx: int = int(td["idx"])
		var b: Button = Button.new()
		b.text = str(td["label"])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cap_i: int = tidx
		b.pressed.connect(func() -> void:
			var dir: int = 1 if cap_i >= current_index else -1
			_jump_to_slide(cap_i, dir)
		)
		hb.add_child(b)
		_top_tab_btns[tidx] = b

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	_submode_box = HBoxContainer.new()
	_submode_box.name = "SF6TopRightUtils"
	_submode_box.add_theme_constant_override("separation", 6)
	hb.add_child(_submode_box)


func _get_category_for_slide(slide_idx: int) -> int:
	for ci: int in range(HUB_CATEGORIES.size()):
		var idxs: Array = HUB_CATEGORIES[ci]["indices"] as Array
		if slide_idx in idxs:
			return ci
	return 0


func _apply_strip_btn_style(btn: Button, is_active: bool, bottom_border_only: bool = false) -> void:
	if bottom_border_only:
		UITheme.apply_sf6_tab(btn, is_active, UITheme.accent(), 12, 12, 2)
		return
	UITheme.apply_sf6_tab(btn, is_active, UITheme.accent(), 11, 10, 2)


func _refresh_mode_strip() -> void:
	for tidx_var: Variant in _top_tab_btns.keys():
		var tidx: int = int(tidx_var)
		var b: Button = _top_tab_btns[tidx_var] as Button
		if is_instance_valid(b):
			UITheme.apply_sf6_tab(b, tidx == current_index, UITheme.accent(), 11, 7, 3)


func _setup_tutorial_ui() -> void:
	# 1. Add Help Button to UI Layer
	help_btn = Button.new()
	help_btn.text = "?"
	$UI_Layer.add_child(help_btn)
	
	# --- FIX 2: PRECISE BUTTON PLACEMENT ---
	help_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_btn.offset_left = -56
	help_btn.offset_top = 16
	help_btn.offset_right = -16
	help_btn.offset_bottom = 52
	UITheme.apply_sf6_button(help_btn, UITheme.get_color("border_subtle"), 14, 6, 4)
	help_btn.pressed.connect(_show_current_tutorial)

	# NavHintLabel intentionally hidden in SF6 layout for a full-screen unobstructed viewport
	var nav_hint: Label = Label.new()
	nav_hint.name = "NavHintLabel"
	nav_hint.visible = false
	$UI_Layer.add_child(nav_hint)
	
	# 2. Setup CanvasLayer so Popup is always on top
	tut_layer = CanvasLayer.new()
	tut_layer.layer = 100
	add_child(tut_layer)
	
	# 3. Setup Dimmed Overlay
	tut_overlay = ColorRect.new()
	tut_overlay.color = Color(0, 0, 0, 0.85)
	tut_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	tut_overlay.hide()
	tut_layer.add_child(tut_overlay)
	
	# --- FIX 1: CENTER CONTAINER ---
	var center_container: CenterContainer = CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	tut_overlay.add_child(center_container)
	
	# 4. Setup Popup Panel
	tut_panel = PanelContainer.new()
	tut_panel.custom_minimum_size = Vector2(500, 300)
	center_container.add_child(tut_panel)
	# -------------------------------
	
	tut_panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(UITheme.get_color("surface"), UITheme.accent(), 2, 4, 20, 18))
	
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	tut_panel.add_child(margin)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)
	
	tut_title = Label.new()
	tut_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_display_font(tut_title, 24)
	tut_title.add_theme_color_override("font_color", UITheme.accent())
	vbox.add_child(tut_title)
	
	tut_desc = RichTextLabel.new()
	tut_desc.bbcode_enabled = true
	tut_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(tut_desc)
	
	var close_btn: Button = Button.new()
	close_btn.text = "GOT IT"
	close_btn.custom_minimum_size = Vector2(150, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.apply_primary_cta(close_btn, UITheme.accent(), 15)
	close_btn.pressed.connect(func() -> void: 
		AudioManager.play_sfx("ui_click")
		_hide_tutorial() # Call the new hide animation!
	)
	vbox.add_child(close_btn)

func _check_and_show_tutorial(idx: int) -> void:
	if not RunManager.meta_data: return
	
	var menu_key: String = str(slides[idx]["title"])
	if not RunManager.meta_data.seen_menu_tutorials.has(menu_key):
		RunManager.meta_data.seen_menu_tutorials[menu_key] = true
		RunManager._save_global_data()
		_show_current_tutorial()

func _show_current_tutorial() -> void:
	if current_index < 0 or current_index >= slides.size():
		return
	AudioManager.play_sfx("ui_confirm")
	var data: Dictionary = slides[current_index]
	
	tut_title.text = str(data.get("tut_title", data.get("title", "HELP")))
	tut_desc.text = "[center]" + str(data.get("tut_text", "")) + "[/center]"
	
	if _tut_tween and _tut_tween.is_valid():
		_tut_tween.kill()
	
	# --- POP-IN ANIMATION ---
	tut_overlay.show()
	tut_overlay.modulate.a = 0.0
	
	# Wait 1 frame so the panel can calculate its true size
	await get_tree().process_frame
	if not is_inside_tree():
		return
	
	# Set pivot to the center so it scales outward
	tut_panel.pivot_offset = tut_panel.size / 2
	tut_panel.scale = Vector2(0.5, 0.5)
	
	if _tut_tween and _tut_tween.is_valid():
		_tut_tween.kill()
	_tut_tween = create_tween().set_parallel(true)
	_tut_tween.tween_property(tut_overlay, "modulate:a", 1.0, 0.2)
	_tut_tween.tween_property(tut_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _hide_tutorial() -> void:
	if _tut_tween and _tut_tween.is_valid():
		_tut_tween.kill()
	# --- POP-OUT ANIMATION ---
	tut_panel.pivot_offset = tut_panel.size / 2
	
	_tut_tween = create_tween().set_parallel(true)
	_tut_tween.tween_property(tut_overlay, "modulate:a", 0.0, 0.2)
	_tut_tween.tween_property(tut_panel, "scale", Vector2(0.8, 0.8), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
	# Wait for the animation to finish before hiding the node entirely
	_tut_tween.chain().tween_callback(tut_overlay.hide)


func _build_audio_mute_toggle() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ui_layer: Node = get_node_or_null("UI_Layer")
	if ui_layer == null:
		return
	_mute_btn = Button.new()
	_mute_btn.name = "HubMuteToggle"
	_mute_btn.anchor_left = 1.0
	_mute_btn.anchor_right = 1.0
	_mute_btn.anchor_top = 0.0
	_mute_btn.anchor_bottom = 0.0
	_mute_btn.offset_left = -168.0
	_mute_btn.offset_right = -66.0
	_mute_btn.offset_top = 16.0
	_mute_btn.offset_bottom = 52.0
	_mute_btn.tooltip_text = "Toggle Master Audio Mute (also unlocks browser audio)"
	UITheme.apply_sf6_button(_mute_btn, UITheme.get_color("border_subtle"), 11, 8, 4)
	_mute_btn.pressed.connect(_on_toggle_mute)
	ui_layer.add_child(_mute_btn)
	_sync_mute_button()

	_ui_scale_btn = Button.new()
	_ui_scale_btn.name = "HubUiScaleToggle"
	_ui_scale_btn.anchor_left = 1.0
	_ui_scale_btn.anchor_right = 1.0
	_ui_scale_btn.anchor_top = 0.0
	_ui_scale_btn.anchor_bottom = 0.0
	_ui_scale_btn.offset_left = -266.0
	_ui_scale_btn.offset_right = -176.0
	_ui_scale_btn.offset_top = 16.0
	_ui_scale_btn.offset_bottom = 52.0
	_ui_scale_btn.tooltip_text = "Switch between Compact PC and Large Mobile UI scale"
	UITheme.apply_sf6_button(_ui_scale_btn, UITheme.get_color("border_subtle"), 11, 8, 4)
	_ui_scale_btn.pressed.connect(_on_toggle_ui_scale)
	if _submode_box != null:
		help_btn.reparent(_submode_box)
		UITheme.apply_sf6_button(help_btn, Color(1.0, 1.0, 1.0, 0.14), 11, 7, 2)
		_mute_btn.reparent(_submode_box)
		_submode_box.move_child(_mute_btn, 0)
		_submode_box.add_child(_ui_scale_btn)
		_submode_box.move_child(_ui_scale_btn, 0)
	else:
		ui_layer.add_child(_ui_scale_btn)
	_sync_ui_scale_button()


func _on_toggle_ui_scale() -> void:
	if SettingsManager == null:
		return
	var next_mode: String = "mobile" if SettingsManager.is_compact_ui() else "pc"
	SettingsManager.update_ui_scale_mode(next_mode)
	AudioManager.play_sfx("ui_click")
	_sync_ui_scale_button()
	if title_label != null:
		UITheme.apply_display_font(title_label, 28 if SettingsManager.is_compact_ui() else 34)
	_load_slide_content(current_index)


func _sync_ui_scale_button() -> void:
	if _ui_scale_btn == null:
		return
	var is_compact: bool = SettingsManager != null and SettingsManager.is_compact_ui()
	_ui_scale_btn.text = "UI: PC" if is_compact else "UI: MOB"
	_ui_scale_btn.add_theme_color_override("font_color", UITheme.accent() if is_compact else UITheme.ACCENT_CYAN)


func _on_toggle_mute() -> void:
	var muted: bool = not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, muted)
	_sync_mute_button()
	if not muted:
		AudioManager.play_sfx("ui_click")


func _sync_mute_button() -> void:
	if _mute_btn == null:
		return
	var muted: bool = AudioServer.is_bus_mute(0)
	_mute_btn.text = "AUDIO: OFF" if muted else "AUDIO: ON"
	_mute_btn.add_theme_color_override("font_color", UITheme.OFFENCE_COL if muted else UITheme.accent())


func _check_and_show_onboarding() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if FileAccess.file_exists(ONBOARDING_FLAG_PATH):
		return false
	if RunManager != null and RunManager.meta_data != null:
		var matches: int = int(RunManager.meta_data.career_stats.get("matches", 0))
		if matches > 0 or not RunManager.meta_data.completed_trials.is_empty():
			_mark_onboarding_seen()
			return false

	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "FirstLaunchOnboardingLayer"
	layer.layer = 115
	add_child(layer)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	_onboarding_overlay = bg

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 270)
	panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(UITheme.get_color("surface"), UITheme.accent(), 2, 4, 24, 20))
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "WELCOME TO CLASH!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_display_font(title, 26)
	title.add_theme_color_override("font_color", UITheme.accent())
	vb.add_child(title)

	var body: Label = Label.new()
	body.text = "CLASH is a simultaneous tactical fighter where reading Priority, Momentum, Parries, and Guard Breaks wins the match.\n\nWant a fast 3-minute Dojo Basics walkthrough, or jump straight into the modes?"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.88, 0.88, 0.90))
	vb.add_child(body)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	var dojo_btn: Button = Button.new()
	dojo_btn.text = "START 3-MIN DOJO BASICS"
	dojo_btn.custom_minimum_size = Vector2(220, 44)
	dojo_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm")
		_mark_onboarding_seen()
		layer.queue_free()
		_onboarding_overlay = null
		_jump_to_slide(2)
	)
	hb.add_child(dojo_btn)

	var skip_btn: Button = Button.new()
	skip_btn.text = "JUMP STRAIGHT IN"
	skip_btn.custom_minimum_size = Vector2(180, 44)
	skip_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_mark_onboarding_seen()
		layer.queue_free()
		_onboarding_overlay = null
	)
	hb.add_child(skip_btn)
	return true


func _mark_onboarding_seen() -> void:
	var f: FileAccess = FileAccess.open(ONBOARDING_FLAG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("1")
		f.close()

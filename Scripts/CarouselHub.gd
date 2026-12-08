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
var _cat_buttons: Array[Button] = []
var _submode_box: HBoxContainer = null
var _cat_last_slide: Array[int] = [0, 2, 5]
var _mute_btn: Button = null
var _onboarding_overlay: Control = null

const ONBOARDING_FLAG_PATH: String = "user://onboarding_seen.flag"

const HUB_CATEGORIES: Array[Dictionary] = [
	{ "name": "PLAY", "indices": [0, 1, 3, 10, 13] },
	{ "name": "DOJO & CODEX", "indices": [2, 8] },
	{ "name": "META & SETTINGS", "indices": [5, 6, 7] },
]
const ACTIVE_SLIDE_ORDER: Array[int] = [0, 1, 3, 10, 13, 2, 8, 5, 6, 7]
const SLIDE_SHORT_NAMES: Array[String] = [
	"CIRCUIT", "QUICK MATCH", "DOJO", "CHALLENGES", "DAILY",
	"SHOP & PACKS", "PROFILE", "SETTINGS", "COMPENDIUM", "ONLINE", "CUP", "BOSS RUSH", "TRAINING LAB", "SEALED DRAFT", "CARD PACKS"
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
			"title": "QUICK MATCH",
			"scene_path": "res://Scenes/MenuQuick.tscn",
			"bg_path": "res://Art/Background/Dojo.png",
			"tut_title": "QUICK MATCH / VERSUS",
			"tut_text": "Jump straight into a clash! Cycle modes between P1 vs CPU, Local 2P, CPU vs CPU (Spectate), and Online 1v1 (Private or Public Room). Pick your arena, CPU difficulty, and AI personality!",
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
			"tut_title": "CHALLENGES (DAILY · GAUNTLET · BOSS RUSH)",
			"tut_text": "Take on seeded Daily Challenges, climb the endless Iron Gauntlet ladder, or test your build against the Boss Rush!",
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
	if content_container:
		content_container.offset_bottom = -82.0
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
			11:
				start_idx = 3
				RunManager.return_to_subtab = "boss_rush"
			12:
				start_idx = 2
				RunManager.return_to_subtab = "training"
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
	var strip_panel: PanelContainer = PanelContainer.new()
	strip_panel.name = "ModeStripPanel"
	strip_panel.anchor_left = 0.5
	strip_panel.anchor_right = 0.5
	strip_panel.anchor_top = 1.0
	strip_panel.anchor_bottom = 1.0
	strip_panel.offset_left = -480.0
	strip_panel.offset_right = 480.0
	strip_panel.offset_top = -78.0
	strip_panel.offset_bottom = -26.0
	var pst: StyleBoxFlat = StyleBoxFlat.new()
	pst.bg_color = Color(0.05, 0.05, 0.05, 0.92)
	pst.border_color = Color(0.28, 0.28, 0.28, 0.95)
	pst.set_border_width_all(1)
	pst.set_corner_radius_all(4)
	pst.content_margin_left = 10
	pst.content_margin_right = 10
	pst.content_margin_top = 4
	pst.content_margin_bottom = 4
	strip_panel.add_theme_stylebox_override("panel", pst)
	ui_layer.add_child(strip_panel)

	var strip_vb: VBoxContainer = VBoxContainer.new()
	strip_vb.add_theme_constant_override("separation", 4)
	strip_panel.add_child(strip_vb)

	var cat_hb: HBoxContainer = HBoxContainer.new()
	cat_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cat_hb.add_theme_constant_override("separation", 8)
	strip_vb.add_child(cat_hb)

	_cat_buttons.clear()
	for ci: int in range(HUB_CATEGORIES.size()):
		var cb: Button = Button.new()
		cb.text = str(HUB_CATEGORIES[ci]["name"])
		cb.custom_minimum_size = Vector2(146, 20)
		cb.add_theme_font_size_override("font_size", 11)
		var cap_ci: int = ci
		cb.pressed.connect(func() -> void:
			var target_slide: int = _cat_last_slide[cap_ci]
			if target_slide != current_index:
				var dir: int = 1 if target_slide > current_index else -1
				_jump_to_slide(target_slide, dir)
		)
		cat_hb.add_child(cb)
		_cat_buttons.append(cb)

	_submode_box = HBoxContainer.new()
	_submode_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_submode_box.add_theme_constant_override("separation", 6)
	strip_vb.add_child(_submode_box)


func _get_category_for_slide(slide_idx: int) -> int:
	for ci: int in range(HUB_CATEGORIES.size()):
		var idxs: Array = HUB_CATEGORIES[ci]["indices"] as Array
		if slide_idx in idxs:
			return ci
	return 0


func _apply_strip_btn_style(btn: Button, is_active: bool, bottom_border_only: bool = false) -> void:
	var make_st: Callable = func(bg: Color, border: Color) -> StyleBoxFlat:
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.set_corner_radius_all(3)
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		if bottom_border_only:
			st.border_width_left = 0
			st.border_width_right = 0
			st.border_width_top = 0
			st.border_width_bottom = 2
		else:
			st.set_border_width_all(2)
		st.bg_color = bg
		st.border_color = border
		return st

	var normal_bg: Color = Color(0.085, 0.145, 0.250, 0.96) if is_active else Color(0.035, 0.050, 0.095, 0.92)
	var normal_bd: Color = Color(0.0, 0.86, 0.98, 1.0) if is_active else Color(0.12, 0.45, 0.60, 0.75)
	var hover_bg: Color = Color(0.115, 0.190, 0.320, 0.98) if is_active else Color(0.070, 0.110, 0.195, 0.96)
	var hover_bd: Color = Color(0.0, 0.94, 1.0, 1.0) if is_active else Color(0.0, 0.76, 0.90, 0.92)
	var press_bg: Color = Color(0.045, 0.080, 0.160, 1.0)

	btn.add_theme_stylebox_override("normal", make_st.call(normal_bg, normal_bd))
	btn.add_theme_stylebox_override("hover", make_st.call(hover_bg, hover_bd))
	btn.add_theme_stylebox_override("pressed", make_st.call(press_bg, Color.WHITE))
	btn.add_theme_stylebox_override("focus", make_st.call(hover_bg, hover_bd))


func _refresh_mode_strip() -> void:
	var active_cat: int = _get_category_for_slide(current_index)
	_cat_last_slide[active_cat] = current_index

	for ci: int in range(_cat_buttons.size()):
		var cb: Button = _cat_buttons[ci]
		if not is_instance_valid(cb):
			continue
		_apply_strip_btn_style(cb, ci == active_cat, true)

	if _submode_box == null:
		return
	for c: Node in _submode_box.get_children():
		c.queue_free()

	var g_active: bool = not (GauntletStore.load_store().get("active_run", {}) as Dictionary).is_empty()
	var d_cfg: Dictionary = DailyChallengeStore.get_daily_config()
	var d_open: bool = not (str(d_cfg.get("date", "")) in (DailyChallengeStore.load_store().get("completed_dates", []) as Array))
	var cup_active: bool = bool(CupBracketStore.load_bracket().get("active", false))
	var free_packs: int = int(CardCollectionStore.load_store().get("free_packs", 0))

	var cat_indices: Array = HUB_CATEGORIES[active_cat]["indices"] as Array
	for idx_var: Variant in cat_indices:
		var idx: int = int(idx_var)
		var b: Button = Button.new()
		var lbl_txt: String = SLIDE_SHORT_NAMES[idx] if idx < SLIDE_SHORT_NAMES.size() else str(slides[idx].get("title", ""))
		if idx == 3 and (g_active or d_open):
			lbl_txt += " •"
		elif idx == 5 and free_packs > 0:
			lbl_txt += " (%d!)" % free_packs
		elif idx == 10 and cup_active:
			lbl_txt += " •"
		b.text = lbl_txt
		b.custom_minimum_size = Vector2(110, 22)
		b.add_theme_font_size_override("font_size", 11)
		_apply_strip_btn_style(b, idx == current_index, false)
		var target_i: int = idx
		b.pressed.connect(func() -> void:
			var dir: int = 1 if target_i >= current_index else -1
			_jump_to_slide(target_i, dir)
		)
		_submode_box.add_child(b)


func _setup_tutorial_ui() -> void:
	# 1. Add Help Button to UI Layer
	help_btn = Button.new()
	help_btn.text = "?"
	$UI_Layer.add_child(help_btn)
	
	# --- FIX 2: PRECISE BUTTON PLACEMENT ---
	help_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_btn.offset_left = -80  # Pull it 80 pixels left from the right edge
	help_btn.offset_top = 20    # Push it 20 pixels down from the top edge
	help_btn.offset_right = -40 # Make it 40 pixels wide
	help_btn.offset_bottom = 60 # Make it 40 pixels tall
	help_btn.pressed.connect(_show_current_tutorial)

	# Subtle bottom navigation hint bar
	var nav_hint: Label = Label.new()
	nav_hint.name = "NavHintLabel"
	nav_hint.text = "◀ / ▶ or Q / E (LB / RB): Switch Mode   ·   H: Help   ·   Arrows / Enter: Navigate"
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_hint.offset_top = -26.0
	nav_hint.offset_bottom = -6.0
	nav_hint.add_theme_font_size_override("font_size", 12)
	nav_hint.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.72))
	nav_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	nav_hint.add_theme_constant_override("outline_size", 3)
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
	
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	style.set_border_width_all(2)
	style.border_color = Color(0.0, 0.76, 0.90, 0.72)
	style.set_corner_radius_all(4)
	tut_panel.add_theme_stylebox_override("panel", style)
	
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
	tut_title.add_theme_font_size_override("font_size", 24)
	tut_title.add_theme_color_override("font_color", Color.YELLOW)
	vbox.add_child(tut_title)
	
	tut_desc = RichTextLabel.new()
	tut_desc.bbcode_enabled = true
	tut_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(tut_desc)
	
	var close_btn: Button = Button.new()
	close_btn.text = "GOT IT"
	close_btn.custom_minimum_size = Vector2(150, 50)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
	_mute_btn.offset_right = -68.0
	_mute_btn.offset_top = 12.0
	_mute_btn.offset_bottom = 42.0
	_mute_btn.tooltip_text = "Toggle Master Audio Mute (also unlocks browser audio)"
	_mute_btn.add_theme_font_size_override("font_size", 12)
	_mute_btn.pressed.connect(_on_toggle_mute)
	ui_layer.add_child(_mute_btn)
	_sync_mute_button()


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
	_mute_btn.modulate = Color(1.0, 0.55, 0.55) if muted else Color(0.75, 0.96, 0.80)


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
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	st.border_color = Color(0.45, 0.82, 1.0, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "WELCOME TO CLASH!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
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

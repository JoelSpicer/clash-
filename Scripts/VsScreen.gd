extends Control

const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")

@onready var background: TextureRect = get_node_or_null("Background") as TextureRect
@onready var legacy_content: Control = get_node_or_null("Content") as Control
@onready var legacy_flash: ColorRect = get_node_or_null("FlashOverlay") as ColorRect
@onready var legacy_top_bar: Control = get_node_or_null("TopLetterbox") as Control
@onready var legacy_bottom_bar: Control = get_node_or_null("BottomLetterbox") as Control
@onready var legacy_arena_label: Label = get_node_or_null("ArenaLabel") as Label

var max_parallax: float = 18.0
var parallax_smoothness: float = 4.0
var base_bg_pos: Vector2 = Vector2.ZERO

var _stage: Control = null
var _top_bar: ColorRect = null
var _bottom_bar: ColorRect = null
var _flash: ColorRect = null
var _slash_line: ColorRect = null
var _vs_badge: PanelContainer = null
var _p1_half: Control = null
var _p2_half: Control = null
var _p1_bubble_panel: PanelContainer = null
var _p2_bubble_panel: PanelContainer = null
var _p1_bubble_lbl: Label = null
var _p2_bubble_lbl: Label = null
var _transitioned: bool = false


func _ready() -> void:
	# Hide legacy scene children so our fixed-anchor layout owns the viewport cleanly
	for legacy: Node in [legacy_content, legacy_flash, legacy_top_bar, legacy_bottom_bar, legacy_arena_label]:
		if legacy is CanvasItem:
			(legacy as CanvasItem).visible = false
	for extra_name: String in ["P1_Name_Label", "P2_Name_Label"]:
		var n: Node = get_node_or_null(extra_name)
		if n is CanvasItem:
			(n as CanvasItem).visible = false

	_build_vs_stage()
	_populate_data()

	await get_tree().process_frame
	if not is_inside_tree():
		return

	if background:
		var screen_size: Vector2 = get_viewport_rect().size
		background.pivot_offset = screen_size / 2.0
		background.scale = Vector2(1.06, 1.06)
		base_bg_pos = background.position

	_play_intro_animation()

	await get_tree().create_timer(4.4).timeout
	if is_inside_tree():
		_go_to_combat()


func _unhandled_input(event: InputEvent) -> void:
	if _transitioned:
		return
	var skip: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			skip = true
	elif event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER or k.keycode == KEY_ESCAPE):
			skip = true
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.pressed and (jb.button_index == JOY_BUTTON_A or jb.button_index == JOY_BUTTON_START):
			skip = true

	if skip:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_click")
		_go_to_combat()


func _go_to_combat() -> void:
	if _transitioned:
		return
	_transitioned = true
	SceneLoader.change_scene("res://Scenes/CombatArena.tscn")


func _build_vs_stage() -> void:
	# Dark tint over background so monochrome UI always reads crisply
	var bg_dim: ColorRect = ColorRect.new()
	bg_dim.color = Color(0.03, 0.03, 0.03, 0.68)
	bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_dim)

	# Main shakeable stage container
	_stage = Control.new()
	_stage.name = "VSStage"
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	# --- LEFT HALF (P1) ---
	_p1_half = Control.new()
	_p1_half.anchor_left = 0.0
	_p1_half.anchor_right = 0.5
	_p1_half.anchor_top = 0.0
	_p1_half.anchor_bottom = 1.0
	_p1_half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_p1_half)

	# --- RIGHT HALF (P2) ---
	_p2_half = Control.new()
	_p2_half.anchor_left = 0.5
	_p2_half.anchor_right = 1.0
	_p2_half.anchor_top = 0.0
	_p2_half.anchor_bottom = 1.0
	_p2_half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_p2_half)

	# --- CENTER VERTICAL SLASH ---
	_slash_line = ColorRect.new()
	_slash_line.color = Color(0.92, 0.92, 0.92, 0.9)
	_slash_line.anchor_left = 0.5
	_slash_line.anchor_right = 0.5
	_slash_line.anchor_top = 0.0
	_slash_line.anchor_bottom = 1.0
	_slash_line.offset_left = -2.0
	_slash_line.offset_right = 2.0
	_slash_line.offset_top = 58.0
	_slash_line.offset_bottom = -58.0
	_slash_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_slash_line)

	# --- CENTER VS MEDALLION ---
	_vs_badge = PanelContainer.new()
	_vs_badge.anchor_left = 0.5
	_vs_badge.anchor_right = 0.5
	_vs_badge.anchor_top = 0.45
	_vs_badge.anchor_bottom = 0.45
	_vs_badge.offset_left = -58.0
	_vs_badge.offset_right = 58.0
	_vs_badge.offset_top = -46.0
	_vs_badge.offset_bottom = 46.0
	_vs_badge.pivot_offset = Vector2(58.0, 46.0)
	_vs_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs_style: StyleBoxFlat = StyleBoxFlat.new()
	vs_style.bg_color = Color(0.06, 0.06, 0.06, 0.98)
	vs_style.border_color = Color.WHITE
	vs_style.set_border_width_all(3)
	vs_style.set_corner_radius_all(6)
	vs_style.shadow_color = Color(0, 0, 0, 0.75)
	vs_style.shadow_size = 12
	_vs_badge.add_theme_stylebox_override("panel", vs_style)
	_stage.add_child(_vs_badge)

	var vs_lbl: Label = Label.new()
	vs_lbl.text = "VS"
	vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_lbl.add_theme_font_size_override("font_size", 54)
	vs_lbl.add_theme_color_override("font_color", Color.WHITE)
	vs_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	vs_lbl.add_theme_constant_override("outline_size", 8)
	_vs_badge.add_child(vs_lbl)

	# --- TOP LETTERBOX BAR ---
	_top_bar = ColorRect.new()
	_top_bar.color = Color(0.04, 0.04, 0.04, 0.98)
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_bottom = 58.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar)

	var top_border: ColorRect = ColorRect.new()
	top_border.color = Color(0.32, 0.32, 0.32, 1.0)
	top_border.anchor_left = 0.0
	top_border.anchor_right = 1.0
	top_border.anchor_top = 1.0
	top_border.anchor_bottom = 1.0
	top_border.offset_top = -2.0
	_top_bar.add_child(top_border)

	var arena_lbl: Label = Label.new()
	arena_lbl.name = "TopArenaLabel"
	arena_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	arena_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arena_lbl.add_theme_font_size_override("font_size", 22)
	arena_lbl.add_theme_color_override("font_color", Color.WHITE)
	_top_bar.add_child(arena_lbl)

	# --- BOTTOM LETTERBOX BAR ---
	_bottom_bar = ColorRect.new()
	_bottom_bar.color = Color(0.04, 0.04, 0.04, 0.98)
	_bottom_bar.anchor_left = 0.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_bottom = 1.0
	_bottom_bar.offset_top = -58.0
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom_bar)

	var bot_border: ColorRect = ColorRect.new()
	bot_border.color = Color(0.32, 0.32, 0.32, 1.0)
	bot_border.anchor_left = 0.0
	bot_border.anchor_right = 1.0
	bot_border.anchor_top = 0.0
	bot_border.anchor_bottom = 0.0
	bot_border.offset_bottom = 2.0
	_bottom_bar.add_child(bot_border)

	var skip_lbl: Label = Label.new()
	skip_lbl.text = "CLICK OR PRESS SPACE TO SKIP"
	skip_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	skip_lbl.add_theme_font_size_override("font_size", 13)
	skip_lbl.add_theme_color_override("font_color", Color(0.62, 0.62, 0.62))
	_bottom_bar.add_child(skip_lbl)

	# --- IMPACT FLASH OVERLAY ---
	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.modulate.a = 0.0
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _build_fighter_side(
	parent: Control,
	data: CharacterData,
	is_right: bool,
	title_text: String,
	class_line: String,
	traits_line: String,
	is_boss: bool
) -> Dictionary:
	# Fixed-bounds Hero Full-Body Animated Sprite (NEVER resizes regardless of text length)
	var sprite_preview: FighterSpritePreview = FighterSpritePreviewScript.new()
	sprite_preview.anchor_left = 0.0
	sprite_preview.anchor_right = 1.0
	sprite_preview.anchor_top = 0.0
	sprite_preview.anchor_bottom = 1.0
	sprite_preview.offset_left = 24.0
	sprite_preview.offset_right = -24.0
	sprite_preview.offset_top = 128.0
	sprite_preview.offset_bottom = -192.0
	sprite_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var is_rival_side: bool = (is_right and RunManager.is_arcade_mode and RunManager.is_rival_match)
	var variant_aura: Color = FighterActorScript.resolve_variant_accent(data, is_rival_side) if (is_boss or is_rival_side) else Color(0.0, 0.0, 0.0, 0.0)
	if data != null:
		sprite_preview.set_fighter(data, is_right, &"idle", variant_aura)
	parent.add_child(sprite_preview)

	# Fixed-bounds Speech Bubble (top zone, never pushes portrait or nameplate)
	var bubble_panel: PanelContainer = PanelContainer.new()
	bubble_panel.anchor_left = 0.0
	bubble_panel.anchor_right = 1.0
	bubble_panel.anchor_top = 0.0
	bubble_panel.anchor_bottom = 0.0
	bubble_panel.offset_left = 28.0 if not is_right else 68.0
	bubble_panel.offset_right = -68.0 if not is_right else -28.0
	bubble_panel.offset_top = 68.0
	bubble_panel.offset_bottom = 132.0
	bubble_panel.clip_contents = true
	bubble_panel.modulate.a = 0.0
	bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bstyle: StyleBoxFlat = StyleBoxFlat.new()
	bstyle.bg_color = Color(0.067, 0.067, 0.067, 0.94)
	bstyle.border_color = Color(0.75, 0.75, 0.75, 0.95)
	bstyle.set_border_width_all(2)
	bstyle.set_corner_radius_all(4)
	bstyle.content_margin_left = 12
	bstyle.content_margin_right = 12
	bstyle.content_margin_top = 6
	bstyle.content_margin_bottom = 6
	bubble_panel.add_theme_stylebox_override("panel", bstyle)
	parent.add_child(bubble_panel)

	var bubble_lbl: Label = Label.new()
	bubble_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_lbl.visible_ratio = 0.0
	bubble_lbl.add_theme_font_size_override("font_size", 15)
	bubble_lbl.add_theme_color_override("font_color", Color.WHITE)
	bubble_panel.add_child(bubble_lbl)

	# Fixed-height Fighter Nameplate Card (bottom zone — locked height = 120px)
	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.0
	card.anchor_right = 1.0
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = 28.0 if not is_right else 44.0
	card.offset_right = -44.0 if not is_right else -28.0
	card.offset_top = -186.0
	card.offset_bottom = -68.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cstyle: StyleBoxFlat = StyleBoxFlat.new()
	cstyle.bg_color = Color(0.067, 0.067, 0.067, 0.96)
	cstyle.border_color = Color.WHITE if not is_right else Color(0.68, 0.68, 0.68, 1.0)
	cstyle.border_width_left = 5 if not is_right else 2
	cstyle.border_width_right = 2 if not is_right else 5
	cstyle.border_width_top = 2
	cstyle.border_width_bottom = 2
	cstyle.set_corner_radius_all(4)
	cstyle.content_margin_left = 16
	cstyle.content_margin_right = 16
	cstyle.content_margin_top = 8
	cstyle.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", cstyle)
	parent.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 3)
	card.add_child(vbox)

	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT if is_right else HORIZONTAL_ALIGNMENT_LEFT

	if title_text != "":
		var t_lbl: Label = Label.new()
		t_lbl.text = "« %s »" % title_text.to_upper()
		t_lbl.horizontal_alignment = align
		t_lbl.clip_text = true
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.add_theme_color_override("font_color", Color(0.78, 0.78, 0.78))
		vbox.add_child(t_lbl)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	vbox.add_child(name_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = (data.character_name if data else "UNKNOWN").to_upper()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = align
	name_lbl.clip_text = true
	name_lbl.add_theme_font_size_override("font_size", 26)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = "HP %d  ·  SP %d" % [data.max_hp if data else 0, data.max_sp if data else 0]
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))

	if is_right:
		name_row.add_child(stats_lbl)
		name_row.add_child(name_lbl)
	else:
		name_row.add_child(name_lbl)
		name_row.add_child(stats_lbl)

	var cls_lbl: Label = Label.new()
	cls_lbl.text = class_line
	cls_lbl.horizontal_alignment = align
	cls_lbl.clip_text = true
	cls_lbl.add_theme_font_size_override("font_size", 14)
	cls_lbl.add_theme_color_override("font_color", Color.WHITE if is_boss else Color(0.72, 0.72, 0.72))
	vbox.add_child(cls_lbl)

	if traits_line != "":
		var tr_lbl: Label = Label.new()
		tr_lbl.text = traits_line
		tr_lbl.horizontal_alignment = align
		tr_lbl.clip_text = true
		tr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tr_lbl.add_theme_font_size_override("font_size", 12)
		tr_lbl.add_theme_color_override("font_color", Color(0.76, 0.76, 0.76))
		vbox.add_child(tr_lbl)

	if data != null and not data.deck.is_empty():
		var scout: Dictionary = DeckStatsBar.analyze_deck(data.deck)
		var sc_lbl: Label = Label.new()
		sc_lbl.text = "SCOUT: %s · Avg SP %.1f · GB×%d · Parry×%d" % [
			str(scout.get("archetype", "BALANCED")),
			float(scout.get("avg_cost", 0.0)),
			int(scout.get("guard_breaks", 0)),
			int(scout.get("parries", 0)),
		]
		sc_lbl.horizontal_alignment = align
		sc_lbl.clip_text = true
		sc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sc_lbl.add_theme_font_size_override("font_size", 11)
		sc_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
		vbox.add_child(sc_lbl)

	return { "bubble_panel": bubble_panel, "bubble_lbl": bubble_lbl }


func _populate_data() -> void:
	var env_name: String = GameManager.current_environment_name
	if background and GameManager.environment_backgrounds.has(env_name):
		background.texture = GameManager.environment_backgrounds[env_name]

	var top_lbl: Label = _top_bar.get_node_or_null("TopArenaLabel") as Label
	if top_lbl:
		var mode_suffix: String = "  ·  LEAGUE %d" % (RunManager.leagues_completed + 1) if RunManager.is_arcade_mode else ""
		top_lbl.text = "— %s%s —" % [env_name.to_upper(), mode_suffix]

	var p1: CharacterData = GameManager.next_match_p1_data
	var p2: CharacterData = GameManager.next_match_p2_data
	if RunManager.is_arcade_mode and RunManager.player_run_data:
		p1 = RunManager.player_run_data

	var equipped_title: String = RunManager.get_active_title()
	var local_is_p2: bool = (
		multiplayer.has_multiplayer_peer()
		and not multiplayer.get_peers().is_empty()
		and multiplayer.get_unique_id() == GameManager.p2_network_id
	)

	var p1_class_str: String = CharacterData.ClassType.keys()[p1.class_type] if (p1 and p1.class_type >= 0) else "UNKNOWN"
	var p1_nodes: Dictionary = _build_fighter_side(
		_p1_half, p1, false,
		equipped_title if not local_is_p2 else "",
		p1_class_str, "", false
	)
	_p1_bubble_panel = p1_nodes["bubble_panel"] as PanelContainer
	_p1_bubble_lbl = p1_nodes["bubble_lbl"] as Label

	var p2_class_str: String = CharacterData.ClassType.keys()[p2.class_type] if (p2 and p2.class_type >= 0) else "UNKNOWN"
	var boss_epithets: Array[String] = []
	var trait_lines: Array[String] = []
	if p2:
		for eq: EquipmentData in p2.equipment:
			if eq == null:
				continue
			var epithet: Variant = eq.get("boss_epithet")
			if epithet != null and str(epithet) != "":
				boss_epithets.append(str(epithet))
			trait_lines.append(eq.item_name)

	var is_boss: bool = not boss_epithets.is_empty() or (p2 != null and p2.character_name == "THE JUGGERNAUT")
	var p2_display_class: String = ("BOSS — " + " / ".join(boss_epithets)) if not boss_epithets.is_empty() else ("BOSS" if is_boss else p2_class_str)
	var p2_traits_str: String = ("[%s] " % p2_class_str if is_boss else "") + " · ".join(trait_lines) if not trait_lines.is_empty() else ""

	var p2_nodes: Dictionary = _build_fighter_side(
		_p2_half, p2, true,
		equipped_title if local_is_p2 else "",
		p2_display_class, p2_traits_str, is_boss
	)
	_p2_bubble_panel = p2_nodes["bubble_panel"] as PanelContainer
	_p2_bubble_lbl = p2_nodes["bubble_lbl"] as Label

	var banter: Dictionary = DialogueManager.get_intro_banter(p1, p2)
	_p1_bubble_lbl.text = str(banter.get("p1", ""))
	if GameManager.rival_intro_override != "":
		_p2_bubble_lbl.text = GameManager.rival_intro_override
	else:
		_p2_bubble_lbl.text = str(banter.get("p2", ""))


func _play_intro_animation() -> void:
	var screen_size: Vector2 = get_viewport_rect().size
	var half_w: float = screen_size.x * 0.5

	_vs_badge.scale = Vector2(2.6, 2.6)
	_vs_badge.modulate.a = 0.0
	_slash_line.scale.y = 0.0
	_p1_half.position.x = -half_w
	_p2_half.position.x = screen_size.x
	_top_bar.position.y = -64.0
	_bottom_bar.position.y = screen_size.y

	# Phase 1: Snappy slam-in
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_p1_half, "position:x", 0.0, 0.45)
	tw.tween_property(_p2_half, "position:x", half_w, 0.45)
	tw.tween_property(_top_bar, "position:y", 0.0, 0.40)
	tw.tween_property(_bottom_bar, "position:y", screen_size.y - 58.0, 0.40)

	# Phase 2: Center slash + VS slam + flash + shake
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		AudioManager.play_sfx("hit_heavy", 0.06)
		_shake_stage(14.0, 0.35)
		_flash.modulate.a = 0.75
		var ftw: Tween = create_tween()
		ftw.tween_property(_flash, "modulate:a", 0.0, 0.35)
	)
	tw.tween_property(_slash_line, "scale:y", 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_vs_badge, "modulate:a", 1.0, 0.10)
	tw.parallel().tween_property(_vs_badge, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Phase 3: Crisp P1 & P2 banter typewriter
	tw.tween_interval(0.18)
	tw.tween_property(_p1_bubble_panel, "modulate:a", 1.0, 0.15)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("ui_click"))
	tw.tween_property(_p1_bubble_lbl, "visible_ratio", 1.0, 0.60).set_trans(Tween.TRANS_LINEAR)

	tw.tween_interval(0.25)
	tw.tween_property(_p2_bubble_panel, "modulate:a", 1.0, 0.15)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("ui_click"))
	tw.tween_property(_p2_bubble_lbl, "visible_ratio", 1.0, 0.60).set_trans(Tween.TRANS_LINEAR)


func _shake_stage(intensity: float, duration: float) -> void:
	if _stage == null:
		return
	var orig: Vector2 = _stage.position
	var shake_tw: Tween = create_tween()
	shake_tw.tween_method(func(val: float) -> void:
		if is_instance_valid(_stage):
			_stage.position = orig + Vector2(randf_range(-val, val), randf_range(-val, val))
	, intensity, 0.0, duration)
	shake_tw.tween_callback(func() -> void:
		if is_instance_valid(_stage):
			_stage.position = orig
	)


func _process(delta: float) -> void:
	if background:
		var screen_size: Vector2 = get_viewport_rect().size
		if screen_size.x <= 0.0 or screen_size.y <= 0.0:
			return
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		var center: Vector2 = screen_size / 2.0
		var mouse_offset: Vector2 = Vector2((mouse_pos.x - center.x) / center.x, (mouse_pos.y - center.y) / center.y)
		var target_pos: Vector2 = base_bg_pos - (mouse_offset * max_parallax)
		background.position = background.position.lerp(target_pos, delta * parallax_smoothness)

extends Control

@onready var title_label: Label = $InnerMargin/VBox/TitleLabel
@onready var type_icon: Label = $InnerMargin/VBox/IconContainer/TypeIcon
@onready var stats_label: RichTextLabel = $InnerMargin/VBox/StatsLabel
@onready var cost_label: Label = $InnerMargin/VBox/CostPanel/CostLabel
@onready var card_border: Panel = $CardBorder
@onready var card_background: Control = $CardBackground

var _pending_action: ActionData = null
var _pending_cost: int = -1
var _art_frame: PanelContainer = null
var _icon_rect: TextureRect = null
var _stat_strip: HFlowContainer = null

const IconRegistryScript = preload("res://Scripts/UI/IconRegistry.gd")
const COL_OFFENCE: Color = Color(0.96, 0.20, 0.46, 1.0)
const COL_DEFENCE: Color = Color(0.0, 0.76, 0.96, 1.0)
const COL_SUPER: Color = Color(1.0, 0.86, 0.28, 1.0)
const COL_UTIL: Color = Color("#cfcfcf")
const FOIL_SHADER: Shader = preload("res://Data/Shaders/foil_sheen.gdshader")


func _ready() -> void:
	clip_contents = true
	if has_node("InnerMargin"):
		($InnerMargin as Control).clip_contents = true
	if title_label:
		title_label.clip_text = true
		title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.apply_display_font(title_label)
	if type_icon:
		type_icon.visible = false
		var icon_container: Control = type_icon.get_parent() as Control
		if icon_container != null and _art_frame == null:
			_art_frame = PanelContainer.new()
			_art_frame.name = "ArtIconFrame"
			_art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_art_frame.custom_minimum_size = Vector2(64, 64)
			_art_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_container.add_child(_art_frame)
			_icon_rect = TextureRect.new()
			_icon_rect.name = "CustomIcon"
			_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_icon_rect.custom_minimum_size = Vector2(54, 54)
			_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_art_frame.add_child(_icon_rect)
	if stats_label:
		stats_label.fit_content = false
		stats_label.scroll_active = false
		stats_label.clip_contents = true
		stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stats_label.custom_minimum_size = Vector2(0, 62)
		stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var vbox: VBoxContainer = stats_label.get_parent() as VBoxContainer
		if vbox != null and _stat_strip == null:
			_stat_strip = HFlowContainer.new()
			_stat_strip.name = "TraitPillsFlow"
			_stat_strip.alignment = FlowContainer.ALIGNMENT_CENTER
			_stat_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_stat_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_stat_strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_stat_strip.add_theme_constant_override("h_separation", 4)
			_stat_strip.add_theme_constant_override("v_separation", 4)
			vbox.add_child(_stat_strip)
			vbox.move_child(_stat_strip, stats_label.get_index())
	if _pending_action:
		set_card_data(_pending_action, _pending_cost)


func set_card_data(action: ActionData, override_cost: int = -1) -> void:
	_pending_action = action
	_pending_cost = override_cost

	if not title_label:
		return

	title_label.text = action.display_name.to_upper()
	title_label.add_theme_font_size_override("font_size", 15 if action.display_name.length() > 14 else 17)

	var final_cost: int = override_cost if override_cost != -1 else action.cost

	if cost_label:
		cost_label.text = str(final_cost) + " SP"
		if override_cost != -1 and override_cost < action.cost:
			cost_label.modulate = Color(0.55, 1.0, 0.72)
		else:
			cost_label.modulate = Color.WHITE

		var cost_bg: StyleBoxFlat = UITheme.make_pill_style(
			Color(0.55, 0.72, 0.88, 0.75),
			UITheme.BG_ALT,
			5,
			6,
			1
		)
		if has_node("InnerMargin/VBox/CostPanel"):
			$InnerMargin/VBox/CostPanel.add_theme_stylebox_override("panel", cost_bg)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.032, 0.042, 0.082, 0.96)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)

	var accent_col: Color = COL_UTIL
	if action.is_super:
		accent_col = COL_SUPER
		style.set_border_width_all(4)
		style.border_color = COL_SUPER
		style.shadow_color = Color(COL_SUPER.r, COL_SUPER.g, COL_SUPER.b, 0.32)
	elif action.type == ActionData.Type.OFFENCE:
		accent_col = COL_OFFENCE
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 6
		style.border_width_bottom = 3
		style.border_color = COL_OFFENCE
		style.shadow_color = Color(COL_OFFENCE.r, COL_OFFENCE.g, COL_OFFENCE.b, 0.24)
	elif action.type == ActionData.Type.DEFENCE:
		accent_col = COL_DEFENCE
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 3
		style.border_width_bottom = 6
		style.border_color = COL_DEFENCE
		style.shadow_color = Color(COL_DEFENCE.r, COL_DEFENCE.g, COL_DEFENCE.b, 0.24)

	stats_label.modulate = UITheme.TEXT_PRIMARY
	if type_icon:
		type_icon.text = ""
		type_icon.visible = false
	if _art_frame != null:
		_art_frame.add_theme_stylebox_override("panel", UITheme.make_card_art_frame_style(accent_col))
	if _icon_rect != null:
		_icon_rect.texture = IconRegistryScript.get_action_icon(action)
	_populate_stat_strip(action, accent_col)

	var trait_pills: Array[String] = []
	var is_foil_card: bool = CardCollectionStore.is_card_foil(action.display_name)
	if is_foil_card:
		trait_pills.append("✦ FOIL")
		style.border_color = Color(1.0, 0.85, 0.25)
		style.set_border_width_all(4)
	if card_background != null:
		if is_foil_card and DisplayServer.get_name() != "headless":
			var fmat: ShaderMaterial = ShaderMaterial.new()
			fmat.shader = FOIL_SHADER
			fmat.set_shader_parameter("sheen_speed", 0.0 if (SettingsManager != null and SettingsManager.is_reduce_motion()) else 0.9)
			card_background.material = fmat
		else:
			card_background.material = null
	if action.is_super: trait_pills.append("[SUPER]")
	if action.is_opener: trait_pills.append("[OPENER]")
	if action.guard_break: trait_pills.append("[GUARD BREAK]")
	if action.is_parry: trait_pills.append("[PARRY]")
	if action.reversal: trait_pills.append("[REVERSAL]")
	if action.retaliate: trait_pills.append("[RETALIATE]")
	if action.counter_value > 0: trait_pills.append("[COUNTER]")
	if action.multi_limit > 0: trait_pills.append("[MULTI %d]" % action.multi_limit)
	if action.repeat_count > 1: trait_pills.append("[REPEAT ×%d]" % action.repeat_count)
	if action.charge_value > 0: trait_pills.append("[CHARGE %d]" % action.charge_value)
	if action.discharge_target != ActionData.DischargeTarget.NONE:
		trait_pills.append("[%s]" % action.get_discharge_label().to_upper())
	if action.is_ambush: trait_pills.append("[AMBUSH]")
	if action.is_smoke: trait_pills.append("[SMOKE]")
	if action.trap_condition != ActionData.TrapCondition.NONE:
		trait_pills.append("[%s]" % action.get_trap_label().to_upper())

	var is_class_card: bool = action.display_name.begins_with("CLASS:")
	var has_pills: bool = (_stat_strip != null and _stat_strip.get_child_count() > 0)
	if is_class_card or not has_pills:
		stats_label.visible = true
		var body_text: String = action.description.c_unescape() if (action.description and action.description != "") else ""
		var body_font_size: int = 13 if body_text.length() <= 60 else 11
		stats_label.add_theme_font_size_override("normal_font_size", body_font_size)
		stats_label.add_theme_font_size_override("bold_font_size", body_font_size)
		stats_label.text = "[center]%s[/center]" % body_text
	else:
		stats_label.visible = false
		stats_label.text = ""

	card_border.add_theme_stylebox_override("panel", style)

	if is_class_card:
		$InnerMargin/VBox/IconContainer.visible = false
	else:
		$InnerMargin/VBox/IconContainer.visible = true


func _populate_stat_strip(action: ActionData, accent: Color) -> void:
	if _stat_strip == null:
		return
	for ch: Node in _stat_strip.get_children():
		_stat_strip.remove_child(ch)
		ch.queue_free()
	if action.display_name.begins_with("CLASS:"):
		_stat_strip.visible = false
		return

	var badges: Array[Array] = []
	var is_foil_card: bool = CardCollectionStore.is_card_foil(action.display_name)
	if is_foil_card:
		badges.append(["FOIL", UITheme.FOIL_GOLD])
	if action.is_super:
		badges.append(["SUPER", UITheme.FOIL_GOLD])
	if action.is_opener:
		badges.append(["OPENER", Color(1.0, 0.72, 0.28)])
	if action.damage > 0:
		badges.append(["DMG %d" % action.damage, COL_OFFENCE])
	if action.block_value > 0:
		badges.append(["BLK %d" % action.block_value, COL_DEFENCE])
	if action.dodge_value > 0:
		badges.append(["DDG %d" % action.dodge_value, Color(0.42, 0.90, 1.0)])
	if action.momentum_gain > 0:
		badges.append(["MOM +%d" % action.momentum_gain, UITheme.FOIL_GOLD])
	if action.fall_back_value > 0:
		badges.append(["FALL BACK %d" % action.fall_back_value, Color(0.65, 0.78, 0.95)])
	if action.recover_value > 0:
		badges.append(["REC +%d" % action.recover_value, Color(0.48, 0.85, 1.0)])
	if action.heal_value > 0:
		badges.append(["HEAL +%d" % action.heal_value, Color(0.38, 0.95, 0.62)])
	if action.tiring > 0:
		badges.append(["TIRING %d" % action.tiring, Color(1.0, 0.62, 0.22)])
	if action.guard_break:
		badges.append(["GUARD BREAK", Color(1.0, 0.50, 0.18)])
	if action.is_parry:
		badges.append(["PARRY", Color(1.0, 0.86, 0.28)])
	if action.reversal:
		badges.append(["REVERSAL", Color(0.35, 1.0, 0.85)])
	if action.retaliate:
		badges.append(["RETALIATE", Color(1.0, 0.42, 0.78)])
	if action.counter_value > 0:
		badges.append(["COUNTER %d" % action.counter_value, Color(0.42, 0.96, 1.0)])
	if action.create_opening > 0:
		badges.append(["OPEN %d" % action.create_opening, Color(1.0, 0.68, 0.28)])
	if action.opportunity > 0:
		badges.append(["OPP +%d" % action.opportunity, Color(1.0, 0.88, 0.35)])
	if action.multi_limit > 0:
		badges.append(["MULTI %d" % action.multi_limit, Color(0.80, 0.84, 0.92)])
	if action.repeat_count > 1:
		badges.append(["REPEAT ×%d" % action.repeat_count, Color(1.0, 0.46, 0.72)])
	if action.charge_value > 0:
		badges.append(["CHARGE +%d" % action.charge_value, Color(0.25, 0.92, 1.0)])
	if action.discharge_target != ActionData.DischargeTarget.NONE:
		badges.append([action.get_discharge_label().to_upper(), Color(1.0, 0.84, 0.22)])
	if action.is_smoke:
		badges.append(["SMOKE", Color(0.76, 0.46, 1.0)])
	if action.is_ambush:
		badges.append(["AMBUSH", Color(0.86, 0.54, 1.0)])
	if action.trap_condition != ActionData.TrapCondition.NONE:
		badges.append([action.get_trap_label().to_upper(), Color(1.0, 0.38, 0.48)])
	for s: Dictionary in action.statuses_to_apply:
		var s_name: String = str(s.get("name", "Effect"))
		var label_txt: String = "INJURE" if s_name == "Injured" else s_name.to_upper()
		badges.append([label_txt, Color(0.95, 0.38, 0.88)])

	for b: Array in badges:
		var col: Color = b[1] as Color
		var p: PanelContainer = PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UITheme.make_pill_style(col, UITheme.BG_ALT, 4, 5, 2))
		var lbl: Label = Label.new()
		lbl.text = str(b[0])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.24))
		p.add_child(lbl)
		_stat_strip.add_child(p)
	_stat_strip.visible = not badges.is_empty()
	if badges.is_empty() and _art_frame != null:
		_art_frame.add_theme_stylebox_override("panel", UITheme.make_card_art_frame_style(accent))

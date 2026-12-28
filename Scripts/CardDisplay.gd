extends Control

@onready var title_label: Label = $InnerMargin/VBox/TitleLabel
@onready var type_icon: Label = $InnerMargin/VBox/IconContainer/TypeIcon
@onready var stats_label: RichTextLabel = $InnerMargin/VBox/StatsLabel
@onready var cost_label: Label = $InnerMargin/VBox/CostPanel/CostLabel
@onready var card_border: Panel = $CardBorder
@onready var card_background: Control = $CardBackground

var _pending_action: ActionData = null
var _pending_cost: int = -1

const COL_OFFENCE: Color = Color(0.95, 0.18, 0.45, 1.0)
const COL_DEFENCE: Color = Color(0.0, 0.74, 0.95, 1.0)
const COL_SUPER: Color = Color.WHITE
const COL_UTIL: Color = Color("#cfcfcf")
const FOIL_SHADER: Shader = preload("res://Data/Shaders/foil_sheen.gdshader")


func _ready() -> void:
	clip_contents = true
	if has_node("InnerMargin"):
		($InnerMargin as Control).clip_contents = true
	if type_icon:
		type_icon.add_theme_font_size_override("font_size", 42)
	if title_label:
		title_label.clip_text = true
		title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if stats_label:
		stats_label.fit_content = false
		stats_label.scroll_active = false
		stats_label.clip_contents = true
		stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stats_label.custom_minimum_size = Vector2(0, 72)
		stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _pending_action:
		set_card_data(_pending_action, _pending_cost)


func set_card_data(action: ActionData, override_cost: int = -1) -> void:
	_pending_action = action
	_pending_cost = override_cost

	if not title_label:
		return

	title_label.text = action.display_name
	title_label.add_theme_font_size_override("font_size", 16 if action.display_name.length() > 14 else 18)

	var final_cost: int = override_cost if override_cost != -1 else action.cost

	if cost_label:
		cost_label.text = str(final_cost) + " SP"
		if override_cost != -1 and override_cost < action.cost:
			cost_label.modulate = Color(0.85, 1.0, 0.85)
		else:
			cost_label.modulate = Color.WHITE

		var cost_bg: StyleBoxFlat = StyleBoxFlat.new()
		cost_bg.bg_color = Color(0.05, 0.05, 0.05, 0.85)
		cost_bg.border_color = Color(0.45, 0.45, 0.45, 0.9)
		cost_bg.set_border_width_all(1)
		cost_bg.set_corner_radius_all(4)
		if has_node("InnerMargin/VBox/CostPanel"):
			$InnerMargin/VBox/CostPanel.add_theme_stylebox_override("panel", cost_bg)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.set_corner_radius_all(6)

	type_icon.text = ""
	type_icon.modulate = Color.WHITE
	stats_label.text = ""
	stats_label.modulate = Color.WHITE

	if action.is_super:
		style.set_border_width_all(5)
		style.border_color = COL_SUPER
		type_icon.text = "★"
		type_icon.modulate = COL_SUPER
	elif action.type == ActionData.Type.OFFENCE:
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 6
		style.border_width_bottom = 2
		style.border_color = COL_OFFENCE
		if action.guard_break:
			type_icon.text = "🔨"
		elif action.counter_value > 0:
			type_icon.text = "⚡"
		elif action.multi_limit > 0:
			type_icon.text = "🔁"
		elif action.damage >= 4:
			type_icon.text = "💥"
		elif action.damage == 0 and not action.statuses_to_apply.is_empty():
			type_icon.text = "🩸"
		else:
			type_icon.text = "⚔"
		type_icon.modulate = COL_OFFENCE
		stats_label.modulate = COL_OFFENCE
	elif action.type == ActionData.Type.DEFENCE:
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 2
		style.border_width_bottom = 6
		style.border_color = COL_DEFENCE
		if action.is_parry:
			type_icon.text = "✴"
		elif action.dodge_value > 0:
			type_icon.text = "💨"
		elif action.reversal:
			type_icon.text = "🔄"
		elif action.heal_value > 0:
			type_icon.text = "❤"
		else:
			type_icon.text = "🛡"
		type_icon.modulate = COL_DEFENCE
		stats_label.modulate = COL_DEFENCE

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

	var pill_header: String = ("[font_size=11][b]" + " ".join(trait_pills) + "[/b][/font_size]\n") if not trait_pills.is_empty() else ""
	var body_text: String = ""

	if action.description and action.description != "":
		body_text = action.description.c_unescape()
	else:
		var parts: Array[String] = []
		if action.damage > 0:
			parts.append(str(action.damage) + " DMG")
		if action.block_value > 0:
			parts.append(str(action.block_value) + " BLOCK")
		if action.dodge_value > 0:
			parts.append(str(action.dodge_value) + " DODGE")
		if action.heal_value > 0:
			parts.append("+" + str(action.heal_value) + " HP")

		for s: Dictionary in action.statuses_to_apply:
			var status_name: String = str(s.get("name", "Effect"))
			var duration: int = int(s.get("duration", 0))
			var status_text: String = "Apply " + status_name
			if duration > 0:
				status_text += " (" + str(duration) + ")"
			parts.append(status_text)

		body_text = "\n".join(parts)

	var total_chars: int = body_text.length() + (22 if not trait_pills.is_empty() else 0)
	var body_font_size: int = 14 if total_chars <= 48 else (12 if total_chars <= 95 else 11)
	stats_label.add_theme_font_size_override("normal_font_size", body_font_size)
	stats_label.add_theme_font_size_override("bold_font_size", body_font_size)
	stats_label.text = "[center]%s%s[/center]" % [pill_header, body_text]

	card_border.add_theme_stylebox_override("panel", style)

	if action.display_name.begins_with("CLASS:"):
		$InnerMargin/VBox/IconContainer.visible = false
	else:
		$InnerMargin/VBox/IconContainer.visible = true

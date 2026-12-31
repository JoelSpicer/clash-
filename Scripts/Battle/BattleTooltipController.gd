extends Node
class_name BattleTooltipController

var preview_card: Control
var tooltip_panel: PanelContainer
var tooltip_label: RichTextLabel
var equipment_grid: HBoxContainer
var preview_base_pos: Vector2 = Vector2.ZERO

var _tooltip_tween: Tween
var _preview_tween: Tween


func setup(
	p_preview_card: Control,
	p_tooltip_panel: PanelContainer,
	p_tooltip_label: RichTextLabel,
	p_equipment_grid: HBoxContainer,
	p_preview_base_pos: Vector2
) -> void:
	preview_card = p_preview_card
	tooltip_panel = p_tooltip_panel
	tooltip_label = p_tooltip_label
	equipment_grid = p_equipment_grid
	preview_base_pos = p_preview_base_pos

	if preview_card:
		preview_card.visible = false
	if tooltip_label:
		tooltip_label.visible = false
	if tooltip_panel:
		tooltip_panel.visible = false


var _glossary_card_name: String = ""


func show_card_preview(card: ActionData, _effective_cost: int, diff_bbcode: String = "", show_glossary: bool = false) -> void:
	if card == null:
		return
	# SF6 layout: keep the arena unobstructed — never pop up the separate floating card preview on hover.
	if preview_card != null:
		preview_card.visible = false
	if _preview_tween and _preview_tween.is_valid():
		_preview_tween.kill()

	if show_glossary:
		_glossary_card_name = card.display_name
		if tooltip_panel != null:
			tooltip_panel.add_theme_stylebox_override("panel", UITheme.make_sf6_box(Color(0.06, 0.075, 0.11, 0.96), UITheme.accent(), 0, 4, 16, 14))
			tooltip_panel.z_index = 95
		_update_keyword_tooltip(card, diff_bbcode)
	else:
		# Keep right-click glossary drawer open when merely hovering over another card
		if _glossary_card_name != "" and tooltip_panel != null and tooltip_panel.visible:
			return
		if _tooltip_tween and _tooltip_tween.is_valid():
			_tooltip_tween.kill()
		if tooltip_panel:
			tooltip_panel.visible = false


func toggle_card_glossary(card: ActionData, effective_cost: int, diff_bbcode: String = "") -> void:
	if card == null:
		return
	if tooltip_panel != null and tooltip_panel.visible and _glossary_card_name == card.display_name:
		_glossary_card_name = ""
		if _tooltip_tween and _tooltip_tween.is_valid():
			_tooltip_tween.kill()
		tooltip_panel.visible = false
	else:
		show_card_preview(card, effective_cost, diff_bbcode, true)


func hide_all() -> void:
	if _preview_tween and _preview_tween.is_valid():
		_preview_tween.kill()
	if preview_card:
		preview_card.visible = false

	if _tooltip_tween and _tooltip_tween.is_valid():
		_tooltip_tween.kill()
	# Do not auto-hide a pinned right-click glossary drawer on mouse exit
	if _glossary_card_name == "" and tooltip_panel:
		tooltip_panel.visible = false


func populate_equipment(p1_data: CharacterData) -> void:
	if not equipment_grid or p1_data == null:
		return
	for child: Node in equipment_grid.get_children():
		child.queue_free()

	for item: EquipmentData in p1_data.equipment:
		if item == null:
			continue
		var badge: Control = create_equipment_badge(item)
		var tip: String = _build_equipment_tooltip_text(item)
		badge.mouse_entered.connect(func() -> void: show_equipment_tooltip(tip, badge))
		badge.mouse_exited.connect(hide_all)
		equipment_grid.add_child(badge)


static func create_equipment_badge(item: EquipmentData) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(40, 40)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	var st: StyleBoxFlat = UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 4, 4)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", st)

	var icon: TextureRect = TextureRect.new()
	icon.texture = preload("res://Scripts/UI/IconRegistry.gd").get_equipment_icon(item)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(30, 30)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)
	return panel


static func get_equipment_emoji(item: EquipmentData) -> String:
	var n: String = item.item_name.to_lower()
	if "adrenaline" in n or "syringe" in n or "shot" in n:
		return "💉"
	if "snack" in n or "food" in n or "meal" in n:
		return "🍙"
	if "armour" in n or "armor" in n or "shield" in n or "vest" in n:
		return "🛡️"
	if "tape" in n or "bandage" in n or "med" in n:
		return "🩹"
	if "energy" in n or "drink" in n or "tonic" in n:
		return "⚡"
	if "bandana" in n or "belt" in n or "headband" in n or "flow" in n:
		return "🥋"
	if "scouter" in n or "implant" in n or "eye" in n or "visor" in n:
		return "👁️"
	if "cleat" in n or "boot" in n or "shoe" in n:
		return "👟"
	if "jacket" in n or "coat" in n or "thorn" in n:
		return "🧥"
	if "wrap" in n or "glove" in n:
		return "🥊"
	if "knuckle" in n or "weight" in n or "brass" in n:
		return "👊"
	if "supplement" in n or "serum" in n or "drug" in n:
		return "🧪"
	if item.bonus_max_hp > 0 or item.heal_on_win > 0:
		return "❤️"
	if item.bonus_max_sp > 0 or item.starting_sp_bonus > 0:
		return "⚡"
	if item.damage_modifier > 0:
		return "⚔️"
	if item.block_modifier > 0 or item.starting_barrier > 0:
		return "🛡️"
	return "⚙️"


func _clamp_tooltip_global_pos(desired: Vector2, panel_size: Vector2) -> Vector2:
	var vp: Vector2 = tooltip_panel.get_viewport_rect().size if tooltip_panel != null else Vector2(1152.0, 648.0)
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1152.0, 648.0)
	var clamped_x: float = clampf(desired.x, 12.0, maxf(12.0, vp.x - panel_size.x - 12.0))
	var clamped_y: float = clampf(desired.y, 12.0, maxf(12.0, vp.y - panel_size.y - 12.0))
	return Vector2(clamped_x, clamped_y)


func show_equipment_tooltip(text: String, icon_node: Control) -> void:
	if not tooltip_panel or not tooltip_label:
		return
	if _tooltip_tween and _tooltip_tween.is_valid():
		_tooltip_tween.kill()

	tooltip_label.text = text
	tooltip_label.visible = true
	var target_size: Vector2 = tooltip_panel.get_minimum_size()
	tooltip_panel.size = target_size

	tooltip_panel.visible = true
	tooltip_panel.modulate.a = 0.0

	var icon_bottom: float = icon_node.global_position.y + icon_node.size.y
	var desired: Vector2 = Vector2(icon_node.global_position.x, icon_bottom + 15.0)
	var clamped: Vector2 = _clamp_tooltip_global_pos(desired, target_size)

	tooltip_panel.global_position = Vector2(clamped.x, clamped.y - 12.0)

	_tooltip_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tooltip_tween.tween_property(tooltip_panel, "modulate:a", 1.0, 0.15)
	_tooltip_tween.tween_property(tooltip_panel, "global_position:y", clamped.y, 0.2)


func _update_keyword_tooltip(card: ActionData, diff_bbcode: String = "") -> void:
	if not tooltip_label or not tooltip_panel:
		return

	var active_keys: Array[String] = []
	if card.type == ActionData.Type.OFFENCE: active_keys.append("Offence")
	if card.type == ActionData.Type.DEFENCE: active_keys.append("Defence")
	if card.cost > 0: active_keys.append("Cost")
	if card.damage > 0: active_keys.append("Damage")
	if card.momentum_gain > 0: active_keys.append("Momentum")
	if card.block_value > 0: active_keys.append("Block")
	if card.dodge_value > 0: active_keys.append("Dodge")
	if card.heal_value > 0: active_keys.append("Heal")
	if card.recover_value > 0: active_keys.append("Recover")
	if card.fall_back_value > 0: active_keys.append("Fall Back")
	if card.counter_value > 0: active_keys.append("Counter")
	if card.tiring > 0: active_keys.append("Tiring")
	if card.is_opener: active_keys.append("Opener")
	if card.is_super: active_keys.append("Super")
	if card.guard_break: active_keys.append("Guard Break")

	for s: Dictionary in card.statuses_to_apply:
		var s_name: String = str(s.get("name", ""))
		if s_name == "Injured":
			s_name = "Injure"
		if s_name != "" and s_name not in active_keys:
			active_keys.append(s_name)

	if card.retaliate: active_keys.append("Retaliate")
	if card.reversal: active_keys.append("Reversal")
	if card.is_parry: active_keys.append("Parry")
	if card.multi_limit > 0: active_keys.append("Multi")
	if card.repeat_count > 1: active_keys.append("Repeat")
	if card.create_opening > 0: active_keys.append("Create Opening")
	if card.opportunity > 0: active_keys.append("Opportunity")
	if card.charge_value > 0: active_keys.append("Charge")
	if card.discharge_target != ActionData.DischargeTarget.NONE: active_keys.append("Discharge")
	if card.is_ambush: active_keys.append("Ambush")
	if card.is_smoke: active_keys.append("Smoke")
	if card.trap_condition != ActionData.TrapCondition.NONE: active_keys.append("Trap")

	if active_keys.is_empty() and diff_bbcode == "":
		tooltip_panel.visible = false
		return

	var full_text: String = "[color=#c8ff2e][b]%s[/b][/color]\n" % card.display_name.to_upper()
	if diff_bbcode != "":
		full_text += diff_bbcode + "\n"
		if not active_keys.is_empty():
			full_text += "[color=#667788]————————————————[/color]\n"

	for k: String in active_keys:
		if k in GameManager.KEYWORD_DEFS:
			full_text += "[color=#c8ff2e][b]" + k + ":[/b][/color] " + str(GameManager.KEYWORD_DEFS[k]) + "\n"

	full_text += "\n[color=#8b95a5]Right-click again to close.[/color]"
	tooltip_label.text = full_text.strip_edges()
	tooltip_label.visible = true

	var target_size: Vector2 = Vector2(310.0, maxf(130.0, tooltip_panel.get_minimum_size().y))
	tooltip_panel.size = target_size

	if _tooltip_tween and _tooltip_tween.is_valid():
		_tooltip_tween.kill()

	tooltip_panel.visible = true
	tooltip_panel.modulate.a = 0.0

	var vp: Vector2 = tooltip_panel.get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1152.0, 648.0)
	var target_x: float = vp.x - target_size.x - 24.0
	var target_y: float = (vp.y - target_size.y) * 0.5 - 15.0
	tooltip_panel.global_position = Vector2(target_x, target_y + 10.0)

	_tooltip_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tooltip_tween.tween_property(tooltip_panel, "modulate:a", 1.0, 0.15)
	_tooltip_tween.tween_property(tooltip_panel, "global_position:y", target_y, 0.18)


func _build_equipment_tooltip_text(item: EquipmentData) -> String:
	var lines: Array[String] = [item.item_name]
	if item.description != "":
		lines.append(item.description)

	var stat_lines: Array[String] = []
	if item.bonus_max_hp != 0:
		stat_lines.append("Max HP: %s%d" % ["+" if item.bonus_max_hp > 0 else "", item.bonus_max_hp])
	if item.bonus_max_sp != 0:
		stat_lines.append("Max SP: %s%d" % ["+" if item.bonus_max_sp > 0 else "", item.bonus_max_sp])
	if item.bonus_speed != 0:
		stat_lines.append("Speed: %s%d" % ["+" if item.bonus_speed > 0 else "", item.bonus_speed])
	if item.starting_barrier != 0:
		stat_lines.append("Starting Barrier: +%d" % item.starting_barrier)
	if item.starting_sp_bonus != 0:
		stat_lines.append("Starting SP: %s%d" % ["+" if item.starting_sp_bonus > 0 else "", item.starting_sp_bonus])
	if item.starting_opportunity != 0:
		stat_lines.append("Starting Opportunity: +%d" % item.starting_opportunity)
	if item.damage_modifier != 0:
		stat_lines.append("Damage: %s%d" % ["+" if item.damage_modifier > 0 else "", item.damage_modifier])
	if item.block_modifier != 0:
		stat_lines.append("Block: %s%d" % ["+" if item.block_modifier > 0 else "", item.block_modifier])
	if item.thorns != 0:
		stat_lines.append("Thorns: +%d" % item.thorns)
	if item.wall_crush_damage_bonus != 0:
		stat_lines.append("Wall Crush Dmg: +%d" % item.wall_crush_damage_bonus)
	if item.combo_sp_regen_bonus != 0:
		stat_lines.append("Combo SP Regen: +%d" % item.combo_sp_regen_bonus)
	if item.heal_on_win != 0:
		stat_lines.append("Heal on Win: +%d" % item.heal_on_win)
	if item.extra_draft_options != 0:
		stat_lines.append("Reward Options: +%d" % item.extra_draft_options)
	if item.reveal_enemy_opener:
		stat_lines.append("Scouts Enemy Opener")
	if item.disable_supers:
		stat_lines.append("Supers Disabled")

	if not stat_lines.is_empty():
		lines.append("-------------------")
		lines.append_array(stat_lines)

	return "\n".join(lines)

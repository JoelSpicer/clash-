extends Control

@onready var container: Container = $RewardContainer
@onready var title_label: Label = $TitleLabel

const CARD_DISPLAY_SCENE: PackedScene = preload("res://Scenes/CardDisplay.tscn")
const OVERLAY_SCENE: PackedScene = preload("res://Scenes/RunStatusOverlay.tscn")

var _reward_claimed: bool = false
var _reroll_btn: Button = null
var _reward_buttons: Array[Button] = []
var _reward_items: Array = []


func _ready() -> void:
	AudioManager.play_music("menu_theme")

	var overlay: Node = OVERLAY_SCENE.instantiate()
	add_child(overlay)

	# Grant match tokens ONCE per fight win (persisted via reward_tokens_granted to prevent reload exploits)
	if not RunManager.reward_tokens_granted:
		var tokens_earned: int = 1
		if RunManager.is_boss_match:
			tokens_earned += 1
		if RunManager.is_rival_match and RunManager.active_sponsor:
			tokens_earned += RunManager.active_sponsor.rival_reward_currency_bonus
		RunManager.add_circuit_tokens(tokens_earned)
		RunManager.reward_tokens_granted = true
		RunManager.save_run()

	_generate_rewards()


func _generate_rewards() -> void:
	for c: Node in container.get_children():
		container.remove_child(c)
		c.queue_free()
	_reward_buttons.clear()
	_reward_items.clear()
	if is_instance_valid(_reroll_btn):
		_reroll_btn.queue_free()
		_reroll_btn = null

	var valid_actions: Array[ActionData] = RunManager.get_valid_action_rewards().duplicate()
	var valid_items: Array[EquipmentData] = RunManager.get_unowned_equipment(RunManager.player_run_data)
	var stat_upgrades: Array[Dictionary] = RunManager.get_stat_upgrades().duplicate()

	var choices: Array = []

	# Sample WITHOUT replacement so the same action, equipment, or upgrade never appears twice
	if valid_actions.size() > 0:
		choices.append(_pop_weighted_action(valid_actions))
	elif stat_upgrades.size() > 0:
		choices.append(_pop_random(stat_upgrades))

	if valid_items.size() > 0 and randf() > 0.5:
		choices.append(_pop_weighted_random(valid_items))
	elif stat_upgrades.size() > 0:
		choices.append(_pop_random(stat_upgrades))
	elif valid_actions.size() > 0:
		choices.append(_pop_weighted_action(valid_actions))

	var roll: float = randf()
	if roll < 0.4 and valid_actions.size() > 0:
		choices.append(_pop_weighted_action(valid_actions))
	elif roll < 0.7 and valid_items.size() > 0:
		choices.append(_pop_weighted_random(valid_items))
	elif stat_upgrades.size() > 0:
		choices.append(_pop_random(stat_upgrades))
	elif valid_actions.size() > 0:
		choices.append(_pop_weighted_action(valid_actions))
	elif valid_items.size() > 0:
		choices.append(_pop_weighted_random(valid_items))

	var extra_opts: int = 0
	if RunManager.active_sponsor:
		extra_opts += RunManager.active_sponsor.extra_draft_options
	if RunManager.player_run_data:
		for eq: EquipmentData in RunManager.player_run_data.equipment:
			if eq:
				extra_opts += eq.extra_draft_options
	for _i: int in range(extra_opts):
		if valid_actions.size() > 0 and randf() > 0.5:
			choices.append(_pop_weighted_action(valid_actions))
		elif stat_upgrades.size() > 0:
			choices.append(_pop_random(stat_upgrades))
		elif valid_actions.size() > 0:
			choices.append(_pop_weighted_action(valid_actions))
		elif valid_items.size() > 0:
			choices.append(_pop_weighted_random(valid_items))

	if RunManager.is_boss_match:
		if title_label:
			title_label.text = "BOSS VICTORY! CHOOSE YOUR REWARD"
		var has_equipment_choice: bool = false
		for ch: Variant in choices:
			if ch is EquipmentData:
				has_equipment_choice = true
				break
		if not has_equipment_choice and valid_items.size() > 0:
			choices.insert(0, _pop_weighted_random(valid_items))
		elif valid_actions.size() > 0:
			choices.append(_pop_weighted_action(valid_actions))
		elif stat_upgrades.size() > 0:
			choices.append(_pop_random(stat_upgrades))

	# Keep rival_reward_item intact across rerolls; is_rival_match is cleared when a reward is claimed
	if RunManager.is_rival_match and RunManager.active_sponsor:
		if RunManager.active_sponsor.rival_reward_item != null:
			var rival_item: EquipmentData = RunManager.active_sponsor.rival_reward_item
			var already_in: bool = false
			for ch: Variant in choices:
				if ch is EquipmentData and (ch as EquipmentData).item_name == rival_item.item_name:
					already_in = true
					break
			if not already_in:
				choices.insert(0, rival_item)

	var valid_choices: Array = []
	for reward: Variant in choices:
		if reward != null:
			valid_choices.append(reward)

	var layout: Dictionary = _compute_card_layout(valid_choices.size())
	var card_size: Vector2 = layout["size"] as Vector2
	var sep: int = int(layout["separation"])
	container.add_theme_constant_override("separation", sep)

	var slot_num: int = 1
	for reward: Variant in valid_choices:
		_create_reward_card(reward, slot_num, card_size)
		slot_num += 1

	container.reset_size()
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

	if RunManager.current_rerolls > 0:
		_reroll_btn = Button.new()
		_reroll_btn.text = "[R] Reroll Options (" + str(RunManager.current_rerolls) + " left)"
		_reroll_btn.custom_minimum_size = Vector2(230, 50)
		add_child(_reroll_btn)
		_reroll_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_reroll_btn.position.y -= 50.0

		_reroll_btn.pressed.connect(_trigger_reroll)

	_wire_reward_focus()


func _trigger_reroll() -> void:
	if _reward_claimed or RunManager.current_rerolls <= 0:
		return
	AudioManager.play_sfx("card_shuffle", 0.04)
	RunManager.current_rerolls -= 1
	RunManager.save_run()
	_generate_rewards()


func _wire_reward_focus() -> void:
	for i: int in range(_reward_buttons.size()):
		var b: Button = _reward_buttons[i]
		b.focus_mode = Control.FOCUS_ALL
		if i > 0:
			b.focus_neighbor_left = b.get_path_to(_reward_buttons[i - 1])
		if i + 1 < _reward_buttons.size():
			b.focus_neighbor_right = b.get_path_to(_reward_buttons[i + 1])
		if is_instance_valid(_reroll_btn):
			b.focus_neighbor_bottom = b.get_path_to(_reroll_btn)
	if is_instance_valid(_reroll_btn) and not _reward_buttons.is_empty():
		_reroll_btn.focus_neighbor_top = _reroll_btn.get_path_to(_reward_buttons[0])
	if not _reward_buttons.is_empty():
		_reward_buttons[0].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _reward_claimed or Pausemenu.visible:
		return
	if event is InputEventJoypadButton:
		var joy: InputEventJoypadButton = event as InputEventJoypadButton
		if joy.pressed and joy.button_index == JOY_BUTTON_X and is_instance_valid(_reroll_btn):
			_trigger_reroll()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_R and is_instance_valid(_reroll_btn):
		_trigger_reroll()
		get_viewport().set_input_as_handled()
		return
	var idx: int = -1
	if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
		idx = int(key_event.keycode - KEY_1)
	elif key_event.keycode >= KEY_KP_1 and key_event.keycode <= KEY_KP_9:
		idx = int(key_event.keycode - KEY_KP_1)
	if idx >= 0 and idx < _reward_items.size():
		_on_selected(_reward_items[idx])
		get_viewport().set_input_as_handled()


func _pop_random(pool: Array) -> Variant:
	if pool.is_empty():
		return null
	var idx: int = randi_range(0, pool.size() - 1)
	var item: Variant = pool[idx]
	pool.remove_at(idx)
	return item


func _pop_weighted_random(pool: Array) -> Variant:
	var picked: Variant = _get_weighted_random(pool)
	if picked != null:
		pool.erase(picked)
	return picked


func _pop_weighted_action(pool: Array[ActionData]) -> ActionData:
	if pool.is_empty():
		return null
	var total_w: float = 0.0
	var weights: Array[float] = []
	for card: ActionData in pool:
		var w: float = RunManager.get_action_draft_weight(card)
		weights.append(w)
		total_w += w
	var roll: float = randf() * total_w
	var acc: float = 0.0
	for i: int in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			var picked: ActionData = pool[i]
			pool.remove_at(i)
			return picked
	var last: ActionData = pool[pool.size() - 1]
	pool.remove_at(pool.size() - 1)
	return last


func _compute_card_layout(choice_count: int) -> Dictionary:
	var viewport_w: float = get_viewport_rect().size.x
	if viewport_w <= 0.0:
		viewport_w = 1152.0
	var avail_w: float = maxf(600.0, viewport_w - 64.0)
	var sep: int = 40 if choice_count <= 3 else (24 if choice_count == 4 else (16 if choice_count == 5 else 10))
	var max_w: float = floorf((avail_w - float(maxi(0, choice_count - 1) * sep)) / float(maxi(1, choice_count)))
	var card_w: float = clampf(max_w, 130.0, 220.0)
	var card_h: float = roundf(card_w * (320.0 / 220.0))
	return { "size": Vector2(card_w, card_h), "separation": sep }


func _create_reward_card(reward: Variant, slot_num: int = 0, card_size: Vector2 = Vector2(220, 320)) -> void:
	var btn: Button = Button.new()
	btn.custom_minimum_size = card_size
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	container.add_child(btn)
	_reward_buttons.append(btn)
	_reward_items.append(reward)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.038, 0.050, 0.095, 0.94)
	style.set_corner_radius_all(4)
	style.set_border_width_all(2)
	style.border_color = Color(0.28, 0.28, 0.28, 1.0)
	btn.add_theme_stylebox_override("normal", style)

	var hover_style: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.12, 0.12, 0.12, 1.0)
	hover_style.border_color = Color(0.88, 0.88, 0.88, 1.0)
	hover_style.set_border_width_all(3)
	btn.add_theme_stylebox_override("hover", hover_style)

	var focus_style: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	focus_style.bg_color = Color(0.14, 0.14, 0.14, 1.0)
	focus_style.border_color = Color.WHITE
	focus_style.set_border_width_all(3)
	btn.add_theme_stylebox_override("focus", focus_style)

	if reward is ActionData:
		var disp: Control = CARD_DISPLAY_SCENE.instantiate() as Control
		disp.custom_minimum_size = Vector2.ZERO
		disp.call("set_card_data", reward as ActionData)
		disp.mouse_filter = Control.MOUSE_FILTER_IGNORE

		btn.add_child(disp)
		disp.set_anchors_preset(Control.PRESET_FULL_RECT)
		disp.offset_left = 5.0
		disp.offset_top = 5.0
		disp.offset_right = -5.0
		disp.offset_bottom = -5.0

	elif reward is EquipmentData:
		var eq: EquipmentData = reward as EquipmentData
		_build_info_card(btn, eq.item_name, eq.description, Color(0.85, 0.85, 0.85), "EQUIPMENT")

	elif reward is Dictionary:
		var dict_reward: Dictionary = reward as Dictionary
		_build_info_card(btn, str(dict_reward.get("text", "")), str(dict_reward.get("desc", "")), Color.WHITE, "UPGRADE")

	if slot_num >= 1 and slot_num <= 9:
		var badge: Label = Label.new()
		badge.text = "[%d]" % slot_num
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(10.0, 8.0)
		badge.add_theme_font_size_override("font_size", 13)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_color_override("font_outline_color", Color.BLACK)
		badge.add_theme_constant_override("outline_size", 4)
		btn.add_child(badge)

	if DisplayServer.get_name() != "headless":
		btn.pivot_offset = btn.custom_minimum_size / 2.0
		btn.modulate.a = 0.0
		btn.scale = Vector2(0.90, 0.90)
		var deal_tw: Tween = create_tween().set_parallel(true)
		var delay: float = float(maxi(0, slot_num - 1)) * 0.06
		if delay > 0.0:
			deal_tw.tween_interval(delay)
		deal_tw.chain().tween_property(btn, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		deal_tw.parallel().tween_property(btn, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		btn.mouse_entered.connect(func() -> void:
			if not btn.disabled:
				AudioManager.play_sfx("ui_hover", 0.06)
				btn.pivot_offset = btn.size / 2.0
				var htw: Tween = create_tween()
				htw.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func() -> void:
			if not btn.disabled:
				var utw: Tween = create_tween()
				utw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)

	btn.pressed.connect(func() -> void: _on_selected(reward))


func _on_selected(reward: Variant) -> void:
	if _reward_claimed:
		return
	_reward_claimed = true
	for child: Node in container.get_children():
		if child is BaseButton:
			(child as BaseButton).disabled = true
	if is_instance_valid(_reroll_btn):
		_reroll_btn.disabled = true
	AudioManager.play_sfx("card_take", 0.04)
	RunManager.apply_reward(reward)


func _get_weighted_random(pool: Array) -> Variant:
	if pool.is_empty():
		return null

	var active_synergies: Array[String] = RunManager.get_active_synergies()

	var weighted_pool: Array = []
	for item: Variant in pool:
		var weight: int = 1
		if item is BaseModifierData:
			var mod: BaseModifierData = item as BaseModifierData
			for keyword: String in active_synergies:
				if keyword in mod.synergy_keywords:
					weight += 2

		for _i: int in range(weight):
			weighted_pool.append(item)

	return weighted_pool.pick_random()


func _build_info_card(parent: Control, title: String, desc: String, color: Color, category: String) -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	parent.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var cat: Label = Label.new()
	cat.text = category
	cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cat.modulate = Color(0.55, 0.55, 0.55)
	cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(cat)

	var t: Label = Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(t)

	var d: RichTextLabel = RichTextLabel.new()
	d.text = "[center]" + desc + "[/center]"
	d.bbcode_enabled = true
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(d)

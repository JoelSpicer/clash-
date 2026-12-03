extends Control

@onready var stats_label: Label = $Content/StatsLabel
@onready var btn_heal: Button = $Content/ChoicesContainer/BtnHeal
@onready var btn_block: Button = $Content/ChoicesContainer/BtnBlock
@onready var btn_debuff: Button = $Content/ChoicesContainer/BtnDebuff
@onready var flavor_text: Label = $Content/FlavorText

var player: CharacterData


func _ready() -> void:
	player = RunManager.player_run_data
	_apply_dark_theme_polish()
	_update_stats_display()

	var heal_amt: int = _get_heal_amount()
	var sponsor_note: String = ""
	if RunManager.active_sponsor != null and RunManager.active_sponsor.gym_bonus_multiplier > 1.01:
		sponsor_note = " (Sponsor Boosted!)"

	btn_heal.text = "FIRST AID\n\nHeal +%d HP\n(Immediate)%s" % [heal_amt, "\n★ Sponsor" if sponsor_note != "" else ""]
	btn_block.text = "IRON STANCE\n\nStart Next Fight\nwith +1 Block"
	btn_debuff.text = "EXPLOIT WEAKNESS\n\nNext Enemy Starts\nwith -20% HP"

	btn_heal.pressed.connect(_on_heal_pressed)
	btn_block.pressed.connect(_on_block_pressed)
	btn_debuff.pressed.connect(_on_debuff_pressed)

	btn_heal.mouse_entered.connect(_preview_heal)
	btn_heal.focus_entered.connect(_preview_heal)
	btn_block.mouse_entered.connect(_preview_block)
	btn_block.focus_entered.connect(_preview_block)
	btn_debuff.mouse_entered.connect(_preview_debuff)
	btn_debuff.focus_entered.connect(_preview_debuff)


func _apply_dark_theme_polish() -> void:
	var bg: ColorRect = get_node_or_null("Background") as ColorRect
	if bg != null:
		bg.color = Color(0.045, 0.045, 0.045, 1.0)
	for b: Button in [btn_heal, btn_block, btn_debuff]:
		if b != null:
			b.custom_minimum_size = Vector2(230, 160)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if flavor_text != null:
		flavor_text.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
		flavor_text.add_theme_font_size_override("font_size", 16)


func _preview_heal() -> void:
	if player == null:
		return
	var heal_amt: int = _get_heal_amount()
	var after_hp: int = mini(player.current_hp + heal_amt, player.max_hp)
	flavor_text.text = "PREVIEW: HP %d/%d -> %d/%d (+%d HP)" % [
		player.current_hp, player.max_hp, after_hp, player.max_hp, after_hp - player.current_hp
	]


func _preview_block() -> void:
	flavor_text.text = "PREVIEW: Gain +1 Block at the start of your next bout to absorb early pressure."


func _preview_debuff() -> void:
	flavor_text.text = "PREVIEW: Your next opponent begins the match at 80% HP."


func _update_stats_display() -> void:
	if player == null:
		return
	var sponsor_str: String = RunManager.active_sponsor.item_name if RunManager.active_sponsor != null else "Independent"
	stats_label.text = "CURRENT CONDITION  ·  Sponsor: %s\nHP: %d / %d   ·   SP: %d / %d" % [
		sponsor_str,
		player.current_hp, player.max_hp,
		player.current_sp, player.max_sp
	]


func _on_heal_pressed() -> void:
	if player == null:
		return
	AudioManager.play_sfx("ui_confirm")
	var heal_amt: int = _get_heal_amount()
	player.current_hp = mini(player.current_hp + heal_amt, player.max_hp)
	RunManager.check_danger_state()
	flavor_text.text = "Patched up and ready to fight."
	_finish_gym()


func _on_block_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	RunManager.active_gym_buff = "iron_stance"
	flavor_text.text = "Practicing your guard..."
	_finish_gym()


func _on_debuff_pressed() -> void:
	AudioManager.play_sfx("ui_confirm")
	RunManager.active_gym_buff = "exploit_weakness"
	flavor_text.text = "Studying enemy weak points..."
	_finish_gym()


func _finish_gym() -> void:
	_update_stats_display()
	btn_heal.disabled = true
	btn_block.disabled = true
	btn_debuff.disabled = true

	await get_tree().create_timer(0.75).timeout
	if not is_inside_tree():
		return
	RunManager.advance_map()


func _get_heal_amount() -> int:
	if player == null:
		return 1
	var base_heal: int = maxi(1, roundi(float(player.max_hp) * 0.3))
	if RunManager.active_sponsor:
		base_heal = roundi(float(base_heal) * RunManager.active_sponsor.gym_bonus_multiplier)
	return base_heal

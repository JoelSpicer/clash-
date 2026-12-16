extends Control

const MatchTelemetryScript = preload("res://Scripts/Meta/MatchTelemetry.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")

@onready var title_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SubtitleLabel
@onready var portrait: TextureRect = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/FighterRow/Portrait
@onready var stats_summary: RichTextLabel = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/FighterRow/StatsSummary
@onready var token_reward_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/TokenRewardLabel
@onready var heal_note_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HealNoteLabel
@onready var continue_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/ContinueButton
@onready var retire_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonsRow/RetireButton

var _save_build_btn: Button = null


func _ready() -> void:
	AudioManager.play_music("menu_theme")
	AudioManager.play_sfx("ui_confirm")

	var league_num: int = maxi(1, RunManager.leagues_completed)
	var next_league: int = league_num + 1

	title_label.text = "★ LEAGUE %d CHAMPION! ★" % league_num
	subtitle_label.text = "You conquered the League %d Finals and claimed the title." % league_num
	continue_btn.text = "CONTINUE TO LEAGUE %d (2-TRAIT BOSSES)" % next_league

	var awarded: int = RunManager.last_league_tokens_awarded
	var bank: int = RunManager.meta_data.circuit_tokens if RunManager.meta_data else 0
	token_reward_label.text = "+%d CIRCUIT TOKENS EARNED! (Bank: %d)" % [awarded, bank]

	var p1: CharacterData = RunManager.player_run_data
	if p1 != null:
		if portrait != null and portrait.get_parent() != null:
			var champ_sprite: FighterSpritePreview = FighterSpritePreviewScript.new()
			champ_sprite.name = "ChampionSpritePreview"
			champ_sprite.custom_minimum_size = Vector2(150, 180)
			champ_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			champ_sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			champ_sprite.set_fighter(p1, false, &"buff")
			portrait.get_parent().add_child(champ_sprite)
			portrait.get_parent().move_child(champ_sprite, portrait.get_index())
			portrait.visible = false
		var class_str: String = ClassFactory.class_enum_to_string(p1.class_type)
		var sponsor_str: String = RunManager.active_sponsor.item_name if RunManager.active_sponsor else "Independent"
		var deck_names: Array[String] = []
		for card: ActionData in p1.deck:
			if card != null:
				deck_names.append(card.display_name)
		var summary_txt: String = (
			"[b]%s[/b] (%s — Lv.%d)\n" % [p1.character_name, class_str, RunManager.current_level]
			+ "Max HP: [color=#ff7777]%d[/color]   |   Max SP: [color=#66ccff]%d[/color]\n" % [p1.max_hp, p1.max_sp]
			+ "Sponsor: [color=#ffcc44]%s[/color]\n" % sponsor_str
			+ "Equipment Collected: %d   |   Deck Size: %d\n" % [p1.equipment.size(), p1.deck.size()]
			+ "[color=#bbbbbb]Hand: %s[/color]" % " · ".join(deck_names)
		)
		if not RunManager.run_stats.is_empty():
			summary_txt += "\n\n" + MatchTelemetryScript.format_summary_bbcode(RunManager.run_stats, true)
		if not RunManager.last_unlocked_achievements.is_empty():
			var ach_names: Array[String] = []
			for a: Dictionary in RunManager.last_unlocked_achievements:
				ach_names.append(str(a.get("name", "")))
			summary_txt += "\n[color=#ffd966]★ Achievements Unlocked: " + ", ".join(ach_names) + "[/color]"
		stats_summary.text = summary_txt
		heal_note_label.text = "Full HP restored (%d/%d) ahead of League %d." % [p1.current_hp, p1.max_hp, next_league]
		_add_save_build_button(league_num)
	else:
		stats_summary.text = "[b]Champion Preview[/b]\nNo active run loaded."
		heal_note_label.text = ""

	continue_btn.pressed.connect(_on_continue_pressed)
	retire_btn.pressed.connect(_on_retire_pressed)
	_play_entrance_anim()


func _add_save_build_button(league_num: int) -> void:
	var row: Node = continue_btn.get_parent()
	if row == null:
		return
	_save_build_btn = Button.new()
	_save_build_btn.text = "SAVE BUILD TO CUSTOM"
	_save_build_btn.custom_minimum_size = Vector2(210, 48)
	_save_build_btn.pressed.connect(func() -> void: _on_save_build_pressed(league_num))
	row.add_child(_save_build_btn)
	row.move_child(_save_build_btn, retire_btn.get_index())


func _on_save_build_pressed(league_num: int) -> void:
	var p1: CharacterData = RunManager.player_run_data
	if p1 == null or _save_build_btn == null:
		return
	var base_char: CharacterData = ClassFactory.create_character(p1.class_type, "Base", false)
	var base_hp: int = base_char.max_hp if base_char != null else 5
	var base_sp: int = base_char.max_sp if base_char != null else 4
	var bonus_hp: int = maxi(0, p1.max_hp - base_hp)
	var bonus_sp: int = maxi(0, p1.max_sp - base_sp)
	var cards: Array[String] = []
	for card: ActionData in p1.deck:
		if card != null:
			cards.append(card.display_name)

	var champ_name: String = "%s (L%d Champ)" % [p1.character_name, league_num]
	var data: Dictionary = {
		"id": CustomFighterStore.sanitize_id(champ_name),
		"name": champ_name,
		"class_type": int(p1.class_type),
		"point_tier": "champion",
		"bonus_hp": bonus_hp,
		"bonus_sp": bonus_sp,
		"is_sandbox": true,
		"deck_cards": cards,
	}
	var err: Error = CustomFighterStore.save_fighter(data)
	if err == OK:
		AudioManager.play_sfx("ui_confirm")
		_save_build_btn.text = "SAVED AS CUSTOM ✓"
		_save_build_btn.disabled = true
	else:
		AudioManager.play_sfx("error")


func _play_entrance_anim() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var panel: Control = get_node_or_null("CenterContainer/PanelContainer") as Control
	if panel == null:
		return
	panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_continue_pressed() -> void:
	continue_btn.disabled = true
	retire_btn.disabled = true
	RunManager.continue_to_next_league()


func _on_retire_pressed() -> void:
	continue_btn.disabled = true
	retire_btn.disabled = true
	RunManager.retire_champion()

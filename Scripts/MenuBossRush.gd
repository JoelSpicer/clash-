extends Control

const BossRushStoreScript = preload("res://Scripts/Meta/BossRushStore.gd")
const CustomFighterStoreScript = preload("res://Scripts/Meta/CustomFighterStore.gd")
const FighterSpritePreviewScript = preload("res://Scripts/UI/FighterSpritePreview.gd")
const SF6RosterSelectorScript = preload("res://Scripts/UI/SF6RosterSelector.gd")

const PRESETS_DIR: String = "res://Data/Presets/"
const ARENA_OPTIONS: Array[String] = ["Random", "Cage", "Ring", "Subway", "Dojo", "Rooftop", "Street", "Colosseum"]
const DIFF_LABELS: Array[String] = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]

var _roster: Array[Dictionary] = []
var _store: Dictionary = {}
var _root_vb: VBoxContainer = null
var _body_holder: Control = null
var _fighter_selector: VBoxContainer = null
var _selected_roster_idx: int = 0
var _arena_opt: OptionButton = null
var _diff_opt: OptionButton = null
var _preview_sprite: FighterSpritePreview = null


func _ready() -> void:
	clip_contents = true
	_load_roster()
	_store = BossRushStoreScript.load_store()
	_build_shell()
	_refresh_view()


func _load_roster() -> void:
	_roster.clear()
	for p: PresetCharacter in ContentRegistry.get_enabled_presets(PRESETS_DIR):
		_roster.append({
			"name": p.character_name,
			"label": "%s [Premade]" % p.character_name,
			"kind": "premade",
			"preset_path": p.resource_path,
			"class_type": int(p.class_type),
		})
	for fd: Dictionary in CustomFighterStoreScript.list_fighters():
		var tag: String = CustomFighterStoreScript.get_origin_tag(bool(fd.get("is_sandbox", false)))
		_roster.append({
			"name": str(fd.get("name", "Custom")),
			"label": "%s [%s]" % [str(fd.get("name", "Custom")), tag],
			"kind": "custom",
			"custom_id": str(fd.get("id", "")),
			"class_type": int(fd.get("class_type", int(CharacterData.ClassType.HEAVY))),
		})


func _make_card(border: Color = Color(1.0, 1.0, 1.0, 0.16)) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.get_color("surface")
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_shell() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	_root_vb = VBoxContainer.new()
	_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(_root_vb)


func _refresh_view() -> void:
	if _body_holder != null:
		_body_holder.queue_free()
		_body_holder = null
	var run: Dictionary = _store.get("active_run", {}) as Dictionary
	if not run.is_empty() and bool(run.get("active", false)):
		_build_active_run_view(run)
	else:
		_build_setup_view()


func _build_setup_view() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	_root_vb.add_child(hb)
	_body_holder = hb

	# Left: Fighter Preview & Records
	var left: PanelContainer = _make_card(Color(0.85, 0.25, 0.25, 0.9))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(left)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvb.add_theme_constant_override("separation", 10)
	left.add_child(lvb)

	var title: Label = Label.new()
	title.text = "ENDLESS BOSS RUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.30))
	lvb.add_child(title)

	var rec: Label = Label.new()
	rec.text = "BEST STREAK: %d BOSSES   ·   TOTAL SLAIN: %d" % [
		int(_store.get("best_streak", 0)), int(_store.get("total_bosses_slain", 0))
	]
	rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec.add_theme_font_size_override("font_size", 13)
	rec.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	lvb.add_child(rec)

	_preview_sprite = FighterSpritePreviewScript.new()
	_preview_sprite.custom_minimum_size = Vector2(180, 175)
	_preview_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lvb.add_child(_preview_sprite)

	var desc: Label = Label.new()
	desc.text = "Face all 12 Circuit Bosses back-to-back!\nRecover +2 HP and draft 1 Gear/Heal upgrade after every Boss."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
	lvb.add_child(desc)

	# Right: Config
	var right: PanelContainer = _make_card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(right)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 12)
	right.add_child(rvb)

	var rhdr: Label = Label.new()
	rhdr.text = "BOSS RUSH SETUP"
	rhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhdr.add_theme_font_size_override("font_size", 15)
	rvb.add_child(rhdr)
	rvb.add_child(HSeparator.new())

	var flbl: Label = Label.new()
	flbl.text = "YOUR FIGHTER"
	UITheme.apply_display_font(flbl, 12)
	flbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	rvb.add_child(flbl)

	_fighter_selector = SF6RosterSelectorScript.new()
	rvb.add_child(_fighter_selector)
	_fighter_selector.setup(_roster, UITheme.OFFENCE_COL, _selected_roster_idx)
	_fighter_selector.fighter_selected.connect(func(r_idx: int, _entry: Dictionary) -> void:
		_on_fighter_selected(r_idx)
	)

	var albl: Label = Label.new()
	albl.text = "ARENA"
	albl.add_theme_font_size_override("font_size", 12)
	albl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	rvb.add_child(albl)
	_arena_opt = OptionButton.new()
	for a: String in ARENA_OPTIONS:
		_arena_opt.add_item(a)
	rvb.add_child(_arena_opt)

	var dlbl: Label = Label.new()
	dlbl.text = "BOSS AI DIFFICULTY"
	dlbl.add_theme_font_size_override("font_size", 12)
	dlbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	rvb.add_child(dlbl)
	_diff_opt = OptionButton.new()
	for d: String in DIFF_LABELS:
		_diff_opt.add_item(d)
	_diff_opt.selected = int(GameManager.Difficulty.MEDIUM)
	rvb.add_child(_diff_opt)

	var spc: Control = Control.new()
	spc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(spc)

	var start_btn: Button = Button.new()
	start_btn.text = "ENTER BOSS RUSH"
	start_btn.custom_minimum_size = Vector2(0, 46)
	UITheme.apply_primary_cta(start_btn, UITheme.accent(), 16)
	start_btn.pressed.connect(_on_start_run)
	rvb.add_child(start_btn)

	if not _roster.is_empty():
		_on_fighter_selected(_selected_roster_idx)


func _on_fighter_selected(idx: int) -> void:
	_selected_roster_idx = clampi(idx, 0, maxi(0, _roster.size() - 1))
	if _preview_sprite == null or _roster.is_empty():
		return
	var entry: Dictionary = _roster[_selected_roster_idx]
	var ch: CharacterData = BossRushStoreScript.build_fighter_from_slot(entry)
	if ch != null:
		_preview_sprite.set_fighter(ch, false, &"idle")
		_preview_sprite.modulate = Color(1.0, 0.92, 0.72) if SF6RosterSelectorScript.is_veteran_entry(entry) else Color.WHITE


func _on_start_run() -> void:
	if _roster.is_empty():
		return
	var slot: Dictionary = _roster[clampi(_selected_roster_idx, 0, _roster.size() - 1)]
	var arena: String = ARENA_OPTIONS[clampi(_arena_opt.selected, 0, ARENA_OPTIONS.size() - 1)]
	var diff: int = clampi(_diff_opt.selected, 0, DIFF_LABELS.size() - 1)
	_store = BossRushStoreScript.start_run(_store, slot, arena, diff)
	_launch_current_boss()


func _build_active_run_view(run: Dictionary) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_root_vb.add_child(vb)
	_body_holder = vb

	var streak: int = int(run.get("streak", 0))
	var player: CharacterData = BossRushStoreScript.build_player_fighter(_store)
	var boss: CharacterData = BossRushStoreScript.build_current_boss(_store)

	var top_card: PanelContainer = _make_card(Color(1.0, 0.78, 0.25, 0.9))
	vb.add_child(top_card)
	var thb: HBoxContainer = HBoxContainer.new()
	thb.alignment = BoxContainer.ALIGNMENT_CENTER
	thb.add_theme_constant_override("separation", 24)
	top_card.add_child(thb)

	var p_prev: FighterSpritePreview = FighterSpritePreviewScript.new()
	p_prev.custom_minimum_size = Vector2(140, 150)
	thb.add_child(p_prev)
	if player != null:
		p_prev.set_fighter(player, false, &"buff")

	var mid_vb: VBoxContainer = VBoxContainer.new()
	mid_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_vb.add_theme_constant_override("separation", 6)
	thb.add_child(mid_vb)

	var st_lbl: Label = Label.new()
	st_lbl.text = "BOSS RUSH STREAK: %d   (BEST: %d)" % [streak, int(_store.get("best_streak", 0))]
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_size_override("font_size", 18)
	st_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	mid_vb.add_child(st_lbl)

	var hp_lbl: Label = Label.new()
	hp_lbl.text = "YOUR HP: %d / %d   ·   NEXT: %s" % [
		int(run.get("current_hp", 6)), int(run.get("max_hp", 6)),
		boss.character_name if boss != null else "BOSS"
	]
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 14)
	mid_vb.add_child(hp_lbl)

	var b_prev: FighterSpritePreview = FighterSpritePreviewScript.new()
	b_prev.custom_minimum_size = Vector2(140, 150)
	thb.add_child(b_prev)
	if boss != null:
		b_prev.set_fighter(boss, true, &"idle")

	if bool(run.get("pending_pitstop", false)):
		var plbl: Label = Label.new()
		plbl.text = "PITSTOP REWARD — PICK 1 UPGRADE BEFORE THE NEXT BOSS (+2 HP ALREADY RESTORED):"
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plbl.add_theme_font_size_override("font_size", 13)
		plbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		vb.add_child(plbl)

		var offer_hb: HBoxContainer = HBoxContainer.new()
		offer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		offer_hb.add_theme_constant_override("separation", 12)
		vb.add_child(offer_hb)

		var offers: Array = run.get("pitstop_offers", []) as Array
		for i: int in range(offers.size()):
			var off: Dictionary = offers[i] as Dictionary
			var card: PanelContainer = _make_card(Color(0.35, 0.72, 1.0, 0.85))
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			offer_hb.add_child(card)
			var cvb: VBoxContainer = VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 6)
			card.add_child(cvb)

			var sub: Label = Label.new()
			sub.text = str(off.get("subtitle", "UPGRADE"))
			sub.add_theme_font_size_override("font_size", 11)
			sub.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
			cvb.add_child(sub)

			var nm: Label = Label.new()
			nm.text = str(off.get("title", "Upgrade"))
			nm.add_theme_font_size_override("font_size", 16)
			cvb.add_child(nm)

			var ds: Label = Label.new()
			ds.text = str(off.get("desc", ""))
			ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
			ds.add_theme_font_size_override("font_size", 12)
			ds.add_theme_color_override("font_color", Color(0.82, 0.82, 0.82))
			cvb.add_child(ds)

			var pick_btn: Button = Button.new()
			pick_btn.text = "CLAIM & CONTINUE"
			pick_btn.custom_minimum_size = Vector2(0, 38)
			pick_btn.pressed.connect(_on_pick_offer.bind(i))
			cvb.add_child(pick_btn)
	else:
		var act_hb: HBoxContainer = HBoxContainer.new()
		act_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		act_hb.add_theme_constant_override("separation", 16)
		vb.add_child(act_hb)

		var fight_btn: Button = Button.new()
		fight_btn.text = "FIGHT %s" % (boss.character_name if boss != null else "NEXT BOSS")
		fight_btn.custom_minimum_size = Vector2(280, 48)
		fight_btn.pressed.connect(_launch_current_boss)
		act_hb.add_child(fight_btn)

		var abandon_btn: Button = Button.new()
		abandon_btn.text = "ABANDON RUN"
		abandon_btn.custom_minimum_size = Vector2(150, 48)
		abandon_btn.pressed.connect(_on_abandon_run)
		act_hb.add_child(abandon_btn)


func _on_pick_offer(idx: int) -> void:
	_store = BossRushStoreScript.apply_pitstop_offer(_store, idx)
	_refresh_view()


func _on_abandon_run() -> void:
	_store = BossRushStoreScript.record_boss_loss(_store)
	_refresh_view()


func _launch_current_boss() -> void:
	var run: Dictionary = _store.get("active_run", {}) as Dictionary
	var p1: CharacterData = BossRushStoreScript.build_player_fighter(_store)
	var boss: CharacterData = BossRushStoreScript.build_current_boss(_store)
	if p1 == null or boss == null:
		return
	RunManager.clear_active_run_state()
	RunManager.is_cup_mode = false
	RunManager.is_boss_rush_mode = true
	RunManager.is_boss_match = true
	RunManager.boss_rush_state = run.duplicate(true)

	var env_name: String = str(run.get("arena", "Random"))
	if env_name == "Random":
		env_name = GameManager.ALL_ARENAS.pick_random()
	GameManager.apply_environment_rules(env_name)
	AudioManager.play_location_music(env_name)

	GameManager.next_match_p1_data = p1
	GameManager.next_match_p2_data = boss
	GameManager.p1_is_cpu = false
	GameManager.p2_is_custom = false
	GameManager.ai_difficulty = int(run.get("difficulty", int(GameManager.Difficulty.MEDIUM))) as GameManager.Difficulty
	SceneLoader.change_scene("res://Scenes/VsScreen.tscn")

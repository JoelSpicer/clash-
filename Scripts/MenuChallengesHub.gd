extends Control

const BountyStoreScript = preload("res://Scripts/Meta/BountyStore.gd")

const TABS: Array[Dictionary] = [
	{ "key": "daily", "label": "DAILY CHALLENGE", "scene": "res://Scenes/MenuDailyChallenge.tscn" },
	{ "key": "gauntlet", "label": "IRON GAUNTLET", "scene": "res://Scenes/MenuGauntlet.tscn" },
	{ "key": "boss_rush", "label": "BOSS RUSH", "scene": "res://Scenes/MenuBossRush.tscn" },
	{ "key": "bounties", "label": "BOUNTIES", "script": "res://Scripts/MenuBounties.gd" },
]

var _tab_btns: Array[Button] = []
var _body: Control = null
var _active_idx: int = 0


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()

	var initial_idx: int = 0
	if RunManager != null:
		match RunManager.return_to_subtab:
			"gauntlet":
				initial_idx = 1
			"boss_rush":
				initial_idx = 2
			"bounties":
				initial_idx = 3
			_:
				initial_idx = 0
		RunManager.return_to_subtab = ""
	refresh_bounty_badge()
	select_tab(initial_idx)


func refresh_bounty_badge() -> void:
	if _tab_btns.size() <= 3:
		return
	var claimable: int = BountyStoreScript.get_claimable_count()
	_tab_btns[3].text = "BOUNTIES (%d!)" % claimable if claimable > 0 else "BOUNTIES"


func _build_shell() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 2)
	add_child(vb)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 0)
	vb.add_child(margin)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	margin.add_child(hb)

	for i: int in range(TABS.size()):
		var btn: Button = Button.new()
		btn.text = str(TABS[i]["label"])
		btn.custom_minimum_size = Vector2(0, 26)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		var cap_i: int = i
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			select_tab(cap_i)
		)
		hb.add_child(btn)
		_tab_btns.append(btn)

	_body = Control.new()
	_body.name = "TabBody"
	_body.clip_contents = true
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_body)


func select_tab(tab_idx: int) -> void:
	_active_idx = clampi(tab_idx, 0, TABS.size() - 1)
	for i: int in range(_tab_btns.size()):
		_tab_btns[i].modulate = Color(1.0, 0.88, 0.35) if i == _active_idx else Color(0.78, 0.8, 0.86)
	if _body == null:
		return
	for ch: Node in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	var tab_def: Dictionary = TABS[_active_idx]
	if tab_def.has("script"):
		var scr: Script = load(str(tab_def["script"])) as Script
		if scr != null:
			var ctrl: Control = Control.new()
			ctrl.set_script(scr)
			ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_body.add_child(ctrl)
		return
	var packed: PackedScene = load(str(tab_def["scene"])) as PackedScene
	if packed != null:
		var inst: Node = packed.instantiate()
		_body.add_child(inst)
		if inst is Control:
			(inst as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

extends Control

const TABS: Array[Dictionary] = [
	{ "key": "quick", "label": "QUICK MATCH & ONLINE", "scene": "res://Scenes/MenuQuick.tscn" },
	{ "key": "cup", "label": "TOURNAMENT CUP", "scene": "res://Scenes/MenuCup.tscn" },
]

var _tab_btns: Array[Button] = []
var _body: Control = null
var _active_idx: int = 0


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()

	var initial_idx: int = 0
	if NetworkManager != null and NetworkManager.pending_online_lobby:
		initial_idx = 0
	elif RunManager != null and RunManager.return_to_subtab == "cup":
		initial_idx = 1
	if RunManager != null:
		RunManager.return_to_subtab = ""
	select_tab(initial_idx)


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
		btn.custom_minimum_size = Vector2(0, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_sf6_tab(btn, i == _active_idx, UITheme.accent(), 13)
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
		UITheme.apply_sf6_tab(_tab_btns[i], i == _active_idx, UITheme.accent(), 13)
	if _body == null:
		return
	for ch: Node in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	var packed: PackedScene = load(str(TABS[_active_idx]["scene"])) as PackedScene
	if packed != null:
		var inst: Node = packed.instantiate()
		_body.add_child(inst)
		if inst is Control:
			(inst as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

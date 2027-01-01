extends CanvasLayer

const BattleEffectsControllerScript = preload("res://Scripts/Battle/BattleEffectsController.gd")
const BattleTooltipControllerScript = preload("res://Scripts/Battle/BattleTooltipController.gd")
const BattleInspectPanelScript = preload("res://Scripts/Battle/BattleInspectPanel.gd")
const BattleHandControllerScript = preload("res://Scripts/Battle/BattleHandController.gd")
const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")
const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const TrialOverlayScript = preload("res://Scripts/Battle/TrialOverlay.gd")
const BattleHoverPreviewScript = preload("res://Scripts/Battle/BattleHoverPreview.gd")
const BattleMomentumTrackScript = preload("res://Scripts/Battle/BattleMomentumTrack.gd")
const BattleLogPanelScript = preload("res://Scripts/Battle/BattleLogPanel.gd")
const BattleOnlineHudScript = preload("res://Scripts/Battle/BattleOnlineHud.gd")

#region Signals & Scenes

signal human_selected_card(action_card: ActionData, extra_data: Dictionary)
signal p1_mode_toggled(is_human: bool)
signal p2_mode_toggled(is_human: bool)

var game_over_scene: PackedScene = preload("res://Scenes/GameOverScreen.tscn")
var card_display_scene: PackedScene = preload("res://Scenes/CardDisplay.tscn")
var card_button_scene: PackedScene = preload("res://Scenes/CardButton.tscn")
var floating_text_scene: PackedScene = preload("res://Scenes/FloatingText.tscn")
var compendium_scene: PackedScene = preload("res://Scenes/compendium.tscn")

#endregion

#region Node References

@onready var p1_hud: Control = $P1_HUD
@onready var p2_hud: Control = $P2_HUD
@onready var momentum_tracker: VBoxContainer = $MomentumTracker
@onready var status_label: Label = $MomentumTracker/StatusLabel
@onready var slot_grid: HBoxContainer = $MomentumTracker/SlotGrid
@onready var combat_log: Control = $CombatLog

@onready var button_grid: GridContainer = %ButtonGrid
@onready var preview_card: Control = %PreviewCard
@onready var tooltip_panel: PanelContainer = $MainLayout/PreviewAnchor/TooltipPanel
@onready var tooltip_label: RichTextLabel = $MainLayout/PreviewAnchor/TooltipPanel/ToolTipLabel
@onready var btn_offence: Button = %Offence
@onready var btn_defence: Button = %Defence
@onready var equipment_grid: HBoxContainer = $EquipmentGrid
@onready var log_toggle: CheckButton = $LogToggle

@onready var clash_layer: Control = $ClashLayer
@onready var left_card_display: Control = $ClashLayer/LeftCard
@onready var right_card_display: Control = $ClashLayer/RightCard
@onready var background: TextureRect = $Background

@onready var env_button: Button = $EnvButton
@onready var env_popup: PanelContainer = $EnvPopup
@onready var env_title: Label = $EnvPopup/VBoxContainer/EnvTitle
@onready var env_details: RichTextLabel = $EnvPopup/VBoxContainer/EnvDetails
@onready var close_env_button: Button = $EnvPopup/VBoxContainer/CloseEnvButton
@onready var inspect_btn: Button = $InspectButton
@onready var inspect_popup: Panel = $InspectPopup
@onready var inspect_grid: GridContainer = $InspectPopup/ScrollContainer/InspectGrid

@onready var p1_bark_label: PanelContainer = $P1_Bark
@onready var p2_bark_label: PanelContainer = $P2_Bark

#endregion

#region Runtime State

var _effects_ctrl: Node
var _tooltip_ctrl: Node
var _inspect_ctrl: Node
var _hand_ctrl: Node
var _stage_ctrl: Node2D = null
var _momentum_ctrl: Node
var _log_ctrl: Node

var game_over_screen: Control = null
var go_layer: CanvasLayer = null

var is_locked: bool = false:
	set(value):
		is_locked = value
		if _hand_ctrl != null:
			_hand_ctrl.set("is_locked", value)

var active_input_player: int = 1
var _hotseat_banner: Label = null
var p1_toggle: CheckButton
var p2_toggle: CheckButton

var _callout_stagger_p1: int = 0
var _callout_stagger_p2: int = 0
var _hit_combo_p1: int = 0
var _hit_combo_p2: int = 0
var _trial_overlay: Control = null
var _trial_result_shown: bool = false
var _trial_briefing_shown: bool = false
var _boss_phase2_triggered: bool = false
var _constraint_panel: PanelContainer = null
var _constraint_label: Label = null
var _p1_hit_streak: int = 0
var _p2_hit_streak: int = 0
var _p2_is_human: bool = false
var _online_hud: Node = null
var _suppress_resolution_hit_sfx: bool = false

#endregion


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if not btn_offence or not btn_defence:
		printerr("CRITICAL: Buttons missing in BattleUI")
		return

	# Sub-controllers
	_effects_ctrl = BattleEffectsControllerScript.new()
	_effects_ctrl.name = "BattleEffectsController"
	add_child(_effects_ctrl)
	_effects_ctrl.call(
		"setup",
		self,
		background,
		clash_layer,
		left_card_display,
		right_card_display,
		p1_hud,
		p2_hud,
		momentum_tracker,
		p1_bark_label,
		p2_bark_label,
		floating_text_scene
	)

	_tooltip_ctrl = BattleTooltipControllerScript.new()
	_tooltip_ctrl.name = "BattleTooltipController"
	add_child(_tooltip_ctrl)
	_tooltip_ctrl.call("setup", preview_card, tooltip_panel, tooltip_label, equipment_grid, preview_card.position)

	_inspect_ctrl = BattleInspectPanelScript.new()
	_inspect_ctrl.name = "BattleInspectPanel"
	add_child(_inspect_ctrl)
	_inspect_ctrl.call(
		"setup",
		self,
		inspect_btn,
		inspect_popup,
		inspect_grid,
		env_button,
		env_popup,
		env_title,
		env_details,
		close_env_button,
		card_display_scene,
		compendium_scene
	)

	_hand_ctrl = BattleHandControllerScript.new()
	_hand_ctrl.name = "BattleHandController"
	add_child(_hand_ctrl)
	_hand_ctrl.call("setup", self, button_grid, btn_offence, btn_defence, card_button_scene)
	_hand_ctrl.card_selected.connect(_on_hand_card_selected)
	_hand_ctrl.card_hovered.connect(_on_hand_card_hovered)
	_hand_ctrl.card_right_clicked.connect(_on_hand_card_right_clicked)
	_hand_ctrl.card_exited.connect(_on_hand_card_exited)

	_stage_ctrl = BattleStageControllerScript.new() as Node2D
	_stage_ctrl.name = "BattleStageController"
	add_child(_stage_ctrl)
	if background != null:
		move_child(_stage_ctrl, background.get_index() + 1)

	_momentum_ctrl = BattleMomentumTrackScript.new() as Node
	_momentum_ctrl.name = "BattleMomentumTrack"
	add_child(_momentum_ctrl)
	_momentum_ctrl.setup(self, slot_grid, status_label, _stage_ctrl, inspect_popup, env_popup)

	_log_ctrl = BattleLogPanelScript.new() as Node
	_log_ctrl.name = "BattleLogPanel"
	add_child(_log_ctrl)
	_log_ctrl.setup(combat_log)
	_stage_ctrl.call("setup", self, _effects_ctrl)

	GameManager.wall_crush_occurred.connect(_on_wall_crush_ui)
	GameManager.damage_dealt.connect(_on_damage_dealt)
	GameManager.healing_received.connect(_on_healing_received)
	GameManager.status_applied.connect(_on_status_applied)
	GameManager.combat_callout.connect(_on_combat_callout)
	GameManager.clash_outcome_banner.connect(_on_clash_outcome_banner)
	GameManager.combat_log_updated.connect(_on_combat_log_updated)
	GameManager.clash_resolved.connect(_on_clash_resolved_log)
	if not GameManager.state_changed.is_connected(_on_game_state_changed):
		GameManager.state_changed.connect(_on_game_state_changed)

	GameManager.combat_log_updated.emit(
		"Location: " + GameManager.current_environment_name + " (" + str(GameManager.TOTAL_MOMENTUM_SLOTS) + " Slots)"
	)

	combat_log.position.x = -400.0
	combat_log.visible = true
	if log_toggle:
		log_toggle.button_pressed = false
		log_toggle.toggled.connect(_on_log_toggled)

	await get_tree().process_frame
	setup_toggles()
	_apply_hud_layout_polish()
	_build_hotkey_legend()
	_build_hazard_badge()
	_effects_ctrl.call("update_background")

	await get_tree().process_frame
	if is_inside_tree():
		_effects_ctrl.call("init_background_parallax")
		_effects_ctrl.call("show_player_identity_flash")


func _exit_tree() -> void:
	if GameManager.wall_crush_occurred.is_connected(_on_wall_crush_ui):
		GameManager.wall_crush_occurred.disconnect(_on_wall_crush_ui)
	if GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.disconnect(_on_damage_dealt)
	if GameManager.healing_received.is_connected(_on_healing_received):
		GameManager.healing_received.disconnect(_on_healing_received)
	if GameManager.status_applied.is_connected(_on_status_applied):
		GameManager.status_applied.disconnect(_on_status_applied)
	if GameManager.combat_callout.is_connected(_on_combat_callout):
		GameManager.combat_callout.disconnect(_on_combat_callout)
	if GameManager.clash_outcome_banner.is_connected(_on_clash_outcome_banner):
		GameManager.clash_outcome_banner.disconnect(_on_clash_outcome_banner)
	if GameManager.combat_log_updated.is_connected(_on_combat_log_updated):
		GameManager.combat_log_updated.disconnect(_on_combat_log_updated)
	if GameManager.clash_resolved.is_connected(_on_clash_resolved_log):
		GameManager.clash_resolved.disconnect(_on_clash_resolved_log)
	if GameManager.state_changed.is_connected(_on_game_state_changed):
		GameManager.state_changed.disconnect(_on_game_state_changed)
	if GameManager.game_over.is_connected(_show_game_over):
		GameManager.game_over.disconnect(_show_game_over)
	if GameManager.clash_resolved.is_connected(_on_breadcrumb_clash_resolved):
		GameManager.clash_resolved.disconnect(_on_breadcrumb_clash_resolved)
	if AudioManager != null and AudioManager.has_method("set_danger_mode"):
		AudioManager.set_danger_mode(false)
	if GlobalCinematics:
		GlobalCinematics.reset_visuals()


#region Public FX & Hand Forwarding

func apply_camera_impact(zoom_amount: float, shake_amount: float) -> void:
	if _effects_ctrl:
		_effects_ctrl.call("apply_camera_impact", zoom_amount, shake_amount)


func play_clash_animation(p1_card: ActionData, p2_card: ActionData) -> void:
	var choreo: Dictionary = GameManager.last_choreography
	_suppress_resolution_hit_sfx = (not choreo.is_empty() and DisplayServer.get_name() != "headless")
	var choreo_dur: float = 0.0
	if _stage_ctrl:
		choreo_dur = float(_stage_ctrl.call("play_clash_choreography", p1_card, p2_card, choreo))
	if _effects_ctrl:
		_effects_ctrl.call("play_clash_animation", p1_card, p2_card, choreo, choreo_dur)


func get_fighter_screen_pos(player_id: int) -> Vector2:
	if _stage_ctrl != null and _stage_ctrl.has_method("get_fighter_screen_pos"):
		return _stage_ctrl.call("get_fighter_screen_pos", player_id) as Vector2
	return Vector2.ZERO


func setup_passive_toggles(character: CharacterData) -> void:
	if _hand_ctrl:
		_hand_ctrl.call("setup_passive_toggles", character)


func load_deck(deck: Array[ActionData]) -> void:
	if _hand_ctrl:
		_hand_ctrl.call("load_deck", deck)


func unlock_for_input(
	forced_tab: Variant,
	player_current_sp: int,
	player_current_hp: int,
	must_be_opener: bool = false,
	max_cost: int = 99,
	opening_val: int = 0,
	can_use_super: bool = false,
	opportunity_val: int = 0,
	is_feint_mode: bool = false
) -> void:
	if OS.get_cmdline_args().has("--server") or DisplayServer.get_name() == "headless":
		return

	is_locked = false
	_check_opener_scout(active_input_player)
	_update_constraint_strip(active_input_player, must_be_opener, max_cost, can_use_super, opportunity_val, is_feint_mode)
	if _hand_ctrl:
		_hand_ctrl.call(
			"unlock_for_input",
			active_input_player,
			forced_tab,
			player_current_sp,
			player_current_hp,
			must_be_opener,
			max_cost,
			opening_val,
			can_use_super,
			opportunity_val,
			is_feint_mode
		)


func _ensure_online_hud() -> Node:
	if _online_hud == null:
		_online_hud = BattleOnlineHudScript.new()
		_online_hud.name = "BattleOnlineHud"
		add_child(_online_hud)
		_online_hud.call("setup", self)
		_online_hud.connect("p1_takeover_requested", func() -> void:
			p1_mode_toggled.emit(true)
		)
	return _online_hud


func set_spectator_mode(active: bool) -> void:
	_ensure_online_hud().call("set_spectator_mode", active, Callable(self, "lock_ui"))


func lock_ui() -> void:
	is_locked = true
	if _hand_ctrl:
		_hand_ctrl.call("lock_ui")
	if _hotseat_banner:
		_hotseat_banner.visible = false
	if _constraint_panel:
		_constraint_panel.visible = false
	_on_hand_card_exited()


func _update_constraint_strip(
	player_id: int,
	must_be_opener: bool,
	max_cost: int,
	can_use_super: bool,
	opportunity_val: int,
	_is_feint_mode: bool
) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _constraint_panel == null:
		_constraint_panel = PanelContainer.new()
		_constraint_panel.name = "ActiveConstraintStrip"
		_constraint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_constraint_panel.anchor_left = 0.5
		_constraint_panel.anchor_right = 0.5
		_constraint_panel.anchor_top = 1.0
		_constraint_panel.anchor_bottom = 1.0
		_constraint_panel.offset_left = -260.0
		_constraint_panel.offset_right = 260.0
		_constraint_panel.offset_top = -204.0
		_constraint_panel.offset_bottom = -176.0
		var st: StyleBoxFlat = UITheme.make_panel_style(UITheme.FOIL_GOLD, UITheme.BG_PANEL, 12, 3)
		st.set_border_width_all(1)
		_constraint_panel.add_theme_stylebox_override("panel", st)
		_constraint_label = Label.new()
		_constraint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_constraint_label.add_theme_font_size_override("font_size", 13)
		_constraint_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		_constraint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_constraint_panel.add_child(_constraint_label)
		add_child(_constraint_panel)

	var tags: Array[String] = []
	if must_be_opener:
		tags.append("⚔ MUST USE OPENER")
	if max_cost < 99:
		tags.append("⛔ COST CAP ≤ %d SP" % max_cost)
	var from_multi: bool = GameManager.state.p1_from_multi if player_id == 1 else GameManager.state.p2_from_multi
	if from_multi:
		tags.append("⛔ NO MULTI CHAIN")
	var opp_locked: bool = (GameManager.state.p2_locked_card != null) if player_id == 1 else (GameManager.state.p1_locked_card != null)
	if opp_locked:
		tags.append("🔒 OPPONENT LOCKED")
	if can_use_super and not GameManager.is_super_disabled(player_id):
		tags.append("★ SUPER UNLOCKED")
	if opportunity_val > 0:
		tags.append("⚡ OPPORTUNITY -%d SP" % opportunity_val)

	_constraint_panel.visible = not tags.is_empty()
	if _constraint_label != null:
		_constraint_label.text = "   ·   ".join(tags)


func _on_hand_card_selected(card: ActionData, extra_data: Dictionary) -> void:
	if is_locked:
		return
	is_locked = true
	human_selected_card.emit(card, extra_data)


func _on_hand_card_hovered(card: ActionData, effective_cost: int) -> void:
	var ctx: Dictionary = _hand_ctrl.call("get_hover_context", card) as Dictionary if _hand_ctrl != null else {}
	var diff_bbcode: String = _build_and_apply_hover_preview(card, effective_cost, ctx)
	if _tooltip_ctrl:
		_tooltip_ctrl.call("show_card_preview", card, effective_cost, diff_bbcode, false)


func _on_hand_card_right_clicked(card: ActionData, effective_cost: int) -> void:
	var ctx: Dictionary = _hand_ctrl.call("get_hover_context", card) as Dictionary if _hand_ctrl != null else {}
	var diff_bbcode: String = _build_and_apply_hover_preview(card, effective_cost, ctx)
	if _tooltip_ctrl:
		_tooltip_ctrl.call("toggle_card_glossary", card, effective_cost, diff_bbcode)


func _on_hand_card_exited() -> void:
	if _tooltip_ctrl:
		_tooltip_ctrl.call("hide_all")
	if p1_hud and p1_hud.has_method("clear_cost_preview"):
		p1_hud.call("clear_cost_preview")
	if p2_hud and p2_hud.has_method("clear_cost_preview"):
		p2_hud.call("clear_cost_preview")
	_clear_momentum_preview()


func _build_and_apply_hover_preview(card: ActionData, effective_cost: int, ctx: Dictionary) -> String:
	var res: Dictionary = BattleHoverPreviewScript.build_hover_preview(card, effective_cost, ctx, active_input_player)
	if res.is_empty():
		return ""
	var pid: int = int(res.get("pid", active_input_player))
	var active_hud: Control = p1_hud if pid == 1 else p2_hud
	if active_hud and active_hud.has_method("show_cost_preview"):
		active_hud.call("show_cost_preview", int(res["sp_after"]), int(res["hp_after"]), int(res["sp_delta"]), int(res["hp_delta"]), bool(res["used_rage"]))
	var preview_slot: int = int(res.get("preview_slot", 0))
	if preview_slot > 0:
		_show_momentum_preview(preview_slot, bool(res.get("preview_warning", false)))
	else:
		_clear_momentum_preview()
	return str(res.get("header", ""))


func _apply_hud_layout_polish() -> void:
	var c: bool = true if SettingsManager == null else SettingsManager.is_compact_ui()
	var dock_h: float = 176.0 if c else 232.0

	# Bottom command-deck dark scrim (exact SF6UIMockup)
	if get_node_or_null("SF6BottomDeckScrim") == null:
		var bot_scrim: ColorRect = ColorRect.new()
		bot_scrim.name = "SF6BottomDeckScrim"
		bot_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bot_scrim.offset_top = -(dock_h + 24.0)
		bot_scrim.offset_bottom = 0.0
		bot_scrim.color = Color(0.04, 0.05, 0.08, 0.80)
		bot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bot_scrim)
		if _stage_ctrl != null:
			move_child(bot_scrim, _stage_ctrl.get_index() + 1)

	# CRITICAL FIX: BattleUI.tscn has P1_HUD & P2_HUD as 40x40 boxes — stretch them TOP_WIDE
	# so PlayerHud's SF6FighterHUD renders P1 at top-left and P2 mirrored at top-right!
	if p1_hud != null:
		p1_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
		p1_hud.offset_left = 0.0
		p1_hud.offset_right = 0.0
		p1_hud.offset_top = 12.0
		p1_hud.offset_bottom = 136.0
		p1_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if p2_hud != null:
		p2_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
		p2_hud.offset_left = 0.0
		p2_hud.offset_right = 0.0
		p2_hud.offset_top = 12.0
		p2_hud.offset_bottom = 136.0
		p2_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Unified center momentum strip matching SF6UIMockup
	if momentum_tracker != null:
		var mom_w: float = 310.0 if c else 420.0
		momentum_tracker.anchor_left = 0.5
		momentum_tracker.anchor_right = 0.5
		momentum_tracker.anchor_top = 0.0
		momentum_tracker.anchor_bottom = 0.0
		momentum_tracker.offset_left = -mom_w * 0.5
		momentum_tracker.offset_right = mom_w * 0.5
		momentum_tracker.offset_top = 66.0 if c else 88.0
		momentum_tracker.offset_bottom = (66.0 if c else 88.0) + 34.0
		momentum_tracker.add_theme_constant_override("separation", 3)

	# Rebuild BottomBar into the transparent SF6 Command Deck (horizontal tabs above centered card row)
	var bottom_bar: Panel = get_node_or_null("MainLayout/BottomBar") as Panel
	if bottom_bar != null and bottom_bar.get_node_or_null("SF6DeckArea") == null:
		bottom_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bottom_bar.offset_left = 20.0
		bottom_bar.offset_right = -28.0
		bottom_bar.offset_top = -dock_h
		bottom_bar.offset_bottom = -8.0

		var content_split: Control = bottom_bar.get_node_or_null("ContentSplit") as Control
		var scroll_c: ScrollContainer = bottom_bar.get_node_or_null("ContentSplit/MarginContainer/ScrollContainer") as ScrollContainer
		var deck_area: VBoxContainer = VBoxContainer.new()
		deck_area.name = "SF6DeckArea"
		deck_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		deck_area.add_theme_constant_override("separation", 8 if c else 12)
		bottom_bar.add_child(deck_area)

		var tab_row: HBoxContainer = HBoxContainer.new()
		tab_row.name = "SF6TabRow"
		tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
		tab_row.add_theme_constant_override("separation", 24)
		deck_area.add_child(tab_row)

		if btn_offence != null:
			btn_offence.reparent(tab_row)
			btn_offence.custom_minimum_size = Vector2(128.0 if c else 156.0, 26.0 if c else 32.0)
			btn_offence.flat = false
			btn_offence.focus_mode = Control.FOCUS_NONE
		if btn_defence != null:
			btn_defence.reparent(tab_row)
			btn_defence.custom_minimum_size = Vector2(128.0 if c else 156.0, 26.0 if c else 32.0)
			btn_defence.flat = false
			btn_defence.focus_mode = Control.FOCUS_NONE

		if scroll_c != null:
			scroll_c.reparent(deck_area)
			scroll_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
			scroll_c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll_c.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		if button_grid != null:
			button_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			button_grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

		if content_split != null:
			content_split.visible = false

	# Whisper-thin top-center utility micro-strip (replaces scattered Log/Inspect/Menu clutter)
	var menu_btn: Button = get_node_or_null("MenuButton") as Button
	if get_node_or_null("SF6TopMicroBar") == null:
		var micro: HBoxContainer = HBoxContainer.new()
		micro.name = "SF6TopMicroBar"
		micro.anchor_left = 0.5
		micro.anchor_right = 0.5
		micro.anchor_top = 0.0
		micro.anchor_bottom = 0.0
		micro.offset_left = -140.0
		micro.offset_right = 140.0
		micro.offset_top = 2.0
		micro.offset_bottom = 22.0
		micro.modulate.a = 0.65
		micro.alignment = BoxContainer.ALIGNMENT_CENTER
		micro.add_theme_constant_override("separation", 4)
		micro.mouse_entered.connect(func() -> void: micro.modulate.a = 1.0)
		micro.mouse_exited.connect(func() -> void: micro.modulate.a = 0.65)
		add_child(micro)

		if log_toggle != null:
			log_toggle.reparent(micro)
			log_toggle.text = "LOG [L]"
			log_toggle.custom_minimum_size = Vector2(76, 22)
			log_toggle.add_theme_stylebox_override("normal", UITheme.make_sf6_box(Color(0.06, 0.075, 0.11, 0.72), Color(1, 1, 1, 0.14), 1, 0, 6, 2))
			UITheme.apply_display_font(log_toggle, 10)
		if inspect_btn != null:
			inspect_btn.reparent(micro)
			inspect_btn.text = "INSPECT [I]"
			inspect_btn.custom_minimum_size = Vector2(88, 22)
			UITheme.apply_sf6_button(inspect_btn, Color(1, 1, 1, 0.14), 10, 6, 2)
		if menu_btn != null:
			menu_btn.reparent(micro)
			menu_btn.text = "GUIDE"
			menu_btn.custom_minimum_size = Vector2(56, 22)
			UITheme.apply_sf6_button(menu_btn, Color(1, 1, 1, 0.14), 10, 6, 2)

	# Keep equipment badges compact underneath P1 portrait
	if equipment_grid != null:
		equipment_grid.anchor_left = 0.0
		equipment_grid.anchor_right = 0.0
		equipment_grid.anchor_top = 0.0
		equipment_grid.anchor_bottom = 0.0
		equipment_grid.offset_left = 20.0
		equipment_grid.offset_right = 240.0
		equipment_grid.offset_top = 104.0 if c else 132.0
		equipment_grid.offset_bottom = (104.0 if c else 132.0) + 34.0
		equipment_grid.add_theme_constant_override("separation", 4)

	if p1_bark_label != null:
		p1_bark_label.offset_top = 380.0
		p1_bark_label.offset_bottom = 416.0
	if p2_bark_label != null:
		p2_bark_label.offset_top = 380.0
		p2_bark_label.offset_bottom = 416.0


func _build_hotkey_legend() -> void:
	# Kept empty intentionally: SF6 layout keeps the arena clean; hotkeys appear subtly on card corners.
	pass


func _show_momentum_preview(target_slot: int, is_warning: bool) -> void:
	if _momentum_ctrl:
		_momentum_ctrl.show_momentum_preview(target_slot, is_warning)


func _clear_momentum_preview() -> void:
	if _momentum_ctrl:
		_momentum_ctrl.clear_momentum_preview()


func _check_opener_scout(player_id: int) -> void:
	BattleHoverPreviewScript.check_opener_scout(player_id, _effects_ctrl)

#endregion

#region HUD & Momentum Track

func initialize_hud(p1_data: CharacterData, p2_data: CharacterData) -> void:
	_boss_phase2_triggered = false
	_p1_hit_streak = 0
	_p2_hit_streak = 0
	if _momentum_ctrl:
		_momentum_ctrl.reset_breadcrumbs()
		_momentum_ctrl.build_breadcrumb_pill()
	var ohud: Node = _ensure_online_hud()
	ohud.call("ensure_online_strip_built")
	update_turn_timer(0.0, 20.0, false)
	var is_online: bool = multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0
	ohud.call("refresh_bo3_pill", is_online)
	if not GameManager.clash_resolved.is_connected(_on_breadcrumb_clash_resolved):
		GameManager.clash_resolved.connect(_on_breadcrumb_clash_resolved)
	p1_hud.call("setup", p1_data)
	p2_hud.call("setup", p2_data)
	p1_hud.call("configure_visuals", false)
	p2_hud.call("configure_visuals", true)
	if _stage_ctrl:
		_stage_ctrl.call("setup_arena_atmosphere", GameManager.current_environment_name)
		_stage_ctrl.call("initialize_fighters", p1_data, p2_data)
	update_momentum(GameManager.state.momentum)
	if _tooltip_ctrl:
		_tooltip_ctrl.call("populate_equipment", p1_data)
	if _effects_ctrl and not TrialManager.is_trial_active:
		_effects_ctrl.call("play_match_intro_banner", GameManager.current_environment_name)
		if p2_data != null:
			for eq: EquipmentData in p2_data.equipment:
				if eq is BossModifierData:
					_effects_ctrl.call("show_bark", 2, get_boss_bark((eq as BossModifierData).boss_epithet, false))
					break
	if RunManager != null and RunManager.is_training_mode and DisplayServer.get_name() != "headless":
		if get_node_or_null("TrainingLabOverlay") == null:
			var lab: TrainingLabOverlay = TrainingLabOverlay.new()
			add_child(lab)
			lab.setup(self)


func _on_breadcrumb_clash_resolved(winner_id: int, p1_card: ActionData, p2_card: ActionData, results: Dictionary) -> void:
	if _momentum_ctrl:
		_momentum_ctrl.on_clash_resolved(winner_id, p1_card, p2_card, results)


func update_turn_timer(remaining: float, max_time: float, show_bar: bool) -> void:
	if _online_hud != null:
		_online_hud.call("update_turn_timer", remaining, max_time, show_bar)


func _build_hazard_badge() -> void:
	if _momentum_ctrl:
		_momentum_ctrl.build_hazard_badge()


func update_all_visuals(p1: CharacterData, p2: CharacterData, momentum: int) -> void:
	p1_hud.call("update_stats", p1, GameManager.state.p1_opportunity_stat, GameManager.state.p1_opening_stat, p1.patient_buff_active)
	p2_hud.call("update_stats", p2, GameManager.state.p2_opportunity_stat, GameManager.state.p2_opening_stat, p2.patient_buff_active)
	if _stage_ctrl != null and _stage_ctrl.has_method("update_fighter_ki_auras"):
		_stage_ctrl.call("update_fighter_ki_auras", p1, p2)
	update_momentum(momentum)
	if _effects_ctrl != null and p1 != null and p2 != null:
		_effects_ctrl.call("update_clutch_state", p1.current_hp, p2.current_hp, _p2_is_human)


func update_momentum(val: int) -> void:
	if _momentum_ctrl:
		_momentum_ctrl.update_momentum(val)


func _build_momentum_track() -> void:
	if _momentum_ctrl:
		_momentum_ctrl.build_momentum_track()


func set_active_input_player(player_id: int, show_hotseat_banner: bool) -> void:
	active_input_player = player_id
	if not show_hotseat_banner:
		if _hotseat_banner:
			_hotseat_banner.visible = false
		return

	if _hotseat_banner == null:
		_hotseat_banner = Label.new()
		_hotseat_banner.name = "HotseatTurnBanner"
		_hotseat_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hotseat_banner.add_theme_font_size_override("font_size", 24)
		_hotseat_banner.add_theme_color_override("font_outline_color", Color.BLACK)
		_hotseat_banner.add_theme_constant_override("outline_size", 4)
		_hotseat_banner.anchor_left = 0.25
		_hotseat_banner.anchor_right = 0.75
		_hotseat_banner.anchor_top = 0.0
		_hotseat_banner.anchor_bottom = 0.0
		_hotseat_banner.offset_top = 108.0
		_hotseat_banner.offset_bottom = 144.0
		add_child(_hotseat_banner)

	var fighter_name: String = ""
	if player_id == 1 and GameManager.p1_data:
		fighter_name = GameManager.p1_data.character_name
	elif player_id == 2 and GameManager.p2_data:
		fighter_name = GameManager.p2_data.character_name

	var label_prefix: String = "PLAYER 1'S TURN" if player_id == 1 else "PLAYER 2'S TURN"
	_hotseat_banner.text = "%s (%s) — CHOOSE ACTION" % [label_prefix, fighter_name] if fighter_name != "" else label_prefix
	_hotseat_banner.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0) if player_id == 1 else Color(1.0, 0.5, 0.5))
	_hotseat_banner.visible = true

#endregion

#region Hotkeys & Combat Signal Handlers

func _input(event: InputEvent) -> void:
	if get_tree().paused or Pausemenu.visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_TAB:
			var focused: Control = get_viewport().gui_get_focus_owner()
			if focused is LineEdit or focused is TextEdit:
				return
			if _hand_ctrl != null and bool(_hand_ctrl.call("toggle_tab_if_allowed")):
				get_viewport().set_input_as_handled()
			elif not is_locked:
				# Prevent Tab from cycling focus across UI buttons during card selection
				get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or Pausemenu.visible:
		return

	if event is InputEventJoypadButton:
		var joy: InputEventJoypadButton = event as InputEventJoypadButton
		if not joy.pressed:
			return
		if joy.button_index == JOY_BUTTON_LEFT_SHOULDER or joy.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			if _hand_ctrl and bool(_hand_ctrl.call("toggle_tab_if_allowed")):
				get_viewport().set_input_as_handled()
		elif joy.button_index == JOY_BUTTON_Y:
			if _inspect_ctrl:
				_inspect_ctrl.call("toggle_inspect")
				get_viewport().set_input_as_handled()
		elif joy.button_index == JOY_BUTTON_DPAD_LEFT or joy.button_index == JOY_BUTTON_DPAD_RIGHT or joy.button_index == JOY_BUTTON_DPAD_UP or joy.button_index == JOY_BUTTON_DPAD_DOWN:
			if get_viewport().gui_get_focus_owner() == null and _hand_ctrl and bool(_hand_ctrl.call("focus_first_available_card")):
				get_viewport().set_input_as_handled()
		return

	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if (key_event.keycode == KEY_LEFT or key_event.keycode == KEY_RIGHT or key_event.keycode == KEY_UP or key_event.keycode == KEY_DOWN) and focused == null:
		if _hand_ctrl and bool(_hand_ctrl.call("focus_first_available_card")):
			get_viewport().set_input_as_handled()
			return

	match key_event.keycode:
		KEY_TAB:
			if _hand_ctrl and bool(_hand_ctrl.call("toggle_tab_if_allowed")):
				get_viewport().set_input_as_handled()
		KEY_I:
			if _inspect_ctrl:
				_inspect_ctrl.call("toggle_inspect")
				get_viewport().set_input_as_handled()
		KEY_L:
			if log_toggle:
				log_toggle.button_pressed = not log_toggle.button_pressed
				get_viewport().set_input_as_handled()
		KEY_R:
			if TrialManager.is_trial_active and not _trial_result_shown:
				TrialManager.retry_trial()
				get_viewport().set_input_as_handled()
		KEY_H:
			if TrialManager.is_trial_active and _trial_overlay != null:
				_trial_overlay.call("toggle_hint")
				get_viewport().set_input_as_handled()
		_:
			var slot_idx: int = _keycode_to_slot_index(key_event.keycode)
			if slot_idx >= 0 and _hand_ctrl and bool(_hand_ctrl.call("trigger_hotkey_slot", slot_idx)):
				get_viewport().set_input_as_handled()


func _keycode_to_slot_index(code: Key) -> int:
	if code >= KEY_1 and code <= KEY_9:
		return int(code - KEY_1)
	if code >= KEY_KP_1 and code <= KEY_KP_9:
		return int(code - KEY_KP_1)
	return -1


func _on_game_state_changed(new_state: GameManager.State) -> void:
	if new_state == GameManager.State.SELECTION or new_state == GameManager.State.SETUP:
		_suppress_resolution_hit_sfx = false
	elif new_state == GameManager.State.POST_CLASH:
		_log_stat_changes()
		if _effects_ctrl:
			_effects_ctrl.call("reset_finisher_state")


static func get_boss_bark(epithet: String, is_phase2: bool) -> String:
	var ep: String = epithet.to_upper()
	if not is_phase2:
		if ep.find("BERSERKER") != -1: return "Hit me harder—I want to feel it!"
		if ep.find("IRON WALL") != -1: return "Break your fists against my guard."
		if ep.find("GRANDMASTER") != -1: return "Show me everything you've learned."
		if ep.find("JUGGERNAUT") != -1: return "Step aside or get crushed into the wall."
		if ep.find("BLITZ") != -1: return "Blink once and this bout is over!"
		if ep.find("BRAWLER") != -1: return "No tricks—just heavy leather!"
		if ep.find("PHANTOM") != -1: return "You're swinging at shadows."
		if ep.find("RELENTLESS") != -1: return "Catch your breath while you still can."
		if ep.find("ENDLESS") != -1: return "I can go twenty rounds. Can you?"
		if ep.find("TACTICIAN") != -1: return "I've already read your opener."
		return "Let's see if you belong in the finals!"
	else:
		if ep.find("BERSERKER") != -1: return "NOW WE'RE FIGHTING! PHASE II!"
		if ep.find("IRON WALL") != -1: return "You cracked the steel—now face the core!"
		if ep.find("GRANDMASTER") != -1: return "Impressive... no more holding back!"
		if ep.find("JUGGERNAUT") != -1: return "FULL WEIGHT! NO ESCAPE!"
		if ep.find("BLITZ") != -1: return "OVERDRIVE! TRY TO KEEP UP!"
		if ep.find("BRAWLER") != -1: return "Alright—gloves off, chin down!"
		if ep.find("PHANTOM") != -1: return "Now you see me... now you don't!"
		if ep.find("RELENTLESS") != -1: return "THE PRESSURE NEVER STOPS!"
		if ep.find("ENDLESS") != -1: return "Second wind! I'm just getting started!"
		if ep.find("TACTICIAN") != -1: return "Recalculating... checkmate sequence armed."
		return "Enough warm-up... PHASE II!"


func _on_damage_dealt(target_id: int, amount: int, is_blocked: bool) -> void:
	var hit_idx: int = _hit_combo_p1 if target_id == 1 else _hit_combo_p2
	if target_id == 1:
		_hit_combo_p1 += 1
	else:
		_hit_combo_p2 += 1
	var dmg_y_off: float = -float(hit_idx) * 24.0

	if is_blocked:
		_effects_ctrl.call("spawn_floating_text", target_id, "BLOCKED", Color.GRAY, dmg_y_off)
		if not _suppress_resolution_hit_sfx:
			AudioManager.play_combo_hit_sfx("block", hit_idx)
	else:
		if amount > 0:
			var attacker_id: int = 2 if target_id == 1 else 1
			if attacker_id == 1:
				_p1_hit_streak += 1
				_p2_hit_streak = 0
				if _effects_ctrl:
					_effects_ctrl.call("play_combo_badge", 1, _p1_hit_streak, false)
			else:
				_p2_hit_streak += 1
				_p1_hit_streak = 0
				if _effects_ctrl:
					_effects_ctrl.call("play_combo_badge", 2, _p2_hit_streak, false)
		_effects_ctrl.call("spawn_floating_text", target_id, "-" + str(amount), Color.RED, dmg_y_off)
		if amount >= 5:
			if not _suppress_resolution_hit_sfx:
				AudioManager.play_combo_hit_sfx("hit_heavy", hit_idx)
			apply_camera_impact(0.15, 20.0)
			if _effects_ctrl:
				_effects_ctrl.call("play_speed_lines", 0.36, 0.42)
		else:
			if not _suppress_resolution_hit_sfx:
				AudioManager.play_combo_hit_sfx("hit_light", hit_idx)
			apply_camera_impact(0.05, 5.0)

		if target_id == 2 and not _boss_phase2_triggered and GameManager.p2_data != null:
			var boss: CharacterData = GameManager.p2_data
			var has_boss_mod: bool = false
			var boss_ep: String = ""
			for eq: EquipmentData in boss.equipment:
				if eq is BossModifierData:
					has_boss_mod = true
					boss_ep = str((eq as BossModifierData).boss_epithet)
					break
			if has_boss_mod and boss.current_hp > 0 and boss.current_hp * 2 <= boss.max_hp:
				_boss_phase2_triggered = true
				if _stage_ctrl != null and _stage_ctrl.has_method("trigger_boss_phase2"):
					_stage_ctrl.call("trigger_boss_phase2")
				if _effects_ctrl:
					_effects_ctrl.call("show_bark", 2, get_boss_bark(boss_ep, true))
					_effects_ctrl.call("show_clash_outcome_banner", "BOSS PHASE II", boss.character_name.to_upper() + " SHIFTS STANCE!", Color.WHITE)
					_effects_ctrl.call("play_speed_lines", 0.45, 0.42)
				AudioManager.play_sfx("clash", 0.05)

		if target_id == 1:
			p1_hud.call("play_hit_animation")
		else:
			p2_hud.call("play_hit_animation")

	var victim: CharacterData = GameManager.p1_data if target_id == 1 else GameManager.p2_data
	if amount >= 3 and victim:
		var line: String = DialogueManager.get_reaction(victim.class_type, "HURT_HEAVY")
		_effects_ctrl.call("show_bark", target_id, line)

	if victim and victim.current_hp <= 0:
		var ko_label: String = "K.O.!"
		var last_p1: ActionData = GameManager.state.p1_action_queue
		var last_p2: ActionData = GameManager.state.p2_action_queue
		if (last_p1 != null and last_p1.is_super) or (last_p2 != null and last_p2.is_super):
			ko_label = "SUPER FINISH!"
		_effects_ctrl.call("play_finisher_sequence", ko_label)
		await get_tree().create_timer(2.0).timeout
		if is_inside_tree() and GlobalCinematics:
			GlobalCinematics.reset_visuals()


func _on_healing_received(target_id: int, amount: int) -> void:
	_effects_ctrl.call("spawn_floating_text", target_id, "+" + str(amount), Color.GREEN, 0.0)


func _on_status_applied(target_id: int, status: String) -> void:
	_effects_ctrl.call("spawn_floating_text", target_id, status, Color.YELLOW, -40.0)


func _on_combat_callout(target_id: int, text: String, color: Color) -> void:
	var stagger: int = _callout_stagger_p1 if target_id == 1 else _callout_stagger_p2
	if target_id == 1:
		_callout_stagger_p1 += 1
	else:
		_callout_stagger_p2 += 1
	var y_off: float = -72.0 - (float(stagger) * 32.0)
	_effects_ctrl.call("spawn_floating_text", target_id, text, color, y_off)

	var hud_node: Control = p1_hud if target_id == 1 else p2_hud
	if hud_node:
		if text == "DODGED!" and hud_node.has_method("play_dodge_animation"):
			hud_node.call("play_dodge_animation")
		elif (text == "PARRIED!" or text == "REVERSAL!") and hud_node.has_method("play_parry_animation"):
			hud_node.call("play_parry_animation")
	if text == "PARRIED!" or text == "GUARD BREAK!":
		var reader_id: int = target_id if text == "PARRIED!" else (2 if target_id == 1 else 1)
		if _effects_ctrl:
			_effects_ctrl.call("play_combo_badge", reader_id, 2, true)


func _on_clash_outcome_banner(headline: String, detail: String, accent: Color) -> void:
	if _effects_ctrl:
		_effects_ctrl.call("show_clash_outcome_banner", headline, detail, accent)


func _on_combat_log_updated(text: String) -> void:
	if _log_ctrl:
		_log_ctrl.add_log(text)


func _on_clash_resolved_log(winner_id: int, p1_card: ActionData, p2_card: ActionData, _results: Dictionary) -> void:
	_callout_stagger_p1 = 0
	_callout_stagger_p2 = 0
	_hit_combo_p1 = 0
	_hit_combo_p2 = 0
	if _log_ctrl:
		_log_ctrl.add_clash_log(winner_id, p1_card, p2_card)

	apply_camera_impact(0.02, 0.0)

	if p1_card.type == ActionData.Type.OFFENCE:
		p1_hud.call("play_attack_animation", Vector2(50, 0))
	if p2_card.type == ActionData.Type.OFFENCE:
		p2_hud.call("play_attack_animation", Vector2(-50, 0))

	AudioManager.play_sfx("clash", 0.1)

	if randf() < 0.25:
		var winner_data: CharacterData = GameManager.p1_data if winner_id == 1 else GameManager.p2_data
		var winner_card: ActionData = p1_card if winner_id == 1 else p2_card
		if winner_data and winner_card:
			var context: String = "WIN_DEFENCE" if winner_card.type == ActionData.Type.DEFENCE else "WIN_OFFENCE"
			var line: String = DialogueManager.get_reaction(winner_data.class_type, context)
			_effects_ctrl.call("show_bark", winner_id, line)


func _on_log_toggled(toggled_on: bool) -> void:
	if _log_ctrl:
		_log_ctrl.toggle_drawer(toggled_on)


func _on_wall_crush_ui(target_id: int, _dmg: int) -> void:
	if _effects_ctrl:
		_effects_ctrl.call("play_wall_crush_shake", target_id)


func _log_stat_changes() -> void:
	if _log_ctrl:
		_log_ctrl.log_stat_changes()


func _snapshot_stats() -> void:
	if _log_ctrl:
		_log_ctrl.snapshot_stats()

#endregion

#region Menu, Debug Toggles & Match Lifecycle

func _on_menu_pressed() -> void:
	if _inspect_ctrl:
		_inspect_ctrl.call("open_compendium")


func setup_toggles(p1_override: Variant = null, p2_override: Variant = null) -> void:
	var p1_is_human: bool = true
	var p2_is_human: bool = false

	if not RunManager.is_arcade_mode and GameManager.p2_is_custom:
		p2_is_human = true

	if p1_override != null:
		p1_is_human = bool(p1_override)
	if p2_override != null:
		p2_is_human = bool(p2_override)
	_p2_is_human = p2_is_human

	if is_instance_valid(p1_toggle) and is_instance_valid(p2_toggle):
		p1_toggle.set_pressed_no_signal(p1_is_human)
		p2_toggle.set_pressed_no_signal(p2_is_human)
		return

	var container: HBoxContainer = HBoxContainer.new()
	add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	container.position.y += 60.0
	container.add_theme_constant_override("separation", 20)
	container.visible = false
	container.name = "DebugContainer"

	p1_toggle = CheckButton.new()
	p1_toggle.text = "P1 Human"
	p1_toggle.toggled.connect(func(on: bool) -> void: p1_mode_toggled.emit(on))
	p1_toggle.set_pressed_no_signal(p1_is_human)
	container.add_child(p1_toggle)

	p2_toggle = CheckButton.new()
	p2_toggle.text = "P2 Human"
	p2_toggle.toggled.connect(func(on: bool) -> void:
		_p2_is_human = on
		p2_mode_toggled.emit(on)
	)
	p2_toggle.set_pressed_no_signal(p2_is_human)
	container.add_child(p2_toggle)


func setup_match_ui(p1: CharacterData, p2: CharacterData, local_id: int) -> void:
	if not go_layer:
		go_layer = CanvasLayer.new()
		go_layer.name = "GameOverLayer"
		go_layer.layer = 100
		add_child(go_layer)

		game_over_screen = game_over_scene.instantiate() as Control
		game_over_screen.name = "GameOverScreen"
		game_over_screen.visible = false
		game_over_screen.process_mode = Node.PROCESS_MODE_ALWAYS
		go_layer.add_child(game_over_screen)

	if not GameManager.game_over.is_connected(_show_game_over):
		GameManager.game_over.connect(_show_game_over)

	initialize_hud(p1, p2)
	_snapshot_stats()

	if local_id == 2:
		load_deck(p2.deck)
	else:
		load_deck(p1.deck)


func setup_trial_ui() -> void:
	_trial_result_shown = false
	_trial_briefing_shown = false
	if _trial_overlay == null:
		_trial_overlay = TrialOverlayScript.new() as Control
		add_child(_trial_overlay)
		if inspect_popup != null:
			move_child(_trial_overlay, maxi(0, inspect_popup.get_index() - 1))
	_trial_overlay.call("refresh_banner")


func refresh_trial_banner() -> void:
	if _trial_overlay != null:
		_trial_overlay.call("refresh_banner")


func show_trial_briefing_and_wait() -> void:
	if _trial_overlay == null or _trial_briefing_shown:
		return
	_trial_briefing_shown = true
	_trial_overlay.call("show_briefing")
	await _trial_overlay.briefing_dismissed


func show_trial_result(outcome: Dictionary) -> void:
	if _trial_result_shown:
		return
	_trial_result_shown = true
	if GameManager.p1_data and GameManager.p2_data:
		update_all_visuals(GameManager.p1_data, GameManager.p2_data, GameManager.state.momentum)
	if _trial_overlay == null:
		setup_trial_ui()
	_trial_overlay.call("show_result", outcome)


func _show_game_over(winner_id: int) -> void:
	if TrialManager.is_trial_active:
		if _trial_result_shown:
			return
		var outcome: Dictionary = TrialManager.evaluate_trial_outcome(true, winner_id)
		show_trial_result(outcome)
		return

	if not game_over_screen or game_over_screen.visible:
		return

	if _effects_ctrl:
		_effects_ctrl.call("hide_clash_outcome_banner")
	if AudioManager != null and AudioManager.has_method("set_danger_mode"):
		AudioManager.set_danger_mode(false)
	if GlobalCinematics:
		GlobalCinematics.reset_visuals()

	if GameManager.p1_data and GameManager.p2_data:
		update_all_visuals(GameManager.p1_data, GameManager.p2_data, GameManager.state.momentum)

	var winner_data: CharacterData = GameManager.p1_data if winner_id == 1 else GameManager.p2_data
	var final_log_text: String = ""
	if combat_log and combat_log.has_method("get_log_text"):
		final_log_text = str(combat_log.call("get_log_text"))

	game_over_screen.call("setup", winner_data, final_log_text)
	game_over_screen.visible = true

	if not multiplayer.has_multiplayer_peer() or multiplayer.get_peers().is_empty():
		get_tree().paused = true

#endregion

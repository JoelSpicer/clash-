extends CanvasLayer

const BattleEffectsControllerScript = preload("res://Scripts/Battle/BattleEffectsController.gd")
const BattleTooltipControllerScript = preload("res://Scripts/Battle/BattleTooltipController.gd")
const BattleInspectPanelScript = preload("res://Scripts/Battle/BattleInspectPanel.gd")
const BattleHandControllerScript = preload("res://Scripts/Battle/BattleHandController.gd")
const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")
const CombatRulesScript = preload("res://Scripts/Battle/CombatRules.gd")
const TrialOverlayScript = preload("res://Scripts/Battle/TrialOverlay.gd")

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

var game_over_screen: Control = null
var go_layer: CanvasLayer = null
var momentum_slots: Array[Panel] = []
var _momentum_tweens: Dictionary = {}
var _momentum_preview_slot: int = 0
var _log_tween: Tween = null

var _prev_p1_stats: Dictionary = { "hp": 0, "sp": 0 }
var _prev_p2_stats: Dictionary = { "hp": 0, "sp": 0 }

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
var _wall_pulse_tween: Tween = null
var _trial_overlay: Control = null
var _trial_result_shown: bool = false
var _trial_briefing_shown: bool = false
var _boss_phase2_triggered: bool = false
var _constraint_panel: PanelContainer = null
var _constraint_label: Label = null
var _spectator_bar: PanelContainer = null
var _spectator_speed_btn: Button = null
var _breadcrumb_panel: PanelContainer = null
var _breadcrumb_label: RichTextLabel = null
var _breadcrumb_explain_panel: PanelContainer = null
var _breadcrumb_explain_label: RichTextLabel = null
var _recent_clashes: Array[String] = []
var _recent_clash_entries: Array[Dictionary] = []
var _clash_counter: int = 0
var _p1_hit_streak: int = 0
var _p2_hit_streak: int = 0
var _online_timer_panel: PanelContainer = null
var _online_timer_bar: ProgressBar = null
var _online_timer_lbl: Label = null
var _bo3_pill: Label = null
var _hazard_badge_panel: PanelContainer = null
var _hazard_badge_lbl: Label = null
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
	_hand_ctrl.card_exited.connect(_on_hand_card_exited)

	_stage_ctrl = BattleStageControllerScript.new() as Node2D
	_stage_ctrl.name = "BattleStageController"
	add_child(_stage_ctrl)
	if background != null:
		move_child(_stage_ctrl, background.get_index() + 1)
	_stage_ctrl.call("setup", self)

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


func set_spectator_mode(active: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bottom_bar: Control = get_node_or_null("MainLayout/BottomBar") as Control
	if active:
		lock_ui()
		if bottom_bar != null:
			bottom_bar.visible = false
		if _spectator_bar == null:
			_spectator_bar = PanelContainer.new()
			_spectator_bar.name = "SpectatorBar"
			_spectator_bar.anchor_left = 0.5
			_spectator_bar.anchor_right = 0.5
			_spectator_bar.anchor_top = 1.0
			_spectator_bar.anchor_bottom = 1.0
			_spectator_bar.offset_left = -310.0
			_spectator_bar.offset_right = 310.0
			_spectator_bar.offset_top = -62.0
			_spectator_bar.offset_bottom = -14.0
			var st: StyleBoxFlat = UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 14, 6)
			_spectator_bar.add_theme_stylebox_override("panel", st)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 14)
			_spectator_bar.add_child(hb)

			var lbl: Label = Label.new()
			lbl.text = "👁 SPECTATING: CPU vs CPU"
			lbl.add_theme_font_size_override("font_size", 14)
			lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
			hb.add_child(lbl)

			_spectator_speed_btn = Button.new()
			_spectator_speed_btn.custom_minimum_size = Vector2(130, 30)
			_spectator_speed_btn.text = "SPEED: %.1f×" % SettingsManager.get_combat_speed()
			_spectator_speed_btn.pressed.connect(func() -> void:
				var cur: float = SettingsManager.get_combat_speed()
				var nxt: float = SettingsManager.get_next_combat_speed(cur)
				SettingsManager.update_combat_speed(nxt)
				AudioManager.play_sfx("ui_click")
				if _spectator_speed_btn:
					_spectator_speed_btn.text = "SPEED: %.1f×" % nxt
			)
			hb.add_child(_spectator_speed_btn)

			var takeover_btn: Button = Button.new()
			takeover_btn.custom_minimum_size = Vector2(128, 30)
			takeover_btn.text = "TAKE OVER P1"
			takeover_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm")
				GameManager.p1_is_cpu = false
				set_spectator_mode(false)
				p1_mode_toggled.emit(true)
			)
			hb.add_child(takeover_btn)

			add_child(_spectator_bar)
		else:
			if _spectator_speed_btn:
				_spectator_speed_btn.text = "SPEED: %.1f×" % SettingsManager.get_combat_speed()
		_spectator_bar.visible = true
	else:
		if _spectator_bar != null:
			_spectator_bar.visible = false
		if bottom_bar != null:
			bottom_bar.visible = true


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
		_constraint_panel.offset_left = -360.0
		_constraint_panel.offset_right = 360.0
		_constraint_panel.offset_top = -238.0
		_constraint_panel.offset_bottom = -208.0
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
		_tooltip_ctrl.call("show_card_preview", card, effective_cost, diff_bbcode)


func _on_hand_card_exited() -> void:
	if _tooltip_ctrl:
		_tooltip_ctrl.call("hide_all")
	if p1_hud and p1_hud.has_method("clear_cost_preview"):
		p1_hud.call("clear_cost_preview")
	if p2_hud and p2_hud.has_method("clear_cost_preview"):
		p2_hud.call("clear_cost_preview")
	_clear_momentum_preview()


func _build_and_apply_hover_preview(card: ActionData, effective_cost: int, ctx: Dictionary) -> String:
	if card == null:
		return ""
	var pid: int = int(ctx.get("player_id", active_input_player))
	var actor: CharacterData = GameManager.p1_data if pid == 1 else GameManager.p2_data
	if actor == null:
		return ""

	var is_special: bool = bool(ctx.get("is_special", false))
	var rage_on: bool = bool(ctx.get("rage", false))
	var tech_idx: int = int(ctx.get("tech_idx", 0))
	var opp_val: int = int(ctx.get("opportunity", 0))
	var feint_on: bool = bool(ctx.get("feint_mode", false))

	var sim_card: ActionData = card
	if not is_special and tech_idx > 0:
		sim_card = CombatRulesScript.apply_technique(card, tech_idx)

	var hits: int = 1
	if not is_special and not feint_on:
		hits = maxi(1, GameManager.get_effective_repeat_count(actor, sim_card, opp_val, false, rage_on))

	var total_cost: int = effective_cost
	if not is_special and not feint_on and hits > 1:
		var single_cost: int = maxi(0, sim_card.cost)
		var first_cost: int = maxi(0, single_cost - opp_val)
		total_cost = first_cost + single_cost * (hits - 1)

	# Compute projected SP / HP spend + self-recovery
	var sp_spend: int = 0
	var hp_spend: int = 0
	var used_rage: bool = false
	if rage_on and actor.can_pay_with_hp and total_cost > 0:
		hp_spend = total_cost
		used_rage = true
	elif actor.current_sp >= total_cost:
		sp_spend = total_cost
	elif actor.can_pay_with_hp and (actor.current_sp + actor.current_hp) > total_cost:
		sp_spend = actor.current_sp
		hp_spend = total_cost - sp_spend
		used_rage = true

	var sp_gain: int = 0
	var hp_gain: int = 0
	if not is_special or card.is_struggle:
		var rec_per_hit: int = sim_card.recover_value + (1 if (sim_card.type == ActionData.Type.DEFENCE and sim_card.damage == 0) else 0)
		sp_gain = rec_per_hit * hits
		hp_gain = sim_card.heal_value * hits

	var sp_after: int = clampi(actor.current_sp - sp_spend + sp_gain, 0, actor.max_sp)
	var hp_after: int = clampi(actor.current_hp - hp_spend + hp_gain, 0, actor.max_hp)
	var sp_delta: int = sp_after - actor.current_sp
	var hp_delta: int = hp_after - actor.current_hp

	var active_hud: Control = p1_hud if pid == 1 else p2_hud
	if active_hud and active_hud.has_method("show_cost_preview"):
		active_hud.call("show_cost_preview", sp_after, hp_after, sp_delta, hp_delta, used_rage)

	# Projected Momentum & Wall Crush risk
	var cur_mom: int = GameManager.state.momentum
	var mom_gain: int = (sim_card.momentum_gain * hits) + (opp_val if not is_special else 0)
	var fb_total: int = sim_card.fall_back_value * hits
	var own_wall: int = GameManager.TOTAL_MOMENTUM_SLOTS if pid == 1 else 1
	var wall_crush_risk: bool = (cur_mom > 0 and fb_total > 0 and ((pid == 1 and cur_mom >= own_wall) or (pid == 2 and cur_mom <= own_wall)))
	var proj_mom: int = cur_mom
	var mom_str: String = ""

	if cur_mom == 0:
		if sim_card.type == ActionData.Type.OFFENCE and sim_card.is_opener:
			proj_mom = GameManager.MOMENTUM_P1_MAX if pid == 1 else GameManager.MOMENTUM_P2_START
			mom_str = "[color=#7fd8ff]Win Clash → Slot %d[/color]" % proj_mom
			_show_momentum_preview(proj_mom, false)
		else:
			_clear_momentum_preview()
	else:
		var net_delta: int = (-mom_gain + (0 if wall_crush_risk else fb_total)) if pid == 1 else (mom_gain - (0 if wall_crush_risk else fb_total))
		proj_mom = GameManager.clamp_momentum(cur_mom + net_delta)
		if wall_crush_risk:
			mom_str = "[color=#ff4d4d][b]⚠ WALL CRUSH (-%d SP/HP)[/b][/color]" % fb_total
			_show_momentum_preview(own_wall, true)
		elif proj_mom != cur_mom:
			mom_str = "[color=#ffd966]Mom %d → %d[/color]" % [cur_mom, proj_mom]
			_show_momentum_preview(proj_mom, false)
		else:
			_clear_momentum_preview()

	# Projected Damage & Active Buffs
	var parts: Array[String] = []
	var sp_color: String = "#73ff8c" if sp_delta > 0 else ("#7fd8ff" if sp_delta < 0 else "#cccccc")
	var sp_sign: String = "+" if sp_delta > 0 else ""
	parts.append("[color=%s]SP %d→%d (%s%d)[/color]" % [sp_color, actor.current_sp, sp_after, sp_sign, sp_delta])

	if hp_delta != 0:
		var hp_color: String = "#73ff8c" if hp_delta > 0 else "#ff6666"
		var hp_sign: String = "+" if hp_delta > 0 else ""
		parts.append("[color=%s]HP %d→%d (%s%d)[/color]" % [hp_color, actor.current_hp, hp_after, hp_sign, hp_delta])

	if sim_card.damage > 0:
		var dmg_mod: int = 0
		for mod: BaseModifierData in CombatRulesScript.get_all_modifiers_for(pid):
			dmg_mod += mod.damage_modifier
		var bide_bonus: int = actor.patient_bide_stacks if actor.patient_bide_stacks > 0 else (1 if actor.patient_buff_active else 0)
		if sim_card.type != ActionData.Type.OFFENCE:
			bide_bonus = 0
		var per_hit_dmg: int = maxi(0, sim_card.damage + dmg_mod + bide_bonus)
		var total_dmg: int = per_hit_dmg * hits
		var dmg_tag: String = "[color=#ff9966]DMG %d[/color]" % total_dmg
		if hits > 1:
			dmg_tag += " [color=#ffd966](×%d)[/color]" % hits
		if bide_bonus > 0:
			dmg_tag += " [color=#4dffff][BIDE +%d][/color]" % bide_bonus
		elif dmg_mod > 0:
			dmg_tag += " [color=#ffd966][+%d MOD][/color]" % dmg_mod
		parts.append(dmg_tag)

	if mom_str != "":
		parts.append(mom_str)

	var badges: Array[String] = []
	var opp_char: CharacterData = GameManager.p2_data if pid == 1 else GameManager.p1_data
	var my_opening: int = GameManager.state.p1_opening_stat if pid == 1 else GameManager.state.p2_opening_stat
	if sim_card.damage > 0 and opp_char != null and opp_char.current_hp > 0:
		var dmg_mod_check: int = 0
		for mod_c: BaseModifierData in CombatRulesScript.get_all_modifiers_for(pid):
			dmg_mod_check += mod_c.damage_modifier
		var bide_c: int = actor.patient_bide_stacks if actor.patient_bide_stacks > 0 else (1 if actor.patient_buff_active else 0)
		if sim_card.type != ActionData.Type.OFFENCE:
			bide_c = 0
		var est_total: int = maxi(0, sim_card.damage + dmg_mod_check + bide_c) * hits
		if est_total >= opp_char.current_hp:
			badges.append("[color=#ff4444][b]☠ LETHAL[/b][/color]")
	if sim_card.guard_break:
		badges.append("[color=#ffaa33]⚔ GUARD BREAK[/color]")
	if sim_card.counter_value > 0 and my_opening > 0:
		badges.append("[color=#66ffcc]⚡ COUNTER READY[/color]")
	if sim_card.is_parry:
		badges.append("[color=#66ccff]🛡 PARRY[/color]")
	if sim_card.type == ActionData.Type.OFFENCE and opp_char != null and opp_char.current_sp == 0:
		badges.append("[color=#ffd966]OPP 0 SP[/color]")
	if opp_val > 0 and not is_special:
		badges.append("[color=#ffe066]OPPORTUNITY -%d SP / +%d MOM[/color]" % [opp_val, opp_val])
	if tech_idx == 1:
		badges.append("[color=#7fd8ff]TECH: +OPENER[/color]")
	elif tech_idx == 2:
		badges.append("[color=#7fd8ff]TECH: +TIRING 1[/color]")
	elif tech_idx == 3:
		badges.append("[color=#7fd8ff]TECH: +MOM 1[/color]")
	if used_rage:
		badges.append("[color=#ff5555]RAGE ACTIVE[/color]")

	var header: String = "[b][color=#ffffff]PREVIEW:[/color][/b] " + "  ·  ".join(parts)
	if not badges.is_empty():
		header += "\n" + "  ·  ".join(badges)
	return header


func _build_hotkey_legend() -> void:
	if DisplayServer.get_name() == "headless" or get_node_or_null("HotkeyLegend") != null:
		return
	var lbl: Label = Label.new()
	lbl.name = "HotkeyLegend"
	lbl.text = "[1-9] Play   ·   [Tab] Off/Def   ·   [I] Inspect   ·   [L] Log"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.anchor_left = 0.0
	lbl.anchor_right = 0.0
	lbl.anchor_top = 1.0
	lbl.anchor_bottom = 1.0
	lbl.offset_left = 14.0
	lbl.offset_top = -24.0
	lbl.offset_right = 520.0
	lbl.offset_bottom = -4.0
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.72, 0.72, 0.72, 0.78))
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 2)
	add_child(lbl)


func _show_momentum_preview(target_slot: int, is_warning: bool) -> void:
	_clear_momentum_preview()
	var idx: int = target_slot - 1
	if idx < 0 or idx >= momentum_slots.size():
		return
	_momentum_preview_slot = target_slot
	var slot: Panel = momentum_slots[idx]
	var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	var col: Color = Color(1.0, 0.25, 0.25) if is_warning else Color(1.0, 0.88, 0.25)
	style.border_width_top = 3
	style.border_width_bottom = 3
	if target_slot != 1:
		style.border_width_left = 3
	if target_slot != GameManager.TOTAL_MOMENTUM_SLOTS:
		style.border_width_right = 3
	style.border_color = col
	slot.queue_redraw()


func _clear_momentum_preview() -> void:
	if _momentum_preview_slot <= 0:
		return
	var idx: int = _momentum_preview_slot - 1
	_momentum_preview_slot = 0
	if idx < 0 or idx >= momentum_slots.size():
		return
	var slot: Panel = momentum_slots[idx]
	var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	style.border_width_top = 0
	style.border_width_bottom = 0
	style.border_width_left = 4 if (idx + 1) == 1 else 0
	style.border_width_right = 4 if (idx + 1) == GameManager.TOTAL_MOMENTUM_SLOTS else 0
	if (idx + 1) == 1:
		style.border_color = Color.CYAN
	elif (idx + 1) == GameManager.TOTAL_MOMENTUM_SLOTS:
		style.border_color = Color.RED
	slot.queue_redraw()


func _check_opener_scout(player_id: int) -> void:
	if GameManager.state.momentum != 0 or not GameManager.has_reveal_enemy_opener(player_id):
		return
	var enemy_id: int = 2 if player_id == 1 else 1
	var enemy_queue: ActionData = GameManager.state.p2_action_queue if enemy_id == 2 else GameManager.state.p1_action_queue
	var enemy_data: CharacterData = GameManager.p2_data if enemy_id == 2 else GameManager.p1_data
	if enemy_queue != null:
		_effects_ctrl.call("show_bark", enemy_id, "Scouted: " + enemy_queue.display_name + "!")
	elif enemy_data != null:
		var likely_opener: ActionData = null
		for card: ActionData in enemy_data.deck:
			if card.type == ActionData.Type.OFFENCE and card.is_opener and card.cost <= enemy_data.current_sp:
				if likely_opener == null or card.damage > likely_opener.damage:
					likely_opener = card
		if likely_opener != null:
			_effects_ctrl.call("show_bark", enemy_id, "Likely Opener: " + likely_opener.display_name)

#endregion

#region HUD & Momentum Track

func initialize_hud(p1_data: CharacterData, p2_data: CharacterData) -> void:
	_boss_phase2_triggered = false
	_recent_clashes.clear()
	_recent_clash_entries.clear()
	_clash_counter = 0
	_p1_hit_streak = 0
	_p2_hit_streak = 0
	if _breadcrumb_panel == null:
		_build_breadcrumb_pill()
	if _breadcrumb_panel != null:
		_breadcrumb_panel.visible = false
	if _online_timer_panel == null:
		_build_online_hud_strip()
	update_turn_timer(0.0, 20.0, false)
	if _bo3_pill != null:
		var is_online: bool = multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0
		_bo3_pill.visible = is_online and NetworkManager.bo3_enabled
		if _bo3_pill.visible:
			_bo3_pill.text = "BO3 SET  ·  P1 %d – %d P2" % [
				int(NetworkManager.bo3_scores.get(1, 0)), int(NetworkManager.bo3_scores.get(2, 0))
			]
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


func _build_breadcrumb_pill() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_breadcrumb_panel = PanelContainer.new()
	_breadcrumb_panel.name = "ClashBreadcrumbPill"
	_breadcrumb_panel.anchor_left = 0.5
	_breadcrumb_panel.anchor_right = 0.5
	_breadcrumb_panel.anchor_top = 0.0
	_breadcrumb_panel.anchor_bottom = 0.0
	_breadcrumb_panel.offset_left = -205.0
	_breadcrumb_panel.offset_right = 205.0
	_breadcrumb_panel.offset_top = 86.0
	_breadcrumb_panel.offset_bottom = 110.0
	_breadcrumb_panel.clip_contents = true
	_breadcrumb_panel.z_index = 0
	_breadcrumb_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_breadcrumb_panel.visible = false

	var st: StyleBoxFlat = UITheme.make_pill_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 10, 8, 2)
	_breadcrumb_panel.add_theme_stylebox_override("panel", st)
	add_child(_breadcrumb_panel)
	if inspect_popup != null:
		inspect_popup.z_index = 80
	if env_popup != null:
		env_popup.z_index = 80

	_breadcrumb_label = RichTextLabel.new()
	_breadcrumb_label.bbcode_enabled = true
	_breadcrumb_label.fit_content = true
	_breadcrumb_label.scroll_active = false
	_breadcrumb_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_breadcrumb_label.meta_underlined = false
	_breadcrumb_label.add_theme_font_size_override("normal_font_size", 10)
	_breadcrumb_label.meta_clicked.connect(_on_breadcrumb_meta_clicked)
	_breadcrumb_panel.add_child(_breadcrumb_label)

	_breadcrumb_explain_panel = PanelContainer.new()
	_breadcrumb_explain_panel.name = "ClashRuleExplainPanel"
	_breadcrumb_explain_panel.anchor_left = 0.5
	_breadcrumb_explain_panel.anchor_right = 0.5
	_breadcrumb_explain_panel.anchor_top = 0.0
	_breadcrumb_explain_panel.anchor_bottom = 0.0
	_breadcrumb_explain_panel.offset_left = -310.0
	_breadcrumb_explain_panel.offset_right = 310.0
	_breadcrumb_explain_panel.offset_top = 116.0
	_breadcrumb_explain_panel.offset_bottom = 172.0
	_breadcrumb_explain_panel.visible = false
	_breadcrumb_explain_panel.z_index = 65
	var est: StyleBoxFlat = UITheme.make_panel_style(UITheme.ACCENT_CYAN, UITheme.BG_PANEL, 12, 6)
	_breadcrumb_explain_panel.add_theme_stylebox_override("panel", est)
	add_child(_breadcrumb_explain_panel)

	_breadcrumb_explain_label = RichTextLabel.new()
	_breadcrumb_explain_label.bbcode_enabled = true
	_breadcrumb_explain_label.fit_content = true
	_breadcrumb_explain_label.scroll_active = false
	_breadcrumb_explain_label.add_theme_font_size_override("normal_font_size", 12)
	_breadcrumb_explain_panel.add_child(_breadcrumb_explain_label)
	_breadcrumb_explain_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_breadcrumb_explain_panel.visible = false
	)


func _on_breadcrumb_meta_clicked(meta: Variant) -> void:
	var idx: int = int(str(meta))
	if idx < 0 or idx >= _recent_clash_entries.size() or _breadcrumb_explain_panel == null:
		return
	var entry: Dictionary = _recent_clash_entries[idx]
	_breadcrumb_explain_label.text = MatchTelemetry.explain_clash_rule(entry) + "  [color=#777777](click to dismiss)[/color]"
	_breadcrumb_explain_panel.visible = true


func _on_breadcrumb_clash_resolved(winner_id: int, p1_card: ActionData, p2_card: ActionData, results: Dictionary) -> void:
	if _breadcrumb_panel == null or _breadcrumb_label == null:
		return
	if _breadcrumb_explain_panel != null:
		_breadcrumb_explain_panel.visible = false
	_clash_counter += 1
	var p1_name: String = p1_card.display_name if p1_card != null else "?"
	var p2_name: String = p2_card.display_name if p2_card != null else "?"
	var c1: String = "#7fd8ff" if winner_id == 1 else "#99aabb"
	var c2: String = "#ff8888" if winner_id == 2 else "#bb9999"
	var entry: Dictionary = {
		"clash": _clash_counter,
		"p1_card": p1_name,
		"p2_card": p2_name,
		"p1_dmg_taken": int(results.get("p1_dmg", 0)),
		"p2_dmg_taken": int(results.get("p2_dmg", 0)),
		"momentum": GameManager.state.momentum,
		"events": results.get("events", []) if results.has("events") else [],
	}
	_recent_clash_entries.append(entry)
	while _recent_clash_entries.size() > 3:
		_recent_clash_entries.pop_front()

	_recent_clashes.clear()
	for i: int in range(_recent_clash_entries.size()):
		var e: Dictionary = _recent_clash_entries[i]
		var n1: String = str(e["p1_card"])
		var n2: String = str(e["p2_card"])
		if n1.length() > 9:
			n1 = n1.substr(0, 8) + "…"
		if n2.length() > 9:
			n2 = n2.substr(0, 8) + "…"
		var chip: String = "[url=%d][color=#777777]#%d[/color] [color=%s]%s[/color]/[color=%s]%s[/color][/url]" % [
			i, int(e["clash"]), c1, n1, c2, n2
		]
		_recent_clashes.append(chip)
	_breadcrumb_label.text = "[center]" + " [color=#555555]›[/color] ".join(_recent_clashes) + "[/center]"
	var popup_open: bool = (inspect_popup != null and inspect_popup.visible) or (env_popup != null and env_popup.visible)
	_breadcrumb_panel.visible = not popup_open


func _build_online_hud_strip() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_online_timer_panel = PanelContainer.new()
	_online_timer_panel.name = "OnlineTurnTimerPanel"
	_online_timer_panel.anchor_left = 0.5
	_online_timer_panel.anchor_right = 0.5
	_online_timer_panel.anchor_top = 0.0
	_online_timer_panel.anchor_bottom = 0.0
	_online_timer_panel.offset_left = -150.0
	_online_timer_panel.offset_right = 150.0
	_online_timer_panel.offset_top = 116.0
	_online_timer_panel.offset_bottom = 140.0
	_online_timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_timer_panel.visible = false

	var st: StyleBoxFlat = UITheme.make_pill_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 6, 8, 2)
	_online_timer_panel.add_theme_stylebox_override("panel", st)
	add_child(_online_timer_panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_online_timer_panel.add_child(hb)

	_online_timer_lbl = Label.new()
	_online_timer_lbl.text = "20s"
	_online_timer_lbl.custom_minimum_size = Vector2(36, 0)
	_online_timer_lbl.add_theme_font_size_override("font_size", 12)
	hb.add_child(_online_timer_lbl)

	_online_timer_bar = ProgressBar.new()
	_online_timer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_timer_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_online_timer_bar.custom_minimum_size = Vector2(0, 10)
	_online_timer_bar.show_percentage = false
	_online_timer_bar.max_value = 20.0
	_online_timer_bar.value = 20.0
	hb.add_child(_online_timer_bar)

	_bo3_pill = Label.new()
	_bo3_pill.name = "OnlineBo3Pill"
	_bo3_pill.anchor_left = 0.5
	_bo3_pill.anchor_right = 0.5
	_bo3_pill.anchor_top = 0.0
	_bo3_pill.anchor_bottom = 0.0
	_bo3_pill.offset_left = -140.0
	_bo3_pill.offset_right = 140.0
	_bo3_pill.offset_top = 2.0
	_bo3_pill.offset_bottom = 22.0
	_bo3_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bo3_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bo3_pill.add_theme_font_size_override("font_size", 11)
	_bo3_pill.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_bo3_pill.visible = false
	add_child(_bo3_pill)


func update_turn_timer(remaining: float, max_time: float, show_bar: bool) -> void:
	if _online_timer_panel == null:
		return
	_online_timer_panel.visible = show_bar
	if not show_bar:
		return
	_online_timer_bar.max_value = maxf(1.0, max_time)
	_online_timer_bar.value = clampf(remaining, 0.0, max_time)
	_online_timer_lbl.text = "%ds" % ceili(maxf(0.0, remaining))
	var col: Color = Color(0.45, 0.92, 1.0)
	if remaining <= 4.0:
		col = Color(1.0, 0.35, 0.35)
	elif remaining <= 8.0:
		col = Color(1.0, 0.80, 0.30)
	_online_timer_bar.modulate = col
	_online_timer_lbl.add_theme_color_override("font_color", col)


func _build_hazard_badge() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var haz: Dictionary = GameManager.get_active_arena_hazard()
	if haz.is_empty():
		return
	if _hazard_badge_panel == null:
		_hazard_badge_panel = PanelContainer.new()
		_hazard_badge_panel.name = "ArenaHazardBadge"
		_hazard_badge_panel.anchor_left = 0.5
		_hazard_badge_panel.anchor_right = 0.5
		_hazard_badge_panel.anchor_top = 0.0
		_hazard_badge_panel.anchor_bottom = 0.0
		_hazard_badge_panel.offset_left = -220.0
		_hazard_badge_panel.offset_right = 220.0
		_hazard_badge_panel.offset_top = 56.0
		_hazard_badge_panel.offset_bottom = 78.0
		_hazard_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hazard_badge_panel.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.FOIL_GOLD, UITheme.BG_PANEL, 8, 10, 2))
		add_child(_hazard_badge_panel)

		_hazard_badge_lbl = Label.new()
		_hazard_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hazard_badge_lbl.add_theme_font_size_override("font_size", 11)
		_hazard_badge_lbl.add_theme_color_override("font_color", UITheme.FOIL_GOLD)
		_hazard_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hazard_badge_panel.add_child(_hazard_badge_lbl)
	_hazard_badge_lbl.text = "⚡ %s: %s" % [str(haz.get("name", "")), str(haz.get("desc", ""))]
	_hazard_badge_panel.visible = true


func update_all_visuals(p1: CharacterData, p2: CharacterData, momentum: int) -> void:
	p1_hud.call("update_stats", p1, GameManager.state.p1_opportunity_stat, GameManager.state.p1_opening_stat, p1.patient_buff_active)
	p2_hud.call("update_stats", p2, GameManager.state.p2_opportunity_stat, GameManager.state.p2_opening_stat, p2.patient_buff_active)
	update_momentum(momentum)
	if _effects_ctrl != null and p1 != null and p2 != null:
		_effects_ctrl.call("update_clutch_state", p1.current_hp, p2.current_hp)


func update_momentum(val: int) -> void:
	_clear_momentum_preview()
	if _stage_ctrl:
		_stage_ctrl.call("update_momentum_positions", val, true)
	if momentum_slots.is_empty():
		_build_momentum_track()

	var text: String = "NEUTRAL: " + GameManager.current_environment_name.to_upper()
	if val > 0 and val <= GameManager.MOMENTUM_P1_MAX:
		text = "P1 ADVANTAGE"
	elif val > GameManager.MOMENTUM_P1_MAX:
		text = "P2 ADVANTAGE"
	if status_label:
		status_label.text = text

	if _wall_pulse_tween != null and _wall_pulse_tween.is_valid():
		_wall_pulse_tween.kill()
		_wall_pulse_tween = null

	for i: int in range(momentum_slots.size()):
		var slot: Panel = momentum_slots[i]
		var style: StyleBoxFlat = slot.get_theme_stylebox("panel") as StyleBoxFlat
		if style == null:
			continue
		var slot_num: int = i + 1

		var prev_tw: Tween = _momentum_tweens.get(i) as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()

		slot.modulate = Color.WHITE
		if val == 0:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.22) if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.22)
			style.shadow_size = 0
			slot.scale = Vector2.ONE
		elif slot_num == val:
			var active_col: Color = UITheme.ACCENT_CYAN if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.OFFENCE_COL
			style.bg_color = active_col
			style.bg_color.a = 1.0
			style.shadow_color = Color(active_col.r, active_col.g, active_col.b, 0.55)
			style.shadow_size = 6
			slot.pivot_offset = slot.size / 2.0
			slot.scale = Vector2(1.35, 1.35)
			var tween: Tween = create_tween()
			tween.tween_property(slot, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_momentum_tweens[i] = tween
		else:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.30) if slot_num <= GameManager.MOMENTUM_P1_MAX else UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.30)
			style.shadow_size = 0
			slot.scale = Vector2.ONE

		slot.queue_redraw()

	# Wall Danger / Super Unlock pulse when 1 step from (or at) either Wall
	if DisplayServer.get_name() != "headless" and val > 0 and momentum_slots.size() >= 2:
		var wall_slot: Panel = null
		if val <= 2:
			wall_slot = momentum_slots[0]
		elif val >= GameManager.TOTAL_MOMENTUM_SLOTS - 1:
			wall_slot = momentum_slots[momentum_slots.size() - 1]
		if wall_slot != null:
			wall_slot.pivot_offset = wall_slot.size / 2.0
			_wall_pulse_tween = create_tween().set_loops()
			_wall_pulse_tween.tween_property(wall_slot, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.38).set_trans(Tween.TRANS_SINE)
			_wall_pulse_tween.tween_property(wall_slot, "modulate", Color(0.72, 0.72, 0.72, 1.0), 0.38).set_trans(Tween.TRANS_SINE)


func _build_momentum_track() -> void:
	for child: Node in slot_grid.get_children():
		child.queue_free()
	momentum_slots.clear()
	_momentum_tweens.clear()

	var slot_w: float = 24.0 if GameManager.TOTAL_MOMENTUM_SLOTS >= 12 else 30.0
	for i: int in range(1, GameManager.TOTAL_MOMENTUM_SLOTS + 1):
		var slot: Panel = Panel.new()
		slot.custom_minimum_size = Vector2(slot_w, 15)

		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(2)

		if i <= GameManager.MOMENTUM_P1_MAX:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.DEFENCE_COL, 0.30)
			if i == 1:
				style.border_width_left = 4
				style.border_color = UITheme.ACCENT_CYAN
		else:
			style.bg_color = UITheme.BG_ALT.lerp(UITheme.OFFENCE_COL, 0.30)
			if i == GameManager.TOTAL_MOMENTUM_SLOTS:
				style.border_width_right = 4
				style.border_color = UITheme.OFFENCE_COL

		slot.add_theme_stylebox_override("panel", style)
		if SettingsManager != null and SettingsManager.is_colorblind_markers():
			var mk: Label = Label.new()
			mk.set_anchors_preset(Control.PRESET_FULL_RECT)
			mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mk.add_theme_font_size_override("font_size", 9)
			mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if i == 1:
				mk.text = "◄"
			elif i == GameManager.TOTAL_MOMENTUM_SLOTS:
				mk.text = "►"
			else:
				mk.text = "▲" if i <= GameManager.MOMENTUM_P1_MAX else "●"
			slot.add_child(mk)
		slot_grid.add_child(slot)
		momentum_slots.append(slot)

		if i == floori(float(GameManager.TOTAL_MOMENTUM_SLOTS) / 2.0):
			var div: VSeparator = VSeparator.new()
			slot_grid.add_child(div)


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
	if combat_log:
		combat_log.call("add_log", text)


func _on_clash_resolved_log(winner_id: int, p1_card: ActionData, p2_card: ActionData, _results: Dictionary) -> void:
	_callout_stagger_p1 = 0
	_callout_stagger_p2 = 0
	_hit_combo_p1 = 0
	_hit_combo_p2 = 0
	if combat_log:
		combat_log.call("add_clash_log", winner_id, p1_card, p2_card)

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
	if not toggled_on and combat_log and combat_log.has_method("hide_tooltip"):
		combat_log.call("hide_tooltip")
	if _log_tween != null and _log_tween.is_valid():
		_log_tween.kill()
	var target_x: float = 12.0 if toggled_on else -400.0
	_log_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_log_tween.tween_property(combat_log, "position:x", target_x, 0.4)


func _on_wall_crush_ui(target_id: int, _dmg: int) -> void:
	if _effects_ctrl:
		_effects_ctrl.call("play_wall_crush_shake", target_id)


func _log_stat_changes() -> void:
	if not combat_log or not GameManager.p1_data or not GameManager.p2_data:
		return

	var p1_cur: Dictionary = { "hp": GameManager.p1_data.current_hp, "sp": GameManager.p1_data.current_sp }
	var p2_cur: Dictionary = { "hp": GameManager.p2_data.current_hp, "sp": GameManager.p2_data.current_sp }

	var p1_diff: Dictionary = { "hp": p1_cur["hp"] - _prev_p1_stats["hp"], "sp": p1_cur["sp"] - _prev_p1_stats["sp"] }
	var p2_diff: Dictionary = { "hp": p2_cur["hp"] - _prev_p2_stats["hp"], "sp": p2_cur["sp"] - _prev_p2_stats["sp"] }

	combat_log.call("add_round_summary", p1_diff, p2_diff, GameManager.state.momentum)
	_snapshot_stats()


func _snapshot_stats() -> void:
	if GameManager.p1_data:
		_prev_p1_stats = { "hp": GameManager.p1_data.current_hp, "sp": GameManager.p1_data.current_sp }
	if GameManager.p2_data:
		_prev_p2_stats = { "hp": GameManager.p2_data.current_hp, "sp": GameManager.p2_data.current_sp }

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
	p2_toggle.toggled.connect(func(on: bool) -> void: p2_mode_toggled.emit(on))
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

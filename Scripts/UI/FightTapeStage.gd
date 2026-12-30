class_name FightTapeStage
extends Control

const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")
const BattleStageControllerScript = preload("res://Scripts/Battle/BattleStageController.gd")

const VIEWPORT_SIZE: Vector2i = Vector2i(880, 210)
const FLOOR_Y: float = 192.0
const ACTOR_SCALE: float = 0.66
const TORSO_OFFSET_Y: float = -78.0

var _vp_container: SubViewportContainer = null
var _viewport: SubViewport = null
var _bg_rect: TextureRect = null
var _stage_root: Node2D = null
var _vfx_root: Node2D = null
var _p1_actor: FighterActor = null
var _p2_actor: FighterActor = null
var _p1_char: CharacterData = null
var _p2_char: CharacterData = null
var _total_mom: int = 8

var _left_badge: PanelContainer = null
var _left_badge_title: Label = null
var _left_badge_sub: Label = null
var _right_badge: PanelContainer = null
var _right_badge_title: Label = null
var _right_badge_sub: Label = null
var _callout_pill: PanelContainer = null
var _callout_lbl: Label = null
var _flash_rect: ColorRect = null

var _stage_tween: Tween = null
var _badge_tween: Tween = null
var _callout_tween: Tween = null


class _TapeBurstVFX extends Node2D:
	var sides: int = 6
	var burst_color: Color = Color(1.0, 0.85, 0.25, 1.0)
	var max_radius: float = 72.0
	var line_width: float = 4.5
	var progress: float = 0.0

	func _draw() -> void:
		var r: float = lerpf(10.0, max_radius, progress)
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		var col: Color = Color(burst_color.r, burst_color.g, burst_color.b, alpha)
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides + 1):
			var ang: float = (TAU * float(i) / float(sides)) - PI * 0.5 + progress * 0.45
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		draw_polyline(pts, col, maxf(1.0, line_width * (1.0 - progress * 0.5)), true)


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(0, 206)
	_build_stage()


func _exit_tree() -> void:
	stop_playback()


func _build_stage() -> void:
	var frame_bg: PanelContainer = PanelContainer.new()
	frame_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fst: StyleBoxFlat = UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_ALT, 0, 0)
	fst.set_border_width_all(2)
	frame_bg.add_theme_stylebox_override("panel", fst)
	add_child(frame_bg)

	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.offset_left = 2.0
	_vp_container.offset_top = 2.0
	_vp_container.offset_right = -2.0
	_vp_container.offset_bottom = -2.0
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = VIEWPORT_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.transparent_bg = false
	_vp_container.add_child(_viewport)

	_bg_rect = TextureRect.new()
	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = Vector2(VIEWPORT_SIZE)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.modulate = Color(0.58, 0.64, 0.78, 1.0)
	_viewport.add_child(_bg_rect)

	var scrim: ColorRect = ColorRect.new()
	scrim.position = Vector2.ZERO
	scrim.size = Vector2(VIEWPORT_SIZE)
	scrim.color = Color(0.03, 0.04, 0.09, 0.44)
	_viewport.add_child(scrim)

	# Arena floor & Wall indicators
	var floor_line: ColorRect = ColorRect.new()
	floor_line.position = Vector2(18.0, FLOOR_Y)
	floor_line.size = Vector2(float(VIEWPORT_SIZE.x) - 36.0, 2.0)
	floor_line.color = Color(UITheme.ACCENT_CYAN.r, UITheme.ACCENT_CYAN.g, UITheme.ACCENT_CYAN.b, 0.45)
	_viewport.add_child(floor_line)

	var wall_l: ColorRect = ColorRect.new()
	wall_l.position = Vector2(18.0, 26.0)
	wall_l.size = Vector2(3.0, FLOOR_Y - 26.0)
	wall_l.color = Color(UITheme.OFFENCE_COL.r, UITheme.OFFENCE_COL.g, UITheme.OFFENCE_COL.b, 0.42)
	_viewport.add_child(wall_l)

	var wall_r: ColorRect = ColorRect.new()
	wall_r.position = Vector2(float(VIEWPORT_SIZE.x) - 21.0, 26.0)
	wall_r.size = Vector2(3.0, FLOOR_Y - 26.0)
	wall_r.color = Color(UITheme.OFFENCE_COL.r, UITheme.OFFENCE_COL.g, UITheme.OFFENCE_COL.b, 0.42)
	_viewport.add_child(wall_r)

	_stage_root = Node2D.new()
	_viewport.add_child(_stage_root)

	_p1_actor = FighterActorScript.new()
	_p1_actor.name = "ReelP1Actor"
	_p1_actor.scale = Vector2(ACTOR_SCALE, ACTOR_SCALE)
	_stage_root.add_child(_p1_actor)

	_p2_actor = FighterActorScript.new()
	_p2_actor.name = "ReelP2Actor"
	_p2_actor.scale = Vector2(ACTOR_SCALE, ACTOR_SCALE)
	_stage_root.add_child(_p2_actor)

	_vfx_root = Node2D.new()
	_vfx_root.z_index = 20
	_stage_root.add_child(_vfx_root)

	# Flank Mini-Card Badges & Callout Pill overlay
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	var left_pair: Dictionary = _create_card_badge(true)
	_left_badge = left_pair["panel"] as PanelContainer
	_left_badge_title = left_pair["title"] as Label
	_left_badge_sub = left_pair["sub"] as Label
	add_child(_left_badge)

	var right_pair: Dictionary = _create_card_badge(false)
	_right_badge = right_pair["panel"] as PanelContainer
	_right_badge_title = right_pair["title"] as Label
	_right_badge_sub = right_pair["sub"] as Label
	add_child(_right_badge)

	_callout_pill = PanelContainer.new()
	_callout_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_pill.visible = false
	_callout_pill.anchor_left = 0.5
	_callout_pill.anchor_right = 0.5
	_callout_pill.anchor_top = 0.0
	_callout_pill.anchor_bottom = 0.0
	_callout_pill.offset_left = -150.0
	_callout_pill.offset_right = 150.0
	_callout_pill.offset_top = 12.0
	_callout_pill.offset_bottom = 44.0
	_callout_pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(UITheme.FOIL_GOLD, UITheme.BG_PANEL, 8, 12, 4))
	add_child(_callout_pill)

	_callout_lbl = Label.new()
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_lbl.add_theme_font_size_override("font_size", 15)
	_callout_lbl.add_theme_color_override("font_color", Color.WHITE)
	_callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_pill.add_child(_callout_lbl)


func _create_card_badge(is_left: bool) -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.custom_minimum_size = Vector2(182, 58)
	panel.size = Vector2(182, 58)
	panel.position = Vector2(16.0 if is_left else 700.0, 26.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BORDER_CYAN, UITheme.BG_PANEL, 10, 6))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var title: Label = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var sub: Label = Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_RIGHT
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sub)

	return { "panel": panel, "title": title, "sub": sub }


static func _class_string_to_enum(name_str: String) -> CharacterData.ClassType:
	var up: String = name_str.strip_edges().to_upper()
	if up.find("QUICK") != -1:
		return CharacterData.ClassType.QUICK
	if up.find("PATIENT") != -1:
		return CharacterData.ClassType.PATIENT
	if up.find("TECHNICAL") != -1:
		return CharacterData.ClassType.TECHNICAL
	if up.find("ASCENDANT") != -1:
		return CharacterData.ClassType.ASCENDANT
	if up.find("SHINOBI") != -1 or up.find("NINJA") != -1:
		return CharacterData.ClassType.SHINOBI
	if up.find("DUELIST") != -1:
		return CharacterData.ClassType.DUELIST
	return CharacterData.ClassType.HEAVY


func setup_tape(tape: Dictionary) -> void:
	stop_playback()
	_total_mom = maxi(2, int(tape.get("total_mom", 8)))

	var env_name: String = str(tape.get("env", "Dojo"))
	if _bg_rect != null and GameManager != null:
		var tex: Texture2D = GameManager.environment_backgrounds.get(env_name, null) as Texture2D
		if tex == null:
			var low: String = env_name.to_lower()
			for k: Variant in GameManager.environment_backgrounds.keys():
				if str(k).to_lower() == low:
					tex = GameManager.environment_backgrounds[k] as Texture2D
					break
		_bg_rect.texture = tex

	_p1_char = CharacterData.new()
	_p1_char.character_name = str(tape.get("p1_name", "P1"))
	_p1_char.class_type = _class_string_to_enum(str(tape.get("p1_class", "Heavy")))
	_p1_char.sprite_frames = ClassFactory.get_class_sprite_frames(_p1_char.class_type)

	_p2_char = CharacterData.new()
	_p2_char.character_name = str(tape.get("p2_name", "P2"))
	_p2_char.class_type = _class_string_to_enum(str(tape.get("p2_class", "Heavy")))
	_p2_char.sprite_frames = ClassFactory.get_class_sprite_frames(_p2_char.class_type)

	if _p1_actor != null:
		_p1_actor.setup(_p1_char, false)
	if _p2_actor != null:
		_p2_actor.setup(_p2_char, true)

	_position_for_momentum(0, false)


func snap_to_clash(entry: Dictionary) -> void:
	stop_playback()
	_ensure_actors_alive()
	var post_mom: int = int(entry.get("post_mom", 0))
	_position_for_momentum(post_mom, false)
	if _p1_actor != null:
		_p1_actor.play_return_to_home(0.06, false)
	if _p2_actor != null:
		_p2_actor.play_return_to_home(0.06, false)


func stop_playback() -> void:
	if _stage_tween != null and _stage_tween.is_valid():
		_stage_tween.kill()
		_stage_tween = null
	if _badge_tween != null and _badge_tween.is_valid():
		_badge_tween.kill()
		_badge_tween = null
	if _callout_tween != null and _callout_tween.is_valid():
		_callout_tween.kill()
		_callout_tween = null
	if _left_badge != null:
		_left_badge.visible = false
	if _right_badge != null:
		_right_badge.visible = false
	if _callout_pill != null:
		_callout_pill.visible = false
	if _flash_rect != null:
		_flash_rect.color.a = 0.0


func _ensure_actors_alive() -> void:
	if _p1_actor != null and _p1_actor._is_ko and _p1_char != null:
		_p1_actor.setup(_p1_char, false)
	if _p2_actor != null and _p2_actor._is_ko and _p2_char != null:
		_p2_actor.setup(_p2_char, true)


func _position_for_momentum(mom_val: int, animate: bool, move_dur: float = 0.24) -> void:
	if _p1_actor == null or _p2_actor == null:
		return
	var center_t: float = 0.5
	if mom_val > 0:
		var norm: float = float(mom_val - 1) / float(maxi(1, _total_mom - 1))
		center_t = lerpf(0.62, 0.38, clampf(norm, 0.0, 1.0))
	var focal_x: float = float(VIEWPORT_SIZE.x) * center_t
	var half_gap: float = 84.0
	var p1_x: float = clampf(focal_x - half_gap, 215.0, 510.0)
	var p2_x: float = clampf(focal_x + half_gap, 370.0, 665.0)
	_p1_actor.set_home_position(Vector2(p1_x, FLOOR_Y), animate, move_dur)
	_p2_actor.set_home_position(Vector2(p2_x, FLOOR_Y), animate, move_dur)


func _resolve_card(card_name: String, player_id: int, entry: Dictionary, choreo: Dictionary) -> ActionData:
	var clean_name: String = card_name.trim_suffix("+")
	var found: ActionData = ClassFactory.find_action_resource(clean_name)
	if found != null:
		var dup: ActionData = found.duplicate() as ActionData
		dup.display_name = card_name
		return dup

	var synth: ActionData = ActionData.new()
	synth.display_name = card_name
	var type_key: String = "p1_type" if player_id == 1 else "p2_type"
	if entry.has(type_key):
		synth.type = int(entry.get(type_key, 0)) as ActionData.Type
	else:
		var init_id: int = int(choreo.get("initiator_id", 0))
		synth.type = ActionData.Type.OFFENCE if (init_id == player_id or str(choreo.get("outcome_kind", "")) == "trade") else ActionData.Type.DEFENCE
	synth.cost = int(entry.get("p1_cost" if player_id == 1 else "p2_cost", 1))
	synth.damage = int(choreo.get("p1_dmg" if player_id == 1 else "p2_dmg", 0))
	synth.is_parry = bool(choreo.get("p1_parry" if player_id == 1 else "p2_parry", false))
	synth.guard_break = bool(choreo.get("p1_guard_broken" if player_id == 1 else "p2_guard_broken", false))
	synth.reversal = bool(choreo.get("p1_reversal" if player_id == 1 else "p2_reversal", false))
	synth.feint = bool(choreo.get("p1_feint" if player_id == 1 else "p2_feint", false))
	synth.repeat_count = int(choreo.get("p1_hits" if player_id == 1 else "p2_hits", 1))
	synth.is_super = bool(entry.get("p1_super" if player_id == 1 else "p2_super", false))
	return synth


func play_clash(entry: Dictionary, choreo: Dictionary, speed_mult: float, is_final_ko: bool, winner_id: int) -> float:
	stop_playback()
	_ensure_actors_alive()

	var spd: float = maxf(0.5, speed_mult)
	var dt: float = 1.0 / spd

	var p1_card: ActionData = _resolve_card(str(entry.get("p1_card", "Basic Light")), 1, entry, choreo)
	var p2_card: ActionData = _resolve_card(str(entry.get("p2_card", "Basic Block")), 2, entry, choreo)
	var plan: Dictionary = BattleStageControllerScript.compute_reveal_plan(p1_card, p2_card, choreo, dt)

	var outcome_kind: String = str(plan["outcome_kind"])
	var initiator_id: int = int(plan["initiator_id"])
	var simultaneous_reveal: bool = bool(plan["simultaneous_reveal"])
	var first_id: int = int(plan["first_id"])
	var second_id: int = int(plan["second_id"])
	var first_card: ActionData = plan["first_card"] as ActionData
	var second_card: ActionData = plan["second_card"] as ActionData
	var has_feint: bool = bool(plan["has_feint"])
	var t_card_in: float = float(plan["t_card_in"])
	var t_beat1_hold: float = float(plan["t_beat1_hold"])
	var t_beat2_hold: float = float(plan["t_beat2_hold"])
	var flurry_attacker_id: int = int(plan["flurry_attacker_id"])
	var flurry_hits: int = int(plan["flurry_hits"])
	var flurry_step_dt: float = float(plan["flurry_step_dt"])
	var t_impact: float = float(plan["t_impact"])
	var has_retaliate: bool = bool(plan["has_retaliate"])
	var t_retal: float = float(plan["t_retal"])
	var t_ring_shift: float = float(plan["t_ring_shift"])

	# Replace full-screen 0.87s super cut-in overhead with snappy 0.16*dt mini-stage flare
	var beat1_super_flare: float = 0.16 * dt if bool(plan["first_is_super"]) else 0.0
	var beat2_super_flare: float = 0.16 * dt if (not simultaneous_reveal and bool(plan["second_is_super"])) else 0.0
	var beat1_dur: float = beat1_super_flare + t_card_in + t_beat1_hold
	var beat2_dur: float = 0.0 if simultaneous_reveal else (beat2_super_flare + t_card_in + t_beat2_hold)
	var total_dur: float = beat1_dur + beat2_dur + t_impact + t_retal + t_ring_shift

	if DisplayServer.get_name() == "headless":
		_position_for_momentum(int(choreo.get("post_mom", 0)), false)
		return total_dur

	var pre_mom: int = int(choreo.get("pre_mom", 0))
	var post_mom: int = int(choreo.get("post_mom", 0))
	var p1_dmg: int = int(choreo.get("p1_dmg", 0))
	var p2_dmg: int = int(choreo.get("p2_dmg", 0))
	var p1_parry: bool = bool(choreo.get("p1_parry", false))
	var p2_parry: bool = bool(choreo.get("p2_parry", false))
	var p1_dodged: bool = bool(choreo.get("p1_dodged", false))
	var p2_dodged: bool = bool(choreo.get("p2_dodged", false))
	var p1_rev: bool = bool(choreo.get("p1_reversal", false))
	var p2_rev: bool = bool(choreo.get("p2_reversal", false))
	var p1_retal: int = int(choreo.get("p1_retaliated", 0))
	var wall_crush_target: int = int(choreo.get("wall_crush_target", 0))
	var p1_feint: bool = bool(choreo.get("p1_feint", false))
	var p2_feint: bool = bool(choreo.get("p2_feint", false))

	_position_for_momentum(pre_mom, false)
	_stage_tween = create_tween()

	# --- BEAT 1: ATTACK / FIRST REVEAL ---
	if beat1_super_flare > 0.0:
		_stage_tween.tween_callback(func() -> void:
			if is_instance_valid(self) and is_inside_tree():
				_flash_stage(UITheme.FOIL_GOLD, 0.28, 0.20 * dt)
				_show_callout("★ SUPER ART ★", UITheme.FOIL_GOLD, 0.45 * dt)
		)
		_stage_tween.tween_interval(beat1_super_flare)

	var b1_act: float = t_card_in + t_beat1_hold
	_stage_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if simultaneous_reveal:
			_show_card_badge(1, p1_card, t_card_in)
			_show_card_badge(2, p2_card, t_card_in)
			if _p1_actor != null:
				_p1_actor.play_approach(FighterAnimResolver.resolve_action_anim(p1_card), 1.0, 64.0, b1_act, true, p1_feint)
			if _p2_actor != null:
				_p2_actor.play_approach(FighterAnimResolver.resolve_action_anim(p2_card), -1.0, 64.0, b1_act, true, p2_feint)
		else:
			_show_card_badge(first_id, first_card, t_card_in)
			var first_actor: FighterActor = _p1_actor if first_id == 1 else _p2_actor
			var first_dir: float = 1.0 if first_id == 1 else -1.0
			var first_anim: StringName = FighterAnimResolver.resolve_action_anim(first_card)
			if first_actor != null:
				if first_card.type == ActionData.Type.OFFENCE or initiator_id == first_id:
					var is_big: bool = first_card.is_super or first_card.damage >= 3 or first_card.guard_break
					var reach: float = 88.0 if first_card.is_super else (72.0 if is_big else 58.0)
					first_actor.play_approach(first_anim, first_dir, reach, b1_act, is_big, has_feint)
					if has_feint:
						_spawn_sparks(_actor_torso(first_actor), first_dir, UITheme.ACCENT_CYAN, 7, 160.0)
				else:
					first_actor.play_action(first_anim, first_dir, spd)
	)
	_stage_tween.tween_interval(b1_act)

	# --- BEAT 2: DEFENCE / SECOND REVEAL ---
	if not simultaneous_reveal:
		if beat2_super_flare > 0.0:
			_stage_tween.tween_callback(func() -> void:
				if is_instance_valid(self) and is_inside_tree():
					_flash_stage(UITheme.FOIL_GOLD, 0.28, 0.20 * dt)
					_show_callout("★ COUNTER SUPER ★", UITheme.FOIL_GOLD, 0.45 * dt)
			)
			_stage_tween.tween_interval(beat2_super_flare)

		var b2_act: float = t_card_in + t_beat2_hold
		_stage_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			_show_card_badge(second_id, second_card, t_card_in)
			var def_actor: FighterActor = _p1_actor if second_id == 1 else _p2_actor
			var def_dir: float = 1.0 if second_id == 1 else -1.0
			if def_actor == null:
				return
			var flurry_blocked: bool = (outcome_kind == "flurry" and ((flurry_attacker_id == 1 and p1_dmg == 0) or (flurry_attacker_id == 2 and p2_dmg == 0)))
			if outcome_kind in ["block", "guard_break"] or flurry_blocked:
				def_actor.play_defend_brace(def_dir, b2_act + t_impact)
			elif outcome_kind == "parry":
				def_actor.play_approach(&"parry", def_dir, 18.0, b2_act, false, false)
			elif outcome_kind == "dodge":
				def_actor.play_approach(&"dodge", -def_dir, 12.0, b2_act, false, false)
			elif outcome_kind == "reversal":
				def_actor.play_approach(&"counter", def_dir, 16.0, b2_act, false, false)
			elif outcome_kind == "positioning":
				def_actor.play_action(FighterAnimResolver.resolve_action_anim(second_card), def_dir, spd)
			elif second_card.block_value > 0:
				def_actor.play_defend_brace(def_dir, b2_act)
			else:
				def_actor.play_approach(FighterAnimResolver.resolve_action_anim(second_card), -def_dir, 10.0, b2_act, false, false)
		)
		_stage_tween.tween_interval(b2_act)

	# --- BEAT 3: RESULT ---
	if outcome_kind == "flurry":
		var f_att: int = flurry_attacker_id
		var f_def: int = 3 - f_att
		var f_att_dir: float = 1.0 if f_att == 1 else -1.0
		var f_knock: float = 1.0 if f_def == 2 else -1.0
		var total_dmg: int = p1_dmg if f_att == 1 else p2_dmg
		var was_blocked: bool = (total_dmg == 0)
		for i: int in range(flurry_hits):
			var step_i: int = i
			var is_last: bool = (step_i == flurry_hits - 1)
			_stage_tween.tween_callback(func() -> void:
				if not is_instance_valid(self) or not is_inside_tree():
					return
				var att_a: FighterActor = _p1_actor if f_att == 1 else _p2_actor
				var def_a: FighterActor = _p1_actor if f_def == 1 else _p2_actor
				if att_a != null:
					att_a.play_flurry_step(f_att_dir, step_i, flurry_hits, flurry_step_dt)
				if def_a != null:
					var pos: Vector2 = _actor_torso(def_a)
					if was_blocked:
						def_a.play_defend_brace(-f_att_dir, flurry_step_dt * 1.3)
						_spawn_sparks(pos, f_knock, Color(0.55, 0.85, 1.0), 6, 170.0)
						AudioManager.play_combo_hit_sfx("block", step_i)
					else:
						def_a.play_hit(f_knock, is_last and total_dmg >= 3)
						_spawn_sparks(pos, f_knock, Color(1.0, 0.45, 0.18) if is_last else Color(1.0, 0.92, 0.65), 12 if is_last else 7, 290.0 if is_last else 200.0)
						AudioManager.play_combo_hit_sfx("hit_heavy" if is_last else "hit_light", step_i)
				if is_last:
					_show_callout("BLOCKED FLURRY" if was_blocked else ("%d HIT COMBO (-%d HP)" % [flurry_hits, total_dmg]), UITheme.OFFENCE_COL if not was_blocked else UITheme.DEFENCE_COL, 0.65 * dt)
			)
			if not is_last:
				_stage_tween.tween_interval(flurry_step_dt)
		_stage_tween.tween_interval(0.22 * dt)
	else:
		_stage_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			_play_beat3_contact(
				outcome_kind, initiator_id, p1_dmg, p2_dmg,
				p1_parry, p2_parry, p1_dodged, p2_dodged, p1_rev, p2_rev,
				wall_crush_target, dt
			)
		)
		_stage_tween.tween_interval(t_impact)

	if has_retaliate:
		var retal_victim: int = 1 if p1_retal > 0 else 2
		_stage_tween.tween_callback(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			var v_actor: FighterActor = _p1_actor if retal_victim == 1 else _p2_actor
			if v_actor != null:
				var v_knock: float = -1.0 if retal_victim == 1 else 1.0
				var pos: Vector2 = _actor_torso(v_actor)
				v_actor.play_hit(v_knock, false)
				_spawn_burst(pos, 5, Color(1.0, 0.35, 0.85), 72.0, 4.5, 0.25)
				_spawn_sparks(pos, v_knock, Color(1.0, 0.45, 0.88), 10, 220.0)
				_show_callout("RETALIATED!", Color(1.0, 0.4, 0.88), 0.55 * dt)
				AudioManager.play_sfx("clash", 0.0, 1.25)
		)
		_stage_tween.tween_interval(t_retal)

	_stage_tween.tween_callback(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		_position_for_momentum(post_mom, true, 0.24 * dt)
		if is_final_ko and (winner_id == 1 or winner_id == 2):
			var win_actor: FighterActor = _p1_actor if winner_id == 1 else _p2_actor
			var lose_actor: FighterActor = _p2_actor if winner_id == 1 else _p1_actor
			var lose_dir: float = 1.0 if winner_id == 1 else -1.0
			if win_actor != null:
				win_actor.play_victory()
			if lose_actor != null:
				lose_actor.play_ko(lose_dir)
			_show_callout("K.O.!", UITheme.FOIL_GOLD, 1.1)
			_flash_stage(Color.WHITE, 0.42, 0.28 * dt)
		else:
			if _p1_actor != null:
				_p1_actor.play_return_to_home(0.24 * dt, false)
			if _p2_actor != null:
				_p2_actor.play_return_to_home(0.24 * dt, false)
	)
	_stage_tween.tween_interval(t_ring_shift)

	return total_dur


func _play_beat3_contact(
	outcome_kind: String, initiator_id: int,
	p1_dmg: int, p2_dmg: int,
	p1_parry: bool, _p2_parry: bool,
	p1_dodged: bool, _p2_dodged: bool,
	p1_rev: bool, _p2_rev: bool,
	wall_crush_target: int, dt: float
) -> void:
	match outcome_kind:
		"parry":
			var parrier_id: int = 1 if p1_parry else 2
			var att_id: int = 3 - parrier_id
			var p_actor: FighterActor = _p1_actor if parrier_id == 1 else _p2_actor
			var a_actor: FighterActor = _p1_actor if att_id == 1 else _p2_actor
			var p_dir: float = 1.0 if parrier_id == 1 else -1.0
			if p_actor != null:
				p_actor.play_parry_clash(p_dir, 0.14 * dt, 0.18 * dt)
			if a_actor != null:
				a_actor.play_recoil(p_dir, 36.0, 0.22 * dt)
			var mid_p: Vector2 = _midpoint(p_actor, a_actor)
			_spawn_burst(mid_p, 6, UITheme.FOIL_GOLD, 82.0, 5.0, 0.30)
			_spawn_sparks(mid_p, p_dir, UITheme.FOIL_GOLD, 12, 240.0)
			_flash_stage(UITheme.FOIL_GOLD, 0.22, 0.20 * dt)
			_show_callout("PARRIED!", UITheme.FOIL_GOLD, 0.65 * dt)
			AudioManager.play_sfx("clash", 0.0, 1.42)
		"reversal":
			var rev_id: int = 1 if p1_rev else 2
			var opp_id: int = 3 - rev_id
			var r_actor: FighterActor = _p1_actor if rev_id == 1 else _p2_actor
			var o_actor: FighterActor = _p1_actor if opp_id == 1 else _p2_actor
			var r_dir: float = 1.0 if rev_id == 1 else -1.0
			var r_dmg: int = p1_dmg if rev_id == 1 else p2_dmg
			if r_actor != null:
				r_actor.play_approach(&"counter", r_dir, 66.0, 0.12 * dt, true, false)
			if o_actor != null:
				if r_dmg > 0:
					o_actor.play_hit(r_dir, r_dmg >= 3)
				else:
					o_actor.play_recoil(r_dir, 34.0, 0.22 * dt)
			var mid_r: Vector2 = _midpoint(r_actor, o_actor)
			_spawn_burst(mid_r, 6, Color(0.25, 0.96, 0.82), 80.0, 4.8, 0.30)
			_spawn_sparks(mid_r, r_dir, Color(0.25, 0.96, 0.82), 12, 240.0)
			_show_callout("REVERSAL!", Color(0.25, 0.96, 0.82), 0.65 * dt)
			AudioManager.play_sfx("clash", 0.0, 1.30)
		"dodge":
			var dodger_id: int = 2 if p1_dodged else 1
			var att_id_d: int = 3 - dodger_id
			var d_actor: FighterActor = _p1_actor if dodger_id == 1 else _p2_actor
			var a_actor_d: FighterActor = _p1_actor if att_id_d == 1 else _p2_actor
			var d_dir: float = 1.0 if dodger_id == 1 else -1.0
			if d_actor != null:
				d_actor.play_dodge_evade(d_dir, 0.28 * dt)
				_spawn_sparks(_actor_torso(d_actor), -d_dir, UITheme.ACCENT_CYAN, 8, 200.0)
			if a_actor_d != null:
				a_actor_d.play_recoil(-d_dir, 14.0, 0.20 * dt)
			_show_callout("DODGED!", UITheme.ACCENT_CYAN, 0.60 * dt)
			AudioManager.play_sfx("buff", 0.02, 1.25)
		"guard_break":
			var att_g: int = initiator_id if initiator_id != 0 else (1 if p1_dmg >= p2_dmg else 2)
			var def_g: int = 3 - att_g
			var def_a_g: FighterActor = _p1_actor if def_g == 1 else _p2_actor
			var knock_g: float = -1.0 if def_g == 1 else 1.0
			var dmg_g: int = p1_dmg if att_g == 1 else p2_dmg
			if def_a_g != null:
				var pos_g: Vector2 = _actor_torso(def_a_g)
				def_a_g.play_hit(knock_g, true)
				_spawn_burst(pos_g, 4, UITheme.ACCENT_CYAN, 84.0, 5.2, 0.30)
				_spawn_sparks(pos_g, knock_g, Color(1.0, 0.56, 0.16), 14, 280.0)
			_flash_stage(Color.WHITE, 0.34, 0.24 * dt)
			_show_callout("GUARD BROKEN! (-%d HP)" % dmg_g, Color(1.0, 0.56, 0.16), 0.70 * dt)
			AudioManager.play_sfx("hit_heavy", 0.0, 1.12)
		"wall_crush":
			var v_id: int = wall_crush_target
			var v_a: FighterActor = _p1_actor if v_id == 1 else _p2_actor
			var v_knock: float = -1.0 if v_id == 1 else 1.0
			if v_a != null:
				var pos_w: Vector2 = _actor_torso(v_a)
				v_a.play_hit(v_knock, true)
				_spawn_burst(pos_w, 8, Color(1.0, 0.25, 0.25), 96.0, 6.0, 0.34)
				_spawn_sparks(pos_w, -v_knock, Color(1.0, 0.35, 0.22), 16, 320.0)
			_flash_stage(Color.WHITE, 0.36, 0.24 * dt)
			_show_callout("WALL CRUSH!", Color(1.0, 0.30, 0.30), 0.70 * dt)
			AudioManager.play_sfx("hit_heavy", 0.0, 0.68)
		"block":
			var def_b: int = 2 if initiator_id == 1 else 1
			var att_b: int = 3 - def_b
			var def_a_b: FighterActor = _p1_actor if def_b == 1 else _p2_actor
			var att_a_b: FighterActor = _p1_actor if att_b == 1 else _p2_actor
			var knock_b: float = -1.0 if def_b == 1 else 1.0
			if def_a_b != null:
				_spawn_sparks(_actor_torso(def_a_b), knock_b, Color(0.55, 0.85, 1.0), 8, 175.0)
			if att_a_b != null:
				att_a_b.play_recoil(knock_b, 14.0, 0.18 * dt)
			_show_callout("BLOCKED!", Color(0.68, 0.82, 0.96), 0.55 * dt)
			AudioManager.play_sfx("block", 0.04)
		"trade":
			if _p1_actor != null:
				_p1_actor.play_hit(-1.0, p2_dmg >= 3)
			if _p2_actor != null:
				_p2_actor.play_hit(1.0, p1_dmg >= 3)
			var mid_t: Vector2 = _midpoint(_p1_actor, _p2_actor)
			_spawn_burst(mid_t, 6, Color(1.0, 0.72, 0.30), 76.0, 4.8, 0.28)
			_spawn_sparks(mid_t, 0.0, Color(1.0, 0.78, 0.35), 14, 260.0)
			_flash_stage(Color.WHITE, 0.26, 0.20 * dt)
			_show_callout("HEAVY TRADE!", Color(1.0, 0.72, 0.30), 0.65 * dt)
			AudioManager.play_sfx("hit_heavy", 0.05)
		"hit":
			var t_id: int = 2 if p1_dmg > 0 else 1
			var dmg: int = p1_dmg if t_id == 2 else p2_dmg
			var t_a: FighterActor = _p1_actor if t_id == 1 else _p2_actor
			var t_knock: float = -1.0 if t_id == 1 else 1.0
			var is_heavy: bool = dmg >= 3
			if t_a != null:
				t_a.play_hit(t_knock, is_heavy)
				_spawn_sparks(_actor_torso(t_a), t_knock, Color(1.0, 0.42, 0.15) if is_heavy else Color(1.0, 0.92, 0.65), 14 if is_heavy else 8, 300.0 if is_heavy else 200.0)
			if is_heavy:
				_flash_stage(Color.WHITE, 0.30, 0.22 * dt)
			_show_callout("CLEAN HIT! (-%d HP)" % dmg, UITheme.ACCENT_CYAN if t_id == 2 else UITheme.OFFENCE_COL, 0.65 * dt)
			AudioManager.play_sfx("hit_heavy" if is_heavy else "hit_light", 0.05)
		_:
			_show_callout("POSITIONING", UITheme.TEXT_MUTED, 0.50 * dt)


func _show_card_badge(player_id: int, card: ActionData, dur: float) -> void:
	var panel: PanelContainer = _left_badge if player_id == 1 else _right_badge
	var title_lbl: Label = _left_badge_title if player_id == 1 else _right_badge_title
	var sub_lbl: Label = _left_badge_sub if player_id == 1 else _right_badge_sub
	if panel == null or card == null:
		return

	var is_off: bool = (card.type == ActionData.Type.OFFENCE)
	var border_col: Color = UITheme.FOIL_GOLD if card.is_super else (UITheme.OFFENCE_COL if is_off else UITheme.DEFENCE_COL)
	var st: StyleBoxFlat = UITheme.make_panel_style(border_col, UITheme.BG_PANEL, 10, 6)
	panel.add_theme_stylebox_override("panel", st)

	title_lbl.text = card.display_name
	var type_tag: String = "SUPER" if card.is_super else ("OFFENCE" if is_off else "DEFENCE")
	var stat_tag: String = "DMG %d" % card.damage if card.damage > 0 else ("COST %d" % card.cost)
	sub_lbl.text = "%s · %d SP · %s" % [type_tag, card.cost, stat_tag]

	var target_x: float = 16.0 if player_id == 1 else maxf(16.0, size.x - panel.size.x - 16.0)
	var start_x: float = -panel.size.x - 20.0 if player_id == 1 else size.x + 20.0
	panel.position = Vector2(start_x, 22.0)
	panel.visible = true

	var tw: Tween = create_tween()
	tw.tween_property(panel, "position:x", target_x, maxf(0.06, dur)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _show_callout(text: String, col: Color, hold_dur: float) -> void:
	if _callout_pill == null or _callout_lbl == null:
		return
	if _callout_tween != null and _callout_tween.is_valid():
		_callout_tween.kill()
	_callout_pill.add_theme_stylebox_override("panel", UITheme.make_pill_style(col, UITheme.BG_PANEL, 8, 12, 4))
	_callout_lbl.text = text
	_callout_lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.35))
	_callout_pill.visible = true
	_callout_pill.modulate.a = 1.0
	_callout_tween = create_tween()
	_callout_tween.tween_interval(maxf(0.20, hold_dur))
	_callout_tween.tween_property(_callout_pill, "modulate:a", 0.0, 0.20)
	_callout_tween.tween_callback(func() -> void:
		if is_instance_valid(_callout_pill):
			_callout_pill.visible = false
	)


func _flash_stage(col: Color, peak_alpha: float, fade_dur: float) -> void:
	if _flash_rect == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	_flash_rect.color = Color(col.r, col.g, col.b, peak_alpha)
	var tw: Tween = create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, maxf(0.08, fade_dur))


func _actor_torso(actor: FighterActor) -> Vector2:
	if actor == null:
		return Vector2(float(VIEWPORT_SIZE.x) * 0.5, FLOOR_Y + TORSO_OFFSET_Y)
	return actor.position + Vector2(0.0, TORSO_OFFSET_Y)


func _midpoint(a: FighterActor, b: FighterActor) -> Vector2:
	if a != null and b != null:
		return (_actor_torso(a) + _actor_torso(b)) * 0.5
	return _actor_torso(a if a != null else b)


func _spawn_sparks(world_pos: Vector2, dir_x: float, spark_color: Color, count: int, speed: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.28
	p.direction = Vector2(dir_x, -0.35).normalized()
	p.spread = 48.0
	p.gravity = Vector2(0.0, 420.0)
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.0
	p.color = spark_color
	_vfx_root.add_child(p)
	p.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


func _spawn_burst(world_pos: Vector2, sides: int, col: Color, max_r: float, width: float, duration: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var burst: _TapeBurstVFX = _TapeBurstVFX.new()
	burst.position = world_pos
	burst.sides = sides
	burst.burst_color = col
	burst.max_radius = max_r
	burst.line_width = width
	_vfx_root.add_child(burst)
	var tw: Tween = create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(burst):
			burst.progress = t
			burst.queue_redraw()
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(burst.queue_free)

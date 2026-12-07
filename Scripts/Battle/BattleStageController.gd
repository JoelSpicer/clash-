extends Node2D
class_name BattleStageController

const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")

var host_layer: CanvasLayer = null
var p1_actor: FighterActor = null
var p2_actor: FighterActor = null


func setup(p_host_layer: CanvasLayer) -> void:
	host_layer = p_host_layer
	z_index = -50

	p1_actor = FighterActorScript.new()
	p1_actor.name = "P1_FighterActor"
	add_child(p1_actor)

	p2_actor = FighterActorScript.new()
	p2_actor.name = "P2_FighterActor"
	add_child(p2_actor)

	if not GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.connect(_on_damage_dealt)
	if not GameManager.status_applied.is_connected(_on_status_applied):
		GameManager.status_applied.connect(_on_status_applied)
	if not GameManager.wall_crush_occurred.is_connected(_on_wall_crush):
		GameManager.wall_crush_occurred.connect(_on_wall_crush)
	if not GameManager.combat_callout.is_connected(_on_combat_callout):
		GameManager.combat_callout.connect(_on_combat_callout)
	if not GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.connect(_on_game_over)


func _exit_tree() -> void:
	if GameManager.damage_dealt.is_connected(_on_damage_dealt):
		GameManager.damage_dealt.disconnect(_on_damage_dealt)
	if GameManager.status_applied.is_connected(_on_status_applied):
		GameManager.status_applied.disconnect(_on_status_applied)
	if GameManager.wall_crush_occurred.is_connected(_on_wall_crush):
		GameManager.wall_crush_occurred.disconnect(_on_wall_crush)
	if GameManager.combat_callout.is_connected(_on_combat_callout):
		GameManager.combat_callout.disconnect(_on_combat_callout)
	if GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.disconnect(_on_game_over)


func initialize_fighters(p1_data: CharacterData, p2_data: CharacterData) -> void:
	if p1_actor != null:
		p1_actor.setup(p1_data, false)
	if p2_actor != null:
		p2_actor.setup(p2_data, true)
	update_momentum_positions(GameManager.state.momentum, false)


func update_momentum_positions(momentum_val: int, animate: bool = true) -> void:
	if p1_actor == null or p2_actor == null or host_layer == null:
		return
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
	var floor_y: float = vp.y * 0.72
	var total_slots: int = maxi(2, GameManager.TOTAL_MOMENTUM_SLOTS)

	# Neutral (0) centers both fighters; advantage shifts the focal point toward defender's wall
	var center_t: float = 0.5
	if momentum_val > 0:
		var norm: float = float(momentum_val - 1) / float(total_slots - 1)
		center_t = lerpf(0.62, 0.38, clampf(norm, 0.0, 1.0))

	var focal_x: float = vp.x * center_t
	var half_gap: float = clampf(vp.x * 0.11, 105.0, 155.0)
	var p1_x: float = clampf(focal_x - half_gap, vp.x * 0.24, vp.x * 0.62)
	var p2_x: float = clampf(focal_x + half_gap, vp.x * 0.38, vp.x * 0.76)

	p1_actor.set_home_position(Vector2(p1_x, floor_y), animate)
	p2_actor.set_home_position(Vector2(p2_x, floor_y), animate)


func play_clash_choreography(p1_card: ActionData, p2_card: ActionData) -> void:
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	if p1_actor != null and p1_card != null:
		var p1_anim: StringName = FighterAnimResolver.resolve_action_anim(p1_card)
		p1_actor.play_action(p1_anim, 1.0, spd)
	if p2_actor != null and p2_card != null:
		var p2_anim: StringName = FighterAnimResolver.resolve_action_anim(p2_card)
		p2_actor.play_action(p2_anim, -1.0, spd)


func get_fighter_screen_pos(player_id: int) -> Vector2:
	var actor: FighterActor = p1_actor if player_id == 1 else p2_actor
	if actor != null:
		return actor.get_torso_global_position()
	return Vector2.ZERO


func trigger_hitstop(duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var spd: float = SettingsManager.get_combat_speed() if SettingsManager != null else 1.0
	var scaled: float = duration_sec / maxf(1.0, spd)
	if p1_actor != null:
		p1_actor.apply_hitstop(scaled)
	if p2_actor != null:
		p2_actor.apply_hitstop(scaled)


func trigger_boss_phase2() -> void:
	if p2_actor != null and p2_actor.is_boss:
		p2_actor.trigger_phase2_aura()


func _on_damage_dealt(target_id: int, amount: int, is_blocked: bool) -> void:
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor == null:
		return
	var knock_dir: float = -1.0 if target_id == 1 else 1.0
	if is_blocked:
		actor.play_action(&"block", -knock_dir, 1.2)
	elif amount > 0:
		actor.play_hit(knock_dir, amount >= 3)
		if amount >= 3:
			trigger_hitstop(0.075 if amount >= 5 else 0.060)


func _on_combat_callout(_target_id: int, text: String, _color: Color) -> void:
	if text == "GUARD BREAK!" or text == "PARRIED!":
		trigger_hitstop(0.065)


func _on_status_applied(target_id: int, status_name: String) -> void:
	if status_name != "DODGED":
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		actor.play_action(&"dodge", 1.0 if target_id == 1 else -1.0, 1.2)


func _on_wall_crush(target_id: int, _damage: int) -> void:
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		actor.play_hit(-1.0 if target_id == 1 else 1.0, true)
		trigger_hitstop(0.085)


func _on_game_over(winner_id: int) -> void:
	if p1_actor == null or p2_actor == null:
		return
	if winner_id == 1:
		p1_actor.play_victory()
		p2_actor.play_ko(1.0)
	elif winner_id == 2:
		p2_actor.play_victory()
		p1_actor.play_ko(-1.0)

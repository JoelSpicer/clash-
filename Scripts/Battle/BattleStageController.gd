extends Node2D
class_name BattleStageController

const FighterActorScript = preload("res://Scripts/Battle/FighterActor.gd")

var host_layer: CanvasLayer = null
var p1_actor: FighterActor = null
var p2_actor: FighterActor = null
var _arena_fx_root: Node2D = null
var _vfx_root: Node2D = null
var _ring_flash_rect: ColorRect = null
var _active_arena: String = "Ring"


class _GeometricBurstVFX extends Node2D:
	var sides: int = 6
	var burst_color: Color = Color(1.0, 0.85, 0.25, 1.0)
	var max_radius: float = 110.0
	var line_width: float = 5.0
	var progress: float = 0.0

	func _draw() -> void:
		var r: float = lerpf(16.0, max_radius, progress)
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		var col: Color = Color(burst_color.r, burst_color.g, burst_color.b, alpha)
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides + 1):
			var ang: float = (TAU * float(i) / float(sides)) - PI * 0.5 + progress * 0.45
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		draw_polyline(pts, col, maxf(1.0, line_width * (1.0 - progress * 0.5)), true)
		var inner_pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(sides + 1):
			var ang2: float = (TAU * float(i) / float(sides)) - PI * 0.5 - progress * 0.25
			inner_pts.append(Vector2(cos(ang2), sin(ang2)) * (r * 0.62))
		draw_polyline(inner_pts, Color(1.0, 1.0, 1.0, alpha * 0.7), maxf(1.0, line_width * 0.5), true)


func setup(p_host_layer: CanvasLayer) -> void:
	host_layer = p_host_layer
	z_index = -50

	_arena_fx_root = Node2D.new()
	_arena_fx_root.name = "ArenaAtmosphereRoot"
	_arena_fx_root.z_index = -10
	add_child(_arena_fx_root)

	p1_actor = FighterActorScript.new()
	p1_actor.name = "P1_FighterActor"
	add_child(p1_actor)

	p2_actor = FighterActorScript.new()
	p2_actor.name = "P2_FighterActor"
	add_child(p2_actor)

	_vfx_root = Node2D.new()
	_vfx_root.name = "ClashVFXRoot"
	_vfx_root.z_index = 25
	add_child(_vfx_root)

	setup_arena_atmosphere(GameManager.current_environment_name if GameManager != null else "Ring")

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
	var torso: Vector2 = actor.get_torso_global_position()
	if is_blocked:
		actor.play_action(&"block", -knock_dir, 1.2)
		_spawn_hit_sparks(torso, knock_dir, Color(0.55, 0.85, 1.0), 8, 220.0)
	elif amount > 0:
		var is_heavy: bool = amount >= 3
		actor.play_hit(knock_dir, is_heavy)
		_spawn_hit_sparks(
			torso,
			knock_dir,
			Color(1.0, 0.42, 0.15) if is_heavy else Color(1.0, 0.92, 0.65),
			18 if is_heavy else 10,
			420.0 if is_heavy else 260.0
		)
		if is_heavy:
			trigger_hitstop(0.075 if amount >= 5 else 0.060)
			_trigger_ring_crowd_flash()


func _on_combat_callout(target_id: int, text: String, _color: Color) -> void:
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	var pos: Vector2 = actor.get_torso_global_position() if actor != null else Vector2(640.0, 360.0)
	if text == "GUARD BREAK!":
		trigger_hitstop(0.065)
		_spawn_geometric_burst(pos, 4, Color(0.35, 0.9, 1.0), 115.0, 6.0, 0.34)
		_spawn_hit_sparks(pos, -1.0 if target_id == 1 else 1.0, Color(0.45, 0.92, 1.0), 16, 360.0)
	elif text == "PARRIED!":
		trigger_hitstop(0.065)
		_spawn_geometric_burst(pos, 6, Color(1.0, 0.85, 0.2), 125.0, 6.5, 0.36)
		_spawn_hit_sparks(pos, 1.0 if target_id == 1 else -1.0, Color(1.0, 0.9, 0.35), 14, 310.0)


func _on_status_applied(target_id: int, status_name: String) -> void:
	if status_name != "DODGED":
		return
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		var facing_dir: float = 1.0 if target_id == 1 else -1.0
		actor.play_action(&"dodge", facing_dir, 1.2)
		_spawn_hit_sparks(actor.get_torso_global_position(), -facing_dir, UITheme.ACCENT_CYAN, 10, 280.0)


func _on_wall_crush(target_id: int, _damage: int) -> void:
	var actor: FighterActor = p1_actor if target_id == 1 else p2_actor
	if actor != null:
		var knock_dir: float = -1.0 if target_id == 1 else 1.0
		actor.play_hit(knock_dir, true)
		trigger_hitstop(0.085)
		var pos: Vector2 = actor.get_torso_global_position()
		_spawn_geometric_burst(pos, 8, Color(1.0, 0.25, 0.2), 165.0, 8.0, 0.42)
		_spawn_hit_sparks(pos, -knock_dir, Color(1.0, 0.38, 0.22), 24, 480.0)
		_trigger_ring_crowd_flash()


func setup_arena_atmosphere(arena_name: String) -> void:
	if _arena_fx_root == null or host_layer == null or DisplayServer.get_name() == "headless":
		return
	for ch: Node in _arena_fx_root.get_children():
		ch.queue_free()
	_ring_flash_rect = null

	_active_arena = arena_name
	var vp: Vector2 = host_layer.get_viewport().get_visible_rect().size
	var key: String = arena_name.to_lower()

	if key.find("dojo") != -1:
		# Drifting sakura petals & sunlit dust motes
		var petals: CPUParticles2D = CPUParticles2D.new()
		petals.name = "DojoPetals"
		petals.position = Vector2(vp.x * 0.5, -10.0)
		petals.amount = 22
		petals.lifetime = 6.5
		petals.preprocess = 3.0
		petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		petals.emission_rect_extents = Vector2(vp.x * 0.55, 10.0)
		petals.direction = Vector2(-0.35, 1.0)
		petals.spread = 22.0
		petals.gravity = Vector2(-6.0, 14.0)
		petals.initial_velocity_min = 24.0
		petals.initial_velocity_max = 52.0
		petals.angular_velocity_min = -45.0
		petals.angular_velocity_max = 45.0
		petals.scale_amount_min = 3.5
		petals.scale_amount_max = 6.5
		petals.color = Color(1.0, 0.76, 0.84, 0.42)
		_arena_fx_root.add_child(petals)
	elif key.find("street") != -1 or key.find("rooftop") != -1:
		# Slanted night rain streaks + subtle neon ambient bars
		var rain: CPUParticles2D = CPUParticles2D.new()
		rain.name = "StreetRain"
		rain.position = Vector2(vp.x * 0.55, -20.0)
		rain.amount = 60 if key.find("rooftop") != -1 else 48
		rain.lifetime = 1.25
		rain.preprocess = 1.0
		rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		rain.emission_rect_extents = Vector2(vp.x * 0.65, 10.0)
		rain.direction = Vector2(-0.28 if key.find("rooftop") != -1 else -0.22, 1.0)
		rain.spread = 4.0
		rain.gravity = Vector2.ZERO
		rain.initial_velocity_min = 520.0
		rain.initial_velocity_max = 720.0
		rain.scale_amount_min = 1.8
		rain.scale_amount_max = 3.2
		rain.color = Color(0.65, 0.84, 1.0, 0.30)
		_arena_fx_root.add_child(rain)

		var neon_l: ColorRect = ColorRect.new()
		neon_l.position = Vector2(0.0, 0.0)
		neon_l.size = Vector2(vp.x * 0.25, vp.y)
		neon_l.color = Color(0.95, 0.15, 0.65, 0.055)
		neon_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(neon_l)

		var neon_r: ColorRect = ColorRect.new()
		neon_r.position = Vector2(vp.x * 0.75, 0.0)
		neon_r.size = Vector2(vp.x * 0.25, vp.y)
		neon_r.color = Color(0.1, 0.85, 1.0, 0.055)
		neon_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(neon_r)
	elif key.find("subway") != -1:
		# Cool fluorescent ceiling strip + drifting station dust & horizontal train light streaks
		var strip: ColorRect = ColorRect.new()
		strip.position = Vector2(0.0, 0.0)
		strip.size = Vector2(vp.x, vp.y * 0.18)
		strip.color = Color(0.55, 0.90, 1.0, 0.05)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(strip)

		var streaks: CPUParticles2D = CPUParticles2D.new()
		streaks.name = "SubwayStreaks"
		streaks.position = Vector2(-20.0, vp.y * 0.44)
		streaks.amount = 14
		streaks.lifetime = 1.6
		streaks.preprocess = 1.0
		streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		streaks.emission_rect_extents = Vector2(10.0, vp.y * 0.16)
		streaks.direction = Vector2(1.0, 0.0)
		streaks.spread = 2.0
		streaks.gravity = Vector2.ZERO
		streaks.initial_velocity_min = 680.0
		streaks.initial_velocity_max = 920.0
		streaks.scale_amount_min = 2.5
		streaks.scale_amount_max = 4.5
		streaks.color = Color(0.75, 0.95, 1.0, 0.22)
		_arena_fx_root.add_child(streaks)
	elif key.find("cage") != -1:
		# Underground MMA steel cage: harsh tungsten central spotlight + floating industrial embers
		var cone: Polygon2D = Polygon2D.new()
		cone.polygon = PackedVector2Array([
			Vector2(vp.x * 0.42, 0.0),
			Vector2(vp.x * 0.58, 0.0),
			Vector2(vp.x * 0.82, vp.y * 0.88),
			Vector2(vp.x * 0.18, vp.y * 0.88),
		])
		cone.color = Color(1.0, 0.78, 0.45, 0.06)
		_arena_fx_root.add_child(cone)

		var sparks: CPUParticles2D = CPUParticles2D.new()
		sparks.name = "CageEmbers"
		sparks.position = Vector2(vp.x * 0.5, vp.y * 0.85)
		sparks.amount = 18
		sparks.lifetime = 4.2
		sparks.preprocess = 2.0
		sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		sparks.emission_rect_extents = Vector2(vp.x * 0.42, 10.0)
		sparks.direction = Vector2(0.0, -1.0)
		sparks.spread = 25.0
		sparks.gravity = Vector2(0.0, -10.0)
		sparks.initial_velocity_min = 18.0
		sparks.initial_velocity_max = 42.0
		sparks.scale_amount_min = 2.2
		sparks.scale_amount_max = 4.2
		sparks.color = Color(1.0, 0.62, 0.22, 0.38)
		_arena_fx_root.add_child(sparks)
	else:
		# Ring / Colosseum: dual overhead spotlight cones + crowd camera flash overlay (+ golden dust for Colosseum)
		var is_colosseum: bool = key.find("colosseum") != -1
		for idx: int in range(2):
			var cone: Polygon2D = Polygon2D.new()
			var top_x: float = vp.x * (0.28 if idx == 0 else 0.72)
			var bot_l: float = vp.x * (0.10 if idx == 0 else 0.48)
			var bot_r: float = vp.x * (0.52 if idx == 0 else 0.90)
			cone.polygon = PackedVector2Array([
				Vector2(top_x - 24.0, 0.0),
				Vector2(top_x + 24.0, 0.0),
				Vector2(bot_r, vp.y * 0.85),
				Vector2(bot_l, vp.y * 0.85),
			])
			cone.color = Color(1.0, 0.88, 0.55, 0.06) if is_colosseum else Color(1.0, 0.96, 0.85, 0.045)
			_arena_fx_root.add_child(cone)

		if is_colosseum:
			var motes: CPUParticles2D = CPUParticles2D.new()
			motes.name = "ColosseumDust"
			motes.position = Vector2(vp.x * 0.5, vp.y * 0.4)
			motes.amount = 26
			motes.lifetime = 5.5
			motes.preprocess = 2.5
			motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			motes.emission_rect_extents = Vector2(vp.x * 0.48, vp.y * 0.35)
			motes.direction = Vector2(0.15, -0.4)
			motes.spread = 40.0
			motes.gravity = Vector2.ZERO
			motes.initial_velocity_min = 8.0
			motes.initial_velocity_max = 20.0
			motes.scale_amount_min = 2.5
			motes.scale_amount_max = 5.0
			motes.color = Color(1.0, 0.88, 0.52, 0.36)
			_arena_fx_root.add_child(motes)

		_ring_flash_rect = ColorRect.new()
		_ring_flash_rect.position = Vector2.ZERO
		_ring_flash_rect.size = vp
		_ring_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
		_ring_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena_fx_root.add_child(_ring_flash_rect)


func _trigger_ring_crowd_flash() -> void:
	if _ring_flash_rect == null or not is_instance_valid(_ring_flash_rect):
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	_ring_flash_rect.color = Color(1.0, 0.98, 0.92, 0.14)
	var tw: Tween = create_tween()
	tw.tween_property(_ring_flash_rect, "color:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)


func _spawn_hit_sparks(world_pos: Vector2, dir_x: float, spark_color: Color, count: int, speed: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.32
	p.direction = Vector2(dir_x, -0.35).normalized()
	p.spread = 48.0
	p.gravity = Vector2(0.0, 480.0)
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.5
	p.color = spark_color
	_vfx_root.add_child(p)
	p.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


func _spawn_geometric_burst(
	world_pos: Vector2,
	sides: int,
	col: Color,
	max_r: float,
	width: float,
	duration: float
) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var burst: _GeometricBurstVFX = _GeometricBurstVFX.new()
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


func _on_game_over(winner_id: int) -> void:
	if p1_actor == null or p2_actor == null:
		return
	if DisplayServer.get_name() != "headless" and not (SettingsManager != null and SettingsManager.is_reduce_motion()):
		var tw: Tween = create_tween()
		tw.tween_property(self, "scale", Vector2(1.045, 1.045), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if winner_id == 1:
		p1_actor.play_victory()
		p2_actor.play_ko(1.0)
	elif winner_id == 2:
		p2_actor.play_victory()
		p1_actor.play_ko(-1.0)

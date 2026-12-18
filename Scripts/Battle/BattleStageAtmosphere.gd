extends Node

var _host_layer: CanvasLayer = null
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


func setup(p_host_layer: CanvasLayer, p_arena_fx_root: Node2D, p_vfx_root: Node2D) -> void:
	_host_layer = p_host_layer
	_arena_fx_root = p_arena_fx_root
	_vfx_root = p_vfx_root


func get_active_arena() -> String:
	return _active_arena


func setup_arena_atmosphere(arena_name: String) -> void:
	if _arena_fx_root == null or _host_layer == null or DisplayServer.get_name() == "headless":
		return
	for ch: Node in _arena_fx_root.get_children():
		ch.queue_free()
	_ring_flash_rect = null

	_active_arena = arena_name
	var vp: Vector2 = _host_layer.get_viewport().get_visible_rect().size
	var key: String = arena_name.to_lower()

	if key.find("dojo") != -1:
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


func trigger_ring_crowd_flash() -> void:
	if _ring_flash_rect == null or not is_instance_valid(_ring_flash_rect):
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	_ring_flash_rect.color = Color(1.0, 0.98, 0.92, 0.14)
	var tw: Tween = create_tween()
	tw.tween_property(_ring_flash_rect, "color:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)


func spawn_hit_sparks(world_pos: Vector2, dir_x: float, spark_color: Color, count: int, speed: float) -> void:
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


func spawn_foot_dust(world_pos: Vector2, dir_x: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	if SettingsManager != null and SettingsManager.is_reduce_motion():
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos + Vector2(-dir_x * 16.0, -4.0)
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = 7
	p.lifetime = 0.28
	p.direction = Vector2(-dir_x, -0.25).normalized()
	p.spread = 32.0
	p.gravity = Vector2(0.0, 120.0)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = Color(0.85, 0.88, 0.94, 0.45)
	_vfx_root.add_child(p)
	p.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


func spawn_heal_sparkles(world_pos: Vector2) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 14
	p.lifetime = 0.45
	p.direction = Vector2(0.0, -1.0)
	p.spread = 55.0
	p.gravity = Vector2(0.0, -80.0)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 3.5
	p.scale_amount_max = 6.5
	p.color = Color(0.32, 0.95, 0.56, 0.9)
	_vfx_root.add_child(p)
	p.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


func spawn_wall_crack(victim_id: int) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var vp: Vector2 = _vfx_root.get_viewport().get_visible_rect().size
	var is_left: bool = (victim_id == 1)
	var edge_x: float = 16.0 if is_left else (vp.x - 16.0)
	var dir_in: float = 1.0 if is_left else -1.0
	var root: Node2D = Node2D.new()
	root.position = Vector2(edge_x, vp.y * 0.48)
	_vfx_root.add_child(root)

	var offsets: Array[Vector2] = [Vector2(44.0, -56.0), Vector2(68.0, -14.0), Vector2(54.0, 32.0), Vector2(34.0, 68.0)]
	for off: Vector2 in offsets:
		var line: Line2D = Line2D.new()
		line.width = 4.0
		line.default_color = Color(1.0, 0.35, 0.28, 0.92)
		line.add_point(Vector2.ZERO)
		line.add_point(Vector2(off.x * 0.5 * dir_in, off.y * 0.45))
		line.add_point(Vector2(off.x * dir_in, off.y))
		root.add_child(line)

	var tw: Tween = create_tween()
	tw.tween_interval(0.28)
	tw.tween_property(root, "modulate:a", 0.0, 0.36)
	tw.tween_callback(root.queue_free)


func spawn_guard_break_shield(world_pos: Vector2) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	for side: float in [-1.0, 1.0]:
		var half: Polygon2D = Polygon2D.new()
		half.position = world_pos
		half.color = Color(0.45, 0.92, 1.0, 0.92)
		half.polygon = PackedVector2Array([
			Vector2(0.0, -24.0), Vector2(side * 18.0, -16.0),
			Vector2(side * 14.0, 14.0), Vector2(0.0, 24.0)
		])
		_vfx_root.add_child(half)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(half, "position", world_pos + Vector2(side * 46.0, -18.0), 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(half, "rotation_degrees", side * 38.0, 0.28)
		tw.tween_property(half, "modulate:a", 0.0, 0.30).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(half.queue_free)


func spawn_whiff_slash(world_pos: Vector2, dir_x: float) -> void:
	if _vfx_root == null or DisplayServer.get_name() == "headless":
		return
	var line: Line2D = Line2D.new()
	line.width = 4.5
	line.default_color = Color(0.75, 0.95, 1.0, 0.85)
	line.add_point(world_pos + Vector2(-dir_x * 48.0, -18.0))
	line.add_point(world_pos + Vector2(dir_x * 52.0, 16.0))
	_vfx_root.add_child(line)
	var tw: Tween = create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_callback(line.queue_free)


func spawn_geometric_burst(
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

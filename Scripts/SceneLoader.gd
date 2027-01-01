extends CanvasLayer

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer") as AnimationPlayer
@onready var overlay: ColorRect = get_node_or_null("BlackOverlay") as ColorRect

var _shutter: ColorRect = null
var _edge_line: ColorRect = null
var _is_changing: bool = false


func _ready() -> void:
	if overlay:
		overlay.visible = false
		overlay.modulate.a = 0.0
	_build_shutter()


func _build_shutter() -> void:
	_shutter = ColorRect.new()
	_shutter.name = "MonochromeShutter"
	_shutter.color = Color(0.04, 0.04, 0.04, 1.0)
	_shutter.visible = false
	_shutter.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shutter)

	_edge_line = ColorRect.new()
	_edge_line.color = UITheme.ACCENT_CYAN
	_edge_line.anchor_left = 1.0
	_edge_line.anchor_right = 1.0
	_edge_line.anchor_top = 0.0
	_edge_line.anchor_bottom = 1.0
	_edge_line.offset_left = -6.0
	_edge_line.offset_right = 0.0
	_edge_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shutter.add_child(_edge_line)

	var edge_accent: ColorRect = ColorRect.new()
	edge_accent.color = UITheme.FOIL_GOLD
	edge_accent.anchor_left = 1.0
	edge_accent.anchor_right = 1.0
	edge_accent.anchor_top = 0.0
	edge_accent.anchor_bottom = 1.0
	edge_accent.offset_left = -10.0
	edge_accent.offset_right = -6.0
	edge_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shutter.add_child(edge_accent)


func change_scene(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(path)
		return
	if _is_changing:
		return
	_is_changing = true

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_shutter.size = vp_size
	_shutter.position = Vector2(-vp_size.x, 0.0)
	_shutter.visible = true

	var tw_in: Tween = create_tween()
	tw_in.tween_property(_shutter, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	await tw_in.finished

	if AudioManager != null and AudioManager.has_method("set_danger_mode"):
		AudioManager.set_danger_mode(false)
	if GlobalCinematics != null and GlobalCinematics.has_method("reset_visuals"):
		GlobalCinematics.reset_visuals(true)

	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame

	var vp_after: Vector2 = get_viewport().get_visible_rect().size
	_shutter.size = vp_after
	var tw_out: Tween = create_tween()
	tw_out.tween_property(_shutter, "position:x", vp_after.x, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await tw_out.finished

	_shutter.visible = false
	_is_changing = false

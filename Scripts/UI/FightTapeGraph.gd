class_name FightTapeGraph
extends Control

signal clash_selected(clash_idx: int)

var _tape: Dictionary = {}
var _clashes: Array = []
var _total_mom: int = 8
var _turning_point_clash: int = 0
var _selected_idx: int = 0
var _node_xs: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(0, 86)


func set_tape(tape: Dictionary, selected_idx: int = 0) -> void:
	_tape = tape
	_clashes = tape.get("clashes", []) as Array
	_total_mom = maxi(2, int(tape.get("total_mom", 8)))
	_turning_point_clash = int(tape.get("turning_point_clash", 0))
	_selected_idx = clampi(selected_idx, 0, maxi(0, _clashes.size() - 1))
	queue_redraw()


func set_selected_clash(idx: int) -> void:
	if _clashes.is_empty():
		return
	var next_idx: int = clampi(idx, 0, _clashes.size() - 1)
	if next_idx != _selected_idx:
		_selected_idx = next_idx
		queue_redraw()


func _mom_to_norm(mom_val: int) -> float:
	if mom_val <= 0:
		return 0.0
	var mid: float = (float(_total_mom) + 1.0) * 0.5
	var half_span: float = maxf(1.0, (float(_total_mom) - 1.0) * 0.5)
	return clampf((mid - float(mom_val)) / half_span, -1.0, 1.0)


func _draw() -> void:
	var sz: Vector2 = size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return

	var pad_l: float = 34.0
	var pad_r: float = 16.0
	var pad_t: float = 10.0
	var pad_b: float = 10.0
	var plot_w: float = maxf(10.0, sz.x - pad_l - pad_r)
	var plot_h: float = maxf(10.0, sz.y - pad_t - pad_b)
	var mid_y: float = pad_t + plot_h * 0.5

	# Backdrop & half-zone washes
	draw_rect(Rect2(Vector2.ZERO, sz), UITheme.BG_ALT, true)
	draw_rect(Rect2(pad_l, pad_t, plot_w, plot_h * 0.5), Color(UITheme.ACCENT_CYAN.r, UITheme.ACCENT_CYAN.g, UITheme.ACCENT_CYAN.b, 0.06), true)
	draw_rect(Rect2(pad_l, mid_y, plot_w, plot_h * 0.5), Color(UITheme.OFFENCE_COL.r, UITheme.OFFENCE_COL.g, UITheme.OFFENCE_COL.b, 0.06), true)
	draw_rect(Rect2(0.5, 0.5, sz.x - 1.0, sz.y - 1.0), UITheme.BORDER_CYAN, false, 1.5)

	# Dashed neutral centerline
	var dash_x: float = pad_l
	while dash_x < pad_l + plot_w:
		var seg_end: float = minf(dash_x + 6.0, pad_l + plot_w)
		draw_line(Vector2(dash_x, mid_y), Vector2(seg_end, mid_y), Color(0.55, 0.68, 0.82, 0.45), 1.0)
		dash_x += 12.0

	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(6.0, pad_t + 11.0), "P1", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.ACCENT_CYAN)
		draw_string(font, Vector2(10.0, mid_y + 4.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.TEXT_MUTED)
		draw_string(font, Vector2(6.0, pad_t + plot_h - 1.0), "P2", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.OFFENCE_COL)

	_node_xs.clear()
	if _clashes.is_empty():
		if font != null:
			draw_string(font, Vector2(pad_l + 12.0, mid_y + 4.0), "No clash momentum data.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT_MUTED)
		return

	var count: int = _clashes.size()
	var origin_pt: Vector2 = Vector2(pad_l, mid_y)
	var pts: Array[Vector2] = [origin_pt]
	for i: int in range(count):
		var c: Dictionary = _clashes[i] as Dictionary
		var t: float = float(i + 1) / float(count)
		var px: float = pad_l + t * plot_w
		var norm: float = _mom_to_norm(int(c.get("post_mom", 0)))
		var py: float = mid_y - norm * (plot_h * 0.44)
		pts.append(Vector2(px, py))
		_node_xs.append(px)

	# Vertical selection cursor
	if _selected_idx >= 0 and _selected_idx < _node_xs.size():
		var sel_x: float = _node_xs[_selected_idx]
		draw_line(Vector2(sel_x, pad_t), Vector2(sel_x, pad_t + plot_h), Color(1.0, 1.0, 1.0, 0.55), 2.0)

	# Momentum swing polyline segments
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_mid_y: float = (a.y + b.y) * 0.5
		var seg_col: Color = UITheme.ACCENT_CYAN if seg_mid_y <= mid_y else UITheme.OFFENCE_COL
		draw_line(a, b, seg_col, 2.6, true)

	# Origin dot
	draw_circle(origin_pt, 3.0, UITheme.TEXT_MUTED)

	# Clash nodes + event pins
	for i: int in range(count):
		var pt: Vector2 = pts[i + 1]
		var c: Dictionary = _clashes[i] as Dictionary
		var c_num: int = int(c.get("clash", i + 1))
		var is_tp: bool = (c_num == _turning_point_clash)
		var is_sel: bool = (i == _selected_idx)
		var tags: Array = c.get("tags", []) as Array

		var node_col: Color = UITheme.ACCENT_CYAN if pt.y <= mid_y else UITheme.OFFENCE_COL
		var pin_col: Color = Color.TRANSPARENT
		for t_var: Variant in tags:
			var ts: String = str(t_var).to_upper()
			if ts == "WALL CRUSH" or ts == "KO":
				pin_col = Color(1.0, 0.25, 0.25)
				break
			elif ts == "PARRY":
				pin_col = UITheme.FOIL_GOLD
			elif ts == "REVERSAL" and pin_col == Color.TRANSPARENT:
				pin_col = Color(0.25, 0.96, 0.82)
			elif ts == "GUARD BREAK" and pin_col == Color.TRANSPARENT:
				pin_col = Color(1.0, 0.56, 0.16)

		if "SUPER" in tags:
			draw_arc(pt, 7.5, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.85), 1.5)

		if is_tp:
			var r: float = 6.5
			var diamond: PackedVector2Array = PackedVector2Array([
				pt + Vector2(0.0, -r),
				pt + Vector2(r, 0.0),
				pt + Vector2(0.0, r),
				pt + Vector2(-r, 0.0),
			])
			draw_colored_polygon(diamond, UITheme.FOIL_GOLD)
		else:
			draw_circle(pt, 4.8 if is_sel else 3.8, pin_col if pin_col != Color.TRANSPARENT else node_col)

		if is_sel:
			draw_arc(pt, 8.5, 0.0, TAU, 20, Color.WHITE, 2.0)


func _gui_input(event: InputEvent) -> void:
	if _node_xs.is_empty():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var best_idx: int = 0
			var best_dist: float = INF
			for i: int in range(_node_xs.size()):
				var d: float = absf(_node_xs[i] - mb.position.x)
				if d < best_dist:
					best_dist = d
					best_idx = i
			set_selected_clash(best_idx)
			clash_selected.emit(best_idx)
			accept_event()

extends RefCounted
class_name SF6Widgets


class SkewBar extends Control:
	var ratio: float = 1.0:
		set(v):
			ratio = v
			queue_redraw()
	var ghost_ratio: float = 1.0:
		set(v):
			ghost_ratio = v
			queue_redraw()
	var preview_ratio: float = -1.0:
		set(v):
			preview_ratio = v
			queue_redraw()
	var fill_color: Color = Color("c8ff2e"):
		set(v):
			fill_color = v
			queue_redraw()
	var ghost_color: Color = Color(1.0, 1.0, 1.0, 0.85):
		set(v):
			ghost_color = v
			queue_redraw()
	var bg_color: Color = Color(0.06, 0.07, 0.10, 0.90)
	var border_color: Color = Color(1.0, 1.0, 1.0, 0.14)
	var skew_px: float = 12.0
	var drain_from_left: bool = false

	func _make_poly(r: float) -> PackedVector2Array:
		var w: float = size.x
		var h: float = size.y
		var sk: float = minf(skew_px, w * 0.4)
		var fw: float = (w - sk) * clampf(r, 0.0, 1.0)
		if drain_from_left:
			var x0: float = (w - sk) - fw
			return PackedVector2Array([
				Vector2(x0 + sk, 0.0), Vector2(w, 0.0), Vector2(w - sk, h), Vector2(x0, h)
			])
		return PackedVector2Array([
			Vector2(sk, 0.0), Vector2(sk + fw, 0.0), Vector2(fw, h), Vector2(0.0, h)
		])

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return
		var sk: float = minf(skew_px, w * 0.4)
		var bg_pts: PackedVector2Array = PackedVector2Array([
			Vector2(sk, 0.0), Vector2(w, 0.0), Vector2(w - sk, h), Vector2(0.0, h)
		])
		draw_colored_polygon(bg_pts, bg_color)

		# Ghost damage trail behind main fill
		var gr: float = clampf(ghost_ratio, 0.0, 1.0)
		var rr: float = clampf(ratio, 0.0, 1.0)
		if gr > rr + 0.002:
			draw_colored_polygon(_make_poly(gr), ghost_color)

		# Main fill
		if rr > 0.001:
			var f_pts: PackedVector2Array = _make_poly(rr)
			draw_colored_polygon(f_pts, fill_color)
			var sh_pts: PackedVector2Array = PackedVector2Array([
				f_pts[0], f_pts[1],
				Vector2(f_pts[1].x - sk * 0.25, h * 0.25),
				Vector2(f_pts[0].x - sk * 0.25, h * 0.25),
			])
			draw_colored_polygon(sh_pts, Color(1.0, 1.0, 1.0, 0.22))

		# Cost-preview overlay (e.g. Heavy Rage HP cost)
		if preview_ratio >= 0.0:
			var pr: float = clampf(preview_ratio, 0.0, 1.0)
			if pr < rr - 0.002:
				var pv_full: PackedVector2Array = _make_poly(rr)
				var pv_rem: PackedVector2Array = _make_poly(pr)
				var pv_poly: PackedVector2Array
				if drain_from_left:
					pv_poly = PackedVector2Array([pv_full[0], pv_rem[0], pv_rem[3], pv_full[3]])
				else:
					pv_poly = PackedVector2Array([pv_rem[1], pv_full[1], pv_full[2], pv_rem[2]])
				draw_colored_polygon(pv_poly, Color(1.0, 0.28, 0.35, 0.72))

		bg_pts.append(bg_pts[0])
		draw_polyline(bg_pts, border_color, 1.5, true)


class PipsBar extends Control:
	var count: int = 4:
		set(v):
			count = v
			queue_redraw()
	var filled: int = 3:
		set(v):
			filled = v
			queue_redraw()
	var preview_filled: int = -1:
		set(v):
			preview_filled = v
			queue_redraw()
	var fill_color: Color = Color("00e5ff"):
		set(v):
			fill_color = v
			queue_redraw()
	var empty_color: Color = Color(0.10, 0.12, 0.18, 0.85)
	var preview_spend_color: Color = Color(1.0, 0.78, 0.20, 0.82)
	var skew_px: float = 7.0
	var gap_px: float = 5.0
	var align_right: bool = false

	func _draw() -> void:
		if count <= 0 or size.x <= 2.0 or size.y <= 2.0:
			return
		var w: float = size.x
		var h: float = size.y
		var sk: float = minf(skew_px, h)
		var seg_w: float = (w - sk - gap_px * float(count - 1)) / float(count)
		if seg_w <= 1.0:
			return
		for i: int in range(count):
			var idx: int = (count - 1 - i) if align_right else i
			var x: float = float(i) * (seg_w + gap_px)
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(x + sk, 0.0),
				Vector2(x + sk + seg_w, 0.0),
				Vector2(x + seg_w, h),
				Vector2(x, h),
			])
			var col: Color = empty_color
			if idx < filled:
				if preview_filled >= 0 and preview_filled < filled and idx >= preview_filled:
					col = preview_spend_color
				else:
					col = fill_color
			draw_colored_polygon(pts, col)
			pts.append(pts[0])
			draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.18), 1.0, true)


class MomentumStrip extends Control:
	var active_slot: int = 0:
		set(v):
			active_slot = v
			queue_redraw()
	var total_slots: int = 8:
		set(v):
			total_slots = maxi(1, v)
			queue_redraw()
	var p1_max: int = 4:
		set(v):
			p1_max = v
			queue_redraw()
	var preview_slot: int = 0:
		set(v):
			preview_slot = v
			queue_redraw()
	var preview_warning: bool = false:
		set(v):
			preview_warning = v
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0 or total_slots <= 0:
			return
		var gap: float = 4.0
		var seg_w: float = (w - gap * float(total_slots - 1)) / float(total_slots)
		for i: int in range(total_slots):
			var slot_num: int = i + 1
			var x: float = float(i) * (seg_w + gap)
			var is_active: bool = (slot_num == active_slot)
			var is_preview: bool = (preview_slot > 0 and slot_num == preview_slot)
			var col: Color
			if is_active:
				col = Color("c8ff2e")
			elif slot_num <= p1_max:
				col = Color(1.0, 0.16, 0.43, 0.30)
			else:
				col = Color(0.0, 0.90, 1.0, 0.30)
			var y_pos: float = 0.0 if (is_active or is_preview) else 2.0
			var seg_h: float = h if (is_active or is_preview) else maxf(1.0, h - 4.0)
			draw_rect(Rect2(x, y_pos, seg_w, seg_h), col, true)
			if is_preview:
				var pcol: Color = Color(1.0, 0.25, 0.25, 1.0) if preview_warning else Color(1.0, 0.88, 0.25, 1.0)
				draw_rect(Rect2(x, 0.0, seg_w, h), pcol, false, 2.0)
			elif is_active:
				draw_rect(Rect2(x, 0.0, seg_w, h), Color.WHITE, false, 1.5)

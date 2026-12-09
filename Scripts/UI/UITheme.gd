extends RefCounted
class_name UITheme

const BG_PANEL: Color = Color(0.038, 0.050, 0.095, 0.92)
const BG_ALT: Color = Color(0.022, 0.030, 0.060, 0.96)
const BG_BTN: Color = Color(0.045, 0.065, 0.120, 0.95)
const BG_BTN_HOVER: Color = Color(0.085, 0.130, 0.230, 0.98)
const BORDER_CYAN: Color = Color(0.0, 0.76, 0.90, 0.72)
const ACCENT_CYAN: Color = Color(0.0, 0.86, 0.98, 1.0)
const OFFENCE_COL: Color = Color(0.95, 0.18, 0.45, 1.0)
const DEFENCE_COL: Color = Color(0.0, 0.74, 0.95, 1.0)
const FOIL_GOLD: Color = Color(0.98, 0.72, 0.10, 1.0)
const SHADOW_GLOW: Color = Color(0.0, 0.70, 0.90, 0.14)
const TEXT_PRIMARY: Color = Color(0.90, 0.94, 0.99, 1.0)
const TEXT_MUTED: Color = Color(0.50, 0.62, 0.74, 1.0)


static func make_panel_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_PANEL,
	pad_x: int = 12,
	pad_y: int = 8
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.shadow_color = SHADOW_GLOW
	s.shadow_size = 8
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_button_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_BTN,
	pad_x: int = 10,
	pad_y: int = 6
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.shadow_color = Color(border_col.r, border_col.g, border_col.b, 0.18)
	s.shadow_size = 5
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_pill_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_PANEL,
	radius: int = 10,
	pad_x: int = 12,
	pad_y: int = 4
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(border_col.r, border_col.g, border_col.b, 0.16)
	s.shadow_size = 4
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s

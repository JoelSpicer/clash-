extends RefCounted
class_name UITheme

## Single-source-of-truth SF6 Broadcast Palette.
## Edit these hex values (or call UITheme.set_accent()) to reskin the entire UI instantly.
static var PALETTE: Dictionary = {
	"bg": Color("0d0f14"),
	"surface": Color("141821"),
	"surface_alt": Color("1b202c"),
	"border_subtle": Color(1.0, 1.0, 1.0, 0.16),
	"accent": Color("c8ff2e"),       # Volt Lime focus accent
	"offence": Color("ff2a6d"),      # Magenta
	"defence": Color("00e5ff"),      # Cyan
	"super": Color("ffd036"),        # Gold
	"text_primary": Color("f5f7fa"),
	"text_muted": Color("8b95a5"),
}

const BG_PANEL: Color = Color(0.078, 0.094, 0.129, 0.94)
const BG_ALT: Color = Color(0.051, 0.059, 0.078, 0.97)
const BG_BTN: Color = Color(0.078, 0.094, 0.129, 0.96)
const BG_BTN_HOVER: Color = Color(0.114, 0.137, 0.188, 0.99)
const BORDER_CYAN: Color = Color(1.0, 1.0, 1.0, 0.18)
const ACCENT_CYAN: Color = Color("00e5ff")
const ACCENT_VOLT: Color = Color("c8ff2e")
const OFFENCE_COL: Color = Color("ff2a6d")
const DEFENCE_COL: Color = Color("00e5ff")
const FOIL_GOLD: Color = Color("ffd036")
const SHADOW_GLOW: Color = Color(0.0, 0.0, 0.0, 0.48)
const TEXT_PRIMARY: Color = Color("f5f7fa")
const TEXT_MUTED: Color = Color("8b95a5")

const DISPLAY_FONT_PATH: String = "res://Art/Fonts/Oswald-VariableFont_wght.ttf"
static var _display_font: Font = null


static func accent() -> Color:
	return PALETTE.get("accent", ACCENT_VOLT) as Color


static func set_accent(col: Color) -> void:
	PALETTE["accent"] = col


static func get_color(key: String, fallback: Color = Color.WHITE) -> Color:
	return PALETTE.get(key, fallback) as Color


static func get_display_font() -> Font:
	if _display_font == null and ResourceLoader.exists(DISPLAY_FONT_PATH):
		_display_font = load(DISPLAY_FONT_PATH) as Font
	return _display_font


static func apply_display_font(ctrl: Control, font_size: int = -1) -> void:
	if ctrl == null:
		return
	var f: Font = get_display_font()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	if font_size > 0:
		ctrl.add_theme_font_size_override("font_size", font_size)


static func make_sf6_box(
	bg_col: Color = BG_PANEL,
	accent_col: Color = BORDER_CYAN,
	b_bottom: int = 0,
	b_left: int = 0,
	pad_x: int = 12,
	pad_y: int = 8
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = accent_col
	s.border_width_bottom = b_bottom
	s.border_width_left = b_left
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_sf6_tab_style(is_active: bool, accent_col: Color = ACCENT_VOLT, pad_x: int = 12, pad_y: int = 5) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(accent_col.r * 0.10, accent_col.g * 0.10, accent_col.b * 0.10, 0.85) if is_active else Color(0.0, 0.0, 0.0, 0.0)
	s.border_color = accent_col if is_active else Color(1.0, 1.0, 1.0, 0.12)
	s.border_width_bottom = 3 if is_active else 1
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_panel_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_PANEL,
	pad_x: int = 12,
	pad_y: int = 8
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.border_width_left = 3
	s.border_width_right = 0
	s.border_width_top = 0
	s.border_width_bottom = 2
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_button_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_BTN,
	pad_x: int = 12,
	pad_y: int = 6
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.border_width_left = 3
	s.border_width_right = 0
	s.border_width_top = 0
	s.border_width_bottom = 2
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 2)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_primary_cta_style(accent_col: Color = ACCENT_VOLT, pad_x: int = 18, pad_y: int = 9) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(accent_col.r * 0.18, accent_col.g * 0.18, accent_col.b * 0.10, 0.96)
	s.border_color = accent_col
	s.border_width_left = 4
	s.border_width_bottom = 3
	s.set_corner_radius_all(2)
	s.shadow_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.28)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 2)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_card_art_frame_style(border_col: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.06, 0.09, 0.92)
	s.border_color = Color(border_col.r, border_col.g, border_col.b, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 3
	s.content_margin_right = 3
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


static func make_pill_style(
	border_col: Color = BORDER_CYAN,
	bg_col: Color = BG_PANEL,
	radius: int = 2,
	pad_x: int = 8,
	pad_y: int = 2
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.border_width_left = 2
	s.border_width_bottom = 1
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func apply_primary_cta(btn: Button, accent_col: Color = ACCENT_VOLT, font_size: int = 16) -> void:
	if btn == null:
		return
	apply_display_font(btn, font_size)
	var normal: StyleBoxFlat = make_primary_cta_style(accent_col, 18, 9)
	var hover: StyleBoxFlat = make_primary_cta_style(accent_col, 18, 9)
	hover.bg_color = Color(accent_col.r * 0.28, accent_col.g * 0.28, accent_col.b * 0.14, 0.99)
	hover.shadow_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.42)
	hover.shadow_size = 12
	var pressed: StyleBoxFlat = make_primary_cta_style(accent_col, 18, 9)
	pressed.bg_color = Color(accent_col.r * 0.12, accent_col.g * 0.12, accent_col.b * 0.06, 0.99)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", accent_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", accent_col)


static func apply_sf6_tab(btn: Button, is_active: bool, accent_col: Color = ACCENT_VOLT, font_size: int = 12, pad_x: int = 12, pad_y: int = 5) -> void:
	if btn == null:
		return
	apply_display_font(btn, font_size)
	var normal: StyleBoxFlat = make_sf6_tab_style(is_active, accent_col, pad_x, pad_y)
	var hover: StyleBoxFlat = make_sf6_tab_style(true, accent_col, pad_x, pad_y)
	hover.bg_color = Color(accent_col.r * 0.14, accent_col.g * 0.14, accent_col.b * 0.10, 0.90)
	var pressed: StyleBoxFlat = make_sf6_tab_style(true, accent_col, pad_x, pad_y)
	pressed.bg_color = Color(accent_col.r * 0.22, accent_col.g * 0.22, accent_col.b * 0.12, 0.95)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", accent_col if is_active else get_color("text_muted", TEXT_MUTED))
	btn.add_theme_color_override("font_hover_color", get_color("text_primary", TEXT_PRIMARY))
	btn.add_theme_color_override("font_pressed_color", accent_col)


static func apply_sf6_button(btn: Button, border_col: Color = BORDER_CYAN, font_size: int = -1, pad_x: int = 12, pad_y: int = 6) -> void:
	if btn == null:
		return
	if font_size > 0:
		apply_display_font(btn, font_size)
	var acc: Color = accent()
	var normal: StyleBoxFlat = make_button_style(border_col, get_color("surface", BG_BTN), pad_x, pad_y)
	var hover: StyleBoxFlat = make_button_style(acc, get_color("surface_alt", BG_BTN_HOVER), pad_x, pad_y)
	hover.shadow_color = Color(acc.r, acc.g, acc.b, 0.22)
	var pressed: StyleBoxFlat = make_button_style(acc, get_color("bg", BG_ALT), pad_x, pad_y)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", get_color("text_primary", TEXT_PRIMARY))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", acc)


static func apply_sf6_card(
	panel: PanelContainer,
	accent_col: Color = BORDER_CYAN,
	b_left: int = 3,
	b_bottom: int = 2,
	pad_x: int = 12,
	pad_y: int = 10
) -> void:
	if panel == null:
		return
	var s: StyleBoxFlat = make_sf6_box(get_color("surface", BG_PANEL), accent_col, b_bottom, b_left, pad_x, pad_y)
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", s)

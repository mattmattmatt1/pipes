class_name AppTheme
extends RefCounted

const BG := Color("0B1220")
const SURFACE := Color("151D2E")
const SURFACE_2 := Color("1B2538")
const TILE := Color("141C2C")
const TILE_FILL := Color("123044")
const PIPE := Color("E8A04A")
const PIPE_HI := Color("FFD08A")
const PIPE_SH := Color("8A5A20")
const WATER := Color("3DD6F5")
const WATER_GLOW := Color("7AE8FF")
const ACCENT := Color("5B8CFF")
const GOOD := Color("3DDC97")
const TEXT := Color("F4F7FB")
const MUTED := Color("8B97AD")
const DANGER := Color("FF6B7A")
const GOLD := Color("F5C542")

const FONT_REG := preload("res://assets/fonts/Outfit-Regular.ttf")
const FONT_SEMI := preload("res://assets/fonts/Outfit-SemiBold.ttf")
const FONT_BOLD := preload("res://assets/fonts/Outfit-Bold.ttf")


static func safe_margins(ctrl: Control) -> Rect2:
	var wa := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return Rect2(32, 48, ctrl.size.x - 64, ctrl.size.y - 96)
	var sx := ctrl.size.x / float(win.x)
	var sy := ctrl.size.y / float(win.y)
	var left := maxf(32.0, wa.position.x * sx)
	var top := maxf(48.0, wa.position.y * sy)
	var right := maxf(32.0, (win.x - wa.end.x) * sx)
	var bottom := maxf(40.0, (win.y - wa.end.y) * sy)
	return Rect2(left, top, ctrl.size.x - left - right, ctrl.size.y - top - bottom)


static func apply_label(l: Label, size_px: int, color: Color = TEXT, bold: bool = false) -> void:
	l.add_theme_font_override("font", FONT_BOLD if bold else FONT_SEMI)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func make_label(text: String, size_px: int, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	apply_label(l, size_px, color, bold)
	return l


static func _btn_style(bg: Color, border: Color, radius: int = 28) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(2)
	sb.border_color = border
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	return sb


static func style_button(b: Button, primary: bool = true) -> void:
	b.custom_minimum_size = Vector2(0, 112)
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 40)
	if primary:
		b.add_theme_color_override("font_color", BG)
		b.add_theme_color_override("font_hover_color", BG)
		b.add_theme_color_override("font_pressed_color", BG)
		b.add_theme_stylebox_override("normal", _btn_style(WATER, WATER_GLOW))
		b.add_theme_stylebox_override("hover", _btn_style(WATER_GLOW, Color.WHITE))
		b.add_theme_stylebox_override("pressed", _btn_style(WATER.darkened(0.12), WATER))
		b.add_theme_stylebox_override("focus", _btn_style(WATER, Color.WHITE))
	else:
		b.add_theme_color_override("font_color", TEXT)
		b.add_theme_color_override("font_hover_color", TEXT)
		b.add_theme_color_override("font_pressed_color", TEXT)
		b.add_theme_stylebox_override("normal", _btn_style(SURFACE_2, Color("2A354C")))
		b.add_theme_stylebox_override("hover", _btn_style(Color("222C42"), ACCENT))
		b.add_theme_stylebox_override("pressed", _btn_style(Color("121A2A"), ACCENT))
		b.add_theme_stylebox_override("focus", _btn_style(SURFACE_2, ACCENT))
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("disabled", _btn_style(Color("1A2130"), Color("2A354C")))


static func make_button(text: String, primary: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, primary)
	return b


static func make_icon_button(caption: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(104, 104)
	b.add_theme_font_override("font", FONT_SEMI)
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_stylebox_override("normal", _btn_style(SURFACE_2, Color("2A354C"), 24))
	b.add_theme_stylebox_override("hover", _btn_style(Color("222C42"), ACCENT, 24))
	b.add_theme_stylebox_override("pressed", _btn_style(Color("121A2A"), ACCENT, 24))
	b.add_theme_stylebox_override("focus", _btn_style(SURFACE_2, ACCENT, 24))
	return b


static func panel_style(radius: int = 32) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SURFACE
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(2)
	sb.border_color = Color("2A354C")
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	return sb

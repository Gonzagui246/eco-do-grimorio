# Estilo da interface: madeira escura com moldura dourada (sem texturas, tudo em StyleBox).
class_name UIStyle

const GOLD := Color(0.93, 0.72, 0.32)
const GOLD_DIM := Color(0.62, 0.46, 0.22)
const WOOD := Color(0.17, 0.11, 0.09, 0.96)
const WOOD2 := Color(0.25, 0.16, 0.12, 0.96)
const INK := Color(0.98, 0.93, 0.82)
const INK_DIM := Color(0.78, 0.7, 0.58)

static func box(bg: Color, border := GOLD, bw := 2, radius := 12, shadow := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = shadow
	s.set_content_margin_all(12)
	s.anti_aliasing = true
	return s

static func label(text: String, size := 16, color := INK, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.03, 0.9))
		l.add_theme_constant_override("outline_size", 4)
	return l

static func button(text: String, size := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK_DIM)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", Color(0.15, 0.08, 0.05))
	b.add_theme_stylebox_override("normal", box(WOOD2, GOLD_DIM, 1, 10, 0))
	b.add_theme_stylebox_override("hover", box(Color(0.35, 0.22, 0.14, 0.98), GOLD, 2, 10, 0))
	var pr := box(GOLD, GOLD, 2, 10, 0)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	return b

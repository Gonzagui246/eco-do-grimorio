## Menu inicial e de pausa.
class_name Menu
extends CanvasLayer

signal escolheu(opcao: String)

var _caixa: VBoxContainer
var _fundo: ColorRect


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fundo = ColorRect.new()
	_fundo.color = Color(0, 0, 0, 0.35)
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fundo)
	_caixa = VBoxContainer.new()
	_caixa.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_caixa.offset_left = 150
	_caixa.offset_right = 900
	_caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	_caixa.add_theme_constant_override("separation", 6)
	add_child(_caixa)
	hide()


func abrir(titulo: String, sub: String, opcoes: Dictionary) -> void:
	for c in _caixa.get_children():
		c.queue_free()
	_letra(titulo, 110, "400-normal", Interface.CLARO)
	_letra(sub, 36, "400-italic", Color(Interface.CLARO, 0.8))
	var vao := Control.new()
	vao.custom_minimum_size.y = 46
	_caixa.add_child(vao)
	var primeiro: Button = null
	for o: String in opcoes:
		var b := Button.new()
		b.text = opcoes[o]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_override("font", load(Interface.FONTE % "500-normal"))
		b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", Color(Interface.CLARO, 0.72))
		for e in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(e, Interface.OURO)
		for e in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func() -> void:
			hide()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			escolheu.emit(o))
		_caixa.add_child(b)
		if not primeiro:
			primeiro = b
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	primeiro.grab_focus()


func _letra(texto: String, tam: int, fonte: String, cor: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", load(Interface.FONTE % fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	_caixa.add_child(l)

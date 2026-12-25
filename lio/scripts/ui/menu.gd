## Menu inicial e de pausa.
class_name Menu
extends CanvasLayer

signal escolheu(opcao: String)

var _caixa: VBoxContainer
var _fundo: ColorRect
var _controles: GridContainer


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


## Os controles, à direita: teclado e mouse numa coluna, controle na outra.
func _mostra_controles() -> void:
	_controles = GridContainer.new()
	_controles.columns = 3
	_controles.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_controles.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_controles.grow_vertical = Control.GROW_DIRECTION_BOTH
	_controles.offset_right = -110
	_controles.add_theme_constant_override("h_separation", 38)
	_controles.add_theme_constant_override("v_separation", 5)
	for l: Array in [["", "teclado e mouse", "controle"]] + Controles.NA_PAUSA:
		for i in 3:
			var t := Label.new()
			t.text = l[i]
			t.add_theme_font_override("font", load(Interface.FONTE % ("500-normal" if i == 1 and l[0] != "" else "400-italic")))
			t.add_theme_font_size_override("font_size", 21)
			t.add_theme_color_override("font_color", Color(Interface.OURO, 0.75) if l[0] == "" else Color(Interface.CLARO, [0.72, 1.0, 0.60][i]))
			_controles.add_child(t)
	add_child(_controles)


func abrir(titulo: String, sub: String, opcoes: Dictionary, com_controles := false, colunas := 1) -> void:
	if is_instance_valid(_controles):
		_controles.queue_free()
	if com_controles and not Interface.toque:
		_mostra_controles()
	_fundo.color.a = 0.66 if com_controles else 0.35
	for c in _caixa.get_children():
		c.queue_free()
	_letra(titulo, 110 if colunas == 1 else 72, "400-normal", Interface.CLARO)
	_letra(sub, 36, "400-italic", Color(Interface.CLARO, 0.8))
	var vao := Control.new()
	vao.custom_minimum_size.y = 46
	_caixa.add_child(vao)
	var onde: Container = _caixa
	if colunas > 1:                         # lista comprida: em colunas e com letra menor
		var g := GridContainer.new()
		g.columns = colunas
		g.add_theme_constant_override("h_separation", 90)
		g.add_theme_constant_override("v_separation", 14 if Interface.toque else 4)
		_caixa.add_child(g)
		onde = g
	var primeiro: Button = null
	for o: String in opcoes:
		var b := Button.new()
		b.text = opcoes[o]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_override("font", load(Interface.FONTE % "500-normal"))
		b.add_theme_font_size_override("font_size", (34 if colunas == 1 else 28) + (14 if Interface.toque and colunas == 1 else 0))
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
		onde.add_child(b)
		if not primeiro:
			primeiro = b
	if colunas > 1:                         # as setas andam pela grade; sozinho, o Godot escolhe o botão mais perto e erra a linha
		var n := onde.get_child_count()
		for i in n:
			var b: Button = onde.get_child(i)
			b.focus_neighbor_right = b.get_path_to(onde.get_child(i + 1 if i % colunas < colunas - 1 and i + 1 < n else i))
			b.focus_neighbor_left = b.get_path_to(onde.get_child(i - 1 if i % colunas > 0 else i))
			b.focus_neighbor_bottom = b.get_path_to(onde.get_child(i + colunas if i + colunas < n else i))
			b.focus_neighbor_top = b.get_path_to(onde.get_child(i - colunas if i >= colunas else i))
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

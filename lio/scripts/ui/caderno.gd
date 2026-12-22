## O caderno do Lio (Tab): golpes para aprender com experiência, poderes do cajado e o que ele carrega.
## À direita, o próprio Lio mostra o golpe escolhido.
class_name Caderno
extends CanvasLayer

signal fechou

const ABAS := {"golpes": "Golpes", "poderes": "Poderes", "pertences": "Pertences", "escritos": "Escritos"}
const TECLAS := {"L": "botão esquerdo", "P": "Q", "F": "F"}

var lio: PlayerController
var _aba := "golpes"
var _item := ""
var _abas := HBoxContainer.new()
var _lista := VBoxContainer.new()
var _nome: Label
var _texto: Label
var _teclas := HBoxContainer.new()
var _acao: Button
var _saldo: Label
var _palco: SubViewport
var _anim: AnimationPlayer
var _osso_cajado: BoneAttachment3D
var _espera := 0.0


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0.012, 0.014, 0.020, 0.93)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_montar_palco()
	_abas.position = Vector2(120, 70)
	_abas.add_theme_constant_override("separation", 44)
	add_child(_abas)
	for a: String in ABAS:
		var b := _botao(ABAS[a], 40)
		b.pressed.connect(_abrir_aba.bind(a))
		b.set_meta("aba", a)
		_abas.add_child(b)
	_saldo = _letra(24, "400-italic", Interface.OURO)
	_saldo.position = Vector2(122, 132)
	add_child(_saldo)
	_lista.position = Vector2(120, 190)
	_lista.custom_minimum_size.x = 520
	_lista.add_theme_constant_override("separation", 1)
	add_child(_lista)
	var lado := VBoxContainer.new()
	lado.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	lado.offset_left = -760
	lado.offset_right = -110
	lado.offset_top = -250
	lado.offset_bottom = -60
	lado.add_theme_constant_override("separation", 8)
	add_child(lado)
	_nome = _letra(44, "500-normal", Interface.CLARO)
	_texto = _letra(24, "400-normal", Color(Interface.CLARO, 0.82))
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(640, 62)
	_teclas.add_theme_constant_override("separation", 8)
	_acao = _botao("", 28)
	_acao.pressed.connect(_agir)
	for n: Control in [_nome, _teclas, _texto, _acao]:
		lado.add_child(n)
	hide()


func _letra(tam: int, fonte: String, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(Interface.FONTE % fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _botao(texto: String, tam: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", load(Interface.FONTE % "500-normal"))
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_color_override("font_color", Color(Interface.CLARO, 0.55))
	for e in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(e, Interface.OURO)
	b.add_theme_color_override("font_disabled_color", Color(Interface.CLARO, 0.30))
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	return b


## Um Lio à parte, numa luz de lamparina, que repete o golpe.
func _montar_palco() -> void:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 640
	c.offset_bottom = -200
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_palco = SubViewport.new()
	_palco.own_world_3d = true
	_palco.transparent_bg = true
	_palco.msaa_3d = Viewport.MSAA_4X
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c.add_child(_palco)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.35, 0.45, 0.65)
	amb.environment.ambient_light_energy = 0.35
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_palco.add_child(amb)
	for l: Array in [[Vector3(1.6, 1.9, 1.7), Color(1.0, 0.62, 0.30), 5.0], [Vector3(-2.0, 2.4, -1.4), Color(0.45, 0.62, 1.0), 6.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 7.0
		_palco.add_child(o)
	var cam := Camera3D.new()
	cam.fov = 25
	_palco.add_child(cam)
	cam.look_at_from_position(Vector3(3.6, 1.5, 4.6), Vector3(0, 1.05, 0))


func _por_o_lio_no_palco() -> void:
	if _anim:
		return
	var modelo: Node3D = preload("res://assets/characters/lio/lio.glb").instantiate()
	modelo.set_script(preload("res://scripts/player/character_model.gd"))
	_palco.add_child(modelo)
	_anim = modelo.find_child("AnimationPlayer", true, false)
	_osso_cajado = BoneAttachment3D.new()
	(modelo.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(_osso_cajado)
	_osso_cajado.bone_name = "Cajado"
	_osso_cajado.add_child(lio.get_node("Equipment/Staff/Cajado").duplicate())
	_osso_cajado.get_child(0).visible = true


func abrir() -> void:
	_por_o_lio_no_palco()
	_palco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_abrir_aba(_aba)


func fechar() -> void:
	hide()
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fechou.emit()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("caderno") or e.is_action_pressed("soltar_mouse"):
		get_viewport().set_input_as_handled()
		fechar()
	elif e.is_action_pressed("poder_seguinte") or e.is_action_pressed("poder_anterior"):
		if e is InputEventMouseButton:
			return
		var k := ABAS.keys()
		_abrir_aba(k[posmod(k.find(_aba) + (1 if e.is_action_pressed("poder_seguinte") else -1), k.size())])


func _process(dt: float) -> void:
	if not visible or not _anim:
		return
	if not _anim.is_playing():
		_espera -= dt
		if _espera <= 0.0:
			_mostra()


func _abrir_aba(a: String) -> void:
	_aba = a
	for b: Button in _abas.get_children():
		b.add_theme_color_override("font_color", Interface.OURO if b.get_meta("aba") == a else Color(Interface.CLARO, 0.45))
	_encher()


func _encher() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	_saldo.text = "%d de experiência" % Progresso.experiencia if _aba == "golpes" else "O que está aceso no cajado" if _aba == "poderes" else "O que ele carrega" if _aba == "pertences" else "O que ele achou para ler"
	var itens: Array = []
	match _aba:
		"golpes": itens = Golpes.LISTA.map(func(l: Array) -> String: return l[0])
		"poderes": itens = Progresso.poderes + (["mago"] if Progresso.especial else [])
		"escritos": itens = Progresso.escritos
		"pertences": itens = Progresso.pertences.keys().filter(func(i: String) -> bool: return Progresso.tem(i) > 0)
	var primeiro: Button = null
	for i: String in itens:
		var b := _botao(_rotulo(i), 29)
		b.focus_entered.connect(_escolhe.bind(i))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(_agir)
		if _aba == "golpes" and not Progresso.sabe(Golpes.de(i)):
			b.add_theme_color_override("font_color", Color(Interface.CLARO, 0.32))
		_lista.add_child(b)
		if not primeiro or i == _item:
			primeiro = b
	if primeiro:
		primeiro.grab_focus()
	else:
		_item = ""
		_detalhe("", {"poderes": "O cajado está apagado. É só um pedaço de madeira partido.", "pertences": "Os bolsos estão vazios.", "escritos": "Nenhum papel ainda."}.get(_aba, ""), [], "")
		_mostra()


func _rotulo(i: String) -> String:
	match _aba:
		"golpes":
			var g := Golpes.de(i)
			return Golpes.FICHAS[g].nome + ("" if Progresso.sabe(g) else "     %d" % Golpes.FICHAS[g].preco)
		"poderes":
			return "%s   %s" % ["X" if i == "mago" else str(Progresso.poderes.find(i) + 1), _poder(i).nome]
		"escritos":
			return Folha.dados(i).nome
	return "%s   %d" % [Progresso.PERTENCES[i].nome, Progresso.tem(i)]


static func _poder(i: String) -> Dictionary:
	return Poderes.GIGANTE[i] if Poderes.GIGANTE.has(i) else Poderes.FICHAS[i]


func _escolhe(i: String) -> void:
	var mudou := i != _item
	_item = i
	match _aba:
		"golpes":
			var g := Golpes.de(i)
			var preco: int = Golpes.FICHAS[g].preco
			var sabe := Progresso.sabe(g)
			var botoes: Array = {"corre": ["correndo", "+", TECLAS.L], "esquiva": ["Espaço", "e logo", TECLAS.L]}.get(i, Array(i.split("")).map(func(t: String) -> String: return TECLAS[t]))
			_detalhe(Golpes.FICHAS[g].nome, (Golpes.LISTA.filter(func(l: Array) -> bool: return l[0] == i)[0] as Array)[1], botoes,
				"" if sabe else "Aprender por %d" % preco if Progresso.experiencia >= preco else "Faltam %d de experiência" % (preco - Progresso.experiencia))
			_acao.disabled = Progresso.experiencia < preco
		"poderes":
			_detalhe(_poder(i).nome, _poder(i).texto, ["X" if i == "mago" else "F"], "Acender no cajado" if Progresso.poder != i and i != "mago" else "")
		"escritos":
			_detalhe(Folha.dados(i).nome, {"senhor": "Da casa do senhor na mata.", "avo": "Do avô. Estava debaixo do piso."}[Folha.dados(i).dono], [], "Ler")
		"pertences":
			_detalhe(Progresso.PERTENCES[i].nome, Progresso.PERTENCES[i].texto, [], "Usar" if Progresso.PERTENCES[i].usa else "")
	if mudou:
		_mostra()


func _detalhe(nome: String, texto: String, botoes: Array, acao: String) -> void:
	_nome.text = nome
	_texto.text = texto
	_acao.text = acao
	_acao.visible = acao != ""
	_acao.disabled = false
	for c in _teclas.get_children():
		_teclas.remove_child(c)
		c.queue_free()
	for t: String in botoes:
		var l := _letra(20, "500-normal", Interface.OURO if not t in ["+", "e logo"] else Color(Interface.CLARO, 0.6))
		l.text = t
		if not t in ["+", "e logo"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(1, 1, 1, 0.05)
			s.border_color = Color(Interface.OURO, 0.55)
			s.set_border_width_all(1)
			s.set_corner_radius_all(4)
			s.content_margin_left = 11
			s.content_margin_right = 11
			s.content_margin_top = 2
			s.content_margin_bottom = 3
			l.add_theme_stylebox_override("normal", s)
		_teclas.add_child(l)


func _agir() -> void:
	match _aba:
		"golpes":
			if Progresso.aprender(Golpes.de(_item)):
				Sons.tocar("aprende", Vector3.INF, -8.0)
				_encher()
		"poderes":
			if _item == "mago":
				return
			Progresso.escolher(Progresso.poderes.find(_item))
			_escolhe(_item)
		"escritos":
			Folha.abrir(self, _item)
		"pertences":
			if lio.get_node("CombatComponent").usar_erva(_item):
				_encher()


## Toca o golpe inteiro: numa sequência, um depois do outro.
func _mostra() -> void:
	_espera = 0.9
	var fila: Array[String] = []
	if _aba == "golpes" and _item != "":
		if Golpes.CADEIAS.has(_item):
			for n in _item.length():
				fila.append(Golpes.CADEIAS[_item.left(n + 1)])
		else:
			fila.append(Golpes.de(_item))
	elif _aba == "poderes" and _item != "":
		fila.append(_poder(_item).anim)
	else:
		fila.append("ajeita")
	_anim.clear_queue()
	_anim.play(fila[0], 0.15)
	_tocar_fila(fila)


func _tocar_fila(fila: Array[String]) -> void:
	var minha := _item + _aba
	for i in fila.size() - 1:
		await get_tree().create_timer(Golpes.FICHAS[fila[i]].emenda + 0.06).timeout
		if not visible or minha != _item + _aba or _anim.current_animation != fila[i]:
			return
		_anim.play(fila[i + 1], 0.08)

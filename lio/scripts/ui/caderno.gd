## O caderno do Lio (Tab): a árvore de golpes e feitiços de cada arma, para aprender e melhorar com experiência, e o que ele carrega.
## À direita, o próprio Lio mostra o golpe escolhido.
class_name Caderno
extends CanvasLayer

signal fechou

const ABAS := {"cajado": "Cajado", "maos": "Mãos", "pertences": "Pertences", "escritos": "Escritos"}
const TECLAS := {"L": "botão esquerdo", "P": "Q"}
## A árvore: onde cada nó fica. Uma coluna por golpe da sequência; golpe rápido sobe, golpe forte desce.
const ARVORE := Rect2(196, 226, 560, 300)
const SOLTOS := {"corre": "Correndo", "esquiva": "Depois da esquiva", "troca": "Na troca de arma"}

var lio: PlayerController
var _aba := "cajado"
var _item := ""
var _abas := HBoxContainer.new()
var _lista := VBoxContainer.new()
var _arvore := Control.new()
var _nos := {}                          ## item -> botão da árvore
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
	fundo.color = Color(0.012, 0.014, 0.020, 0.975)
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
	_arvore.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arvore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arvore.draw.connect(_desenha_arvore)
	add_child(_arvore)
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
	c.offset_left = 760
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
	_osso_cajado.get_child(0).transform = lio.cajado_costas._na_mao
	_osso_cajado.visible = _aba != "maos"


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
	for c in _lista.get_children() + _arvore.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	_nos.clear()
	var armas := _aba in ["cajado", "maos"]
	_lista.visible = not armas
	_arvore.visible = armas
	_saldo.text = "%d de experiência" % Progresso.experiencia if armas else "O que ele carrega" if _aba == "pertences" else "O que ele achou para ler"
	if _osso_cajado:
		_osso_cajado.visible = _aba != "maos"
	var primeiro: Button = null
	if armas:
		primeiro = _montar_arvore()
	else:
		for i: String in (Progresso.escritos if _aba == "escritos" else Progresso.pertences.keys().filter(func(x: String) -> bool: return Progresso.tem(x) > 0)):
			var b := _botao(_rotulo(i), 29)
			_liga(b, i)
			_lista.add_child(b)
			if not primeiro or i == _item:
				primeiro = b
	if primeiro:
		primeiro.grab_focus()
	else:
		_item = ""
		_detalhe("", {"pertences": "Os bolsos estão vazios.", "escritos": "Nenhum papel ainda."}.get(_aba, ""), [], "")
		_mostra()


func _liga(b: Button, item: String) -> void:
	b.focus_entered.connect(_escolhe.bind(item))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(_agir)


func _rotulo(i: String) -> String:
	if _aba == "escritos":
		return Folha.dados(i).nome
	var p: Dictionary = Progresso.PERTENCES[i]
	var n := Progresso.tem(i)
	if p.has("junta"):
		return "%s   %d de %d" % [p.nome, (n - 1) % int(p.junta) + 1, p.junta]
	return "%s   %d%s" % [p.nome, n, " de %d" % p.limite if p.has("limite") else ""]


# ------------------------------------------------------------------ a árvore da arma

## Nó da árvore: um botão curto, com o nome embaixo do desenho que `_desenha_arvore` faz.
func _no(item: String, p: Vector2, texto: String, sabe: bool, tam := 19, larg := 150.0) -> Button:
	var b := _botao(texto, tam)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.position = p + Vector2(17, -tam * 0.86)
	b.custom_minimum_size = Vector2(larg, 0)
	if not sabe:
		b.add_theme_color_override("font_color", Color(Interface.CLARO, 0.32))
	b.set_meta("p", p)
	b.set_meta("sabe", sabe)
	_liga(b, item)
	_arvore.add_child(b)
	_nos[item] = b
	return b


## Lugar de uma sequência: cada botão divide a altura ao meio.
static func _lugar(s: String) -> Vector2:
	var y := 0.5
	var passo := 0.25
	for c in s:
		y += -passo if c == "L" else passo
		passo *= 0.5
	return ARVORE.position + Vector2(ARVORE.size.x * (s.length() - 1) / 3.0 + 42.0, ARVORE.size.y * y)


func _montar_arvore() -> Button:
	for s: String in Golpes.CADEIAS[_aba]:
		var g: String = Golpes.CADEIAS[_aba][s]
		if s.length() == 3 and s in ["LPL"]:
			continue                        # volta ao começo: não é um golpe novo
		_no(s, _lugar(s), Golpes.FICHAS[g].nome, Progresso.sabe(g))
	var i := 0
	for x: String in SOLTOS:
		_no(x, Vector2(150 + 206 * i, 590), Golpes.FICHAS[Golpes.SOLTOS[_aba][x]].nome, true, 19, 170)
		i += 1
	# feitiços: as mãos têm os seus; o cajado, dois por runa
	if _aba == "maos":
		_feiticos(Poderes.MAOS, Vector2(150, 706), Progresso.maos)
	else:
		i = 0
		for r: String in Progresso.poderes:
			_feiticos(Poderes.FICHAS[r], Vector2(150 + 330 * (i % 2), 690 + 74 * (i / 2)), true)
			i += 1
	if Progresso.especial:
		_no("mago", Vector2(150, 850), "Mago de Luz", true, 21, 200)
	return _nos.get(_item, _nos.get("L"))


func _feiticos(de: Dictionary, p: Vector2, sabe: bool) -> void:
	if not sabe:
		return
	_no(de.leve, p, Poderes.FEITICOS[de.leve].nome, true, 20, 140)
	_no(de.pesado, p + Vector2(0, 32), Poderes.FEITICOS[de.pesado].nome, true, 20, 140)


func _desenha_arvore() -> void:
	var n := _arvore
	var f: Font = load(Interface.FONTE % "400-italic")
	var linha := Color(Interface.CLARO, 0.22)
	var raiz := Vector2(ARVORE.position.x - 46, ARVORE.position.y + ARVORE.size.y * 0.5)
	n.draw_arc(raiz, 24, 0, TAU, 40, Color(Interface.OURO, 0.7), 1.6, true)
	Painel.desenha_simbolo(n, "maos" if _aba == "maos" else "cajado", raiz, 13, Interface.OURO)
	for item: String in _nos:
		var b: Button = _nos[item]
		var p: Vector2 = b.get_meta("p")
		var sabe: bool = b.get_meta("sabe")
		var este := item == _item
		var cor := Interface.OURO if este else Color(Interface.CLARO, 0.85 if sabe else 0.35)
		if Golpes.CADEIAS[_aba].has(item):
			var pai := raiz + Vector2(24, 0)
			if item.length() > 1:           # a linha sai do fim do nome, não por cima dele
				var antes: Button = _nos[item.left(-1)]
				pai = (antes.get_meta("p") as Vector2) + Vector2(25 + antes.get_theme_font("font").get_string_size(antes.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, 0)
			var ate := p - Vector2(11, 0)
			var pts := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				pts.append(Vector2(lerpf(pai.x, ate.x, u), lerpf(pai.y, ate.y, smoothstep(0.0, 1.0, u))))
			n.draw_polyline(pts, Color(Interface.OURO, 0.75) if _item.begins_with(item) and Golpes.CADEIAS[_aba].has(_item) else linha, 1.6, true)
			# golpe rápido = bolinha; golpe forte = losango
			if item.ends_with("L"):
				if sabe:
					n.draw_circle(p, 7.5, cor)
				else:
					n.draw_arc(p, 7.5, 0, TAU, 24, cor, 1.5, true)
			else:
				var l := PackedVector2Array([p + Vector2(0, -10), p + Vector2(10, 0), p + Vector2(0, 10), p + Vector2(-10, 0)])
				if sabe:
					n.draw_colored_polygon(l, cor)
				else:
					l.append(l[0])
					n.draw_polyline(l, cor, 1.5, true)
		elif SOLTOS.has(item):
			n.draw_string(f, p + Vector2(-10, -20), SOLTOS[item], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Interface.CLARO, 0.55))
			n.draw_circle(p, 6.0, cor)
		elif item == "mago":
			n.draw_arc(p, 9, 0, TAU, 30, Color(GiganteLuz.COR, 0.9), 2.4, true)
		else:
			var ficha: Dictionary = Poderes.FEITICOS[item]
			var c: Color = Poderes.MAOS.cor if ficha.arma == "maos" else Poderes.FICHAS[ficha.arma].cor
			Painel.desenha_simbolo(n, ficha.arma, p, 9.0 if ficha.peso == "leve" else 12.0, c.lerp(Color.WHITE, 0.35 if este else 0.0))
			for k in 3:                     # o nível, em três riscos
				var q := p + Vector2(168 + k * 12, 6)
				n.draw_line(q, q + Vector2(5, -12), Color(c, 1.0) if k < Progresso.nivel(item) else linha, 3.0, true)
	var tem: bool = Progresso.maos if _aba == "maos" else not Progresso.poderes.is_empty()
	n.draw_string(f, Vector2(ARVORE.position.x - 70, 660), "Feitiços: F leve, G pesado" if tem else ("As mãos ainda não sabem nada além de bater." if _aba == "maos" else "O cajado está apagado. É só um pedaço de madeira partido."),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Interface.OURO, 0.8 if tem else 0.45))


func _escolhe(i: String) -> void:
	var mudou := i != _item
	_item = i
	_arvore.queue_redraw()
	match _aba:
		"cajado", "maos":
			if i == "mago":
				_detalhe(Poderes.GIGANTE.mago.nome, Poderes.GIGANTE.mago.texto, ["X"], "")
			elif Poderes.FEITICOS.has(i):
				var f: Dictionary = Poderes.FEITICOS[i]
				var n := Progresso.nivel(i)
				var preco := Progresso.preco_do_nivel(i)
				_detalhe(f.nome, "%s\nNível %d: %s%s" % [f.texto, n, f.niveis[n - 1], "" if n == 3 else "\nNível %d: %s" % [n + 1, f.niveis[n]]], ["F" if f.peso == "leve" else "G"],
					"" if preco == 0 else "Levar ao nível %d por %d" % [n + 1, preco] if Progresso.experiencia >= preco else "Faltam %d de experiência para o nível %d" % [preco - Progresso.experiencia, n + 1])
				_acao.disabled = Progresso.experiencia < preco
			else:
				var g := Golpes.de(i, _aba)
				var preco: int = Golpes.FICHAS[g].preco
				var sabe := Progresso.sabe(g)
				var botoes: Array = {"corre": ["correndo", "+", TECLAS.L], "esquiva": ["Espaço", "e logo", TECLAS.L], "troca": ["2" if _aba == "maos" else "1"]}.get(i, Array(i.split("")).map(func(x: String) -> String: return TECLAS[x]))
				_detalhe(Golpes.FICHAS[g].nome, _o_que_faz(i), botoes,
					"" if sabe else "Aprender por %d" % preco if Progresso.experiencia >= preco else "Faltam %d de experiência" % (preco - Progresso.experiencia))
				_acao.disabled = Progresso.experiencia < preco
		"escritos":
			_detalhe(Folha.dados(i).nome, {"senhor": "Da casa do senhor na mata.", "avo": "Do avô. Estava debaixo do piso.", "forjador": "Da aldeia queimada. Letra pesada, de quem segura ferro.", "menina": "Da casa que ele não queimou."}.get(Folha.dados(i).dono, ""), [], "Ler")
		"pertences":
			_detalhe(Progresso.PERTENCES[i].nome, Progresso.PERTENCES[i].texto, [], "Usar" if Progresso.PERTENCES[i].usa else "")
	if mudou:
		_mostra()


func _o_que_faz(i: String) -> String:
	for l: Array in Golpes.LISTA[_aba]:
		if l[0] == i:
			return l[1]
	return {"L": "O golpe rápido. Dele saem as sequências.", "LL": "O segundo golpe rápido.", "P": "Varre a frente inteira. Lento, mas pesa."}.get(i, "")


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
		"cajado", "maos":
			var deu := false
			if Poderes.FEITICOS.has(_item):
				deu = Progresso.melhorar(_item)
				if not deu and Poderes.FEITICOS[_item].arma in Progresso.poderes:
					Progresso.escolher(Progresso.poderes.find(Poderes.FEITICOS[_item].arma))
			elif _item != "mago":
				deu = Progresso.aprender(Golpes.de(_item, _aba))
			if deu:
				Sons.tocar("aprende", Vector3.INF, -8.0)
				_encher()
		"escritos":
			Folha.abrir(self, _item)
		"pertences":
			if lio.get_node("CombatComponent").usar_erva(_item):
				_encher()


## Toca o golpe inteiro: numa sequência, um depois do outro.
func _mostra() -> void:
	_espera = 0.9
	var fila: Array[String] = []
	if not _aba in ["cajado", "maos"] or _item == "":
		fila.append("ajeita")
	elif _item == "mago":
		fila.append(Poderes.GIGANTE.mago.anim)
	elif Poderes.FEITICOS.has(_item):
		fila.append(Poderes.FEITICOS[_item].anim)
	elif Golpes.CADEIAS[_aba].has(_item):
		for n in _item.length():
			fila.append(Golpes.CADEIAS[_aba][_item.left(n + 1)])
	else:
		fila.append(Golpes.de(_item, _aba))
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

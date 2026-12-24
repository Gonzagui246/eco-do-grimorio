## O caderno do Lio (Tab, ou "Caderno" na pausa), em quatro abas: o poder das armas e das runas, o traje, o diário do avô com
## tudo o que ele achou, e o que ele leva nos bolsos. À direita, o próprio Lio mostra o que está escolhido.
class_name Caderno
extends CanvasLayer

signal fechou

const ABAS := {"poder": "Poder", "traje": "Traje", "diario": "Diário", "pertences": "Pertences"}
const SUB := {
	"poder": "A experiência das lutas sobe o cajado e as mãos. Cada nível abre combos e muda as magias.",
	"traje": "O que ele veste e o que cada peça concede.",
	"diario": "O diário do avô, com os papéis guardados entre as páginas, e o que ele achou no caminho.",
	"pertences": "O que ele leva no cinto e nos bolsos."}
const TECLAS := {"L": "botão esquerdo", "P": "Q"}
const ARMAS := {"cajado": "Cajado", "maos": "Mãos", "mago": "Mago de Luz"}
const MEDALHAS := ["cajado", "maos", "mago", "chama", "peso", "travessia", "voz"]
const FAIXA := Rect2(330, 212, 590, 184)       ## a página do nível I; as outras duas vêm embaixo
const SOLTOS := {"corre": "correndo", "esquiva": "depois da esquiva", "troca": "na troca de arma"}
const DONOS := {"senhor": "Da casa do senhor na mata.", "avo": "Do avô. Estava debaixo do piso.", "forjador": "Da aldeia queimada. Letra pesada, de quem segura ferro.", "menina": "Da casa que ele não queimou.", "carvoeiro": "Da carvoaria. Letra dura, com marca de dedo sujo."}
const APAGADO := Color(0.42, 0.43, 0.47)
const ROMANO := ["I", "II", "III"]
const PALCO := Rect2(960, 92, 640, 560)
const PALCO_DO_TRAJE := Rect2(430, 92, 800, 800)

var lio: PlayerController
var _aba := "poder"
var _aberta := "cajado"                 ## a medalha cuja página está aberta
var _por: Button                        ## onde se segura para pôr experiência na arma
var _solta := true                      ## o botão foi solto desde a última subida de nível
var _gota := 0.0
var _som := 0.0
var _subiu := 0.0                       ## clarão da medalha quando o nível sobe
var _item := ""
var _lembra := {}                       ## o que estava escolhido em cada aba
var _abas := HBoxContainer.new()
var _sub: Label
var _saldo: Label
var _pagina := Control.new()            ## os botões da aba aberta; os desenhos dela são feitos por baixo
var _nos := {}                          ## item -> botão
var _lado := VBoxContainer.new()
var _nome: Label
var _texto: Label
var _nota: Label
var _teclas := HBoxContainer.new()
var _acao: Button
var _quadro := SubViewportContainer.new()
var _palco: SubViewport
var _cam := Camera3D.new()
var _giro := Node3D.new()               ## o Lio, que o mouse vira na aba do traje
var _mago: MagoCeleste
var _mago_nivel := 0
var _estrela: MeshInstance3D
var _mostruario := Node3D.new()         ## o papel ou artefato escolhido no diário
var _anim: AnimationPlayer
var _corpo_aceso := MagiaNoCorpo.new()  ## as veias e os olhos do Lio do palco
var _corpo: Skeleton3D
var _osso_cajado: BoneAttachment3D
var _espera := 0.0
var _olho := Vector3(3.6, 1.5, 4.6)     ## de onde a câmera do palco olha, e para onde
var _mira := Vector3(0, 1.05, 0)
var _vira := 0.0
var _normal: Font = load(Interface.FONTE % "500-normal")
var _italico: Font = load(Interface.FONTE % "400-italic")


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0.012, 0.014, 0.020, 0.975)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_montar_palco()
	_pagina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pagina.draw.connect(_desenha)
	add_child(_pagina)
	_abas.position = Vector2(90, 30)
	_abas.add_theme_constant_override("separation", 44)
	add_child(_abas)
	for a: String in ABAS:
		var b := _botao(ABAS[a], 34)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_abrir_aba.bind(a))
		b.set_meta("aba", a)
		_abas.add_child(b)
	_sub = _letra(19, "400-italic", Color(Interface.CLARO, 0.60))
	_sub.position = Vector2(92, 92)
	add_child(_sub)
	_saldo = _letra(23, "500-normal", Interface.OURO)
	_saldo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_saldo.offset_left = -560
	_saldo.offset_right = -84
	_saldo.offset_top = 40
	_saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_saldo)
	_lado.add_theme_constant_override("separation", 7)
	add_child(_lado)
	_nome = _letra(36, "500-normal", Interface.CLARO)
	_texto = _letra(21, "400-normal", Color(Interface.CLARO, 0.84))
	_nota = _letra(19, "400-italic", Color(Interface.OURO, 0.85))
	for l: Label in [_nome, _texto, _nota]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_teclas.add_theme_constant_override("separation", 8)
	_acao = _botao("", 23)
	_acao.flat = false
	_acao.pressed.connect(_agir)
	_acao.focus_mode = Control.FOCUS_NONE
	for e: String in ["normal", "hover", "pressed", "disabled"]:
		_acao.add_theme_stylebox_override(e, _moldura(0.75 if e != "disabled" else 0.18, 0.16 if e == "hover" else 0.07))
	_acao.add_theme_color_override("font_color", Interface.OURO)
	for n: Control in [_nome, _teclas, _texto, _nota, _acao]:
		_lado.add_child(n)
	hide()


func _letra(tam: int, fonte: String, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(Interface.FONTE % fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _moldura(borda: float, fundo: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Interface.OURO, fundo)
	s.border_color = Color(Interface.OURO, borda)
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	return s


func _botao(texto: String, tam: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", _normal)
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_color_override("font_color", Color(Interface.CLARO, 0.55))
	for e in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(e, Interface.OURO)
	b.add_theme_color_override("font_disabled_color", Color(Interface.CLARO, 0.30))
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	return b


# ------------------------------------------------------------------ o palco

## Um Lio à parte, numa luz de lamparina, que repete o golpe, mostra a roupa ou dá lugar ao que ele achou.
func _montar_palco() -> void:
	_quadro.stretch = true
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quadro)
	_palco = SubViewport.new()
	_palco.own_world_3d = true
	# somado sobre o fundo escuro: com fundo transparente, os brilhos deixariam um quadrado preto em volta
	_quadro.material = CanvasItemMaterial.new()
	_quadro.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_palco.msaa_3d = Viewport.MSAA_4X
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_quadro.add_child(_palco)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color.BLACK
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.35, 0.45, 0.65)
	amb.environment.ambient_light_energy = 0.55
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_palco.add_child(amb)
	for l: Array in [[Vector3(1.6, 1.9, 1.7), Color(1.0, 0.70, 0.42), 6.5], [Vector3(-2.0, 2.4, -1.4), Color(0.45, 0.62, 1.0), 6.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 7.0
		_palco.add_child(o)
	_cam.fov = 25
	_cam.near = 0.02
	_palco.add_child(_cam)
	_cam.look_at_from_position(_olho, _mira)
	_palco.add_child(_giro)
	_palco.add_child(_mostruario)


func _por_o_lio_no_palco() -> void:
	if _anim:
		return
	var modelo: Node3D = preload("res://assets/characters/lio/lio.glb").instantiate()
	modelo.set_script(preload("res://scripts/player/character_model.gd"))
	_giro.add_child(modelo)
	_anim = modelo.find_child("AnimationPlayer", true, false)
	_corpo = modelo.find_child("Skeleton3D", true, false)
	_osso_cajado = BoneAttachment3D.new()
	_corpo.add_child(_osso_cajado)
	_osso_cajado.bone_name = "Cajado"
	_osso_cajado.add_child(lio.get_node("Equipment/Staff/Cajado").duplicate())
	_osso_cajado.get_child(0).visible = true
	_osso_cajado.get_child(0).transform = lio.cajado_costas._na_mao
	_corpo_aceso.visual = modelo
	_palco.add_child(_corpo_aceso)


## Na medalha do Mago de Luz, quem está no palco é ele, no nível que o Lio alcançou.
func _troca_o_mago() -> void:
	var sim := _aba == "poder" and _aberta == "mago" and Progresso.especial
	if sim and not _mago:
		_mago = MagoCeleste.new()
		_giro.add_child(_mago)
		_mago.montar(_corpo)
		_mago.surge = 1.0
		_mago.rodas.abre = 1.0
		_estrela = MeshInstance3D.new()
		_estrela.mesh = MagoCeleste.peca("CajadoCeleste")
		_estrela.material_override = MagoCeleste.material()
		_osso_cajado.add_child(_estrela)
		_estrela.transform = lio.cajado_costas._na_mao
	if _mago:
		if sim and (not _mago.visible or _mago_nivel != Progresso.nivel_da("mago")):
			_mago_nivel = Progresso.nivel_da("mago")
			_mago.por_nivel(_mago_nivel)
			_mago.abre = 0.0
			create_tween().tween_property(_mago, "abre", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_mago.visible = sim
		_estrela.visible = sim
		(_osso_cajado.get_child(0) as Node3D).visible = not sim
		for m: MeshInstance3D in _corpo.find_children("*", "MeshInstance3D", true, true):
			m.visible = not sim if not _mago.is_ancestor_of(m) and not _osso_cajado.is_ancestor_of(m) else m.visible
	if _aba == "poder":
		_olho = Vector3(2.0, 1.7, 7.4) if sim else Vector3(3.6, 1.5, 4.6)
		_mira = Vector3(0, 1.45, 0) if sim else Vector3(0, 1.05, 0)


## Põe na vitrine o papel ou artefato escolhido; vazio, volta o Lio.
func _expor(peca: String, perto := 0.8, vira := Vector3.ZERO) -> void:
	for c in _mostruario.get_children():
		c.queue_free()
	_giro.visible = peca == ""
	_mostruario.rotation = Vector3.ZERO
	if peca == "":
		return
	var p := PecasLenha.criar(peca)
	p.rotation_degrees = vira
	_mostruario.add_child(p)
	_olho = Vector3(0, 0, perto * 1.3)
	_mira = Vector3.ZERO
	_cam.look_at_from_position(_olho, _mira)


func abrir() -> void:
	_por_o_lio_no_palco()
	_palco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_solta = false
	_abrir_aba(_aba)


func fechar() -> void:
	hide()
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fechou.emit()


func _input(e: InputEvent) -> void:
	if not visible or is_instance_valid(Exame.aberto) or is_instance_valid(Folha.aberta):
		return
	if e.is_action_pressed("caderno") or e.is_action_pressed("soltar_mouse"):
		get_viewport().set_input_as_handled()
		fechar()
	elif e is InputEventMouseMotion:
		if _aba == "traje" and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_vira += e.relative.x * 0.010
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
	if _aba == "traje":
		_vira += Input.get_axis("olhar_esq", "olhar_dir") * dt * 2.4
	_giro.rotation.y = lerp_angle(_giro.rotation.y, _vira, 1.0 - exp(-9.0 * dt))
	_mostruario.rotation.y += dt * 0.5
	if _giro.visible:
		var k := 1.0 - exp(-5.0 * dt)
		var o := _cam.position.lerp(_olho, k)
		var m := (_cam.position - _cam.basis.z * _cam.position.distance_to(_mira)).lerp(_mira, k)
		_cam.look_at_from_position(o, m)
	_enche_o_nivel(dt)
	_troca_o_mago()
	_corpo_aceso.parado = 1.0 if _aba == "poder" and _aberta == "maos" and Progresso.maos else 0.0
	_pagina.queue_redraw()


func _abrir_aba(a: String) -> void:
	_lembra[_aba] = _item
	_aba = a
	_item = _lembra.get(a, "")
	for b: Button in _abas.get_children():
		b.add_theme_color_override("font_color", Interface.OURO if b.get_meta("aba") == a else Color(Interface.CLARO, 0.45))
	_sub.text = SUB[a]
	var q := PALCO_DO_TRAJE if a == "traje" else PALCO
	_quadro.position = q.position
	_quadro.size = q.size
	_lado.position = Vector2(1225, 250) if a == "traje" else Vector2(1010, 640)
	_lado.size = Vector2(310, 0) if a == "traje" else Vector2(510, 0)
	_vira = 0.0
	_expor("")
	_olho = Vector3(3.6, 1.5, 4.6)
	_mira = Vector3(0, 1.05, 0)
	_encher()


func _encher() -> void:
	for c in _pagina.get_children():
		_pagina.remove_child(c)
		c.queue_free()
	_nos.clear()
	_saldo.text = _conta()
	match _aba:
		"poder": _pagina_do_poder()
		"traje": _pagina_do_traje()
		"diario": _pagina_do_diario()
		"pertences": _pagina_dos_pertences()
	if _osso_cajado:
		_osso_cajado.visible = not (_aba == "poder" and _aberta == "maos")
	if _nos.is_empty():
		_item = ""
		_detalhe("", {"pertences": "Os bolsos estão vazios.", "diario": "Nenhum papel ainda. O que ele achar fica guardado aqui."}.get(_aba, ""), [], "")
		_mostra()
		return
	(_nos.get(_item, _nos.values()[0]) as Button).grab_focus()


## Um item da página: `quadro` é a área em que o mouse o escolhe.
func _no(item: String, quadro: Rect2, texto := "", tam := 24) -> Button:
	var b := _botao(texto, tam)
	b.position = quadro.position
	b.custom_minimum_size = quadro.size
	b.focus_entered.connect(_escolhe.bind(item))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(_agir)
	_pagina.add_child(b)
	_nos[item] = b
	return b


func _lista(itens: Array, p: Vector2, passo: float, rotulo: Callable, larg := 400.0) -> void:
	for i in itens.size():
		_no(itens[i], Rect2(p + Vector2(0, passo * i), Vector2(larg, passo)), rotulo.call(itens[i]))


# ------------------------------------------------------------------ poder

## As medalhas à esquerda: as duas armas e as runas do cajado. A escolhida cresce e a página dela se abre no meio.
func _pagina_do_poder() -> void:
	for i in MEDALHAS.size():
		_no(MEDALHAS[i], Rect2(_centro(i) - Vector2(56, 52), Vector2(112, 104)))
	if not ARMAS.has(_aberta) or not _acordou(_aberta):
		return
	for k in (3 if _aberta != "mago" else 0):
		var linhas := _linhas(k + 1)
		for i in linhas.size():
			var meia := SOLTOS.has(linhas[i])
			_no(linhas[i], Rect2(Vector2(FAIXA.position.x + (300.0 if meia else 14.0), _topo(k) + 48 + 34 * (i % 3)), Vector2(272 if meia or k == 0 else 560, 34)))
	if Progresso.falta_para(_aberta) > 0:
		_por = _botao("", 23)
		_por.position = Vector2(FAIXA.position.x, 812)
		_por.custom_minimum_size = Vector2(FAIXA.size.x, 54)
		_por.focus_mode = Control.FOCUS_NONE
		_pagina.add_child(_por)


## O Mago de Luz só entra aqui depois que o Lio o conhece; o cajado e as mãos, desde o começo.
func _acordou(m: String) -> bool:
	return Progresso.especial if m == "mago" else ARMAS.has(m) or Progresso.tem_runa(m)


static func _centro(i: int) -> Vector2:
	return Vector2(150.0 + 46.0 * sin(PI * (i + 0.5) / MEDALHAS.size()), 160.0 + 106.0 * i)


static func _topo(k: int) -> float:
	return FAIXA.position.y + (FAIXA.size.y + 12.0) * k


## Os combos que cada nível abre; no primeiro entram também os golpes fora de sequência.
func _linhas(nivel: int) -> Array:
	if nivel == 1:
		return ["LLL", "PL", "P"] + SOLTOS.keys()
	return Golpes.NIVEL.keys().filter(func(s: String) -> bool: return Golpes.NIVEL[s] == nivel)


func _cor_de(m: String) -> Color:
	return EspecialLuz.CORES[1] if m == "mago" else Poderes.MAOS.cor if m == "maos" else Poderes.FICHAS[m].cor if Poderes.FICHAS.has(m) else Interface.OURO


func _desenha_poder() -> void:
	for i in MEDALHAS.size():
		_medalha(MEDALHAS[i], _centro(i))
	var n := _pagina
	var meio := FAIXA.position.x + FAIXA.size.x * 0.5 - 300
	if ARMAS.has(_aberta) and _acordou(_aberta):
		var nivel := Progresso.nivel_da(_aberta)
		_escreve(_normal, Vector2(meio, 160), ARMAS[_aberta], 46, Interface.OURO, 600)
		_escreve(_italico, Vector2(meio, 190), "Nível %s" % ROMANO[nivel - 1] + (": " + Poderes.MAGO_NOMES[nivel - 1] if _aberta == "mago" else ""), 23, Interface.CLARO, 600)
		for k in 3:
			_faixa_do_nivel(k, nivel)
		_desenha_por(n)
		return
	var tem := _acordou(_aberta)
	_escreve(_normal, Vector2(meio, 160), Poderes.FICHAS[_aberta].nome if tem else "Uma luz que ainda dorme" if _aberta == "mago" else "Runa perdida", 46, _cor_de(_aberta).lerp(Color.WHITE, 0.25) if tem else APAGADO, 600)
	if not tem:
		return
	var r: Dictionary = Poderes.FICHAS[_aberta]
	_escreve(_italico, Vector2(meio, 190), "acesa no cajado" if _aberta == Progresso.poder else "guardada no cajado", 21, Color(Interface.CLARO, 0.8), 600)
	var y := 236.0
	for l: Array in [["Feitiço", r.feitico], ["Nos combos", r.sopro]]:
		if l[1] == "":
			continue
		var f: Dictionary = Poderes.FEITICOS[l[1]]
		var q := _moldura(0.0, 0.0)
		q.border_color = Color(r.cor, 0.5)
		q.bg_color = Color(r.cor, 0.06)
		n.draw_style_box(q, Rect2(FAIXA.position.x, y, FAIXA.size.x, 150))
		_escreve(_italico, Vector2(FAIXA.position.x + 24, y + 32), l[0], 18, Color(Interface.CLARO, 0.55))
		if l[0] == "Feitiço":
			_tecla(Vector2(FAIXA.end.x - 34, y + 30), "F", Interface.OURO)
		_escreve(_normal, Vector2(FAIXA.position.x + 24, y + 64), f.nome, 29, (r.cor as Color).lerp(Color.WHITE, 0.4))
		n.draw_multiline_string(_normal, Vector2(FAIXA.position.x + 24, y + 92), "%s %s" % [f.texto, f.niveis[Progresso.nivel(l[1]) - 1]], HORIZONTAL_ALIGNMENT_LEFT, FAIXA.size.x - 48, 19, 3, Color(Interface.CLARO, 0.82))
		y += 166.0
	y += 20.0
	_escreve(_italico, Vector2(meio, y), "Força da runa", 20, Color(Interface.OURO, 0.8), 600)
	for k in 3:
		_escreve(_normal, Vector2(meio + 70 + 160 * k, y + 38), ["como veio", "+25% de dano", "+50% de dano"][k], 19, Color(Interface.CLARO, 0.95 if k < Progresso.forca_da(_aberta) else 0.4), 140)
		_losango(Vector2(meio + 140 + 160 * k, y + 62), 9, r.cor, k < Progresso.forca_da(_aberta))


## Uma medalha no berço: o aro se enche com a experiência posta e os losangos embaixo são os níveis.
func _medalha(m: String, p: Vector2) -> void:
	var n := _pagina
	var e_arma := ARMAS.has(m)
	var tem := _acordou(m)
	var este := m == _aberta
	var r := 46.0 if este else 34.0
	var cor := _cor_de(m)
	if este:
		n.draw_circle(p, r + 16, Color(cor, 0.07))
		n.draw_circle(p, r + 10, Color(cor, 0.10))
	n.draw_circle(p, r, Color(0.035, 0.036, 0.046))
	n.draw_circle(p, r - 9, Color(cor, 0.20 if este else 0.10) if tem else Color(0.05, 0.05, 0.06))
	n.draw_arc(p, r, 0, TAU, 64, Color(Interface.OURO if este else Color(0.55, 0.47, 0.34), 1.0 if tem else 0.35), 2.2, true)
	n.draw_arc(p, r - 9, 0, TAU, 64, Color(0.55, 0.47, 0.34, 0.8 if tem else 0.25), 1.2, true)
	if e_arma and tem:
		var falta: int = Progresso.falta_para(m)
		var cheio: float = 1.0 if falta == 0 else 1.0 - float(falta) / Poderes.PRECO[m][Progresso.nivel_da(m)]
		if cheio > 0.003:
			n.draw_arc(p, r - 4.5, -PI * 0.5, -PI * 0.5 + TAU * minf(cheio, 0.9999), 64, cor, 5.0, true)
	elif m == Progresso.poder:
		n.draw_arc(p, r - 4.5, 0, TAU, 64, Color(cor, 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.004)), 4.0, true)
	if _subiu > 0.0 and este:               # acabou de subir de nível
		n.draw_arc(p, r + 60.0 * (1.0 - _subiu), 0, TAU, 64, Color(cor.lerp(Color.WHITE, 0.5), _subiu), 4.0, true)
	if tem:
		Painel.desenha_simbolo(n, m, p, r * 0.40, cor.lerp(Color.WHITE, 0.45))
	else:
		_escreve(_normal, p + Vector2(-30, r * 0.34), "?", int(r), Color(APAGADO, 0.8), 60)
	# o berço
	var b := PackedVector2Array()
	for k in 25:
		var a := lerpf(PI * 0.10, PI * 0.90, k / 24.0)
		b.append(p + Vector2(cos(a), sin(a)) * (r + 5))
	for k in 25:
		var a := lerpf(PI * 0.93, PI * 0.07, k / 24.0)
		b.append(p + Vector2(cos(a) * (r + 13), sin(a) * (r + 21)))
	n.draw_colored_polygon(b, Color(0.075, 0.068, 0.062))
	b.append(b[0])
	n.draw_polyline(b, Color(Interface.OURO if este else Color(0.55, 0.47, 0.34), 0.9 if tem else 0.25), 1.3, true)
	var nivel := 0 if not tem else Progresso.nivel_da(m) if e_arma else Progresso.forca_da(m) if tem else 0
	for k in 3:
		var a := PI * 0.5 - (k - 1) * 0.30
		_losango(p + Vector2(cos(a), sin(a)) * (r + 12.5), 4.6 if este else 3.8, cor, k < nivel)


func _losango(p: Vector2, r: float, cor: Color, cheio: bool) -> void:
	var l := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	_pagina.draw_colored_polygon(l, cor if cheio else Color(0.02, 0.02, 0.026))
	l.append(l[0])
	_pagina.draw_polyline(l, Color(cor, 0.9 if cheio else 0.45), 1.2, true)


func _faixa_do_nivel(k: int, nivel: int) -> void:
	var n := _pagina
	var tem := k < nivel
	var proximo := k == nivel
	var cor := _cor_de(_aberta)
	var r := Rect2(FAIXA.position.x, _topo(k), FAIXA.size.x, FAIXA.size.y)
	var q := _moldura(0.0, 0.0)
	q.border_color = Color(cor, 0.55 if tem else 0.35 if proximo else 0.14)
	q.bg_color = Color(cor, 0.055 if tem else 0.015)
	n.draw_style_box(q, r)
	if _aberta == "mago":
		_escreve(_normal, r.position + Vector2(18, 36), ROMANO[k], 30, Color(cor.lerp(Color.WHITE, 0.3), 1.0 if tem else 0.5))
		for i in 2:
			var y := r.position.y + 30 + 74 * i
			_escreve(_italico, Vector2(r.position.x + 72, y), ["Em volta dele", "Juízo do céu"][i], 18, Color(cor, 1.0 if tem else 0.5))
			n.draw_multiline_string(_normal, Vector2(r.position.x + 72, y + 24), Poderes.MAGO[k][i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 96, 20, 2, Color(Interface.CLARO, 0.92 if tem else 0.5))
		return
	var magia: String = Poderes.da_arma(_aberta).get("feitico", "")
	if _aberta == "maos" and not Progresso.maos:
		magia = ""
	_escreve(_normal, r.position + Vector2(18, 34), ROMANO[k], 28, Color(cor.lerp(Color.WHITE, 0.3), 1.0 if tem else 0.5))
	var frase: String = Poderes.FEITICOS[magia].nome + ": " + Poderes.FEITICOS[magia].niveis[k].to_lower() if magia != "" else ["O que ele já sabe.", "Golpes mais fortes.", "Os golpes de mestre."][k]
	_escreve(_italico, r.position + Vector2(58, 32), ("" if tem else "Abre no nível %s.  " % ROMANO[k]) + frase, 18, Color(Interface.CLARO, 0.72 if tem else 0.5))
	for s: String in _linhas(k + 1):
		var b: Button = _nos[s]
		var este := s == _item
		var y := b.position.y + 17
		var x := b.position.x + 16
		var claro := 1.0 if tem else 0.45
		if este:
			n.draw_rect(Rect2(b.position, Vector2(b.custom_minimum_size.x, 33)), Color(Interface.OURO, 0.10))
		if SOLTOS.has(s):
			_losango(Vector2(x, y), 4, Interface.CLARO, false)
			_escreve(_normal, Vector2(x + 14, y + 6), Golpes.FICHAS[Golpes.de(s, _aberta)].nome, 19, Interface.OURO if este else Color(Interface.CLARO, 0.85))
			_escreve(_italico, Vector2(x + 18 + _normal.get_string_size(Golpes.FICHAS[Golpes.de(s, _aberta)].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, y + 6), SOLTOS[s], 15, Color(Interface.CLARO, 0.45))
			continue
		for i in s.length():
			_tecla(Vector2(x + 27 * i, y), s[i], Color(Interface.OURO if este else Interface.CLARO, claro))
		_escreve(_normal, Vector2(x + 88, y + 6), Golpes.FICHAS[Golpes.de(s, _aberta)].nome, 21, Color(Interface.OURO if este else Interface.CLARO, claro))
		var qual: String = Golpes.MAGIA.get(s, "")
		if qual == "" or magia == "" or k == 0:
			continue
		var f: String = Poderes.da_arma(_aberta).get(qual, "")
		var brilho := cor if _aberta == "maos" else _cor_de(Progresso.poder)
		Painel.desenha_simbolo(n, "maos" if _aberta == "maos" else Progresso.poder, Vector2(x + 330, y), 8, Color(brilho.lerp(Color.WHITE, 0.25), claro))
		_escreve(_italico, Vector2(x + 348, y + 6), "com %s" % Poderes.FEITICOS[f].nome.to_lower() if f != "" else "o chão responde", 18, Color(brilho.lerp(Color.WHITE, 0.45), claro))


## O vão onde a experiência cai: enche enquanto o botão fica preso.
func _desenha_por(n: Control) -> void:
	var r := Rect2(FAIXA.position.x, 812, FAIXA.size.x, 54)
	var falta: int = Progresso.falta_para(_aberta)
	if falta == 0:
		_escreve(_italico, r.position + Vector2(0, 34), "Não há mais o que ensinar.", 22, Color(Interface.CLARO, 0.6), r.size.x)
		return
	var cor := _cor_de(_aberta)
	var cheio: float = 1.0 - float(falta) / Poderes.PRECO[_aberta][Progresso.nivel_da(_aberta)]
	n.draw_style_box(_moldura(0.75 if Progresso.experiencia > 0 else 0.25, 0.04), r)
	if cheio > 0.0:
		n.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * cheio, r.size.y - 6)), Color(cor, 0.30))
	var pode := Progresso.experiencia > 0
	_escreve(_normal, r.position + Vector2(22, 35), "Segure E para aprimorar" if pode else "Lute para ganhar experiência", 23, Interface.OURO if pode else Color(Interface.CLARO, 0.45))
	_escreve(_italico, r.position + Vector2(330, 35), "faltam %d para o nível %s" % [falta, ROMANO[Progresso.nivel_da(_aberta)]], 20, Color(Interface.CLARO, 0.75))


func _enche_o_nivel(dt: float) -> void:
	_subiu = move_toward(_subiu, 0.0, dt * 1.2)
	var segura := Input.is_action_pressed("interagir") or is_instance_valid(_por) and _por.button_pressed
	if not segura:
		_solta = true
		if _gota > 0.0:                     # guarda o que já entrou
			Progresso.salvar()
		_gota = 0.0
		return
	if _aba != "poder" or not ARMAS.has(_aberta) or not _solta or not _acordou(_aberta) or Progresso.falta_para(_aberta) == 0 or Progresso.experiencia <= 0:
		return
	_gota += dt * Poderes.PRECO[_aberta][Progresso.nivel_da(_aberta)] / 1.8
	var n := int(_gota)
	_gota = maxf(_gota - n, 0.001)
	_som -= dt
	if _som <= 0.0:
		_som = 0.09
		Sons.tocar("aviso", Vector3.INF, -26.0, 1.2 + 0.8 * (1.0 - float(Progresso.falta_para(_aberta)) / Poderes.PRECO[_aberta][Progresso.nivel_da(_aberta)]))
	if Progresso.por(_aberta, n):
		_solta = false                      # um nível por vez: é preciso soltar e segurar de novo
		_subiu = 1.0
		Sons.tocar("aprende", Vector3.INF, -4.0)
		_encher()
	_saldo.text = _conta()


func _conta() -> String:
	return "%d de experiência" % Progresso.experiencia if _aba == "poder" else ""


## A tecla de cada golpe: o mouse com o lado esquerdo aceso, ou a letra.
func _tecla(p: Vector2, qual: String, cor: Color) -> void:
	var n := _pagina
	if qual != "L":
		n.draw_arc(p, 11, 0, TAU, 28, Color(cor, cor.a * 0.6), 1.2, true)
		_escreve(_normal, p + Vector2(-20, 6), "Q" if qual == "P" else qual, 17, cor, 40)
		return
	var corpo := PackedVector2Array()
	for k in 33:
		var a := TAU * k / 32.0
		corpo.append(p + Vector2(cos(a) * 7.5, sin(a) * 7.5 + (3.5 if sin(a) > 0.0 else -3.5)))
	n.draw_polyline(corpo, cor, 1.4, true)
	var botao := PackedVector2Array([p + Vector2(-0.6, -1.5), p + Vector2(-7.5, -1.5)])
	for k in 8:
		var a := PI + PI * 0.5 * k / 8.0
		botao.append(p + Vector2(cos(a) * 7.5, sin(a) * 7.5 - 3.5))
	botao.append(p + Vector2(-0.6, -11.0))
	n.draw_colored_polygon(botao, cor)
	n.draw_line(p + Vector2(-7.5, -1.5), p + Vector2(7.5, -1.5), cor, 1.1, true)


func _escreve(f: Font, p: Vector2, texto: String, tam: int, cor: Color, larg := -1.0) -> void:
	_pagina.draw_string(f, p, texto, HORIZONTAL_ALIGNMENT_CENTER if larg > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, larg, tam, cor)


func _detalhe_do_poder(i: String) -> void:
	if i == "mago":
		_detalhe(ARMAS.mago if Progresso.especial else "Ainda dorme", Poderes.GIGANTE.mago.texto if Progresso.especial else "Há uma luz grande demais para caber num corpo. Ele ainda não a encontrou.", ["X"] if Progresso.especial else [], "")
		return
	if ARMAS.has(i):
		var f: String = Poderes.da_arma(i).get("feitico", "") if i == "cajado" or Progresso.maos else ""
		if f == "":
			_detalhe(ARMAS[i], "Só madeira, por enquanto. Falta uma runa que o acenda." if i == "cajado" else "Punhos e pernas. As mãos ainda não sabem nada além de bater.", [], "")
		else:
			_detalhe(Poderes.FEITICOS[f].nome, Poderes.FEITICOS[f].texto + " Entra também no meio dos combos.", ["F"], "")
	elif Poderes.FICHAS.has(i):
		if not Progresso.tem_runa(i):
			_detalhe("Runa perdida", "O cajado tem lugar para mais luzes. Alguém, em alguma aldeia, guarda esta.", [], "")
			return
		var preco := Progresso.preco_da_runa(i)
		_detalhe(Poderes.FICHAS[i].nome, Poderes.FICHAS[i].texto, ["roda do mouse"] if Progresso.poderes.size() > 1 else [], "Acender no cajado" if i != Progresso.poder else "",
			"Para fortalecer: %d de cinza, com quem souber mexer em runas. Você tem %d." % [preco, Progresso.tem("cinza")] if preco > 0 else "")
	else:
		var g := Golpes.de(i, _aberta)
		var botoes: Array = {"corre": ["correndo", "+", TECLAS.L], "esquiva": ["Espaço", "e logo", TECLAS.L], "troca": ["2" if _aberta == "maos" else "1"]}.get(i, Array(i.split("")).map(func(x: String) -> String: return TECLAS[x]))
		_detalhe(Golpes.FICHAS[g].nome, _o_que_faz(i), botoes, "", "" if Progresso.sabe(i, _aberta) else "Abre no nível %s." % ROMANO[Golpes.NIVEL[i] - 1])


func _o_que_faz(s: String) -> String:
	for l: Array in Golpes.LISTA[_aberta]:
		if l[0] == s:
			return l[1]
	return {"P": "Varre a frente inteira. Lento, mas pesa.", "PP": "Desce com os dois punhos no chão.", "PLP": "Roda o corpo e varre com a perna."}.get(s, "")


# ------------------------------------------------------------------ traje

func _pagina_do_traje() -> void:
	_lista(Traje.PECAS.keys(), Vector2(92, 170), 104, func(_p: String) -> String: return "", 360)


func _desenha_traje() -> void:
	var n := _pagina
	for p: String in _nos:
		var b: Button = _nos[p]
		var este := p == _item
		var y := b.position.y + 34
		_escreve(_normal, Vector2(92, y), Traje.PECAS[p].nome, 27, Interface.OURO if este else Interface.CLARO)
		n.draw_multiline_string(_italico, Vector2(92, y + 24), Traje.PECAS[p].concede, HORIZONTAL_ALIGNMENT_LEFT, 330, 17, 2, Color(Interface.CLARO, 0.85 if este else 0.5))
		if este and _corpo:                 # uma linha fina até a peça no corpo
			var i := _corpo.find_bone(Traje.PECAS[p].osso)
			var alvo := _quadro.position + _cam.unproject_position(_corpo.global_transform * _corpo.get_bone_global_pose(i).origin + _giro.basis * Traje.PECAS[p].desvio)
			var de := Vector2(100 + _normal.get_string_size(Traje.PECAS[p].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x, y - 8)
			var meio := Vector2(maxf(de.x + 20, 440), y - 8)
			n.draw_polyline(PackedVector2Array([de, meio, alvo]), Color(Interface.OURO, 0.55), 1.2, true)
			n.draw_circle(alvo, 3.0, Interface.OURO)
			n.draw_arc(alvo, 8, 0, TAU, 24, Color(Interface.OURO, 0.7), 1.2, true)
	_escreve(_italico, Vector2(1225, 846), "Arraste com o mouse para girar", 17, Color(Interface.CLARO, 0.45))


func _detalhe_do_traje(p: String) -> void:
	var d: Dictionary = Traje.PECAS[p]
	_detalhe(d.nome, d.texto, [], "", d.concede)
	var c: Array = d.camera
	_mira = Vector3(0, lerpf(c[0], 0.95, 0.45), 0)
	_olho = _mira + Vector3(0, 0.25, float(c[1]) * 2.0)
	_vira = deg_to_rad(c[2])


# ------------------------------------------------------------------ diário e pertences

func _artefatos() -> Array:
	return Progresso.PERTENCES.keys().filter(func(i: String) -> bool: return Progresso.PERTENCES[i].has("peca") and Progresso.tem(i) > 0)


func _pagina_do_diario() -> void:
	var papeis: Array = Progresso.escritos.duplicate()
	if "diario" in papeis:                  # o livro vem primeiro; o resto está entre as páginas
		papeis.erase("diario")
		papeis.push_front("diario")
	_lista(papeis, Vector2(92, 190), 46, func(i: String) -> String: return Folha.dados(i).nome, 380)
	_lista(_artefatos(), Vector2(540, 190), 46, func(i: String) -> String: return Progresso.PERTENCES[i].nome, 380)


func _desenha_diario() -> void:
	var a := _artefatos().size()
	for l: Array in [[92.0, "Escritos", Progresso.escritos.size()], [540.0, "Artefatos", a]]:
		_escreve(_italico, Vector2(l[0], 170), l[1], 20, Color(Interface.OURO, 0.8))
		_pagina.draw_line(Vector2(l[0], 182), Vector2(l[0] + 360, 182), Color(Interface.OURO, 0.25), 1.0, true)
	if a == 0:
		_escreve(_italico, Vector2(540, 216), "Nada ainda.", 19, Color(Interface.CLARO, 0.45))


func _pagina_dos_pertences() -> void:
	_lista(Progresso.PERTENCES.keys().filter(func(i: String) -> bool: return Progresso.tem(i) > 0 and not Progresso.PERTENCES[i].has("peca")), Vector2(92, 170), 50, _rotulo, 520)


func _rotulo(i: String) -> String:
	var p: Dictionary = Progresso.PERTENCES[i]
	var n := Progresso.tem(i)
	if p.has("junta"):
		return "%s   %d de %d" % [p.nome, (n - 1) % int(p.junta) + 1, p.junta]
	return "%s   %d%s" % [p.nome, n, " de %d" % p.limite if p.has("limite") else ""]


# ------------------------------------------------------------------ o que vale para todas

func _desenha() -> void:
	var n := _pagina
	n.draw_line(Vector2(90, 84), Vector2(n.size.x - 84, 84), Color(Interface.OURO, 0.22), 1.0, true)
	for b: Button in _abas.get_children():
		if b.get_meta("aba") == _aba:
			var x := _abas.position.x + b.position.x
			n.draw_line(Vector2(x, 84), Vector2(x + b.size.x, 84), Interface.OURO, 2.5, true)
	match _aba:
		"poder": _desenha_poder()
		"traje": _desenha_traje()
		"diario": _desenha_diario()


func _escolhe(i: String) -> void:
	var mudou := i != _item
	_item = i
	match _aba:
		"poder":
			_detalhe_do_poder(i)
			if i in MEDALHAS and i != _aberta:
				_aberta = i
				_encher.call_deferred()
		"traje": _detalhe_do_traje(i)
		"diario":
			if Progresso.PERTENCES.has(i):
				var p: Dictionary = Progresso.PERTENCES[i]
				_detalhe(p.nome, p.texto, [], "Examinar")
				if mudou or _mostruario.get_child_count() == 0:
					_expor(p.peca, p.perto, p.get("vira", Vector3.ZERO))
			else:
				_detalhe(Folha.dados(i).nome, DONOS.get(Folha.dados(i).dono, ""), [], "Ler")
				if mudou or _mostruario.get_child_count() == 0:
					_expor("diario" if i == "diario" else "folha", 0.70, Vector3(72, -14, 0))
		"pertences": _detalhe(Progresso.PERTENCES[i].nome, Progresso.PERTENCES[i].texto, [], "Usar" if Progresso.PERTENCES[i].usa else "")
	if mudou:
		_mostra()


func _detalhe(nome: String, texto: String, botoes: Array, acao: String, nota := "") -> void:
	_nome.text = nome
	_texto.text = texto
	_nota.text = nota
	_nota.visible = nota != ""
	_acao.text = acao
	_acao.visible = acao != ""
	_teclas.visible = not botoes.is_empty()
	for c in _teclas.get_children():
		_teclas.remove_child(c)
		c.queue_free()
	for t: String in botoes:
		var solto := t in ["+", "e logo", "e"]
		var l := _letra(18, "500-normal", Color(Interface.CLARO, 0.6) if solto else Interface.OURO)
		l.text = t
		if not solto:
			l.add_theme_stylebox_override("normal", _moldura(0.55, 0.04))
		_teclas.add_child(l)


func _agir() -> void:
	match _aba:
		"poder":
			if _item in Progresso.poderes and _item != Progresso.poder:
				Progresso.escolher(Progresso.poderes.find(_item))
				Sons.tocar("aprende", Vector3.INF, -12.0, 1.2)
				_detalhe_do_poder(_item)
		"diario":
			if Progresso.PERTENCES.has(_item):
				var p: Dictionary = Progresso.PERTENCES[_item]
				var e := Exame.abrir(self, PecasLenha.criar(p.peca), p.nome, p.perto, p.get("vira", Vector3.ZERO))
				e.layer = layer + 1
				await e.fechou
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			elif _item != "":
				Folha.abrir(self, _item)
		"pertences":
			if _item != "" and lio.get_node("CombatComponent").usar_erva(_item):
				_encher()


## Toca o golpe inteiro: numa sequência, um depois do outro. Nas medalhas, o Feitiço.
func _mostra() -> void:
	_espera = 0.9
	var fila: Array[String] = []
	var magia := ""
	if _aba == "poder" and _item in MEDALHAS:
		magia = "" if _item == "mago" or _item == "maos" and not Progresso.maos or _item in Poderes.FICHAS and not _item in Progresso.poderes else (Poderes.FICHAS[_item] if _item in Poderes.FICHAS else Poderes.da_arma(_item)).get("feitico", "")
	if _aba == "poder" and _item == "mago" and Progresso.especial:
		fila.append("mago_luta")
	elif magia != "":
		fila.append(Poderes.FEITICOS[magia].anim)
	elif _aba == "poder" and SOLTOS.has(_item):
		fila.append(Golpes.de(_item, _aberta))
	elif _aba == "poder" and Golpes.CADEIAS.cajado.has(_item):
		for n in _item.length():
			fila.append(Golpes.de(_item.left(n + 1), _aberta))
	else:
		fila.append("ajeita" if _aba != "traje" else "parado" if _anim.has_animation("parado") else "ajeita")
	_anim.clear_queue()
	_anim.play(fila[0], 0.15)
	_tocar_fila(fila)


func _tocar_fila(fila: Array[String]) -> void:
	var minha := _item + _aba + _aberta
	for i in fila.size() - 1:
		await get_tree().create_timer(Golpes.FICHAS[fila[i]].emenda + 0.06 if Golpes.FICHAS.has(fila[i]) else _anim.current_animation_length + 0.3).timeout
		if not visible or minha != _item + _aba + _aberta or _anim.current_animation != fila[i] and _anim.is_playing():
			return
		_anim.play(fila[i + 1], 0.08)

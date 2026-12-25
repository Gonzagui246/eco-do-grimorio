## Tudo o que aparece na tela: legendas, objetivo, lições de golpe, marca de interação, faixas de cinema, títulos e escurecimento.
class_name Interface
extends CanvasLayer

const FONTE := "res://assets/fontes/eb-garamond-latin-%s.woff2"
const CLARO := Color(0.90, 0.87, 0.80)
const OURO := Color(0.93, 0.76, 0.48)
const SENHOR := Color(0.68, 0.78, 0.86)          ## a voz de quem não aparece

static var toque := false                ## tela de celular (celular/): os botões ficam na tela, e nenhum texto cita teclas

## O que cada lição diz no lugar das teclas.
const NO_TOQUE := {"Partir a lenha": "Toque em Golpe", "Golpe rápido": "Botão Golpe", "Golpe forte": "Botão Forte", "Esquiva": "Botão Esquiva, com uma direção",
	"Agachar": "Botão Agachar", "Lança": "Agache no capim\nMirar ergue a lança\nArremessar solta", "Montar": "Arraste para levar a peça", "Trocar de arma": "Um botão alterna cajado e mãos",
	"Feitiço do cajado": "Com o cajado na mão, toque em Feitiço", "Feitiço das mãos": "Com as mãos livres, toque em Feitiço"}

var lio: PlayerController
var _legenda: Label
var _objetivo: Label
var _licao: VBoxContainer
var _licao_nome: Label
var _licao_tecla: Label
var _licao_conta: Label
var _faixas: Array[ColorRect] = []
var _preto: ColorRect
var _titulo: Label
var _sub: Label
var _pular: Label
var _marca: Control
var _marca_texto: Label
var _filme: VideoStreamPlayer
var _sangue: ColorRect
var _dor := 0.0
var _t_legenda: Tween
var _t_objetivo: Tween
var _t_preto: Tween
var _espera: Label


func _ready() -> void:
	layer = 5
	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0, 0)
	for i in 2:
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		add_child(f)
		_faixas.append(f)
	_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_preto)
	_sangue = ColorRect.new()
	_sangue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sangue.material = ShaderMaterial.new()
	_sangue.material.shader = preload("res://shaders/ferida.gdshader")
	_sangue.hide()
	add_child(_sangue)
	_legenda = _texto(30, "500-normal", Control.PRESET_BOTTOM_WIDE, -82, -12)
	_objetivo = _texto(25, "500-italic", Control.PRESET_TOP_WIDE, 44, 90)
	_titulo = _texto(120, "400-normal", Control.PRESET_FULL_RECT, 0, -60)
	_sub = _texto(38, "400-italic", Control.PRESET_FULL_RECT, 100, 0)
	_pular = _texto(18, "400-normal", Control.PRESET_BOTTOM_RIGHT, -38, -12)
	_pular.offset_left = -260
	_pular.offset_right = -28
	_pular.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pular.text = "" if toque else "Enter  pular"
	_licao = VBoxContainer.new()
	_licao.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_licao.offset_left = -420
	_licao.offset_right = -70
	_licao.offset_top = -60
	_licao.modulate.a = 0.0
	add_child(_licao)
	_licao_nome = _linha(38, "500-normal", OURO)
	_licao_tecla = _linha(23, "400-normal", CLARO)
	_licao_tecla.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_licao_tecla.custom_minimum_size.x = 350
	_licao_conta = _linha(21, "400-italic", Color(CLARO, 0.8))
	_marca = Control.new()
	_marca.draw.connect(_desenha_marca)
	add_child(_marca)
	_marca_texto = _texto(23, "500-normal", Control.PRESET_TOP_LEFT, 0, 0)
	_marca_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_marca_texto.modulate.a = 1.0
	if lio:
		var painel := Painel.new()
		painel.lio = lio
		add_child(painel)
		move_child(painel, _preto.get_index())          # o escurecer cobre as barras
	# nada aqui é clicável: sem isto a tela preta do escurecer engole o mouse e a câmera não gira
	for c: Control in find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _estilo(l: Label, tam: int, fonte: String, cor: Color) -> void:
	l.add_theme_font_override("font", load(FONTE % fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 7)


func _texto(tam: int, fonte: String, lugar: Control.LayoutPreset, cima: float, baixo: float) -> Label:
	var l := Label.new()
	_estilo(l, tam, fonte, CLARO)
	l.set_anchors_and_offsets_preset(lugar)
	l.offset_top = cima
	l.offset_bottom = baixo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	add_child(l)
	return l


func _linha(tam: int, fonte: String, cor: Color) -> Label:
	var l := Label.new()
	_estilo(l, tam, fonte, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_licao.add_child(l)
	return l


func _some(n: CanvasItem, para: float, s: float) -> Tween:
	var t := create_tween()
	t.tween_property(n, "modulate:a", para, s)
	return t


## Tempo confortável de leitura para um texto.
static func leitura(texto: String) -> float:
	return clampf(1.4 + texto.length() * 0.055, 2.2, 6.5)


## Legenda na parte de baixo. A voz da luz aparece dourada; a do senhor, azulada.
func legenda(texto: String, s := 0.0, da_luz := false, do_senhor := false) -> void:
	_legenda.text = texto
	_legenda.add_theme_color_override("font_color", OURO if da_luz else SENHOR if do_senhor else CLARO)
	_legenda.add_theme_font_override("font", load(FONTE % ("500-italic" if da_luz or do_senhor else "500-normal")))
	if _t_legenda:
		_t_legenda.kill()
	_t_legenda = create_tween()
	_t_legenda.tween_property(_legenda, "modulate:a", 1.0, 0.35)
	_t_legenda.tween_interval(s if s > 0.0 else leitura(texto))
	_t_legenda.tween_property(_legenda, "modulate:a", 0.0, 0.5)


## Objetivo no alto da tela; fica visível por alguns segundos e volta quando muda.
func objetivo(texto: String) -> void:
	_objetivo.text = texto
	if _t_objetivo:
		_t_objetivo.kill()
	_t_objetivo = create_tween()
	_t_objetivo.tween_property(_objetivo, "modulate:a", 0.0 if texto == "" else 1.0, 0.8)
	if texto != "":
		Sons.tocar("aviso", Vector3.INF, -16.0)
		_t_objetivo.tween_interval(9.0)
		_t_objetivo.tween_property(_objetivo, "modulate:a", 0.45, 1.5)


func licao(nome: String, tecla: String, conta: String) -> void:
	if toque:
		tecla = NO_TOQUE.get(nome, "")
		conta = "" if nome == "Montar" else conta
	_licao_nome.text = nome
	_licao_tecla.text = tecla
	_licao_tecla.visible = tecla != ""
	_licao_conta.text = conta
	_some(_licao, 1.0, 0.5)


func contar(texto: String) -> void:
	_licao_conta.text = texto


func fecha_licao() -> void:
	_some(_licao, 0.0, 0.6)


func cinema(sim: bool, s := 0.8, pode_pular := true) -> void:
	var h := get_viewport().get_visible_rect().size.y * 0.105 if sim else 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_faixas[0], "offset_bottom", h, s)
	t.tween_property(_faixas[1], "offset_top", -h, s)
	t.tween_property(_pular, "modulate:a", 0.55 if sim and pode_pular else 0.0, s)
	if sim:
		_objetivo.modulate.a = 0.0
		if _t_objetivo:
			_t_objetivo.kill()


## Filme pronto (finalizado no EffectCraft) ocupando a tela, por baixo das legendas.
## `soma` faz o preto do filme ficar transparente: serve para o título aparecer sobre o jogo.
func filme(arquivo: String, soma := false) -> VideoStreamPlayer:
	fechar_filme()
	_filme = VideoStreamPlayer.new()
	_filme.stream = load(arquivo)
	_filme.expand = true
	_filme.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if soma:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_filme.material = m
	add_child(_filme)
	move_child(_filme, _preto.get_index() + 1)
	_filme.play()
	return _filme


func fechar_filme() -> void:
	if is_instance_valid(_filme):
		_filme.stop()
		_filme.queue_free()
	_filme = null


func escurecer(alfa: float, s := 1.0) -> void:
	if _t_preto:
		_t_preto.kill()
	if s <= 0.0:
		_preto.color.a = alfa
		return
	_t_preto = create_tween()
	_t_preto.tween_property(_preto, "color:a", alfa, s)


## Um golpe levado: as bordas da tela pulsam em vermelho escuro.
func ferir(_resta: float) -> void:
	_dor = 1.0


## Quanto falta de vida (0 = inteiro): deixa as bordas fechadas enquanto ele não se recupera.
func sangue(falta: float) -> void:
	_dor = move_toward(_dor, 0.0, get_process_delta_time() * 1.6)
	var k := maxf(_dor * 0.75, smoothstep(0.25, 1.0, falta))
	_sangue.visible = k > 0.01
	(_sangue.material as ShaderMaterial).set_shader_parameter("forca", k)


func titulo(grande: String, pequeno: String, s: float, desce := 0.0) -> void:
	_titulo.text = grande
	_sub.text = pequeno
	for l: Label in [_titulo, _sub]:
		if not l.has_meta("alto"):
			l.set_meta("alto", l.position.y)
		l.position.y = l.get_meta("alto") + desce
	for l: Label in [_titulo, _sub]:
		var t := create_tween()
		t.tween_interval(0.0 if l == _titulo else 0.9)
		t.tween_property(l, "modulate:a", 1.0, 1.4)
		t.tween_interval(maxf(0.1, s - (2.8 if l == _titulo else 3.7)))
		t.tween_property(l, "modulate:a", 0.0, 1.4)


## Um poder recebido: as bordas escurecem, o nome, de quem ele era e o que ele faz.
func poder(nome: String, de_quem: String, faz: String, s: float) -> void:
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/borda_escura.gdshader")
	m.set_shader_parameter("forca", 0.0)
	fundo.material = m
	add_child(fundo)
	move_child(fundo, 0)
	var t := create_tween()
	t.tween_property(m, "shader_parameter/forca", 1.0, 1.2)
	t.tween_interval(maxf(0.1, s - 2.4))
	t.tween_property(m, "shader_parameter/forca", 0.0, 1.2)
	t.tween_callback(fundo.queue_free)
	titulo(nome, de_quem, s)
	var l := _texto(28, "500-normal", Control.PRESET_FULL_RECT, 210, 0)
	l.text = faz
	l.modulate.a = 0.0
	var t2 := create_tween()
	t2.tween_interval(1.8)
	t2.tween_property(l, "modulate:a", 1.0, 1.2)
	t2.tween_interval(maxf(0.1, s - 4.4))
	t2.tween_property(l, "modulate:a", 0.0, 1.4)
	t2.tween_callback(l.queue_free)


func apagar_titulo() -> void:
	_titulo.text = ""
	_sub.text = ""


func _process(_dt: float) -> void:
	var perto: Array = []
	_marca_texto.visible = false
	if lio and lio.controlavel and lio.estados.livre():
		var cam := get_viewport().get_camera_3d()
		var alvo: Interagivel = lio.get_node("InteractionComponent").alvo
		for i: Interagivel in get_tree().get_nodes_in_group("interagivel"):
			var d := lio.global_position.distance_to(i.global_position)
			if not i.ativo or d > i.alcance + 2.6 or cam.is_position_behind(i.global_position):
				continue
			var p := cam.unproject_position(i.global_position)
			if not cam.get_viewport().get_visible_rect().grow(40).has_point(p):
				continue
			p.y = minf(p.y, get_viewport().get_visible_rect().size.y * 0.86)          # mais embaixo ficam as legendas
			perto.append([p, i == alvo, 1.0 - smoothstep(i.alcance + 1.4, i.alcance + 2.6, d), i.visto])
			if i == alvo:
				_marca_texto.visible = true
				_marca_texto.text = i.acao if toque else "E   " + i.acao
				_marca_texto.position = p + Vector2(20, -17)
	_marca.set_meta("perto", perto)
	_marca.queue_redraw()


func _desenha_marca() -> void:
	for m: Array in _marca.get_meta("perto", []):
		var r := 6.5 if m[1] else 3.5
		var p: Vector2 = m[0]
		var losango := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		var a: float = m[2] * (0.45 if m[3] else 0.95)
		_marca.draw_colored_polygon(losango, Color(OURO if m[1] else CLARO, a))


## Três pontos que acendem um depois do outro, no canto, enquanto o próximo cenário chega do disco.
func carregando(sim: bool) -> void:
	if not sim:
		if is_instance_valid(_espera):
			_espera.queue_free()
		_espera = null
		return
	if is_instance_valid(_espera):
		return
	_espera = Label.new()
	_espera.text = "•  •  •"
	_espera.add_theme_font_size_override("font_size", 26)
	_espera.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36))
	_espera.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 56)
	_espera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_espera.modulate.a = 0.0
	add_child(_espera)
	var t := _espera.create_tween().set_loops()
	t.tween_property(_espera, "modulate:a", 0.9, 0.7).set_trans(Tween.TRANS_SINE).set_delay(0.25)
	t.tween_property(_espera, "modulate:a", 0.15, 0.7).set_trans(Tween.TRANS_SINE)

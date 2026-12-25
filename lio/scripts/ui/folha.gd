## Um papel visto de perto: as folhas do senhor, o diário e o mapa do avô. Os textos estão em textos/escritos.json;
## os desenhos, só a tinta, em assets/escritos (blender/escritos.py).
class_name Folha
extends CanvasLayer

signal fechou

const TEXTOS := "res://textos/escritos.json"
const DESENHOS := "res://assets/escritos/"
const LETRA := {"senhor": ["la-belle-aurore", 50, 0.30], "avo": ["homemade-apple", 34, 0.12],
	"forjador": ["rock-salt", 27, 0.42], "menina": ["schoolbell", 46, 0.10], "carvoeiro": ["rock-salt", 25, 0.40]}       ## fonte, tamanho e quanto as linhas se apertam
const TINTA := Color(0.15, 0.09, 0.05, 0.92)
const OURO := Color(1.0, 0.72, 0.30)
const TAMANHOS := {"folha": Vector2(900, 1240), "livro": Vector2(1600, 1080), "mapa": Vector2(1500, 1180)}
const CONCENTRA := 2.8                  ## segundos com o botão preso até o caminho aparecer inteiro

static var aberta: Folha                ## a que está na tela agora
static var _escritos: Dictionary

var qual := ""
var viagem := 0.0                       ## na partida o caminho anda sozinho, neste tanto de segundos
var ate := 1.0                          ## até que parte do caminho
var _dados: Dictionary
var _pagina := 0
var _k := 1.0                           ## pontos da tela por ponto do desenho
var _papel := ColorRect.new()
var _tinta := Control.new()             ## o que muda de uma página para outra
var _linha: Control
var _traco := 0.0                       ## quanto do caminho já apareceu
var _achou := false
var _dica: Label
var _t := 0.0
var _saindo := false


## O que está escrito em cada papel.
static func dados(nome: String) -> Dictionary:
	if _escritos.is_empty():
		_escritos = JSON.parse_string(FileAccess.get_file_as_string(TEXTOS))
	return _escritos[nome]


## Com `segundos`, é só para olhar: o caminho anda sozinho até a parte `parte` e quem abriu é que fecha.
static func abrir(pai: Node, nome: String, segundos := 0.0, parte := 1.0) -> Folha:
	var f := Folha.new()
	f.qual = nome
	f.viagem = segundos
	f.ate = parte
	pai.add_child(f)
	aberta = f
	Progresso.achar_escrito(nome)
	return f


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dados = dados(qual)
	var fundo := ColorRect.new()
	fundo.color = Color(0.008, 0.008, 0.012, 0.0)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	create_tween().tween_property(fundo, "color:a", 0.80, 0.45)
	var tela := get_viewport().get_visible_rect().size
	var tam: Vector2 = TAMANHOS[_dados.tipo]
	_k = minf(tela.y * 0.90 / tam.y, tela.x * 0.94 / tam.x)
	_papel.size = tam * _k
	_papel.pivot_offset = _papel.size * 0.5
	var lugar := (tela - _papel.size) * 0.5 - Vector2(0, tela.y * 0.012)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/papel_tela.gdshader")
	m.set_shader_parameter("papel", load("res://assets/environments/texturas/papel/cor.jpg"))
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("semente", float(qual.hash() % 97))
	m.set_shader_parameter("dobras", 1.0 if _dados.tipo != "livro" else 0.0)
	m.set_shader_parameter("livro", 1.0 if _dados.tipo == "livro" else 0.0)
	m.set_shader_parameter("beira", 3.5 if _dados.tipo == "livro" else 11.0)
	_papel.material = m
	add_child(_papel)
	_tinta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papel.add_child(_tinta)
	_dica = _rotulo(21, "res://assets/fontes/eb-garamond-latin-400-normal.woff2", Color(Interface.CLARO, 0.72))
	_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dica.offset_top = -40
	_dica.offset_bottom = -10
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dica)
	_escreve()
	# a mão traz o papel para perto dos olhos
	_papel.position = lugar + Vector2(0, tela.y * 0.10)
	_papel.rotation = 0.045
	_papel.modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_papel, "position", lugar, 0.55)
	t.tween_property(_papel, "rotation", -0.006, 0.55)
	t.tween_property(_papel, "modulate:a", 1.0, 0.30)


func _rotulo(tam: int, fonte: String, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _paginas() -> Array:
	return _dados.paginas


## Põe na folha o desenho e a letra da página atual. Cada texto é [letra, [x, y, largura], tamanho?, "meio"?], nas medidas do desenho;
## na mesma coluna, um nunca começa antes de o de cima acabar.
func _escreve() -> void:
	for c in _tinta.get_children():
		c.queue_free()
	var p: Dictionary = _paginas()[_pagina]
	if p.has("desenho"):
		var lado: Array = {"livro": [0, 0, 800, 1080], "mapa": [0, 20, 1500, 1060]}.get(_dados.tipo, [0, 0, 900, 1240])
		var t := TextureRect.new()
		t.texture = load(DESENHOS + p.desenho + ".png")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(lado[0], lado[1]) * _k
		t.size = Vector2(lado[2], lado[3]) * _k
		_tinta.add_child(t)
	var letra: Array = LETRA[_dados.dono]
	var livre := {}                         ## x da coluna -> primeira altura vaga
	for t: Array in p.get("textos", []):
		var corpo: float = (t[2] if t.size() > 2 else letra[1]) * _k
		var entre := roundi(-corpo * letra[2])
		var l := _rotulo(roundi(corpo), "res://assets/fontes/%s-latin-400-normal.woff2" % letra[0], TINTA)
		l.text = t[0]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(t[1][0] * _k, maxf(t[1][1] * _k, livre.get(t[1][0], 0.0)))
		l.size.x = t[1][2] * _k
		l.add_theme_constant_override("line_spacing", entre)
		l.rotation = -0.004
		if t.size() > 3:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tinta.add_child(l)
		livre[t[1][0]] = l.position.y + l.get_line_count() * (l.get_line_height() + entre) + corpo * 0.55
	if _dados.has("caminho"):
		_linha = Control.new()
		_linha.draw.connect(_desenha_caminho)
		_tinta.add_child(_linha)
	_diz_a_dica()


func _tem_segredo() -> bool:
	return _dados.has("caminho") and not _achou and viagem <= 0.0


func _diz_a_dica() -> void:
	if viagem > 0.0:
		_dica.text = ""
	elif _tem_segredo():
		_dica.text = "Segure Concentrar" if Interface.toque else "Segure o botão direito e se concentre"
	elif _pagina < _paginas().size() - 1:
		_dica.text = "" if Interface.toque else "E  virar a página" + ("          A  voltar" if _pagina > 0 else "")
	else:
		_dica.text = "" if Interface.toque else "E  guardar" + ("          A  voltar" if _pagina > 0 else "")


func _input(e: InputEvent) -> void:
	if _saindo or viagem > 0.0:
		return
	var tratou := true
	if e.is_action_pressed("interagir") or e.is_action_pressed("golpe") or e.is_action_pressed("mover_dir"):
		avancar()
	elif e.is_action_pressed("mover_esq"):
		_virar(-1)
	elif e.is_action_pressed("soltar_mouse") and not _tem_segredo():
		fechar()
	elif not e.is_action("foco"):
		tratou = e is InputEventKey
	if tratou:
		get_viewport().set_input_as_handled()


## Vira a página ou, na última, guarda o papel.
func avancar() -> void:
	if _t < 0.5 or _saindo or _tem_segredo() or viagem > 0.0:
		return
	if _pagina < _paginas().size() - 1:
		_virar(1)
	else:
		fechar()


func _virar(para: int) -> void:
	var nova := _pagina + para
	if nova < 0 or nova >= _paginas().size() or _t < 0.3:
		return
	_t = 0.0
	_pagina = nova
	var t := create_tween()
	t.tween_property(_tinta, "modulate:a", 0.0, 0.13)
	t.tween_callback(_escreve)
	t.tween_property(_tinta, "modulate:a", 1.0, 0.22)


func fechar() -> void:
	if _saindo:
		return
	_saindo = true
	var t := create_tween().set_parallel()
	t.tween_property(_papel, "position:y", _papel.position.y + 90.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	for c: CanvasItem in get_children():
		t.tween_property(c, "modulate:a", 0.0, 0.28)
	await t.finished
	aberta = null
	fechou.emit()
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	var s := Time.get_ticks_msec() * 0.001
	_papel.modulate.v = 0.965 + 0.022 * sin(s * 8.3) * sin(s * 5.1) + 0.018 * sin(s * 1.9)      # a vela não para quieta
	if not _dados.has("caminho"):
		return
	if viagem > 0.0:
		_traco = minf(ate, _traco + dt * ate / viagem)
	elif not _achou:
		# solta antes da hora e o traço recolhe: o mapa só responde a quem quer mesmo ver
		_traco = clampf(_traco + (dt / CONCENTRA if Input.is_action_pressed("foco") else -dt / 1.1), 0.0, 1.0)
		if _traco >= 1.0:
			_achou = true
			Sons.tocar("luz_surge", Vector3.INF, -12.0)
			_diz_a_dica()
	_linha.queue_redraw()


## O caminho se desenha a partir da casa: dourado na ponta, tinta velha por onde já passou.
func _desenha_caminho() -> void:
	if _traco <= 0.0:
		return
	var c := Curve2D.new()
	c.bake_interval = 6.0
	var p: Array = _dados.caminho
	for i in p.size():
		var a := Vector2(p[maxi(i - 1, 0)][0], p[maxi(i - 1, 0)][1])
		var b := Vector2(p[mini(i + 1, p.size() - 1)][0], p[mini(i + 1, p.size() - 1)][1])
		var v := (b - a) / 6.0
		c.add_point(Vector2(p[i][0], p[i][1] + 20.0), -v, v)
	var todo := c.get_baked_length()
	var fim := todo * _traco
	var pontos := PackedVector2Array()
	var cores := PackedColorArray()
	var vivo := 0.35 if _achou else 1.0
	var x := 0.0
	while x < fim:
		var q := c.sample_baked(x)
		q += Vector2(sin(x * 0.11) + sin(x * 0.047 + 2.0), cos(x * 0.13) + sin(x * 0.031)) * 1.4
		pontos.append(q * _k)
		cores.append(Color(0.42, 0.20, 0.06, 0.95).lerp(OURO, maxf(vivo * 0.55, smoothstep(180.0, 0.0, fim - x)) if not _achou else vivo))
		x += 9.0
	if pontos.size() < 2:
		return
	for g: Array in [[17.0, 0.10], [9.0, 0.20]]:
		var brilho := PackedColorArray()
		for i in cores.size():
			brilho.append(Color(OURO, g[1] * (1.0 if not _achou else 0.45)))
		_linha.draw_polyline_colors(pontos, brilho, g[0] * _k * 1.6, true)
	_linha.draw_polyline_colors(pontos, cores, 5.0 * _k, true)
	if _traco < (ate if viagem > 0.0 else 1.0):
		for g: Array in [[26.0, 0.10], [14.0, 0.25], [6.0, 0.9]]:
			_linha.draw_circle(pontos[-1], g[0] * _k * (1.0 + 0.12 * sin(_t * 9.0)), Color(OURO.lightened(0.2), g[1]))

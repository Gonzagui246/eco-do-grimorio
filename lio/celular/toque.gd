## Botões na tela: o polegar esquerdo anda (longe do centro, corre), o direito gira a câmera e aperta os golpes.
## Cada botão vira a ação de mesmo nome (controles.gd); aqui só se decide quais aparecem agora.
class_name Toque
extends CanvasLayer

## ação -> [rótulo, distância do canto de baixo à direita em raios, tamanho em raios]
const LUTA := {
	"golpe": ["Golpe", Vector2(1.5, 1.5), 1.0],
	"golpe_forte": ["Forte", Vector2(3.5, 1.15), 0.78],
	"esquivar": ["Esquiva", Vector2(1.25, 3.5), 0.78],
	"erva": ["Erva", Vector2(3.1, 2.95), 0.64],
	"arma": ["", Vector2(5.15, 1.0), 0.64],
	"feitico": ["Feitiço", Vector2(4.75, 2.5), 0.72],
	"pocao": ["Poção", Vector2(1.2, 5.1), 0.58],
	"agachar": ["Agachar", Vector2(5.15, 1.0), 0.64],
	"foco": ["Mirar", Vector2(3.5, 1.15), 0.78],
}
const USAR := Vector2(3.0, 4.7)
const GIRO := 0.0062
const DO_JOGO := Vector2i(1100, 620)    ## a medida da tela, menor que a do PC para a letra ficar legível
const DOS_MENUS := Vector2i(1300, 740)
const DO_CADERNO := Vector2i(1600, 900)

var _tamanhos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://lugares.json")) if FileAccess.file_exists("res://lugares.json") else {}
var mundo: Node3D                       ## celular.gd
var _f := Control.new()
var _botoes := {}                       ## os que aparecem agora: ação -> [rótulo, centro, raio]
var _anda := -1                         ## qual dedo
var _centro := Vector2.ZERO
var _dedo := Vector2.ZERO
var _olha := {}                         ## dedos que giram a câmera
var _aperta := {}                       ## dedo -> ação
var _mira := false
var _fps := 0.0
var _t := 0.0
var _q := 0
var _letra: Font = load(Interface.FONTE % "500-normal")


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f.draw.connect(_desenha)
	add_child(_f)


## O raio do botão grande: um polegar.
func _r() -> float:
	return minf(_f.size.x, _f.size.y) * 0.105


func _nos_menus() -> bool:
	return mundo.menu.visible or is_instance_valid(mundo.caderno) and mundo.caderno.visible


func _jogando() -> bool:
	return mundo.em_jogo and mundo.lio.controlavel and not _nos_menus() and Folha.aberta == null and Exame.aberto == null and Montagem.aberta == null and not mundo.capitulo.cena.ativa


func _escolhe() -> void:
	_botoes.clear()
	var r := _r()
	var s := _f.size
	if _nos_menus():
		if not mundo.menu.visible:
			_botoes["soltar_mouse"] = ["Fechar", Vector2(s.x - r * 1.4, r * 1.1), r * 0.7]
		return
	if Montagem.aberta:
		_botoes["golpe"] = ["Soltar" if Montagem.aberta.na_mao != "" else "Pegar", s - Vector2(1.5, 1.7) * r, r]
		_botoes["poder_seguinte"] = ["Girar", s - Vector2(3.5, 1.3) * r, r * 0.78]
		_botoes["agachar"] = ["Sair", Vector2(s.x - r * 1.4, r * 1.1), r * 0.6]
		return
	if Folha.aberta and not Exame.aberto and (Folha.aberta.viagem > 0.0 or Folha.aberta._tem_segredo()):
		if Folha.aberta.viagem <= 0.0:
			_botoes["foco"] = ["Concentrar", s - Vector2(1.7, 1.6) * r, r]
		return
	if Folha.aberta or Exame.aberto:
		_botoes["interagir"] = ["Seguir", s - Vector2(1.7, 1.6) * r, r]
		return
	if mundo.capitulo.cena.ativa:
		_botoes["pular_cena"] = ["Pular", Vector2(s.x - r * 1.4, r * 1.1), r * 0.6]
		return
	if not _jogando():
		return
	_botoes["soltar_mouse"] = ["Pausa", Vector2(s.x - r * 1.4, r * 1.1), r * 0.6]
	var c: CombatComponent = mundo.capitulo.combate
	var cacando: bool = mundo.lio.lanca != null
	var lutando: bool = mundo.capitulo.batalha != null
	for a: String in LUTA:
		var t: String = LUTA[a][0]
		match a:
			"golpe":
				if cacando:
					t = "Arremessar"
				elif not c.liberado.golpe and not mundo.capitulo.inverno._espera_golpe:
					continue
			"golpe_forte":
				if cacando or not c.liberado.golpe_forte:
					continue
			"esquivar":
				if SonhoBreu.agora:
					t = "Saltar"
				elif not c.liberado.esquivar:
					continue
			"foco":
				if not cacando:
					continue
			"agachar":
				if lutando or SonhoBreu.agora:
					continue
				t = "Levantar" if mundo.lio.agachado else t
			"arma":
				if not lutando and mundo.capitulo.etapa < Capitulo1.Etapa.MESTRE or not c.liberado.golpe:
					continue
				t = "Mãos" if c.arma == "cajado" else "Cajado"
			"erva", "pocao":
				if Progresso.tem(a) <= 0:
					continue
				t += " %d" % Progresso.tem(a)
			"feitico":
				if c.magia.qual() == "":
					continue
		_botoes[a] = [t, s - (LUTA[a][1] if a != "agachar" or mundo.capitulo.etapa < Capitulo1.Etapa.MESTRE else Vector2(6.6, 1.0)) * r - Vector2(0, 0.25 * r), LUTA[a][2] * r]
	var alvo: Interagivel = mundo.lio.get_node("InteractionComponent").alvo
	if alvo:
		_botoes["interagir"] = ["Usar", s - USAR * r - Vector2(0, 0.25 * r), r * 0.8]


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for a: String in _botoes:
				if e.position.distance_to(_botoes[a][1]) < _botoes[a][2] * 1.12:
					_aperta[e.index] = a
					_age(a, true)
					get_viewport().set_input_as_handled()
					return
			if not _jogando():
				_olha[e.index] = true
			elif e.position.x < _f.size.x * 0.42 and _anda < 0:
				_anda = e.index
				_centro = e.position
				_dedo = e.position
			else:
				_olha[e.index] = true
		else:
			if _aperta.has(e.index):
				_age(_aperta[e.index], false)
				_aperta.erase(e.index)
			_olha.erase(e.index)
			if e.index == _anda:
				_para()
	elif e is InputEventScreenDrag:
		if e.index == _anda:
			_dedo = e.position
			_andar((_dedo - _centro) / (_r() * 1.1))
		elif _olha.has(e.index):
			if Montagem.aberta:
				Montagem.aberta.mover(Vector2(e.relative.x, -e.relative.y) * 0.0052)
			elif Exame.aberto:                # a peça gira como giraria com o mouse
				Exame.aberto._mexeu = true
				Exame.aberto._vai = e.relative * 0.3
			elif _jogando():
				var k := GIRO * 390.0 / minf(_f.size.x, _f.size.y)
				mundo.lio.camera.virar(-e.relative.x * k, -e.relative.y * k * 0.8)


func _age(a: String, sim: bool) -> void:
	if a == "foco" and _jogando():          # mirar fica ligado até o próximo toque: o polegar precisa girar a câmera
		if sim:
			_mira = not _mira
			if _mira:
				Input.action_press("foco")
			else:
				Input.action_release("foco")
		return
	if a == "arma":
		if not sim:
			return
		a = "arma_maos" if mundo.capitulo.combate.arma == "cajado" else "arma_cajado"
	var e := InputEventAction.new()
	e.action = a
	e.pressed = sim
	Input.parse_input_event(e)
	if a.begins_with("arma_"):
		var solta := e.duplicate()
		solta.pressed = false
		Input.parse_input_event(solta)


func _para() -> void:
	_anda = -1
	_andar(Vector2.ZERO)


func _andar(v: Vector2) -> void:
	var corre := v.length() > 1.35
	v = v.limit_length(1.0)
	for p: Array in [["mover_dir", v.x], ["mover_esq", -v.x], ["mover_tras", v.y], ["mover_frente", -v.y]]:
		if p[1] > 0.01:
			Input.action_press(p[0], p[1])
		else:
			Input.action_release(p[0])
	if corre:
		Input.action_press("disparar")
	else:
		Input.action_release("disparar")


func _process(dt: float) -> void:
	_t += dt / maxf(Engine.time_scale, 0.01)
	_q += 1
	if _t >= 1.0:
		_fps = _q / _t
		_t = 0.0
		_q = 0
	if _anda >= 0 and not _jogando():       # começou uma cena com o dedo na tela
		_para()
	if _mira and (not _jogando() or mundo.lio.lanca == null):
		_mira = false
		Input.action_release("foco")
	var no_caderno: bool = is_instance_valid(mundo.caderno) and mundo.caderno.visible
	var lista: bool = mundo.menu.visible and mundo.menu.find_children("*", "GridContainer", true, false).size() > 0
	var tela := DO_CADERNO if lista or no_caderno and not mundo.menu.visible else DOS_MENUS if mundo.menu.visible else DO_JOGO
	if get_window().content_scale_size != tela:
		get_window().content_scale_size = tela
	if Input.emulate_mouse_from_touch != _nos_menus():
		Input.emulate_mouse_from_touch = _nos_menus()
	_escolhe()
	_f.queue_redraw()


func _desenha() -> void:
	var r := _r()
	for a: String in _botoes:
		var o: Vector2 = _botoes[a][1]
		var rr: float = _botoes[a][2]
		var cor := Interface.OURO if a == "interagir" else Color(0.90, 0.82, 0.66)
		_f.draw_circle(o, rr, Color(cor, 0.36 if a in _aperta.values() or a == "foco" and _mira else 0.13))
		_f.draw_arc(o, rr, 0, TAU, 40, Color(cor, 0.65), 1.6, true)
		_texto(_botoes[a][0], o + Vector2(0, r * 0.13), r * 0.38, true)
	if _anda >= 0:
		_f.draw_arc(_centro, r * 1.1, 0, TAU, 40, Color(0.90, 0.82, 0.66, 0.5), 1.6, true)
		_f.draw_circle(_centro + (_dedo - _centro).limit_length(r * 1.1), r * 0.5, Color(0.9, 0.82, 0.66, 0.4))
	for l: String in mundo.baixando:
		var h: HTTPRequest = mundo.baixando[l]
		if not _jogando() and not _nos_menus() and not mundo.capitulo.cena.ativa:
			_texto("Baixando o próximo lugar, %d%%" % minf(100.0 * h.get_downloaded_bytes() / float(_tamanhos.get(l, 1e8)), 100.0), _f.size * 0.5, r * 0.4, true)
	_texto("%.0f fps" % _fps, Vector2(r * 1.3, r * 0.45), r * 0.27)


func _texto(t: String, p: Vector2, tam: float, meio := false) -> void:
	var n := int(tam)
	if meio:
		p.x -= _letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * 0.5
	_f.draw_string_outline(_letra, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 4, Color(0, 0, 0, 0.7))
	_f.draw_string(_letra, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(0.95, 0.90, 0.80, 0.95))

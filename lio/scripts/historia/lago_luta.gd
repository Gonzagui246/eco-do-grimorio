## O lago e a cabana. A luz o conduz até a margem e apaga, e a água devolve quem ficou nela. Três candeias de um poste seguram os afogados:
## cada par aceso faz a água recuar e mostra um caminho de pedra, primeiro o da ilha, depois o da enseada, que leva à cabana de quem estudava as letras.
## Nada aqui explica a regra: o bilhete na casa de barcos conta o que o dono fazia toda noite.
class_name LagoLuta
extends Node

const DX := 1200.0
const PRAIA := [["afogado"], ["afogado_lama", "afogado"], ["afogado", "afogado_lama", "afogado"]]
const PESCA := [["afogado_lama", "afogado"], ["afogado", "afogado"]]
const ULTIMA := [["afogado", "afogado_lama", "afogado"], ["afogado_velho"]]
const NO_BAU := {"lago": {"itens": [["erva", 1]], "experiencia": 60}, "cabana": {"itens": [["pocao", 1], ["erva", 2]]}}

var cap: Capitulo1
var _mapa: RegiaoMapa
var _molhados: Array[Caminhante] = []
var _gota := 0.0
var _na_agua := false
var _travas := {}                       ## o que a água cobre: nome -> corpo que não deixa passar
var _disse := {}

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


## Ponto do mapa do Blender (leste, norte, altura) no mundo.
static func p(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x + DX, h, -y)


## Entra no cenário e o deixa como a partida estava.
func _entra() -> void:
	mundo.preparar("lago")
	_mapa = await cap.passar_para("lago")
	lio.cajado_visivel(true)
	mundo.atmosfera.mudar("noite")
	if _travas.is_empty():
		_travas.vau = _trava(p(12.6, 53.4), p(16, 53.4), 4.5)
		_travas.enseada = _trava(p(8.0, 61.4), p(13.5, 66.2), 7.0)
		for n: String in _mapa.baus:
			_bau(n)
		var barco := cap.coisa("barco_inacabado", _mapa.lugares.barcos + Vector3(1.1, 0.9, 0.2), 1.6, "")
		barco.ativo = true
	for n: String in _mapa.candeias:
		if cap.feito("candeia_" + n) or cap.etapa > Capitulo1.Etapa.LAGO:
			_mapa.candeias[n].acender(0.0)
	_agua(0.0)


func _trava(onde: Vector3, para: Vector3, larga: float) -> StaticBody3D:
	var f := BoxShape3D.new()
	f.size = Vector3(larga, 5.0, 0.4)
	var c := _mapa._corpo(f, Transform3D(Basis.looking_at((para - onde) * Vector3(1, 0, 1), Vector3.UP), onde))
	return c


func _acesas() -> int:
	return _mapa.candeias.values().filter(func(c: Candeia) -> bool: return c.acesa).size()


## A água vai para a altura que as candeias mandam.
func _agua(s: float) -> void:
	var n := _acesas()
	var y: float = _mapa.agua_baixa[1] if n >= 3 else _mapa.agua_baixa[0] if n == 2 else _mapa._lista("lago")[0][1]
	if s > 0.0:
		create_tween().tween_property(_mapa.lago, "position:y", y, s).set_trans(Tween.TRANS_SINE)
	else:
		_mapa.lago.position.y = y
	if n >= 2:
		_abre("vau")
	if n >= 3:
		_abre("enseada")


func _abre(qual: String) -> void:
	if is_instance_valid(_travas.get(qual)):
		_travas[qual].queue_free()
	_travas[qual] = null


# ------------------------------------------------------------------ o lago

func lago(retomou: bool) -> void:
	if not retomou:
		await _saida_da_mata()
	await _entra()
	var l := _mapa.lugares
	if cap.feito("praia"):
		cap.volta_ao_jogo("noite", cap.no_chao(l.praia + Vector3(-3, 1, 0)), Vector3(1, 0, 0))
	else:
		cap.volta_ao_jogo("noite", l.entrada + Vector3(0, 0.15, 0), Vector3(0.2, 0, -1))
		await _chega(l)
		await _apaga(l)
		await _luta_da_praia(l)
		cap.marcar("praia")
		mundo.atmosfera.mudar("noite", 14.0)
		await cap.espera(1.4)
		cap.pensar("nao_eram_bichos")
		await cap.espera(3.6)
	if not cap.feito("travessia"):
		await _candeias(l)
		await _ultima(l)
		cap.marcar("travessia")
	create_tween().tween_property(_mapa.lago, "sombra", 0.0, 6.0)
	cap.acender_luz(l.outro_lado + Vector3(0, 1.6, 0), 2.0)
	Sons.tocar("luz_surge", l.outro_lado, -4.0)
	cap.objetivo("travessia")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.outro_lado) < 6.0)


## A trilha do acampamento ainda é a da mata; no fim dela a tela escurece e o lago abre.
func _saida_da_mata() -> void:
	mundo.atmosfera.mudar("noite")
	mundo.preparar("lago")
	if not is_instance_valid(cap.luz):
		cap.acender_luz(lio.global_position + Vector3(-1.0, 1.6, -5.0))
	cap.objetivo("luz")
	mundo.jornada.luz = cap.luz
	cap.luz.conduzir(mundo.jornada.curva)
	await cap.ate(func() -> bool: return lio.global_position.z < -61.0)
	mundo.jornada.luz = null


func _trecho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var c: PackedVector3Array = _mapa.caminhos.trilha
	var a := 0
	var b := 0
	for i in c.size():
		if c[i].distance_to(de) < c[a].distance_to(de):
			a = i
		if c[i].distance_to(ate) < c[b].distance_to(ate):
			b = i
	return c.slice(a, b + 1)


func _chega(l: Dictionary) -> void:
	cap.acender_luz(l.entrada + Vector3(0.4, 1.6, -4.5))
	cap.objetivo("luz")
	cap.luz.conduzir(_trecho(l.entrada, l.praia))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.mirante) < 4.0)
	cap.pensar("lago")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.praia) < 7.0)
	cap.objetivo("")


## A luz vai até o fim do píer e some. O silêncio chega antes deles.
func _apaga(l: Dictionary) -> void:
	var lago_ := _mapa.lago
	cap.luz.passear([l.pier + Vector3(0.5, 1.7, 0), l.pier_fim + Vector3(-0.8, 1.5, 0), l.pier_fim + Vector3(1.8, 0.9, 0)] as Array[Vector3], 4.2)
	await cap.espera(4.3)
	cap.luz.apagar(0.9)
	lago_.anel(l.pier_fim + Vector3(1.8, 0, 0), 1.6)
	Sons.tocar("estranho", l.pier_fim, 4.0)
	Sons.ate(cap.som_da_noite, -60.0, 0.8)
	mundo.atmosfera.mudar("luar", 6.0)
	create_tween().tween_property(lago_, "sombra", 1.0, 5.0)
	await cap.espera(1.6)
	cap.pensar("calou")
	for i in 9:
		lago_.anel(p([16.5, 17.2, 16.0][i % 3], [34.0, 43.0, 48.0][i % 3]) + Vector3(randf_range(-1.6, 1.0), 0, randf_range(-1.0, 1.0)), 0.6 + 0.12 * i)
		await cap.espera(0.42)


func _luta_da_praia(l: Dictionary) -> void:
	var disse := [false]
	_na_agua = true
	cap.combate.golpeou.connect(func(_g: String, _n: int) -> void:
		for c in _molhados:
			if is_instance_valid(c) and c._casca > 0.0 and cap.combate.arma == "cajado" and lio.global_position.distance_to(c.global_position) < 3.2 and not disse[0]:
				disse[0] = true
				cap.pensar("resvala")
				tela.licao("Trocar de arma", "1  cajado\n2  mãos", "")
				cap.ate(func() -> bool: return cap.combate.arma == "maos" or not _na_agua, tela.fecha_licao))
	await _luta(PRAIA, l.praia + Vector3(-2.0, 0, 0), Vector3(1, 0, 0), [[16.5, 34.0], [17.2, 43.0], [16.0, 48.5]])


## Uma luta à beira da água: `de_onde` são pontos do mapa, já no fundo.
func _luta(ondas: Array, volta: Vector3, olha: Vector3, de_onde: Array) -> void:
	var b := Batalha.criar(cap, cap.no_chao(volta + Vector3.UP), olha)
	b.chega = _sai_da_agua
	_na_agua = true
	await b.lutar(ondas, de_onde.map(func(q: Array) -> Vector3: return cap.no_chao(p(q[0], q[1], 0.0))))
	_na_agua = false
	_molhados.clear()


func _sai_da_agua(c: Caminhante, k: int) -> void:
	_molhados.append(c)
	await cap.espera(0.5 + 0.9 * k)
	if not is_instance_valid(c):
		return
	for i in 3:
		_mapa.lago.anel(c.global_position, 1.8 - 0.4 * i)
		await cap.espera(0.18)
	Sons.tocar("riacho", c.global_position, 2.0, 1.3)


func _process(dt: float) -> void:
	if not _na_agua or not _mapa:
		return
	_gota -= dt
	if _gota > 0.0:
		return
	_gota = 0.34
	for c in _molhados:
		if is_instance_valid(c) and _mapa.lago.funda(c.global_position) > 0.05 and c.velocity.length() > 0.3:
			_mapa.lago.anel(c.global_position, 0.75)


# ------------------------------------------------------------------ as candeias

func _candeias(l: Dictionary) -> void:
	cap.objetivo("candeias" if cap.feito("azeite") else "margem")
	for n: String in _mapa.candeias:
		if not _mapa.candeias[n].acesa:
			_poste(n)
	if not cap.feito("azeite"):
		_casa_de_barcos(l)
	cap.coisa("pedra_nomes", l.pedra_nomes, 1.7, "")
	_avisa("vau_fundo", l.vau, "vau")
	_avisa("enseada_funda", l.enseada, "enseada")
	if not cap.feito("pesca"):
		_emboscada(l)
	await cap.ate(func() -> bool: return _acesas() >= 3 and not cena.ativa)


func _casa_de_barcos(l: Dictionary) -> void:
	var folha := cap.coisa("folha_candeias", l.folha_candeias, 1.5, "alcancar", "Ler o bilhete")
	folha.usado.connect(func() -> void:
		if not folha.ativo or not lio.controlavel:
			return
		folha.ativo = false
		lio.controlavel = false
		cap.calar()
		await Folha.abrir(cap, "candeias").fechou
		lio.controlavel = true
		cap.pensar("li_candeias")
		if cap.feito("azeite"):
			cap.objetivo("candeias"))
	var azeite := cap.coisa("azeite", l.azeite, 1.5, "alcancar", "Pegar o azeite")
	azeite.usado.connect(func() -> void:
		if not azeite.ativo:
			return
		azeite.ativo = false
		cap.marcar("azeite")
		cap.objetivo("candeias"))


func _poste(n: String) -> void:
	var c: Candeia = _mapa.candeias[n]
	var i := cap.coisa("candeia_" + n, _mapa.lugares["candeia_" + n] + Vector3(0, 1.3, 0), 1.7, "alcancar", "Acender" if cap.feito("azeite") else "Examinar")
	i.usado.connect(func() -> void:
		if c.acesa or cap.batalha or cena.ativa:
			return
		if not cap.feito("azeite"):
			cap.pensar("candeia_seca")
			cap.objetivo("azeite")
			return
		i.ativo = false
		await _acende(n))
	cap.ate(func() -> bool: return cap.feito("azeite"), func() -> void:
		if is_instance_valid(i):
			i.acao = "Acender")


## Duas pancadas na pederneira e o pavio pega. Com duas acesas a água recua, e a câmera mostra onde.
func _acende(n: String) -> void:
	var c: Candeia = _mapa.candeias[n]
	for k in 2:
		Sons.tocar("pederneira", c.global_position, -3.0, randf_range(0.94, 1.06))
		EfeitosGolpe.faiscas(mundo, c.global_position, Vector3.UP, Color(1.0, 0.50, 0.16), 7, 1.5, 0.005, 60.0)
		await cap.espera(0.55)
	c.acender()
	cap.marcar("candeia_" + n)
	await cap.espera(1.8)
	match _acesas():
		1:
			cap.pensar("praia_acesa")
		2:
			await _agua_recua("vau", p(5.0, 47.0, 4.2), p(20.0, 52.0, -0.7), p(8.0, 49.4, 3.4), p(24.0, 49.5, -0.6))
			cap.pensar("agua_baixou")
			cap.objetivo("ilha")
		3:
			await _agua_recua("enseada", p(2.0, 54.0, 4.0), p(10.0, 63.5, -1.0), p(4.0, 56.6, 3.0), p(12.0, 65.0, -0.9))
			cap.objetivo("de_volta")


func _agua_recua(_qual: String, de: Vector3, olha: Vector3, ate: Vector3, olha2: Vector3) -> void:
	var antes := cap.batalha
	if antes:
		_agua(5.0)
		return
	cena.comeca()
	Sons.tocar("riacho", _mapa.lago.global_position, 4.0, 0.7)
	cena.plano(de, olha, ate, olha2, 6.4, 50, 44)
	await cena.espera(0.8)
	_agua(4.6)
	await cena.espera(5.4)
	cena.termina()


## Diz uma vez por que não dá para passar.
func _avisa(frase: String, onde: Vector3, trava: String) -> void:
	cap.ate(func() -> bool: return _travas.get(trava) == null or (lio.global_position.distance_to(onde) < 3.0 and not cap.batalha), func() -> void:
		if _travas.get(trava) != null and not _disse.has(frase):
			_disse[frase] = true
			cap.pensar(frase))


## No pesqueiro a água é rasa e eles vêm por dois lados.
func _emboscada(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.pesca) < 6.0 and not cap.batalha and not cena.ativa)
	await _luta(PESCA, l.pesca + Vector3(-1.0, 0, 0.6), Vector3(0.2, 0, -1), [[41.5, 24.0], [50.5, 26.0], [46.0, 26.5]])
	cap.marcar("pesca")


# ------------------------------------------------------------------ sem água, eles não têm onde ficar

func _ultima(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.x < p(10.0, 0).x and lio.global_position.distance_to(l.praia) < 14.0)
	cap.objetivo("")
	mundo.atmosfera.mudar("luar", 3.0)
	create_tween().tween_property(_mapa.lago, "sombra", 1.0, 3.0)
	cap.pensar("sem_onde")
	await cap.espera(2.0)
	await _luta(ULTIMA, l.praia + Vector3(-3.0, 0, 0), Vector3(1, 0, 0), [[17.0, 40.0], [16.5, 33.0], [16.0, 48.0]])
	mundo.atmosfera.mudar("noite", 10.0)
	await cap.espera(1.2)
	cap.pensar("velho_caiu")
	await cap.espera(2.4)


func _bau(n: String) -> void:
	var b: RegiaoMapa.Bau = _mapa.baus[n]
	var i := cap.coisa("bau_" + n, b.global_position, 1.6, "abaixar", "Abrir")
	i.usado.connect(func() -> void:
		if b.aberto:
			return
		i.ativo = false
		b.abrir()
		await cap.espera(0.9)
		for it: Array in NO_BAU[n].itens:
			await cap.guardar(it[0], it[1])
		if NO_BAU[n].has("experiencia"):
			Progresso.ganhar(NO_BAU[n].experiencia))


# ------------------------------------------------------------------ a cabana

func cabana(retomou: bool) -> void:
	if retomou:
		await _entra()
		var o: Vector3 = _mapa.lugares.outro_lado
		cap.volta_ao_jogo("noite", cap.no_chao(o + Vector3.UP) + Vector3(0, 0.1, 0), Vector3(1, 0, -0.6))
	mundo.preparar_jornada()
	var l := _mapa.lugares
	if not is_instance_valid(cap.luz) or cap.luz.forca < 0.2:
		cap.acender_luz(lio.global_position + Vector3(2.5, 1.6, -3.0))
	cap.objetivo("cabana")
	cap.luz.conduzir(_trecho(l.outro_lado, l.porta + Vector3(-4.0, 0, 3.0)))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.porta) < 9.5)
	# ela entra primeiro, e a casa responde
	cap.luz.passear([l.porta + Vector3(0.0, 1.5, 1.6), l.porta + Vector3(0.05, 1.45, -0.4), l.manual + Vector3(-0.8, 0.75, 0.3)] as Array[Vector3], 4.4)
	await cap.espera(3.2)
	_mapa.velas.acender(true, 4.2)                 # uma a uma, da porta para o fundo
	Sons.tocar("luz_surge", l.manual, -10.0, 1.2)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.cabana) < 2.6)
	cap.pensar("outra_casa")
	cap.objetivo("vasculhar")
	cap.coisa("estante", l.cabana + Vector3(-0.4, 1.2, -1.75), 1.5)
	cap.coisa("lareira_fria", l.cabana + Vector3(-2.4, 0.5, -0.35), 1.5, "abaixar")
	var copia := cap.coisa("copia_carta", l.cabana + Vector3(0.45, 1.05, -1.75), 1.5, "alcancar", "Ler o papel dobrado")
	copia.usado.connect(func() -> void:
		if not copia.ativo:
			return
		copia.ativo = false
		lio.controlavel = false
		cap.calar()
		await Folha.abrir(cap, "copia_carta").fechou
		lio.controlavel = true
		cap.pensar("li_copia"))
	var manual := cap.coisa("manual", l.manual, 1.6, "", "Ler")
	await manual.usado
	manual.ativo = false
	cap.calar()
	lio.controlavel = false
	var f := Folha.abrir(cap, "manual")
	await f.fechou
	lio.controlavel = true
	cap.pensar("li_manual")
	await cap.espera(4.4)
	cap._voz("ajudar", "voz_2")
	await cap.espera(3.2)
	cap.luz.passear([l.manual + Vector3(-0.8, 1.0, 1.0), l.porta + Vector3(0.05, 1.5, 0.2), l.porta + Vector3(-1.8, 1.7, 2.6)] as Array[Vector3], 3.6)
	await cap.espera(3.0)
	cap.objetivo("subir")
	cap.luz.conduzir(_trecho(l.porta + Vector3(-5.0, 0, 1.0), l.saida))
	await cap.ate(func() -> bool: return lio.global_position.z < l.saida.z + 3.0)
	await _de_volta_a_trilha()


## Atrás da cabana a trilha do templo recomeça.
func _de_volta_a_trilha() -> void:
	lio.controlavel = false
	tela.escurecer(1.0, 0.9)
	await cap.espera(1.0)
	for n: String in cap._coisas.keys():
		if is_instance_valid(cap._coisas[n]) and cap._coisas[n].global_position.x > DX - 200.0:
			cap._coisas[n].queue_free()
			cap._coisas.erase(n)
	cap.na_jornada("noite", 82)
	mundo.largar("lago")
	_mapa = null
	_travas.clear()

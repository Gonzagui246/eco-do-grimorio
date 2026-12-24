## A carvoaria do Carvalhal, entre a cabana e a montanha. Três medas ficaram acesas sem ninguém para vigiar, e a fumaça delas fecha a garganta.
## O fogo respira pelas bocas da meda: tapa-se o lado de onde o vento vem e deixa-se aberto o outro. É a primeira coisa que o Lio aprende sobre o fogo.
## A regra está no papel da choça e na tira de pano; perto do chão ainda dá para respirar.
class_name Carvoaria
extends Node

const DX := 2800.0
## Raio, altura, ângulos das bocas (iguais aos de blender/casa/carvoaria.py), de onde vem o vento e quais já estão tapadas.
const MEDAS := {
	"oeste": [2.2, 2.1, [45, 135, 225, 315], 270.0, [45, 135, 225]],
	"leste": [2.2, 2.1, [45, 135, 225, 315], 0.0, [135]],
	"grande": [3.0, 2.9, [30, 90, 150, 210, 270, 330], 90.0, [210, 330]],
}
const VIRA := 330.0                     ## o vento da garganta, depois que a meda grande sossega uma vez
const LUTAS := {
	"oeste": {"ondas": [["caminhante"], ["vulto", "caminhante_casca"]], "volta": Vector3(6.0, 0, 3.0), "de": [Vector3(-3.5, 0, 7.0), Vector3(-7.0, 0, -5.0)]},
	"leste": {"ondas": [["vulto", "vulto"], ["caminhante_casca", "vulto"]], "volta": Vector3(-6.5, 0, 0.0), "de": [Vector3(4.5, 0, 6.5), Vector3(3.0, 0, -8.0)]},
	"vento": {"ondas": [["caminhante", "vulto"], ["caminhante_casca", "caminhante"]], "volta": Vector3(0.0, 0, 8.0), "de": [Vector3(-9.5, 0, 0.0), Vector3(9.5, 0, 1.0)]},
	"grande": {"ondas": [["vulto", "vulto", "caminhante"], ["carvoeiro"]], "volta": Vector3(0.0, 0, 8.0), "de": [Vector3(-7.0, 0, -8.0), Vector3(9.5, 0, -2.0), Vector3(-10.0, 0, 3.0)]},
}
const NO_BAU := {"choca": {"itens": [["erva", 2]], "experiencia": 40}, "alto": {"itens": [["raiz", 1], ["erva", 1]], "experiencia": 60}}
const FECHA := -73.0                    ## até onde se anda enquanto a garganta estiver cheia (z do mundo)
const FOLEGO := 2.2                     ## segundos em pé na fumaça até ela machucar
const LARGO := 5.0                      ## da linha da vala até o ar limpo

var cap: Capitulo1
var medas := {}
var _mapa: RegiaoMapa
var _garganta: Array[GPUParticles3D] = []
var _vala: Array[GPUParticles3D] = []
var _nuvens: Array[FogVolume] = []      ## a da garganta e a da vala, só no modo completo
var _sufoca := 0.0
var _erros := 0
var _avisou := -99.0
var _t := 0.0

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


func _entra() -> void:
	mundo.preparar("carvoaria")
	_mapa = await cap.passar_para("carvoaria")
	mundo.largar("lago")
	lio.cajado_visivel(true)
	mundo.atmosfera.mudar("noite")
	_mapa.cinza(0.45)
	var l := _mapa.lugares
	for n: String in MEDAS:
		var d: Array = MEDAS[n]
		var m := Meda.new()
		_mapa.add_child(m)
		m.global_position = l["meda_" + n]
		m.montar(n, d[0], d[1], d[2], d[3], d[4], l["fita_" + n])
		medas[n] = m
		if cap.feito(n):
			if n == "grande":
				m.vento = VIRA
				m.virar(VIRA, 0.0)
			m.sossegar(0.0)
	for n: String in _mapa.baus:
		cap.bau(_mapa.baus[n], NO_BAU[n])
	for n: String in ["folha_respiros", "folha_conta"]:
		var papel := cap.coisa(n, l[n], 1.7, "", "Ler")
		papel.usado.connect(func() -> void: await cap.aldeia._ler(n, "li_" + n.trim_prefix("folha_")))
	_fumaca_da_garganta(l.garganta)
	_fumaca_da_vala(l.vala_a, l.vala_b)
	_mapa.bateu_no_limite.connect(_barrado)
	_abre_a_garganta(0.0)


# ------------------------------------------------------------------ a fumaça

func _fumaca_da_garganta(onde: Vector3) -> void:
	for i in 5:
		var g := Meda.fumaca(26 if not MateriaisCenario.leve else 10, 6.0, 4.2, 1.6, Color(0.17, 0.18, 0.20, 0.55))
		(g.process_material as ParticleProcessMaterial).gravity = Vector3(0.05, 0.05, 0.10)
		_mapa.add_child(g)
		g.global_position = onde + Vector3([-2.4, 0.0, 2.4, -1.2, 1.2][i], [1.0, 1.4, 1.0, 3.0, 3.2][i], [0.0, -0.8, 0.0, -1.6, -1.6][i])
		_garganta.append(g)
	_nuvens.append(_nuvem(onde + Vector3(0, 2.5, -1.0), Vector3(11, 8, 8), 0.0))


func _fumaca_da_vala(a: Vector3, b: Vector3) -> void:
	for i in 5:
		var g := Meda.fumaca(18 if not MateriaisCenario.leve else 8, 5.0, 2.6, 1.5, Color(0.19, 0.20, 0.21, 0.42))
		(g.process_material as ParticleProcessMaterial).gravity = Vector3(-0.06, 0.0, 0.04)
		_mapa.add_child(g)
		g.global_position = a.lerp(b, i / 4.0) + Vector3(0, 2.1, 0)
		_vala.append(g)
	var n := _nuvem((a + b) * 0.5 + Vector3(0, 2.6, 0), Vector3(a.distance_to(b) + 3.0, 2.6, 7.5), 0.55)
	if n:
		n.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	_nuvens.append(n)
	if cap.feito("leste"):
		_limpa_a_vala(0.0)


func _nuvem(p: Vector3, tam: Vector3, denso: float) -> FogVolume:
	if MateriaisCenario.leve:
		return null
	var v := FogVolume.new()
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	v.size = tam
	var m := FogMaterial.new()
	m.density = denso
	m.albedo = Color(0.55, 0.56, 0.60)
	m.edge_fade = 0.5
	v.material = m
	_mapa.add_child(v)
	v.global_position = p
	return v


func _quietas() -> int:
	return medas.values().filter(func(m: Meda) -> bool: return m.quieta).size()


## Cada meda que sossega tira um terço da fumaça; sem as três, não se passa.
func _abre_a_garganta(s: float) -> void:
	var resta := 1.0 - _quietas() / 3.0
	for g in _garganta:
		g.amount_ratio = maxf(0.02, resta)
		g.emitting = resta > 0.0
	if _nuvens[0]:
		create_tween().tween_property(_nuvens[0].material, "density", 0.9 * resta, maxf(0.01, s))
	_mapa.limite_z = FECHA if resta > 0.0 else -INF


func _limpa_a_vala(s: float) -> void:
	for g in _vala:
		g.emitting = false
	if _nuvens.size() > 1 and _nuvens[1]:
		create_tween().tween_property(_nuvens[1].material, "density", 0.0, maxf(0.01, s))


## Quanto falta para sair da vala; negativo dentro dela.
func _na_vala() -> float:
	var a: Vector3 = _mapa.lugares.vala_a
	var b: Vector3 = _mapa.lugares.vala_b
	var eu := lio.global_position
	eu.y = 0.0
	return Geometry3D.get_closest_point_to_segment(eu, a * Vector3(1, 0, 1), b * Vector3(1, 0, 1)).distance_to(eu) - LARGO


func _barrado() -> void:
	if _t - _avisou > 9.0 and lio.global_position.z < FECHA + 4.0:
		_avisou = _t
		cap.pensar("garganta_fechada")


func _physics_process(dt: float) -> void:
	if not _mapa or cap.etapa != Capitulo1.Etapa.CARVOARIA:
		return
	_t += dt
	if medas.leste.quieta or cap.batalha or not lio.controlavel:
		_sufoca = 0.0
		return
	var dentro := _na_vala() < 0.0
	if dentro and not lio.agachado:
		if _sufoca <= 0.0 and _t - _avisou > 6.0:
			_avisou = _t
			cap.pensar("fumaca_baixa")
			tela.licao("Agachar", "C", "o ar bom fica no chão")
			cap.ate(func() -> bool: return lio.agachado or _na_vala() > 1.0 or not _mapa, tela.fecha_licao)
		_sufoca += dt
		if _sufoca > FOLEGO:
			_sufoca = FOLEGO * 0.45
			cap.combate.apanhar(9, lio.global_position + Vector3(sin(lio.rumo), 0, cos(lio.rumo)))
	else:
		_sufoca = maxf(0.0, _sufoca - dt * 1.5)


# ------------------------------------------------------------------ o caminho

func carvoaria(_retomou: bool) -> void:
	await _entra()
	mundo.preparar("montanha")
	var l := _mapa.lugares
	var volta: Vector3 = l.entrada
	var olha := Vector3(0, 0, -1)
	if cap.feito("oeste") or cap.feito("leste"):
		volta = l.praca
	cap.volta_ao_jogo("noite", cap.no_chao(volta + Vector3.UP) + Vector3(0, 0.1, 0), olha)
	if not cap.feito("chegou"):
		await _chega(l)
		cap.marcar("chegou")
	if not cap.feito("grande"):
		cap.objetivo("medas")
		for n: String in ["oeste", "leste"]:
			if not cap.feito(n):
				_do_lado(n, l)
		await cap.ate(func() -> bool: return cap.feito("oeste") and cap.feito("leste"))
		await _a_grande(l)
	await _sai(l)


## A luz vai na frente e a fumaça da garganta a engole.
func _chega(l: Dictionary) -> void:
	var c := _mapa.curva
	cap.acender_luz(c[4] + Vector3(0, 1.6, 0))
	cap.objetivo("luz")
	cap.luz.conduzir(c.slice(0, _indice(l.praca) + 1))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.praca) < 15.0)
	cap.pensar("carvoaria")
	cap.luz.passear([l.praca + Vector3(-3.0, 1.8, -8.0), l.garganta + Vector3(-1.0, 1.7, 6.0), l.garganta + Vector3(0, 1.7, -3.0)] as Array[Vector3], 6.0)
	await cap.espera(4.6)
	cap.luz.apagar(1.6)
	Sons.tocar("estranho", l.garganta, 2.0)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.praca) < 8.0 or lio.global_position.z < l.praca.z)
	cena.comeca()
	var g: Vector3 = l.garganta
	cena.plano(l.praca + Vector3(-4.0, 2.4, 3.0), g + Vector3(0, 2.2, 0), l.praca + Vector3(-3.2, 2.9, -3.0), g + Vector3(0, 2.0, 0), 7.0, 50, 42)
	await cena.espera(1.0)
	for t: String in cap.textos.pensamentos.fumaca_fecha:
		await cena.fala(t, 0.4)
	cena.termina()


func _indice(onde: Vector3) -> int:
	var c := _mapa.curva
	var i := 0
	for k in c.size():
		if c[k].distance_to(onde) < c[i].distance_to(onde):
			i = k
	return i


## As bocas de uma meda viram coisas que se usam. Devolve quando todas estão certas.
func _acerta(n: String) -> void:
	var m: Meda = medas[n]
	var usos: Array[Interagivel] = []
	for b in m.bocas:
		var i := cap.coisa("boca_%s_%d" % [n, b.angulo], m.global_position + Meda.rumo(b.angulo) * (m.raio + 0.75) + Vector3(0, 0.45, 0), 1.25, "abaixar", "Tapar" if b.aberta else "Abrir")
		i.usado.connect(func() -> void:
			if not i.ativo or cap.batalha or cena.ativa:
				return
			m.mexer(b)
			i.acao = "Tapar" if b.aberta else "Abrir"
			_erros += 1
			if _erros % 7 == 0 and m.certas() < m.bocas.size():
				cap.pensar("pano_dica"))
		usos.append(i)
	await cap.ate(func() -> bool: return m.certas() == m.bocas.size() and not cap.batalha)
	_erros = 0
	for i in usos:
		i.ativo = false
		cap._coisas.erase(cap._coisas.find_key(i))
		i.queue_free()


func _luta(qual: String, centro: Vector3) -> void:
	var s: Dictionary = LUTAS[qual]
	var b := Batalha.criar(cap, cap.no_chao(centro + s.volta + Vector3.UP), -s.volta, _mapa.fora)
	await b.lutar(s.ondas, s.de.map(func(d: Vector3) -> Vector3: return cap.no_chao(centro + d + Vector3.UP)))


## As duas de fora se fazem em qualquer ordem. Na do oeste quem se escondia na fumaça sai quando ela acaba; na do leste, já está à espera.
func _do_lado(n: String, l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l[n]) < 8.5 and not cap.batalha and not cena.ativa)
	if n == "leste":
		await _luta(n, l[n])
	cap.pensar("vento_pano" if _quietas() == 0 else "outra_meda")
	await _acerta(n)
	medas[n].sossegar()
	Sons.tocar("fervura", medas[n].global_position, -2.0, 0.6)
	if n == "oeste":
		await cap.espera(1.4)
		await _luta(n, l[n])
	else:
		_limpa_a_vala(7.0)
	cap.marcar(n)
	await _mostra_a_garganta(l)


## A câmera vai até a garganta: menos fumaça a cada meda.
func _mostra_a_garganta(l: Dictionary) -> void:
	await cap.espera(1.0)
	cena.comeca()
	var g: Vector3 = l.garganta
	cena.plano(g + Vector3(-2.6, 2.6, 13.0), g + Vector3(0, 2.0, 0), g + Vector3(-1.8, 2.4, 10.0), g + Vector3(0, 2.0, 0), 5.6, 48, 44)
	await cena.espera(0.6)
	_abre_a_garganta(4.0)
	await cena.fala(cap.textos.pensamentos["meda_quieta_%d" % _quietas()][0], 1.2)
	cena.termina()


## A do meio dá mais trabalho: quando ela sossega, o vento da garganta vira e é preciso começar de novo.
func _a_grande(l: Dictionary) -> void:
	var m: Meda = medas.grande
	cap.objetivo("meda_grande")
	if not cap.feito("vento"):
		await cap.ate(func() -> bool: return lio.global_position.distance_to(m.global_position) < 13.0)
		cap.pensar("meda_grande")
		await _acerta("grande")
		await cap.espera(1.2)
		m.virar(VIRA)
		Sons.tocar("assobio_2", m.global_position, 2.0, 0.5)
		cap.pensar("vento_virou")
		await cap.espera(1.6)
		await _luta("vento", l.praca)
		cap.marcar("vento")
	else:
		for b in m.bocas:
			b.por(cos(deg_to_rad(b.angulo - 90.0)) <= 0.0)
		m.virar(VIRA, 0.0)
	await _acerta("grande")
	m.sossegar()
	Sons.tocar("fervura", m.global_position, 0.0, 0.5)
	await cap.espera(1.6)
	cap.pensar("carvoeiro_vem")
	await cap.espera(1.4)
	await _luta("grande", l.praca)
	cap.marcar("grande")
	await _mostra_a_garganta(l)


func _sai(l: Dictionary) -> void:
	cap.objetivo("subir")
	_abre_a_garganta(1.0)
	cap.acender_luz(l.garganta + Vector3(0, 1.7, -4.0))
	Sons.tocar("luz_surge", l.garganta, -6.0)
	var c := _mapa.curva
	cap.luz.conduzir(c.slice(_indice(l.garganta)))
	cap.ate(func() -> bool: return not _mapa or lio.global_position.distance_to(l.garganta) < 4.0, func() -> void:
		if _mapa:
			cap.pensar("fogo_respira"))
	cap.ate(func() -> bool: return not _mapa or lio.global_position.distance_to(l.alto) < 5.0, func() -> void:
		if _mapa:
			cap.pensar("alto_claridade"))
	await cap.ate(func() -> bool: return lio.global_position.z < l.saida.z + 2.0)
	lio.controlavel = false
	tela.escurecer(1.0, 0.9)
	await cap.espera(1.0)
	for n: String in cap._coisas.keys():
		if is_instance_valid(cap._coisas[n]) and absf(cap._coisas[n].global_position.x - DX) < 200.0:
			cap._coisas[n].queue_free()
			cap._coisas.erase(n)
	_mapa = null
	medas.clear()
	_garganta.clear()
	_vala.clear()
	_nuvens.clear()

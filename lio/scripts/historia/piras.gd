## As quatro piras do pátio. O fogo sai da cinza que Brás escondeu e passa de uma a outra, na ordem em que eles chegaram.
## Cada pira acesa lembra quem a acendeu: vem pelo próprio caminho, ergue a mão e fica virado para onde veio o seguinte.
class_name Piras
extends Node

const SEGUINTE := {"pira_1": "pira_3", "pira_3": "pira_2", "pira_2": "pira_4", "pira_4": "pira_1"}
const COR := {"pira_1": Color(0.85, 0.90, 1.0), "pira_2": Color(0.25, 0.55, 1.0), "pira_3": Color(0.35, 0.90, 0.35), "pira_4": Color(1.0, 0.25, 0.30)}
const DE_BRAS := Color(1.0, 0.42, 0.10)
const PARA_ABRIGAR := 3.2

var templo: Templo
var brasa: BrasaNaMao
var proxima := ""                       ## vazia enquanto nenhuma acende: a primeira é a que ele quiser
var acesas: Array[String] = []
var pronto := false
var erros := 0
var _figuras := {}
var _ocupada := false                   ## uma pira está pegando ou morrendo
var _fumo: Node3D
var _fogo: Vector3
var _patio: Vector3

@onready var cap: Capitulo1 = templo.cap
@onready var lio: PlayerController = templo.lio
@onready var _piras: Dictionary = templo._mapa.braseiros


func montar() -> void:
	_patio = templo._mapa.lugares.patio
	_fogo = Templo.restos(templo._mapa).get_meta("fogo")
	if cap.feito("piras"):
		for n: String in SEGUINTE:
			_piras[n].acender(0.05)
		pronto = true
		return
	_fumo = Efeitos.vapor(_fogo, 0.55, 3.4, 0.42)
	templo._mapa.add_child(_fumo)
	brasa = BrasaNaMao.new()
	brasa.montar(cap, templo._mapa, _fogo + Vector3(0, 0.10, 0))
	brasa.visible = false                      # debaixo da cinza
	brasa.no_chao.acao = "Mexer na cinza"
	brasa.no_chao.usado.connect(_acha, CONNECT_ONE_SHOT)
	brasa.fonte("cinza_de_bras", _fogo + Vector3(0, 0.2, 0))
	brasa.abrigo = _abrigado
	brasa.apagou.connect(func() -> void: cap.pensar("brasa_apagou"))
	for n: String in SEGUINTE:
		_piras[n].apagar()
		var i := cap.coisa(n, _piras[n].global_position, 2.4, "alcancar", "Examinar")
		i.usado.connect(func() -> void: _toca(n))
	for p: String in MuralPartido.PAINEIS:
		var onde: Vector3 = templo._mapa.lugares[p]
		var i := cap.coisa("escuro_" + p, Vector3(onde.x, cap.no_chao(Vector3(onde.x, 11.4, onde.z + 1.2)).y + 1.2, onde.z), 2.6, "", "Olhar a pintura")
		i.usado.connect(func() -> void: cap.pensar("pintura_escura"))


func _process(_dt: float) -> void:
	if pronto or not brasa:
		return
	_fumo.visible = lio.global_position.z < -137.0 and acesas.size() < 4
	var com := brasa.na_mao and brasa.acesa
	for n: String in SEGUINTE:
		var i: Interagivel = cap._coisas[n]
		i.ativo = not _piras[n].aceso and not _ocupada and not (brasa.na_mao and not brasa.acesa)
		i.acao = "Encostar a brasa" if com else "Examinar"


## Atrás do muro onde Brás se escondeu não venta; perto de uma pira acesa a brasa também se guarda.
func _abrigado(p: Vector3) -> bool:
	if p.x > 1986.4 and p.x < 1992.2 and p.z < -144.4 and p.z > -148.4:
		return true
	return acesas.any(func(n: String) -> bool: return _piras[n].global_position.distance_to(p) < PARA_ABRIGAR)


func _acha() -> void:
	brasa.visible = true
	brasa.no_chao.acao = "Pegar a brasa"
	EfeitosGolpe.poeira(cap.mundo, _fogo, 0.3, 10, 0.6)
	EfeitosGolpe.faiscas(cap.mundo, _fogo, Vector3.UP, DE_BRAS, 26, 1.5, 0.010, 60.0)
	cap.pensar("cinza_viva")


func _toca(n: String) -> void:
	if _piras[n].aceso or _ocupada or pronto:
		return
	if not (brasa.na_mao and brasa.acesa):
		cap.pensar("pira_fria")
		return
	_ocupada = true
	if proxima == "" or proxima == n:
		await _acende(n)
	else:
		await _morre(n)
	_ocupada = false


func _acende(n: String) -> void:
	var b: CoisasDoFogo.Braseiro = _piras[n]
	b.acender(1.6)
	Sons.tocar("fogo_junta", b.global_position, -4.0, 0.8)
	EfeitosGolpe.faiscas(cap.mundo, b.global_position, Vector3.UP, DE_BRAS, 40, 2.4, 0.012, 50.0)
	brasa.acender()
	brasa.fonte("fogo_" + n, b.global_position)
	acesas.append(n)
	proxima = SEGUINTE[n]
	if acesas.size() == 1:
		cap.pensar("pira_primeira")
	await _chega(n)
	if acesas.size() == 4:
		await _todas()


## Pega e morre. As faíscas mostram de quem era a vez.
func _morre(n: String) -> void:
	erros += 1
	var b: CoisasDoFogo.Braseiro = _piras[n]
	b._fogo.acender(0.2)
	Sons.tocar("fogo_lanca", b.global_position, -8.0, 0.7)
	await cap.espera(1.1)
	b._fogo.apagar(0.5)
	EfeitosGolpe.poeira(cap.mundo, b.global_position, 0.25, 8, 0.6)
	var d: Vector3 = _piras[proxima].global_position - b.global_position
	for k in 4:
		EfeitosGolpe.faiscas(cap.mundo, b.global_position + d.normalized() * k * 0.9 + Vector3.UP * 0.25, d.normalized() + Vector3.UP * 0.25, DE_BRAS, 14, 3.6, 0.011, 9.0)
		await cap.espera(0.12)
	cap.pensar("pira_morreu")


func _para(de: Vector3, ate: Vector3) -> float:
	return atan2(ate.x - de.x, ate.z - de.z)


func _chao(p: Vector3) -> Vector3:
	var c: Vector3 = cap.no_chao(Vector3(p.x, _patio.y + 1.5, p.z))
	return c if absf(c.y - _patio.y) < 1.2 else Vector3(p.x, _patio.y, p.z)


func _vira(g: Node3D, ate: Vector3, s: float) -> void:
	g.create_tween().tween_property(g, "rotation:y", lerp_angle(g.rotation.y, _para(g.global_position, ate), 1.0), s).set_trans(Tween.TRANS_SINE)


## Quem acendeu esta pira vem do lado de fora, ergue a mão e olha para a do seguinte.
func _chega(n: String) -> void:
	var pira: Vector3 = _piras[n].global_position
	var fora := ((pira - _patio) * Vector3(1, 0, 1)).normalized()
	var ao_lado := fora.cross(Vector3.UP)
	var fim := _chao(pira - fora * 0.3 + ao_lado * 1.25)
	var g := templo._vulto(_chao(pira + fora * 6.0 + ao_lado * 1.6), _para(fora, Vector3.ZERO), 1.25, 0.6, COR[n])
	_figuras[n] = g
	g.create_tween().tween_property(g, "surge", 1.0, 1.6)
	g.tocar("solto_andar", 0.2)
	await templo._anda(g, [g.global_position, _chao(pira + fora * 2.0 + ao_lado * 1.6), fim], 1.9).finished
	_vira(g, pira, 0.5)
	g.tocar("fogo_palma", 0.4)
	await cap.espera(1.5)
	EfeitosGolpe.faiscas(cap.mundo, pira + Vector3.UP * 0.3, Vector3.UP, COR[n], 40, 2.8, 0.013, 40.0)
	if acesas.size() < 4:
		_aponta(n)


func _aponta(n: String) -> void:
	var g: GiganteLuz = _figuras[n]
	var ate: Vector3 = _piras[SEGUINTE[n]].global_position
	_vira(g, ate, 0.9)
	await cap.espera(1.0)
	while is_instance_valid(g) and proxima == SEGUINTE[n] and acesas.size() < 4:
		g.tocar("fogo_palma", 0.4)
		await cap.espera(2.2)
		if not is_instance_valid(g):
			return
		g.tocar("solto_parado", 0.6)
		await cap.espera(5.5)


## As quatro acesas: eles se viram para o muro, e sai de lá o quinto, que já estava.
func _todas() -> void:
	await cap.ate(func() -> bool: return lio.controlavel and not cap.cena.ativa)
	var cena := cap.cena
	cap.calar()
	cena.comeca()
	templo._voa(Vector3(2003.0, _patio.y + 3.4, -164.0))      # ela sai da frente e deixa ver
	brasa.largar()
	_fumo.visible = false
	var y := Vector3(0, _patio.y, 0)
	var falas: Array = cap.textos.pensamentos.piras_todas
	for g: GiganteLuz in _figuras.values():
		g.tocar("solto_parado", 0.6)
	cena.plano(y + Vector3(2005.0, 3.6, -160.0), y + Vector3(1995.0, 1.0, -149.0), y + Vector3(2004.0, 3.3, -158.6), y + Vector3(1993.0, 1.0, -147.0), 5.0, 58, 52)
	await cena.espera(0.9)
	for g: GiganteLuz in _figuras.values():
		_vira(g, _fogo, 1.3)
	await cena.espera(1.6)
	EfeitosGolpe.faiscas(cap.mundo, _fogo, Vector3.UP, DE_BRAS, 50, 2.6, 0.012, 40.0)
	Sons.tocar("fogo_junta", _fogo, 0.0, 0.7)
	var quinto := templo._vulto(_chao(_fogo + Vector3(0.4, 0, -0.9)), _para(_fogo, _patio), 1.25, 0.7, DE_BRAS)
	quinto.create_tween().tween_property(quinto, "surge", 1.0, 2.0)
	await cena.espera(1.9)
	quinto.tocar("solto_andar", 0.3)
	var anda := templo._anda(quinto, [quinto.global_position, _chao(Vector3(1991.6, 0, -148.8)), _chao(Vector3(1996.0, 0, -151.0))], 1.5)
	anda.finished.connect(func() -> void: quinto.tocar("solto_parado", 0.5))
	cena.acompanha(quinto, Vector3(0, 1.5, 0), y + Vector3(1996.4, 1.7, -153.8), y + Vector3(1998.6, 1.9, -153.4), 5.0, 48, 42)
	await cena.fala(falas[0], 0.4)
	await cena.espera(1.0)
	cena.plano(y + Vector3(2012.8, 4.6, -139.8), y + Vector3(1999.0, 0.6, -152.0), y + Vector3(2013.2, 5.2, -139.4), y + Vector3(1999.0, 0.6, -152.0), 7.0, 60, 60)
	await cena.fala(falas[1], 0.6)
	var todos: Array = _figuras.values() + [quinto]
	for g: GiganteLuz in todos:
		g.create_tween().tween_property(g, "surge", 0.0, 1.6)
	await cena.espera(1.7)
	for g: GiganteLuz in todos:
		g.queue_free()
	_figuras.clear()
	for n: String in SEGUINTE:
		cap._coisas[n].ativo = false
	for p: String in MuralPartido.PAINEIS:
		cap._coisas["escuro_" + p].ativo = false
	cap.marcar("piras")
	pronto = true
	cena.termina()
	_brilham()


## Com o pátio claro, os pedaços das pinturas aparecem no chão.
func _brilham() -> void:
	for n: String in MuralPartido.PECAS:
		if cap._coisas["pedaco_" + n].ativo:
			EfeitosGolpe.faiscas(cap.mundo, templo.mural.peca(n).global_position + Vector3.UP * 0.1, Vector3.UP, DE_BRAS, 12, 1.2, 0.010, 40.0)
	await cap.espera(0.8)
	cap.pensar("pedacos_a_vista")


## Espera as quatro. Se ele demora, a luz comenta; se ainda assim para, vai até lá e volta.
func resolver() -> void:
	var sem := 0.0
	var parado := 0.0
	var falou := false
	var conta := -1
	var antes := lio.global_position
	while not pronto:
		await cap.espera(0.5)
		if cap.cena.ativa or not lio.controlavel or _ocupada:
			parado = 0.0
			continue
		var agora := acesas.size() * 2 + int(brasa.visible)
		if agora != conta:
			conta = agora
			sem = 0.0
			falou = false
		sem += 0.5
		parado = parado + 0.5 if lio.global_position.distance_to(antes) < 0.25 else 0.0
		antes = lio.global_position
		var onde: Vector3 = _fogo if not brasa.visible else _piras[proxima if proxima != "" else "pira_1"].global_position
		if sem > 45.0 and not falou:
			falou = true
			cap._voz("ajuda_cinza" if not brasa.visible else "ajuda_piras" if proxima != "" else "ajuda_pira")
		elif sem > 75.0 and parado >= 8.0:
			await cap.espera(templo._voa(onde + Vector3(0, 1.3, 0)))
			var limite := Time.get_ticks_msec() + 14000
			await cap.ate(func() -> bool: return lio.global_position.distance_to(onde) < 4.0 or Time.get_ticks_msec() > limite)
			sem = 30.0
			parado = 0.0
		elif cap.luz.global_position.distance_to(lio.global_position) > 5.0:
			await cap.espera(templo._voa(lio.global_position + Vector3(1.1, 2.0, 0.9)))

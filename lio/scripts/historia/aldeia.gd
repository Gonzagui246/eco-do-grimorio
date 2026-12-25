## O Carvalhal: uma brasa levada de casa em casa. Cada fogão que volta a acender mostra na fumaça a última noite de quem morava ali e um gesto de Brás;
## os três gestos, na ordem do desenho da menina, chamam quem se trancou na forja. As casas ficam em casas_carvalhal.gd, a noite do templo em lembranca_bras.gd.
## O Lio chega sem poder nenhum. O fogo que ele aprende é o que toma do mestre, no fim.
class_name Aldeia
extends Node

const DX := 800.0
const NA_PRACA := [["caminhante", "caminhante_casca"], ["vulto", "caminhante_casca", "caminhante"], ["bruto"]]
const ORDEM := ["peito", "circulo", "palma"]
const RAIO_PRACA := 13.4

var cap: Capitulo1
var _mapa: RegiaoMapa
var _acesos: Array[String] = []
var _errou := false
var _mestre: Forjador
var _pronta := false
var _luz_forja: OmniLight3D             ## o clarão que sai da porta da forja aberta
var venceu := false                     ## o forjador já caiu
var brasa: BrasaNaMao
var casas: CasasCarvalhal
var lembranca: LembrancaBras
var passo := ""                       ## o que falta agora: brasa, raizes, casas, praca, corda
var ensinando := ""                    ## o feitiço que a lição espera agora
var arma_da_vez := "cajado"
var _chamando := false                  ## os braseiros da praça já respondem
var _nova_corda: Array[MeshInstance3D] = []
var _fogo_comum := false
var _brilho := OmniLight3D.new()        ## ela, na rachadura do cajado: mais forte perto do que falta
var _parado := 0.0                      ## há quanto tempo ele não chega mais perto
var _perto := INF
var _alvo := ""
var _avisos := 0

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


## Ponto do mapa do Blender (leste, norte, altura) no mundo.
static func p(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x + DX, h, -y)


func _entra(hora: String) -> void:
	_mapa = mundo.ir_para("aldeia")
	mundo.atmosfera.mudar(hora)
	_mapa.cinza()
	_mapa.frio(0.0 if venceu else 1.0)
	lio.cajado_visivel(true)
	if _pronta:
		return
	_pronta = true
	for n: String in ["portao", "portao_atalho", "porta_e", "porta_d"]:
		_mapa.tranca(n)
	for q: String in ["queimada", "portao"]:
		_mapa.resinas[q].gasta()
	enfeita(_mapa)
	_coisas()
	_portao_na_forja()
	_brasa()
	if venceu:
		for n: String in CasasCarvalhal.CASAS:
			casas.janelas(n)
	_brilho.light_color = LuzGuia.COR
	_brilho.omni_range = 4.5
	_brilho.light_energy = 0.0
	lio.get_node("Equipment/Staff/Cajado").add_child(_brilho)
	_halito()


## Tanto fogo e o ar gelado: enquanto Brás não for solto, a respiração do Lio aparece.
func _halito() -> void:
	while is_instance_valid(_mapa) and _mapa.frio_agora() > 0.5:
		var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
		var g := Efeitos.particulas(RecebePoder.boca(lio) + f * 0.14, 7, 1.5, Vector2(0.16, 0.16), Color(0.72, 0.76, 0.86, 0.13), Color(0.72, 0.76, 0.86, 0.0), 0.10, 0.02, 1.0, f * 0.35 + Vector3.UP * 0.12)
		((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		Efeitos.uma_vez(mundo, g, 2.4)
		await cap.espera(3.4)


# ------------------------------------------------------------------ a chegada

func aldeia(retomou: bool) -> void:
	tela.escurecer(1.0, 0.0)
	_entra("cinzas_alto")
	var l := _mapa.lugares
	Sons.ate(cap.som_da_noite, -26.0, 4.0)
	if cap.feito("clareira"):
		var na_praca: bool = cap.feito("praca")
		_mapa.raizes.passagem.sumir()
		cap.volta_ao_jogo("cinzas", cap.no_chao(p(0.0, 69.5, 1.4) if na_praca else p(-0.6, 52.6, 2.6)) + Vector3(0, 0.1, 0), Vector3(0, 0, -1))
		brasa.pegar(false)
		if not na_praca:
			await _praca(l)
		await _casas_e_braseiros(l)
		return
	cap.volta_ao_jogo("cinzas_alto", l.entrada + Vector3(0, 0.15, 0), Vector3(0.35, 0, -1))
	cap.objetivo("descer")
	cap.acender_luz(l.entrada + Vector3(0.6, 1.7, -4.0))
	cap.luz.conduzir(_mapa.curva)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.mirante) < 5.4)
	await _mirante(l)
	mundo.atmosfera.mudar("cinzas", 22.0)
	cap.pensar("fogo_frio")
	await _raizes_da_passagem(l)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.clareira) < 5.6)
	cap.marcar("clareira")
	await _praca(l)
	await _casas_e_braseiros(l)


## Da mureta: a aldeia inteira embaixo, ainda acesa.
func _mirante(_l: Dictionary) -> void:
	cena.comeca()
	Sons.musica("quietude", -12.0, 4.0)
	lio.teleportar(cap.no_chao(p(8.4, 14.7, 13.6)), PI)
	cena.plano(p(9.9, 11.2, 14.5), p(3.0, 60.0, 5.0), p(8.8, 12.4, 14.9), p(2.0, 70.0, 1.5), 7.0, 50, 46)
	await cena.espera(2.6)
	await cena.fala(cap.textos.pensamentos.aldeia_vista[0], 0.4)
	cena.plano(p(5.0, 30.0, 17.0), p(1.0, 80.0, 1.0), p(3.0, 44.0, 11.5), p(1.0, 88.0, 1.5), 9.0, 46, 40)
	await cena.espera(2.4)
	await cena.fala(cap.textos.pensamentos.aldeia_vista[1], 0.8)
	await _ela_se_esconde()
	cena.termina()
	Sons.musica("", 0, 8.0)


## Perto do fogo tomado a luz enfraquece. Ela entra na rachadura do cajado, e ele desce sozinho.
func _ela_se_esconde() -> void:
	var luz := cap.luz
	var pe := lio.global_position
	luz.colocar(p(9.5, 15.3, pe.y + 1.75))
	luz.forca = 0.8
	create_tween().tween_property(luz, "forca", 0.42, 4.0)
	lio.virar_para(luz.global_position, true)
	cena.plano(p(7.0, 16.2, pe.y + 1.65), p(8.8, 14.9, pe.y + 1.5), p(7.3, 16.0, pe.y + 1.6), p(8.8, 14.9, pe.y + 1.48), 9.0, 42, 38)
	luz.falar()
	await cena.fala(cap.textos.luz.me_apago, 0.4, true)
	luz.falar()
	await cena.fala(cap.textos.luz.escondida, 0.3, true)
	var cajado: Node3D = lio.get_node("Equipment/Staff/Cajado")
	var meio := func() -> Vector3: return cajado.global_position + Vector3.UP * 0.25
	luz.passear([luz.global_position.lerp(meio.call(), 0.5) + Vector3.UP * 0.25, meio.call()] as Array[Vector3], 1.7)
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var r := f.cross(Vector3.UP)
	var m: Vector3 = meio.call()
	cena.plano(m + f * 1.9 + r * 1.0 + Vector3(0, 0.55, 0), m + Vector3(0, 0.22, 0), m + f * 1.45 + r * 0.8 + Vector3(0, 0.4, 0), m + Vector3(0, 0.12, 0), 5.5, 42, 36)
	await cena.espera(1.6)
	luz.apagar(0.5)
	EfeitosGolpe.clarao(mundo, meio.call(), LuzGuia.COR, 1.3, 2.4, 0.8)
	EfeitosGolpe.faiscas(mundo, meio.call(), Vector3.UP, LuzGuia.COR, 26, 1.2, 0.009, 80.0)
	Sons.tocar("luz_surge", pe, -8.0, 1.5)
	await cena.espera(0.9)
	await cena.fala(cap.textos.pensamentos.no_cajado[0], 0.6)
	luz.apagar(0.05)


# ------------------------------------------------------------------ o fogo que se leva na mão

## No braseiro caído ainda há uma brasa. As raízes têm medo dela, e os fogões da aldeia estão frios.
func _brasa() -> void:
	var l := _mapa.lugares
	brasa = BrasaNaMao.new()
	brasa.montar(cap, _mapa, cap.no_chao(p(-14.5, 35.9, l.braseiro_caido.y + 0.8)) + Vector3(0, 0.04, 0))
	brasa.fonte("fonte_braseiro", l.braseiro_caido)
	brasa.fonte("fonte_pilha", l.pilha + Vector3(0, 0.4, 0))
	brasa.fontes[0].alcance = 2.8
	brasa.fontes[1].alcance = 3.2
	brasa.apagou.connect(func() -> void: cap.pensar("brasa_apagou"))
	casas = CasasCarvalhal.new()
	casas.aldeia = self
	casas.cap = cap
	add_child(casas)
	casas.montar(_mapa)
	lembranca = LembrancaBras.new()
	lembranca.cap = cap
	add_child(lembranca)
	brasa.abrigo = func(pos: Vector3) -> bool: return casas.dentro(pos) or pos.z < -99.0
	for n: String in ORDEM:
		var b: CoisasDoFogo.Braseiro = _mapa.braseiros[n]
		b.seca = false
		b.acendeu.connect(_acendeu)
		var i := cap.coisa("acender_" + n, b.global_position, 1.9, "fogo_" + n, "Repetir o gesto")
		i.ativo = false
		i.usado.connect(func() -> void:
			if _chamando and not b.aceso and _com_brasa():
				b.acender()
				b.acendeu.emit(n))


func _com_brasa() -> bool:
	return brasa.na_mao and brasa.acesa


func _physics_process(dt: float) -> void:
	if not is_instance_valid(brasa) or not brasa.cap or mundo.regiao != _mapa:
		return
	var apagada: bool = brasa.na_mao and not brasa.acesa
	cap._coisas.braseiro_caido.ativo = not apagada
	cap._coisas.pilha_queimada.ativo = not apagada
	for n: String in ORDEM:
		cap._coisas["acender_" + n].ativo = _chamando and _com_brasa() and not _mapa.braseiros[n].aceso
	if _com_brasa():
		for n: String in ["passagem", "atalho", "moinho"]:
			var r: CoisasDoFogo.Raizes = _mapa.raizes[n]
			if r.aberta or Vector2(lio.global_position.x - r.global_position.x, lio.global_position.z - r.global_position.z).length() > 3.1:
				continue
			if n != "moinho":
				r.recuar()
			elif not _fogo_comum:
				_fogo_comum = true
				cap.pensar("fogo_comum")
	_ela_ajuda(dt)


# ------------------------------------------------------------------ ela ajuda

## O que falta agora: [nome, onde, a fala dela]. Vazio quando não falta nada que ela possa apontar.
func _o_que_falta() -> Array:
	if passo == "" or cena.ativa or cap.batalha:
		return []
	if not brasa.na_mao:
		return ["brasa", brasa.no_chao.global_position, "ajuda_brasa"]
	if not brasa.acesa:
		return ["fonte", brasa.fonte_perto(), "ajuda_fogo"]
	match passo:
		"raizes": return ["raizes", _mapa.raizes.passagem.global_position, "ajuda_raizes"]
		"casas":
			var melhor := []
			for n: String in CasasCarvalhal.CASAS:
				var onde := casas.boca(n)
				if not cap.feito("casa_" + n) and (melhor.is_empty() or onde.distance_to(lio.global_position) < melhor[1].distance_to(lio.global_position)):
					melhor = ["casa_" + n, onde, "ajuda_casa"]
			return melhor
		"praca":
			if _acesos.size() < 3:
				return ["bacia_%d" % _acesos.size(), _mapa.braseiros[ORDEM[_acesos.size()]].global_position, "ajuda_praca"]
		"corda": return ["corda", _mapa.lugares.forja_porta, "ajuda_corda"]
	return []


## Ela não aponta: o cajado clareia perto do que falta. Só fala quando ele fica muito tempo sem chegar mais perto.
func _ela_ajuda(dt: float) -> void:
	var falta := _o_que_falta()
	if falta.is_empty():
		_brilho.light_energy = move_toward(_brilho.light_energy, 0.0, dt * 2.0)
		return
	var d: float = lio.global_position.distance_to(falta[1])
	if falta[0] != _alvo:
		_alvo = falta[0]
		_perto = d
		_parado = 0.0
		_avisos = 0
	elif d < _perto - 2.0:
		_perto = d
		_parado = maxf(0.0, _parado - 15.0)
	_parado += dt
	var pulso := 0.5 + 0.5 * sin(_parado * 3.2) if _parado > 90.0 else 0.0
	_brilho.light_energy = move_toward(_brilho.light_energy, 0.15 + 2.2 * exp(-d / 6.0) + 1.2 * pulso, dt * 2.0)
	if _parado > 45.0 + 75.0 * _avisos and _avisos < 3 and lio.controlavel:
		_avisos += 1
		cap._voz(falta[2], "voz_1")


## Primeiro enigma: o que as raízes mortas em volta do braseiro caído dizem.
func _raizes_da_passagem(l: Dictionary) -> void:
	var r: CoisasDoFogo.Raizes = _mapa.raizes.passagem
	r.resistiu.connect(func() -> void: cap.pensar("raiz_resiste"))
	passo = "raizes"
	cap.objetivo("brasa")
	cap.ate(func() -> bool: return lio.global_position.distance_to(r.global_position) < 5.0 and not r.aberta, func() -> void:
		if not r.aberta:
			cap.pensar("raiz_fecha"))
	if not r.aberta:
		await r.abriu
	passo = ""
	cap.objetivo("portao")
	await cap.espera(0.5)
	cap.pensar("raiz_queimou")


# ------------------------------------------------------------------ a grade da forja

## A grade que era do portão da aldeia está na boca da forja, e a corda dela entra por trás das barras: quem a desceu ficou do lado de dentro.
func _portao_na_forja() -> void:
	var m := _mapa.moveis
	m.portao.position += Vector3(3.0, -0.1, -36.0)
	m.corda.visible = false
	m.contrapeso.position = p(6.2, 98.4, 3.9)
	var nos := [p(3.2, 99.62, 1.15), p(3.2, 99.62, 4.15), p(6.2, 98.4, 4.75), p(6.2, 98.4, 4.2)]
	for i in nos.size() - 1:
		_fio(_mapa, nos[i], nos[i + 1], 0.028)
	for i in 4:                               # o nó, na altura da mão
		var volta := _fio(_mapa, p(3.08, 99.60, 1.10 + 0.045 * i), p(3.32, 99.60, 1.13 + 0.045 * i), 0.034)
		volta.rotate_y(0.2 * i)


func _fio(pai: Node3D, de: Vector3, ate: Vector3, raio: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = de.distance_to(ate)
	c.radial_segments = 6
	c.rings = 1
	var s := StandardMaterial3D.new()
	s.albedo_texture = load("res://assets/environments/texturas/hessian_230_1k/cor.jpg")
	s.albedo_color = Color(0.70, 0.56, 0.38)
	s.roughness = 1.0
	c.material = s
	m.mesh = c
	pai.add_child(m)
	m.global_position = (de + ate) * 0.5
	var y := (ate - de).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(x, y, x.cross(y))
	_nova_corda.append(m)
	return m


func _corda_da_forja(l: Dictionary) -> void:
	passo = "corda"
	cap.objetivo("corda")
	var no := p(3.2, 99.2, 1.15)
	var i := cap.coisa("corda_forja", no, 1.9, "alcancar", "Encostar a brasa")
	var queimou := [false]
	i.usado.connect(func() -> void:
		if not i.ativo:
			return
		if not _com_brasa():
			cap.pensar("corda_sem_brasa")
			return
		i.ativo = false
		queimou[0] = true)
	await cap.ate(func() -> bool: return queimou[0])
	passo = ""
	cap.objetivo("")
	await _a_pedra_cai(no)
	await cap.espera(0.8)


func _a_pedra_cai(no: Vector3) -> void:
	var pedra: MeshInstance3D = _mapa.moveis.contrapeso
	var grade: MeshInstance3D = _mapa.moveis.portao
	var f := Efeitos.chamas(26, 0.8, Vector2(0.24, 0.34), 0.9, 0.12, 0.40)
	mundo.add_child(f)
	f.global_position = no
	var t := create_tween()
	t.tween_property(f, "global_position", no + Vector3(0, 2.6, -0.3), 1.5)
	await cap.espera(1.5)
	for c in _nova_corda:
		c.visible = false
	f.emitting = false
	EfeitosGolpe.faiscas(mundo, f.global_position, Vector3.DOWN, Fogueira.COR, 40, 3.0, 0.014, 80.0)
	Sons.tocar("rangido", pedra.global_position, 4.0, 0.7)
	var chao := cap.no_chao(pedra.global_position + Vector3(0, -2.0, 0)).y + 0.36
	var cai := create_tween()
	cai.tween_property(pedra, "position:y", chao, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sobe := create_tween()
	sobe.tween_property(grade, "position:y", grade.position.y + 2.75, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.10)
	await cap.espera(0.62)
	Sons.tocar("peso_bate", pedra.global_position, 4.0, 0.9)
	EfeitosGolpe.poeira(mundo, Vector3(pedra.global_position.x, chao - 0.3, pedra.global_position.z), 1.2, 24, 3.2)
	lio.camera.tremer(0.05)
	await cap.espera(1.0)
	f.queue_free()


func _na_praca(x: float, z: float) -> float:
	return Vector2(x - DX, z + 80.0).length() - RAIO_PRACA


func _praca(l: Dictionary) -> void:
	cap.objetivo("praca")
	await cap.ate(func() -> bool: return lio.global_position.z < -70.5)
	cap.pensar("praca")
	var b := Batalha.criar(cap, cap.no_chao(p(0.0, 69.5, 1.4)), Vector3(0, 0, -1), _na_praca)
	await b.lutar(NA_PRACA, [p(-6.0, 90.0, 1.0), p(8.0, 88.0, 1.0), p(0.5, 92.0, 1.0)])
	cap.marcar("praca")
	await cap.espera(1.4)
	cap.pensar("praca_quieta")


## Três fogões frios, em qualquer ordem. Depois os três gestos nos braseiros, na ordem que a menina desenhou: assim a aldeia chamava o ferreiro,
## e a cada um que acende certo o martelo responde dentro da forja.
func _casas_e_braseiros(l: Dictionary) -> void:
	var porta := cap.coisa("porta_forja", l.forja_porta + Vector3(0, 1.2, -0.6), 2.0, "", "Examinar")
	for n: String in ORDEM:
		_mapa.braseiros[n].apagar()
	passo = "casas"
	casas.comecar()
	conta_as_casas()
	if not cap.feito("braseiros"):
		await cap.ate(func() -> bool: return CasasCarvalhal.feitas(cap) == 3 and not casas.em_cena and cap.batalha == null)
		passo = "praca"
		cap.objetivo("forja")
		_chamando = true
		await cap.ate(func() -> bool: return _acesos == ORDEM)
		_chamando = false
		passo = ""
		cap.marcar("braseiros")
		await cap.espera(3.4)
	else:
		for n: String in ORDEM:
			_mapa.braseiros[n].acender(0.05)
	porta.ativo = false
	await _corda_da_forja(l)
	brasa.largar()
	await lembranca.viver()


func conta_as_casas() -> void:
	var n := CasasCarvalhal.feitas(cap)
	if n < 3:
		tela.objetivo("%s (%d de 3)" % [cap.textos.objetivos.casas, n])


func _acendeu(nome: String) -> void:
	_acesos.append(nome)
	EfeitosGolpe.onda(mundo, _mapa.braseiros[nome].global_position + Vector3(0, -1.1, 0), 3.0, Fogueira.COR, 1.0)
	if _acesos == ORDEM.slice(0, _acesos.size()):
		Sons.tocar("titulo", _mapa.braseiros[nome].global_position, -10.0, 0.8 + 0.15 * _acesos.size())
		_martelo(_acesos.size())
		return
	# fora da ordem: o vento leva tudo, e ele tenta de novo
	await cap.espera(0.9)
	Sons.tocar("sombra_estoura", lio.global_position, 0.0, 0.7)
	for n: String in _acesos:
		_mapa.braseiros[n].apagar()
	_acesos.clear()
	cap.pensar("bacias_apagam")
	_errou = true


## Lá dentro, alguém bate no ferro: uma pancada por braseiro, e a fresta da porta clareia.
func _martelo(vezes: int) -> void:
	await cap.espera(0.9)
	var onde: Vector3 = _mapa.lugares.forja_porta + Vector3(0, 1.4, -2.4)
	var fresta := OmniLight3D.new()
	fresta.light_color = Color(1.0, 0.42, 0.12)
	fresta.omni_range = 9.0
	fresta.light_energy = 0.0
	mundo.add_child(fresta)
	fresta.global_position = onde + Vector3(0, 0, 1.6)
	for i in vezes:
		Sons.tocar("rebate", onde, 8.0, 0.46)
		Sons.tocar("peso_bate", onde, 2.0, 1.3)
		lio.camera.tremer(0.012 * vezes)
		var t := create_tween()
		t.tween_property(fresta, "light_energy", 3.5 + 1.5 * vezes, 0.06)
		t.tween_property(fresta, "light_energy", 0.0, 0.7)
		await cap.espera(0.82)
	if vezes == 1:
		cap.pensar("martelo")
	await cap.espera(1.0)
	fresta.queue_free()


# ------------------------------------------------------------------ o mestre

func mestre(retomou: bool) -> void:
	if retomou:
		tela.escurecer(1.0, 0.0)
		_entra("cinzas")
		_como_estava()
		cap.volta_ao_jogo("cinzas", cap.no_chao(p(0.0, 72.0, 1.4)) + Vector3(0, 0.1, 0), Vector3(0, 0, -1))
		cap.objetivo("forja_aberta")
		await cap.ate(func() -> bool: return lio.global_position.z < -80.0)
	var l := _mapa.lugares
	passo = ""
	brasa.largar()
	await _sai_da_forja(l)
	await _luta_do_mestre(l)
	await _a_cinza_dele(l)
	await _aprende_o_fogo()
	await _ela_volta()
	await _dentro_da_forja(l)
	await _estrada_do_moinho(l)


## Quem retoma aqui já abriu tudo o que ficou para trás.
func _como_estava() -> void:
	_abre_o_portao()
	for n: String in ORDEM:
		_mapa.braseiros[n].acender(0.05)


func _abre_o_portao() -> void:
	_mapa.raizes.passagem.sumir()
	for c in _nova_corda:
		c.visible = false
	_mapa.moveis.portao.position.y += 2.75
	_mapa.moveis.contrapeso.position.y = cap.no_chao(p(6.2, 98.4, 2.0)).y + 0.36


func _portas(abre: float, s: float) -> void:
	for a: Array in [["porta_e", 1.0], ["porta_d", -1.0]]:
		var m: MeshInstance3D = _mapa.moveis[a[0]]
		create_tween().tween_property(m, "rotation:y", deg_to_rad(abre) * a[1], maxf(0.01, s)).set_trans(Tween.TRANS_SINE)


func _sai_da_forja(l: Dictionary) -> void:
	cap.objetivo("")
	cena.comeca()
	Sons.musica("", 0, 1.5)
	var porta: Vector3 = l.forja_porta
	lio.teleportar(cap.no_chao(p(1.0, 86.0, 1.4)), PI)
	cena.plano(p(0.2, 89.0, 1.5), p(3.0, 100.2, 1.7), p(1.2, 91.4, 1.4), p(3.0, 100.2, 1.8), 14.0, 48, 42)
	tela.escurecer(0.0, 1.2)
	await cena.espera(1.6)
	_portas(9.0, 1.2)                       # a porta abre um palmo
	await cena.espera(1.0)
	await cena.fala(cap.textos.forjador_porta[0], 0.4, false, true)
	await cena.fala(cap.textos.pensamentos.bras_porta[0], 0.6)
	Sons.tocar("porta", porta, 4.0, 0.55)
	Sons.tocar("rangido", porta, 2.0, 0.5)
	_portas(104.0, 3.4)
	var luz := OmniLight3D.new()
	_luz_forja = luz
	luz.light_color = Forjador.TOMADO
	luz.omni_range = 16.0
	luz.light_energy = 0.0
	luz.light_volumetric_fog_energy = 3.0
	mundo.add_child(luz)
	luz.global_position = p(3.0, 101.5, 2.0)
	create_tween().tween_property(luz, "light_energy", 6.0, 3.0)
	await cena.espera(0.8)
	await cena.fala(cap.textos.pensamentos.forjador_vem[0], 0.4)
	_mestre = Forjador.new()
	_mestre.lio = lio
	_mestre.limites = _na_praca
	_mestre.position = p(3.0, 103.0, 0.45)
	mundo.add_child(_mestre)
	_mestre.set_physics_process(false)       # na cena quem o leva é o filme
	_mestre._rumo = 0.0
	_mestre._girar_corpo()
	_mestre._toca("andar", 0.0, 0.62)
	var anda := create_tween()
	anda.tween_property(_mestre, "position", p(2.6, 94.4, 0.12), 6.4)
	var passos := func() -> void:
		for i in 7:
			await cap.espera(0.92)
			if is_instance_valid(_mestre) and cena.ativa:
				Sons.tocar("chao_bate", _mestre.global_position, 0.0, 0.62)
				EfeitosGolpe.poeira(mundo, _mestre.global_position, 0.5, 8, 1.4)
				lio.camera.tremer(0.02)
	passos.call()
	# de baixo, contra a luz da fornalha
	cena.plano(p(1.4, 95.0, 1.25), p(3.0, 101.5, 1.8), p(0.7, 91.2, 1.3), p(2.7, 95.0, 1.9), 6.4, 46, 42)
	await cena.espera(3.4)
	await cena.espera(2.2)
	_mestre._toca("ruge", 0.2)
	Sons.tocar("criatura_grito", _mestre.global_position + Vector3.UP * 2.0, 7.0, 0.55)
	cena.plano(p(4.6, 91.4, 2.3), p(2.6, 94.4, 1.85), p(4.1, 91.9, 2.4), p(2.6, 94.4, 1.95), 3.0, 46, 42)
	tela.titulo("Brás", "O mago do fogo", 3.4, 210.0)
	await cena.espera(2.8)
	create_tween().tween_property(luz, "light_energy", 2.4, 2.0)
	cena.termina()
	lio.camera.yaw = 0.0
	_mestre.queue_free()


## Ninguém enfrenta Brás de mãos vazias, nem na primeira vez.
func _ervas_na_mao() -> void:
	var falta := 3 - int(Progresso.pertences.get("erva", 0))
	if falta > 0:
		Progresso.guardar("erva", falta)


func _luta_do_mestre(_l: Dictionary) -> void:
	Sons.musica("incendio", -12.0, 1.0)
	cap.objetivo("")
	_ervas_na_mao()
	var barra := BarraMestre.new()
	tela.add_child(barra)
	var b := Batalha.criar(cap, cap.no_chao(p(0.0, 72.0, 1.4)), Vector3(0, 0, -1), _na_praca)
	b.ao_renascer = _ervas_na_mao
	b.chega = func(c: Caminhante, _k: int) -> void:
		_mestre = c as Forjador
		barra.seguir(c)
		c.morreu.connect(func() -> void: barra.some())
		(c as Forjador).enfureceu.connect(func() -> void:
			for n: String in _mapa.braseiros:
				EfeitosGolpe.coluna(mundo, _mapa.braseiros[n].global_position, 0.5, 6.0, Forjador.BRANCO, 1.4)
			cap.pensar("forjador_furia"))
	var aprendeu := cap.combate.golpeou
	var disse := [false]
	var avisa := func(_g: String, _n: int) -> void:
		if not disse[0] and is_instance_valid(_mestre) and _mestre._casca > 0.0 and cap.combate.arma == "cajado" and lio.global_position.distance_to(_mestre.global_position) < 3.6:
			disse[0] = true
			cap.pensar("ferro_quente")
	aprendeu.connect(avisa)
	await b.lutar([["forjador"]], [p(2.2, 91.0, 0.6)])
	aprendeu.disconnect(avisa)
	venceu = true
	Sons.musica("", 0, 4.0)


## Ele cai sobre um joelho e entrega o que o queimava. O fogo entra no cajado, desce para a mão do Lio, e na mão dele muda de cor.
func _a_cinza_dele(_l: Dictionary) -> void:
	await cap.espera(1.5)
	tela.escurecer(1.0, 0.45)
	await cap.espera(0.6)
	cena.comeca()
	var onde := cap.no_chao(p(2.2, 86.4, 1.4))
	var pe := cap.no_chao(p(1.7, 83.9, 1.4))
	if is_instance_valid(_mestre):
		_mestre.position = onde
		_mestre.ajoelhar(0.0)
	lio.teleportar(pe, PI + 0.2)
	lio.guardar_cajado(false)
	tela.escurecer(0.0, 0.7)
	# por cima do ombro do Lio: ele ajoelhado, a forja aberta atrás
	cena.plano(p(-1.3, 81.9, 1.55), p(1.9, 86.4, 1.05), p(-0.7, 82.5, 1.45), p(1.9, 86.4, 1.15), 14.0, 42, 37)
	var volta := func(raio: float) -> void: _mapa.calor(raio, onde)
	create_tween().tween_method(volta, 0.0, 12.0, 3.5).set_trans(Tween.TRANS_SINE)     # primeiro o fogo em volta dele; o resto da aldeia espera
	_mapa.cinza(0.0)
	if is_instance_valid(_luz_forja):
		create_tween().tween_property(_luz_forja, "light_color", Fogueira.COR, 3.5)
	await cena.espera(1.4)
	await cena.fala(cap.textos.pensamentos.passou[0], 0.6)
	await cena.fala(cap.textos.forjador[0], 0.6, false, true)
	await cena.fala(cap.textos.pensamentos.passou[1], 0.5)
	cena.plano(p(3.2, 83.5, 1.05), p(2.15, 86.0, 1.35), p(3.0, 83.8, 1.1), p(2.15, 86.0, 1.38), 9.0, 32, 27)
	await cena.fala(cap.textos.forjador[1], 0.5, false, true)
	# ele tira o fogo do peito com as duas mãos
	Sons.tocar("fogo_junta", onde, 0.0, 0.9)
	var mestre := _mestre
	var sai := func() -> Vector3: return mestre.entre_as_maos() if is_instance_valid(mestre) else onde + Vector3(0, 1.2, 0.45)
	var brasa_dele := OmniLight3D.new()
	brasa_dele.light_color = Forjador.BRANCO
	brasa_dele.omni_range = 5.0
	brasa_dele.light_energy = 0.0
	mundo.add_child(brasa_dele)
	var f := Efeitos.chamas(26, 0.5, Vector2(0.13, 0.20), 0.3, 0.05, 0.6)
	((f.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("branco", 1.0)
	f.emitting = false
	brasa_dele.add_child(f)
	if is_instance_valid(mestre):
		mestre.solta_martelo(onde.y)
		mestre.maos_no_peito(1.0, 0.0, 1.1)
	await cena.espera(1.2)
	f.emitting = true
	create_tween().tween_property(brasa_dele, "light_energy", 3.4, 1.2)
	if is_instance_valid(mestre):
		mestre.maos_no_peito(1.0, 1.0, 1.5)
	var ha := 0.0
	while ha < 1.8 and not cena.pulou:
		await get_tree().process_frame
		ha += get_process_delta_time()
		brasa_dele.global_position = sai.call()
	# o mundo quase para: dá a volta no Lio, entra no cajado e acende o corpo
	var recebe := RecebePoder.new()
	recebe.cena = cena
	recebe.lio = lio
	recebe.combate = cap.combate
	mundo.add_child(recebe)
	brasa_dele.queue_free()
	lio.animador.tocar("conj_chama")
	cena.plano(p(4.4, 82.3, 1.3), p(1.8, 84.6, 1.15), p(3.7, 81.9, 1.35), p(1.7, 83.9, 1.35), 3.4, 44, 38)
	await recebe.viver(sai)
	Progresso.maos = true
	Progresso.salvar()
	if is_instance_valid(mestre):
		mestre.maos_no_peito(0.0, 0.0, 2.0)
	await cena.espera(1.2)
	await _na_palma(pe)
	# ele vê a cor, e a reconhece
	cena.plano(p(3.0, 83.8, 1.1), p(2.15, 86.0, 1.38), p(2.8, 84.1, 1.15), p(2.15, 86.0, 1.36), 9.0, 30, 26)
	await cena.fala(cap.textos.forjador[2], 0.5, false, true)
	await cena.fala(cap.textos.forjador[3], 0.9, false, true)
	await cena.fala(cap.textos.forjador[4], 0.9, false, true)
	if is_instance_valid(_mestre):
		_mestre.desfazer()
	Sons.tocar("alma", onde, -4.0, 0.7)
	await cena.espera(1.8)
	await _a_aldeia_volta(volta)
	lio.teleportar(pe, PI + 0.2)
	cena.plano(p(0.2, 85.4, 1.6), p(1.7, 83.9, 1.5), p(0.35, 85.2, 1.6), p(1.7, 83.9, 1.55), 6.0, 32, 29)
	for t: String in cap.textos.pensamentos.fogo_na_mao:
		await cena.fala(t, 0.4)
	recebe.assenta(2.5)
	if not cena.pulou:
		var diz: Array = cap.textos.poder_fogo
		tela.poder(diz[0], diz[1], diz[2], 6.4)
		await cena.espera(6.2)
	cena.termina()
	lio.camera.yaw = 0.0


## O calor sai de onde ele caiu e corre a aldeia: fogo por fogo deixa de ser roxo, e as janelas que o Lio reacendeu ficam claras.
func _a_aldeia_volta(volta: Callable) -> void:
	lio.teleportar(cap.no_chao(p(1.7, 83.9, 1.4)), 0.95)
	cena.plano(p(-3.4, 88.2, 2.5), p(11.5, 73.0, 2.3), p(-2.6, 88.6, 3.3), p(13.0, 72.6, 2.4), 7.0, 50, 44)
	await cena.espera(0.8)
	var t := create_tween()
	t.tween_method(volta, 12.0, 40.0, 4.6)
	var vez := 0
	for n: String in ["padeiro", "viuva", "menina"]:
		await cena.espera([0.9, 1.0, 0.9][vez])
		casas.janelas(n, 0.9)
		Sons.tocar("fogo_junta", casas.onde(n, Vector3(0, 2, 3)) if vez < 2 else Vector3.INF, [-2.0, 0.0, -16.0][vez], [0.8, 0.9, 1.0][vez])
		vez += 1
	await cena.espera(2.6)
	t.kill()
	_mapa.frio(0.0)


## De perto: a chama vermelha dele, na mão aberta do Lio, fica dourada por dentro.
func _na_palma(pe: Vector3) -> void:
	var e: Skeleton3D = lio.visual.find_child("Skeleton3D", true, false)
	var osso := e.find_bone("LeftHand")
	var bola := BolaFogo.new()
	mundo.add_child(bola)
	var ouro := OmniLight3D.new()
	ouro.light_color = Color(1.0, 0.45, 0.14)
	ouro.omni_range = 5.0
	ouro.light_energy = 0.0
	mundo.add_child(ouro)
	lio.animador.tocar("fogo_palma")
	var s := lio.animador.duracao("fogo_palma")
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var r := f.cross(Vector3.UP)
	cena.plano(pe + f * 1.5 - r * 0.75 + Vector3(0, 1.5, 0), pe + f * 0.25 + Vector3(0, 1.28, 0), pe + f * 1.25 - r * 0.6 + Vector3(0, 1.48, 0), pe + f * 0.3 + Vector3(0, 1.32, 0), s + 0.4, 36, 30)
	var t := 0.0
	cap.combate.set_process(false)                  # é ele quem cuida da velocidade do tempo
	Engine.time_scale = 0.36                        # é o instante do capítulo: o mundo quase para
	while t < s * 0.92 and not cena.pulou:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := smoothstep(0.15, 0.55, t / s) * (1.0 - smoothstep(0.80, 0.92, t / s))
		bola.forca = 0.8 * k
		bola.abre = 0.5 + 0.5 * k
		bola.global_position = (e.global_transform * e.get_bone_global_pose(osso)).origin + f * 0.12 + Vector3.UP * 0.10
		ouro.global_position = bola.global_position + Vector3.UP * 0.1
		ouro.light_color = Color(1.0, 0.45, 0.14).lerp(LuzGuia.COR, smoothstep(0.45, 0.7, t / s))
		ouro.light_energy = 3.2 * k
	Engine.time_scale = 1.0
	cap.combate.set_process(true)
	bola.queue_free()
	ouro.queue_free()


## Os dois feitiços, um de cada vez, e logo depois quem veio atrás do fogo sem dono.
func _aprende_o_fogo() -> void:
	var lic := func(qual: String, arma: String) -> void:
		var t: Array = cap.textos.licoes[qual]
		ensinando = qual
		arma_da_vez = arma if arma != "" else arma_da_vez
		tela.licao(t[0], t[1], t[2])
		var esperou := 0.0
		while not (lio.estados.atual == PlayerStateMachine.State.CAST and cap.combate.magia._qual == qual) and esperou < (18.0 if arma != "" else 12.0):
			await get_tree().physics_frame
			esperou += get_physics_process_delta_time()
		ensinando = ""
		tela.fecha_licao()
		await cap.espera(1.3)
	await lic.call("ruptura", "cajado")
	await lic.call("explosao", "maos")


## A praça calada, ela sai da rachadura do cajado.
func _ela_volta() -> void:
	await cap.espera(1.6)
	var de := cap.combate.magia.ponta()
	EfeitosGolpe.clarao(mundo, de, LuzGuia.COR, 1.2, 2.2, 0.7)
	Sons.tocar("luz_surge", de, -4.0, 1.2)
	cap.acender_luz(de, 1.6)
	var f := -lio.camera.cam.global_basis.z.slide(Vector3.UP).normalized()
	cap.luz.passear([de + Vector3.UP * 0.5, lio.global_position + f * 2.6 + Vector3.UP * 1.75] as Array[Vector3], 2.4)
	await cap.espera(2.8)
	cap.luz.falar()
	await cap.espera(1.8)
	cap.luz.passear([p(3.0, 94.0, 2.0), p(3.0, 99.2, 1.9)] as Array[Vector3], 4.5)


## A forja aberta e a pintura. Quem quiser passa direto.
func _dentro_da_forja(l: Dictionary) -> void:
	cap.objetivo("entrar_forja")
	var visto := [false]
	var pintura := cap.coisa("ver_mural_forja", l.mural_forja + Vector3(0, -0.6, 0.9), 2.6, "", "Olhar a pintura")
	pintura.usado.connect(func() -> void:
		if visto[0] or cena.ativa:
			return
		pintura.ativo = false
		await _olha_o_mural(l)
		visto[0] = true)
	await cap.ate(func() -> bool: return (visto[0] and not cena.ativa) or _mapa.raizes.moinho.aberta)


func _olha_o_mural(l: Dictionary) -> void:
	cena.comeca()
	var m: Vector3 = l.mural_forja
	lio.teleportar(cap.no_chao(m + Vector3(1.5, -0.6, 2.6)), atan2(-1.5, -2.6))
	cena.plano(m + Vector3(-1.1, 0.1, 2.6), m + Vector3(-0.8, 0.35, 0), m + Vector3(0.9, 0.0, 2.9), m + Vector3(0.6, -0.1, 0), 10.0, 44, 48)
	await cena.espera(1.2)
	for t: String in cap.textos.pensamentos.mural_forja:
		await cena.fala(t, 0.5)
	cena.termina()


## O fogo do cajado abre a estrada velha.
func _estrada_do_moinho(l: Dictionary) -> void:
	cap.objetivo("estrada")
	var r: CoisasDoFogo.Raizes = _mapa.raizes.moinho
	cap.luz.conduzir(_mapa.caminhos.moinho)
	if not r.aberta:
		await r.abriu
	if ResourceLoader.exists("res://assets/environments/moinho/moinho.glb"):
		mundo.preparar("moinho")
	await cap.espera(0.6)
	cap.pensar("estrada_aberta")
	# o mesmo fio azul, do lado de fora: quem Brás esperou saiu por aqui
	var pe := cap.no_chao(l.moinho + Vector3(1.7, 1.0, 1.2))
	var mourao := _fio(_mapa, pe, pe + Vector3(0.05, 1.25, 0), 0.085)
	(mourao.mesh.material as StandardMaterial3D).albedo_texture = load("res://assets/environments/texturas/rough_wood_2k/cor.jpg")
	for i in 4:
		var v := _fio(_mapa, pe + Vector3(0.03, 1.02 + i * 0.018, 0), pe + Vector3(0.03, 1.035 + i * 0.018, 0), 0.096)
		(v.mesh.material as StandardMaterial3D).albedo_color = Color(0.12, 0.28, 0.85)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.moinho) < 5.0)
	cap.objetivo("")
	lio.virar_para(pe, false)
	cap.pensar("fio_azul")
	await cap.espera(6.0)
	# ela viu o fio também, e se cala
	cap.luz.passear([lio.global_position + Vector3(-0.5, 1.75, -1.3)] as Array[Vector3], 2.0)
	await cap.espera(2.2)
	cap.luz.falar()
	create_tween().tween_property(cap.luz, "forca", 0.35, 1.6)
	cap.pensar("voce_sabia")
	await cap.espera(4.2)
	# e os dois sobem o rio
	cena.comeca()
	create_tween().tween_property(cap.luz, "forca", 1.0, 2.0)
	var rio: PackedVector3Array = _mapa.caminhos.moinho
	var ande: Array[Vector3] = []
	var voa: Array[Vector3] = []
	for i in range(rio.size() - 4, rio.size()):
		ande.append(rio[i])
		voa.append(rio[i] + Vector3(-0.7, 1.7, -1.2))
	lio.caminho.assign(ande)
	cap.luz.passear(voa, 6.5)
	var onde := lio.global_position
	cena.plano(onde + Vector3(2.4, 1.7, 3.0), onde + Vector3(-0.6, 1.4, -2.0), onde + Vector3(1.8, 2.3, 2.6), onde + Vector3(-1.9, 1.3, -6.0), 6.0, 46, 40)
	await cena.espera(4.4)


# ------------------------------------------------------------------ o que se examina, papéis e baús

func _coisas() -> void:
	var l := _mapa.lugares
	cap.coisa("braseiro_caido", l.braseiro_caido, 2.8, "abaixar")
	cap.coisa("pilha_queimada", l.pilha + Vector3(0, 0.4, 0), 3.0)
	cap.coisa("poco_aldeia", l.poco, 2.0)
	cap.coisa("grade_atalho", p(12.7, 11.5, 13.7), 1.6, "", "Examinar").usado.connect(func() -> void: pass)
	var menina := cap.coisa("desenho_menina", l.desenho + Vector3(0, 0.1, 0), 1.7, "abaixar", "Ver")
	menina.usado.connect(func() -> void: await _ler("desenho_menina", "li_menina"))
	# o portão do atalho só se destranca do lado de lá
	var tranca := cap.coisa("tranca_atalho", p(14.2, 11.4, 13.7), 1.7, "", "Tirar a tranca")
	tranca.usado.connect(func() -> void:
		if not tranca.ativo:
			return
		tranca.ativo = false
		cap._coisas.grade_atalho.ativo = false
		var m: MeshInstance3D = _mapa.moveis.portao_atalho
		Sons.tocar("rangido", m.global_position, 0.0, 0.8)
		create_tween().tween_property(m, "rotation:y", deg_to_rad(-104.0), 1.6).set_trans(Tween.TRANS_SINE)
		cap.pensar("atalho"))
	for n: String in _mapa.baus:
		var d: Dictionary = NO_BAU.get(n, {})
		cap.bau(_mapa.baus[n], d, Callable())


func _ler(qual: String, depois: String) -> void:
	if not lio.controlavel:
		return
	cap.calar()
	lio.controlavel = false
	var f := Folha.abrir(cap, qual)
	await f.fechou
	lio.controlavel = true
	if depois != "":
		cap.pensar(depois)


const NO_BAU := {
	"barraco": {"itens": [["erva", 1]]},
	"encosta": {"itens": [["raiz", 1], ["erva", 1]], "experiencia": 60},
	"atalho": {"itens": [["runa_vida", 1], ["boneca", 1]]},
	"forja": {"itens": [["pocao", 1], ["raiz", 1]], "experiencia": 120},
}


## A pintura na parede do fundo da forja e o desenho no chão.
static func enfeita(mapa: RegiaoMapa) -> void:
	var l := mapa.lugares
	_papel(mapa, l.desenho + Vector3(0, 0.03, 0), 0.5, Vector2(0.36, 0.50), "aldeia_menina")
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.5, 2.19)
	q.material = _tinta("res://assets/escritos/aldeia_mural.png", Color(0.86, 0.80, 0.76))
	m.mesh = q
	m.position = l.mural_forja + Vector3(0.1, 0.0, 0.05)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mapa.add_child(m)
	var luz := SpotLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.34)
	luz.spot_range = 6.0
	luz.spot_angle = 48.0
	luz.light_energy = 3.0
	luz.position = m.position + Vector3(0.9, -1.0, 2.4)
	mapa.add_child(luz)
	luz.look_at(m.global_position + Vector3(0, 0.1, 0))


static func _tinta(arquivo: String, cor: Color) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_texture = load(arquivo)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.roughness = 0.92
	s.metallic_specular = 0.2
	s.albedo_color = cor
	return s


static func _papel(mapa: Node3D, onde: Vector3, giro: float, tam: Vector2, desenho: String) -> void:
	var folha := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = tam
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.46, 0.38, 0.26)
	s.roughness = 0.95
	s.metallic_specular = 0.15
	q.material = s
	folha.mesh = q
	folha.position = onde
	folha.rotation = Vector3(0.0, giro, 0.02)
	folha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mapa.add_child(folha)
	if desenho == "":
		return
	var risco := MeshInstance3D.new()
	var q2 := PlaneMesh.new()
	q2.size = tam * 0.94
	q2.material = _tinta("res://assets/escritos/%s.png" % desenho, Color(0.55, 0.5, 0.45))
	risco.mesh = q2
	risco.position.y = 0.004
	risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	folha.add_child(risco)

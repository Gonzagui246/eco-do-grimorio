## A aldeia queimada: a descida com a luz, o que o fogo de um archote abre, os três braseiros que chamam o ferreiro e o mestre que virou brasa.
## Nada aqui explica as regras: o braseiro caído, a tranca do barraco e o desenho da menina mostram cada uma antes da hora.
## O Lio chega sem poder nenhum. O fogo que ele aprende é o que toma do mestre, no fim.
class_name Aldeia
extends Node

const DX := 800.0
const NA_CLAREIRA := [["caminhante", "caminhante"], ["caminhante_casca", "vulto", "caminhante"]]
const NA_PRACA := [["caminhante", "caminhante_casca"], ["vulto", "caminhante_casca", "caminhante"], ["bruto"]]
## Quem ronda cada barrilinho de resina, e por onde vem.
const PELA_RESINA := {
	"menina": {"ondas": [["vulto", "vulto"], ["caminhante", "vulto"]], "de": [[-31.0, 72.6], [-25.4, 77.4]], "meio": [-28.2, 74.2], "volta": [-23.6, 76.4]},
	"atalho": {"ondas": [["caminhante_casca", "caminhante"], ["caminhante_casca", "vulto"]], "de": [[31.6, 76.6], [30.4, 81.0]], "meio": [29.2, 79.4], "volta": [24.8, 83.0]},
	"moinho": {"ondas": [["caminhante", "vulto", "caminhante"], ["caminhante_velho"]], "de": [[-25.6, 107.0], [-21.4, 106.6], [-26.6, 103.6]], "meio": [-23.2, 104.0], "volta": [-19.0, 100.6]},
}
const ERRO := [["vulto", "vulto"]]
const COM_FOGO := [["vulto", "caminhante", "vulto"], ["caminhante_casca", "vulto", "caminhante", "caminhante"]]      ## o que vem quando o fogo muda de dono
const ORDEM := ["peito", "circulo", "palma"]
const RAIO_PRACA := 13.4

var cap: Capitulo1
var _mapa: RegiaoMapa
var _acesos: Array[String] = []
var _errou := false
var _mestre: Forjador
var _pronta := false
var venceu := false                     ## o forjador já caiu
var archote: Archote
var ensinando := ""                    ## o feitiço que a lição espera agora
var arma_da_vez := "cajado"
var _queimaveis := {}                   ## nome da coisa -> se ainda dá para encostar o fogo nela
var _chamando := false                  ## os braseiros da praça já respondem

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
	lio.cajado_visivel(true)
	if _pronta:
		return
	_pronta = true
	for n: String in ["portao", "portao_atalho", "porta_e", "porta_d"]:
		_mapa.tranca(n)
	_mapa.resinas.queimada.gasta()
	enfeita(_mapa)
	_coisas()
	_archote()


# ------------------------------------------------------------------ a chegada

func aldeia(retomou: bool) -> void:
	tela.escurecer(1.0, 0.0)
	_entra("cinzas_alto")
	var l := _mapa.lugares
	Sons.ate(cap.som_da_noite, -26.0, 4.0)
	if cap.feito("praca"):
		_abre_o_portao()
		cap.volta_ao_jogo("cinzas", cap.no_chao(p(0.0, 69.5, 1.4)) + Vector3(0, 0.1, 0), Vector3(0, 0, -1))
		await _bacias(l)
		return
	if cap.feito("clareira"):
		_mapa.raizes.passagem.sumir()
		cap.volta_ao_jogo("cinzas", cap.no_chao(p(-0.6, 52.6, 2.6)) + Vector3(0, 0.1, 0), Vector3(0, 0, -1))
		await _portao(l)
		await _praca(l)
		await _bacias(l)
		return
	cap.volta_ao_jogo("cinzas_alto", l.entrada + Vector3(0, 0.15, 0), Vector3(0.35, 0, -1))
	cap.objetivo("descer")
	cap.acender_luz(l.entrada + Vector3(0.6, 1.7, -4.0))
	cap.luz.conduzir(_mapa.curva)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.mirante) < 5.4)
	await _mirante(l)
	mundo.atmosfera.mudar("cinzas", 22.0)
	await _raizes_da_passagem(l)
	await _clareira(l)
	await _portao(l)
	await _praca(l)
	await _bacias(l)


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

## Um archote largado ao lado do braseiro caído. O resto é com quem joga: a chama está ali, e as raízes têm medo dela.
func _archote() -> void:
	var l := _mapa.lugares
	archote = Archote.new()
	var chao := cap.no_chao(p(-14.5, 35.9, l.braseiro_caido.y + 0.8))
	archote.montar(cap, _mapa, Transform3D(Basis(Vector3(0.6, 0, 0.8), 0.30), chao + Vector3(0, 0.34, 0)))
	var acende := cap.coisa("acender_archote", l.braseiro_caido, 2.6, "abaixar", "Acender o archote")
	acende.usado.connect(func() -> void:
		if archote.na_mao and not archote.aceso:
			archote.acender())
	acende.ativo = false
	var r := _mapa.raizes
	for n: String in ["passagem", "atalho"]:
		_queimavel("queimar_" + n, r[n].global_position + Vector3(0, 1.1, 0), 2.7, "alcancar", func() -> bool: return not r[n].aberta, func() -> void: r[n].queimar())
	_queimavel("queimar_moinho", r.moinho.global_position + Vector3(0, 1.1, 0), 3.2, "alcancar", func() -> bool: return not r.moinho.aberta, func() -> void:
		Sons.tocar("fervura", r.moinho.global_position, -6.0, 1.2)
		cap.pensar("fogo_comum"))
	var fio: CoisasDoFogo.Resina = _mapa.resinas.portao
	for i in 2:
		var onde: Vector3 = [p(6.45, 56.85, 1.0), p(6.12, 58.3, 0.9)][i]
		_queimavel("incendiar_%d" % i, onde, 1.9, "abaixar", func() -> bool: return not fio.acesa, func() -> void: fio.incendiar(onde))
	for n: String in ORDEM:
		var b: CoisasDoFogo.Braseiro = _mapa.braseiros[n]
		_queimavel("acender_" + n, b.global_position, 1.9, "alcancar", func() -> bool: return _chamando and not b.aceso and not b.seca, func() -> void:
			b.acender()
			b.acendeu.emit(n))


func _queimavel(nome: String, onde: Vector3, alcance: float, gesto: String, pode: Callable, faz: Callable) -> void:
	var i := cap.coisa(nome, onde, alcance, gesto, "Encostar o fogo")
	i.ativo = false
	_queimaveis[nome] = pode
	i.usado.connect(func() -> void:
		if archote.na_mao and archote.aceso and pode.call():
			faz.call())


func _physics_process(_dt: float) -> void:
	if not is_instance_valid(archote) or not archote.cap:
		return
	var leva := archote.na_mao
	cap._coisas.acender_archote.ativo = leva and not archote.aceso
	cap._coisas.braseiro_caido.ativo = not leva
	for n: String in _queimaveis:
		cap._coisas[n].ativo = leva and archote.aceso and _queimaveis[n].call()


## Primeiro enigma: o que as raízes mortas em volta do braseiro caído dizem.
func _raizes_da_passagem(l: Dictionary) -> void:
	var r: CoisasDoFogo.Raizes = _mapa.raizes.passagem
	r.resistiu.connect(func() -> void: cap.pensar("raiz_resiste"))
	if r.aberta:
		return
	cap.ate(func() -> bool: return lio.global_position.distance_to(r.global_position) < 5.0 and not r.aberta, func() -> void:
		if not r.aberta:
			cap.pensar("raiz_fecha"))
	await r.abriu
	await cap.espera(0.8)
	cap.pensar("raiz_queimou")


func _clareira(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.clareira) < 5.6)
	archote.fincar()
	var b := Batalha.criar(cap, cap.no_chao(p(-0.6, 52.6, 2.6)), Vector3(0, 0, -1), _mapa.fora)
	await b.lutar(NA_CLAREIRA, [p(-7.0, 57.4, 1.0), p(9.6, 56.0, 1.4), p(4.0, 59.4, 1.0)])
	cap.marcar("clareira")
	cap.pensar("eram_daqui")


## Segundo enigma: o fio de resina, a corda e a pedra. O barraco ao lado já foi aberto do mesmo jeito.
func _portao(l: Dictionary) -> void:
	cap.objetivo("portao")
	var r: CoisasDoFogo.Resina = _mapa.resinas.portao
	if not r.acesa:
		var g := cap.coisa("grade_portao", l.portao + Vector3(0, 1.2, 0.5), 2.4, "", "Examinar")
		await r.pegou
		g.ativo = false
		cap.calar()
	lio.camera.tremer(0.02)
	if not r.gastou:                          # uma explosão na luta pode ter posto fogo nela antes da hora
		await r.chegou
	await _a_pedra_cai(l)
	cap.objetivo("")


func _a_pedra_cai(l: Dictionary) -> void:
	var corda: MeshInstance3D = _mapa.moveis.corda
	var pedra: MeshInstance3D = _mapa.moveis.contrapeso
	var grade: MeshInstance3D = _mapa.moveis.portao
	var f := Efeitos.chamas(26, 0.8, Vector2(0.24, 0.34), 0.9, 0.12, 0.40)
	mundo.add_child(f)
	f.global_position = l.corda
	var t := create_tween()
	t.tween_property(f, "global_position", corda.global_position + Vector3(0.6, 0.5, -0.6), 1.5)
	await cap.espera(1.5)
	corda.visible = false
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
	archote.fincar()
	var b := Batalha.criar(cap, cap.no_chao(p(0.0, 69.5, 1.4)), Vector3(0, 0, -1), _na_praca)
	await b.lutar(NA_PRACA, [p(-6.0, 90.0, 1.0), p(8.0, 88.0, 1.0), p(0.5, 92.0, 1.0)])
	cap.marcar("praca")
	await cap.espera(1.4)
	cap.pensar("praca_quieta")


## Terceiro enigma: três braseiros, um gesto em cada um. A ordem é a das pinturas do templo, e a menina a desenhou. Acesos assim, eles
## chamavam o ferreiro quando a aldeia precisava dele, e a cada um que acende certo o martelo responde dentro da forja.
func _bacias(l: Dictionary) -> void:
	var porta := cap.coisa("porta_forja", l.forja_porta + Vector3(0, 1.2, -1.4), 2.2, "", "Empurrar")
	for n: String in _mapa.braseiros:
		var b: CoisasDoFogo.Braseiro = _mapa.braseiros[n]
		if b.aceso:                           # pegou fogo na luta, antes de o enigma começar: o vento leva
			b.apagar()
		b.seca = not cap.feito("cheia_" + n)
		if not b.acendeu.is_connected(_acendeu):
			b.acendeu.connect(_acendeu)
			b.falhou.connect(func() -> void: cap.pensar("bacia_seca"))
		if b.seca:
			_bacia_seca(n, b)
	for n: String in PELA_RESINA:
		if not cap.feito("resina_" + n):
			_resina(n, l["resina_" + n])
	_conta_a_resina()
	_chamando = true
	await cap.ate(func() -> bool: return _acesos.size() == 3 and _acesos == ORDEM)
	porta.ativo = false
	_chamando = false
	await cap.espera(3.4)


func _conta_a_resina() -> void:
	var achou := PELA_RESINA.keys().filter(func(n: String) -> bool: return cap.feito("resina_" + n)).size()
	for n: String in ORDEM:
		if cap._coisas.has("bacia_" + n):
			cap._coisas["bacia_" + n].acao = "Pôr resina" if Progresso.tem("resina") > 0 else "Examinar"
	var cheias := ORDEM.filter(func(n: String) -> bool: return cap.feito("cheia_" + n)).size()
	if cheias == 3:
		cap.objetivo("forja")
	elif achou == 3:
		cap.objetivo("encher_bacias")
	else:
		tela.objetivo("%s (%d de 3)" % [cap.textos.objetivos.resina, achou])


func _bacia_seca(n: String, b: CoisasDoFogo.Braseiro) -> void:
	var i := cap.coisa("bacia_" + n, b.global_position, 1.9, "alcancar", "Examinar")
	i.usado.connect(func() -> void:
		if not i.ativo:
			return
		if Progresso.tem("resina") == 0:
			cap.pensar("bacia_seca")
			return
		i.ativo = false
		Progresso.gastar("resina")
		b.seca = false
		Sons.tocar("fervura", b.global_position, -8.0, 0.7)
		cap.marcar("cheia_" + n)
		_conta_a_resina())


## Um barrilinho de resina e quem ficou rondando ele.
func _resina(n: String, onde: Vector3) -> void:
	var quem: Dictionary = PELA_RESINA[n]
	var ponto := func(a: Array) -> Vector3: return p(a[0], a[1], cap.no_chao(p(a[0], a[1], 6.0)).y)
	var i := cap.coisa("resina_" + n, onde, 1.7, "abaixar", "Pegar a resina")
	i.ativo = false
	var meio: Vector3 = ponto.call(quem.meio)
	await cap.ate(func() -> bool: return cap.batalha == null and Vector2(lio.global_position.x - meio.x, lio.global_position.z - meio.z).length() < 5.0)
	var b := Batalha.criar(cap, ponto.call(quem.volta), (meio - ponto.call(quem.volta)).normalized(), _mapa.fora)
	await b.lutar(quem.ondas, quem.de.map(ponto))
	i.ativo = true
	i.usado.connect(func() -> void:
		if not i.ativo:
			return
		i.ativo = false
		cap.marcar("resina_" + n)
		cap.guardar("resina")
		_conta_a_resina())


func _acendeu(nome: String) -> void:
	_acesos.append(nome)
	EfeitosGolpe.onda(mundo, _mapa.braseiros[nome].global_position + Vector3(0, -1.1, 0), 3.0, Fogueira.COR, 1.0)
	if _acesos == ORDEM.slice(0, _acesos.size()):
		Sons.tocar("titulo", _mapa.braseiros[nome].global_position, -10.0, 0.8 + 0.15 * _acesos.size())
		_martelo(_acesos.size())
		return
	# fora da ordem: o vento leva tudo, e o que estava quieto escuta
	await cap.espera(0.9)
	Sons.tocar("sombra_estoura", lio.global_position, 0.0, 0.7)
	for n: String in _acesos:
		_mapa.braseiros[n].apagar()
	_acesos.clear()
	cap.pensar("bacias_apagam")
	if not _errou:
		_errou = true
		await cap.espera(1.2)
		if cap.batalha:
			return
		archote.fincar()
		var b := Batalha.criar(cap, cap.no_chao(p(0.0, 70.0, 1.4)), Vector3(0, 0, -1), _na_praca)
		await b.lutar(ERRO, [p(-8.0, 84.0, 1.0), p(8.0, 82.0, 1.0)])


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
	archote.largar()
	archote.visible = false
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
	_mapa.resinas.portao.gasta()
	_mapa.moveis.corda.visible = false
	_mapa.moveis.portao.position.y += 2.75
	_mapa.moveis.contrapeso.position.y = 0.9


func _portas(abre: float, s: float) -> void:
	for a: Array in [["porta_e", -1.0], ["porta_d", 1.0]]:
		var m: MeshInstance3D = _mapa.moveis[a[0]]
		create_tween().tween_property(m, "rotation:y", deg_to_rad(abre) * a[1], maxf(0.01, s)).set_trans(Tween.TRANS_SINE)


func _sai_da_forja(l: Dictionary) -> void:
	cap.objetivo("")
	cena.comeca()
	Sons.musica("", 0, 1.5)
	var porta: Vector3 = l.forja_porta
	lio.teleportar(cap.no_chao(p(1.0, 86.0, 1.4)), PI)
	cena.plano(p(0.2, 89.0, 1.5), p(3.0, 100.2, 1.7), p(1.2, 91.4, 1.4), p(3.0, 100.2, 1.8), 5.4, 48, 42)
	await cena.espera(1.0)
	Sons.tocar("porta", porta, 4.0, 0.55)
	Sons.tocar("rangido", porta, 2.0, 0.5)
	_portas(104.0, 3.4)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.14)
	luz.omni_range = 16.0
	luz.light_energy = 0.0
	luz.light_volumetric_fog_energy = 3.0
	mundo.add_child(luz)
	luz.global_position = p(3.0, 101.5, 2.0)
	create_tween().tween_property(luz, "light_energy", 6.0, 3.0)
	await cena.espera(3.2)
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
	cena.plano(p(1.4, 95.0, 0.55), p(3.0, 101.5, 1.9), p(0.7, 91.2, 0.65), p(2.7, 95.0, 2.0), 6.4, 46, 42)
	await cena.espera(3.4)
	await cena.fala(cap.textos.pensamentos.forjador_vem[0], 0.2)
	await cena.espera(1.0)
	_mestre._toca("ruge", 0.2)
	Sons.tocar("criatura_grito", _mestre.global_position + Vector3.UP * 2.0, 7.0, 0.55)
	cena.plano(p(4.6, 91.4, 2.3), p(2.6, 94.4, 2.35), p(4.1, 91.9, 2.4), p(2.6, 94.4, 2.45), 3.0, 38, 34)
	tela.titulo("O Forjador", "O que guardou o portão", 3.4, 210.0)
	await cena.espera(2.8)
	create_tween().tween_property(luz, "light_energy", 2.4, 2.0)
	cena.termina()
	lio.camera.yaw = 0.0
	_mestre.queue_free()


func _luta_do_mestre(_l: Dictionary) -> void:
	Sons.musica("incendio", -12.0, 1.0)
	cap.objetivo("")
	var barra := BarraMestre.new()
	tela.add_child(barra)
	var b := Batalha.criar(cap, cap.no_chao(p(0.0, 72.0, 1.4)), Vector3(0, 0, -1), _na_praca)
	b.ao_renascer = func() -> void:                 # quem recomeça não recomeça de mãos vazias
		Progresso.guardar("erva", maxi(0, 2 - int(Progresso.pertences.get("erva", 0))))
	b.chega = func(c: Caminhante, _k: int) -> void:
		_mestre = c as Forjador
		barra.seguir(c)
		c.morreu.connect(func() -> void: barra.some())
		(c as Forjador).enfureceu.connect(func() -> void:
			for n: String in _mapa.braseiros:
				EfeitosGolpe.coluna(mundo, _mapa.braseiros[n].global_position, 0.5, 6.0, Fogueira.COR, 1.4)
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
	cena.plano(p(-1.3, 81.9, 1.55), p(1.9, 86.4, 1.05), p(-0.7, 82.5, 1.45), p(1.9, 86.4, 1.15), 8.0, 42, 37)
	await cena.espera(1.4)
	await cena.fala(cap.textos.forjador[0], 0.5, false, true)
	cena.plano(p(3.2, 83.5, 1.05), p(2.15, 86.0, 1.35), p(3.0, 83.8, 1.1), p(2.15, 86.0, 1.38), 9.0, 32, 27)
	await cena.fala(cap.textos.forjador[1], 0.5, false, true)
	# o fogo sai do peito dele e procura o Lio
	var cor := Color(1.0, 0.45, 0.14)
	var brasa := OmniLight3D.new()
	brasa.light_color = cor
	brasa.omni_range = 7.0
	brasa.light_energy = 0.0
	mundo.add_child(brasa)
	brasa.global_position = onde + Vector3(0, 1.2, 0.45)
	var f := Efeitos.chamas(30, 0.7, Vector2(0.20, 0.30), 0.5, 0.08, 0.42)
	brasa.add_child(f)
	cena.plano(p(5.2, 82.6, 1.3), p(1.9, 85.2, 1.2), p(4.9, 82.1, 1.35), p(1.8, 84.6, 1.55), 7.5, 44, 40)
	create_tween().tween_property(brasa, "light_energy", 4.0, 0.9)
	Sons.tocar("fogo_junta", onde, 0.0, 0.9)
	var sobe := create_tween()
	sobe.tween_property(brasa, "global_position", onde + Vector3(0, 2.1, 0.5), 1.1).set_trans(Tween.TRANS_SINE)
	sobe.tween_property(brasa, "global_position", pe + Vector3(0.25, 2.0, -0.55), 1.3).set_trans(Tween.TRANS_SINE)
	await cena.espera(1.5)
	lio.animador.tocar("conj_chama")
	await cena.espera(0.9)
	var alto := pe + Vector3(0, 1.9, 0)
	EfeitosGolpe.clarao(mundo, alto, cor, 2.4, 3.0, 0.5)
	EfeitosGolpe.faiscas(mundo, alto, Vector3.UP, cor, 40, 3.6, 0.010, 80.0)
	Feitico.redemoinho(mundo, Transform3D(Basis(), pe), Vector2(1.5, 0.35), Vector2(0.0, 3.0), 1.5, 0.55, "chama", 1.3, 6, {"janela": 0.6})
	EfeitosGolpe.onda(mundo, pe, 3.4, cor, 1.0)
	EfeitosGolpe.marca(mundo, pe, 1.4, cor, 1.0, 40.0)
	Sons.tocar("titulo", Vector3.INF, -4.0)
	Progresso.receber_poder("chama")
	Progresso.maos = true
	Progresso.salvar()
	brasa.queue_free()
	await cena.espera(1.6)
	await _na_palma(pe)
	# ele vê a cor, e a reconhece
	cena.plano(p(3.0, 83.8, 1.1), p(2.15, 86.0, 1.38), p(2.8, 84.1, 1.15), p(2.15, 86.0, 1.36), 9.0, 30, 26)
	await cena.fala(cap.textos.forjador[2], 0.5, false, true)
	await cena.fala(cap.textos.forjador[3], 0.9, false, true)
	if is_instance_valid(_mestre):
		_mestre.desfazer()
	Sons.tocar("alma", onde, -4.0, 0.7)
	await cena.espera(1.8)
	cena.plano(p(0.2, 85.4, 1.6), p(1.7, 83.9, 1.5), p(0.35, 85.2, 1.6), p(1.7, 83.9, 1.55), 6.0, 32, 29)
	for t: String in cap.textos.pensamentos.fogo_na_mao:
		await cena.fala(t, 0.4)
	cena.termina()
	lio.camera.yaw = 0.0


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
	cap.pensar("vieram")
	Sons.musica("incendio", -13.0, 1.5)
	var b := Batalha.criar(cap, cap.no_chao(p(0.0, 72.0, 1.4)), Vector3(0, 0, -1), _na_praca)
	await b.lutar(COM_FOGO, [p(-7.5, 87.0, 1.0), p(7.5, 74.5, 1.0), p(8.5, 85.0, 1.0), p(-8.0, 76.5, 1.0)])
	Sons.musica("", 0, 4.0)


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
	cap._voz("o_ouro", "voz_1")
	await cap.espera(5.4)
	cap._voz("ha_outros", "voz_2")
	await cap.espera(4.0)
	cap.luz.passear([p(3.0, 94.0, 2.0), p(3.0, 99.2, 1.9)] as Array[Vector3], 4.5)


## A forja aberta: a carta e a pintura. Quem quiser passa direto.
func _dentro_da_forja(l: Dictionary) -> void:
	cap.objetivo("entrar_forja")
	var visto := [false]
	var carta := cap.coisa("carta_forja", l.carta_forja + Vector3(0, 0.1, 0), 1.7, "", "Ler")
	carta.usado.connect(func() -> void: await _ler("carta_forja", ""))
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
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.moinho) < 5.0)
	cap.objetivo("")


# ------------------------------------------------------------------ o que se examina, papéis e baús

func _coisas() -> void:
	var l := _mapa.lugares
	cap.coisa("braseiro_caido", l.braseiro_caido, 2.8, "abaixar")
	cap.coisa("pilha_queimada", l.pilha + Vector3(0, 0.4, 0), 3.0)
	cap.coisa("poco_aldeia", l.poco, 2.0)
	cap.coisa("grade_atalho", p(12.7, 11.5, 13.7), 1.6, "", "Examinar").usado.connect(func() -> void: pass)
	var registro := cap.coisa("registro", l.registro, 1.8, "", "Ler")
	registro.usado.connect(func() -> void: await _ler("registro", "li_registro"))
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
		cap.bau(_mapa.baus[n], d, (func() -> void: await _ler(d.folha, "li_portao")) if d.has("folha") else Callable())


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
	"barraco": {"folha": "portao_cerco", "itens": [["erva", 1]]},
	"encosta": {"itens": [["raiz", 1], ["erva", 1]], "experiencia": 60},
	"atalho": {"itens": [["runa_vida", 1], ["boneca", 1]]},
	"forja": {"itens": [["pocao", 1], ["raiz", 1]], "experiencia": 120},
}


## A pintura na parede do fundo da forja e os papéis que se veem antes de ler.
static func enfeita(mapa: RegiaoMapa) -> void:
	var l := mapa.lugares
	_papel(mapa, l.registro + Vector3(0, 0.03, 0), 1.9, Vector2(0.30, 0.41), "aldeia_registro")
	_papel(mapa, l.registro + Vector3(0.36, 0.028, 0.10), 0.7, Vector2(0.24, 0.33), "")
	_papel(mapa, l.carta_forja + Vector3(0, 0.03, 0), 0.4, Vector2(0.29, 0.40), "aldeia_bacias")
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

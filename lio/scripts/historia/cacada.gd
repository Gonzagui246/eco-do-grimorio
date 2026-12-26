## A mata: a trilha que se divide, a fogueira, a lança talhada junto dela, a caça no capim, a vigília e quem o acorda.
## O cenário é próprio (blender/casa/mata.py) e sai da memória quando ele chega ao lago.
class_name Cacada
extends Node

const DX := 1600.0
## Onde ela para; o quarto é a toca.
const CAMPO := Vector2(DX - 29.0, -134.0)
const PONTOS := [CAMPO + Vector2(-3.4, -3.4), CAMPO + Vector2(6.4, 1.2), CAMPO + Vector2(-4.2, -8.8), CAMPO + Vector2(7.2, -2.0), CAMPO + Vector2(-7.6, 4.0)]
const NO_BAU := {"alto": {"itens": [["raiz", 1]], "experiencia": 40}, "abrigo": {"itens": [["erva", 2]], "experiencia": 20}}
# a vigília
const INVESTIDAS := 9                   ## quantas vezes elas tentam antes de a noite virar
const QUEIMA := 1.0 / 95.0              ## quanto do fogo se vai por segundo
const LENHA := 0.40                     ## quanto cada braçada devolve
const ABAFA := 0.30                     ## quanto a sombra que chega ao fogo leva dele
const ALCANCE_DO_FOGO := 4.6            ## a que distância o galho aceso as faz recuar
const OLHOS := 7
const ARCO := Vector2(0.45, 4.45)       ## de que lados elas rondam, em volta do fogo: o resto é a rocha do abrigo
const VOO := 17.0                       ## m/s da lança
const QUEDA := 3.2                      ## quanto ela cai, em m/s²
const SOLTA := 0.42                     ## fração do gesto em que a lança sai da mão
const AJUDA := 3.4                      ## graus em volta do centro da tela em que a lança procura a lebre
const FAGULHAS := [0.30, 0.48, 0.655]

signal _pegou

var cap: Capitulo1
var lebre: Lebre
var _cacando := false
var _arremessando := false
var _voando: Node3D
var _vel := Vector3.ZERO
var _fincada: Interagivel
var _fugas := 0
var _ponto := 0
var _firme := 0.0                       ## segundos de mira parada: a mão acalma e o olhar fecha
var _antes := Vector3.INF
var _mapa: RegiaoMapa
var _fogo: Fogueira
var _olhos: Array[Node3D] = []
var _ticao: Ticao

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


## Ponto do mapa do Blender (leste, norte, altura) no mundo.
static func p(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x + DX, h, -y)


## Põe o jogo na mata. Chame com a tela escura.
func entrar(hora: String) -> RegiaoMapa:
	_mapa = mundo.ir_para("mata")
	mundo.atmosfera.mudar(hora)
	lio.cajado_visivel(true)
	if not cap._coisas.has("folha_cacador"):
		for n: String in _mapa.baus:
			cap.bau(_mapa.baus[n], NO_BAU[n])
		var papel := cap.coisa("folha_cacador", _mapa.lugares.folha_cacador, 1.7, "", "Ler")
		papel.usado.connect(func() -> void: await cap.aldeia._ler("folha_cacador", "li_cacador"))
		cap.coisa("vista", _mapa.lugares.vista, 1.9, "", "Olhar o vale")
	return _mapa


func _retoma(hora: String, onde: String, olha: Vector3) -> void:
	tela.escurecer(1.0, 0.0)
	await cap.passar_para("mata")
	entrar(hora)
	cap.volta_ao_jogo(hora, _mapa.lugares[onde] + Vector3(0, 0.15, 0), olha)


# ------------------------------------------------------------------ a lebre

func _caca(l: Dictionary) -> void:
	var j := _mapa
	cap.objetivo("lanca")
	for i in PONTOS.size():                 # as camas dela: sem isto o capim a esconderia
		j.capinzal.pisar(Vector3(PONTOS[i].x, 0, PONTOS[i].y), 3.2, 0.72)
	_rastro(Vector2(DX - 12.0, -130.6), PONTOS[0], 16)
	var galho := cap.coisa("galho", l.monte_de_lenha, 2.2, "abaixar", "Escolher um galho reto")
	await galho.usado
	galho.ativo = false
	await _talha()
	_solta_a_lebre()
	cap.objetivo("rastro_lebre")
	await cap.ate(func() -> bool: return Vector2(lio.global_position.x, lio.global_position.z).distance_to(CAMPO) < 17.5)
	cap.pensar("rastro_lebre")
	cap.objetivo("cacar")
	tela.licao("Lança", "C agacha no capim\nbotão direito mira\nbotão esquerdo arremessa", "")
	cap.ate(func() -> bool: return _fugas > 0 or not _cacando or _voando != null, tela.fecha_licao)
	await _pegou
	_cacando = false
	cap.objetivo("pegar_lebre")
	var pega := cap.coisa("pegar_lebre", lebre.global_position + Vector3(0, 0.15, 0), 1.9, "", "Pegar a lebre")
	await pega.usado
	pega.ativo = false
	await _agradece()


## Pegadas em salto, do ponto em que ele a encontra até onde ela come.
func _rastro(de: Vector2, para: Vector2, n: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/environments/achados/pegada_lebre.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.7
	mat.render_priority = 1
	for i in n:
		var p := de.lerp(para, float(i) / n * 0.62) + Vector2(sin(i * 2.1), 0) * 0.16
		cap.marca_no_chao(Vector3(p.x, 1.5, p.y), Vector3(para.x - de.x, 0, para.y - de.y), 0.42, mat)


func _talha() -> void:
	cena.comeca()
	lio.empunhar(PecasLenha.criar("galho"))
	lio.animador.tocar("talhar")
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var l := f.cross(Vector3.UP)
	var p := lio.global_position
	cena.plano(p + f * 1.35 + l * 0.95 + Vector3(0, 1.05, 0), p + f * 0.15 + Vector3(0, 0.92, 0), p + f * 1.10 + l * 0.55 + Vector3(0, 1.20, 0), p + f * 0.2 + Vector3(0, 0.95, 0), 5.0, 40, 36)
	await cena.espera(0.7)
	await cena.fala(cap.textos.pensamentos.talha[0], 0.0)      # ele fica ajoelhado 5,2 s: o corte vem antes de se levantar
	await cena.espera(0.35)
	lio.pegar_lanca(PecasLenha.criar("lanca"))
	cena.termina()


func _solta_a_lebre() -> void:
	lebre = Lebre.new()
	lebre.lio = lio
	lebre.capinzal = _mapa.capinzal
	mundo.add_child(lebre)
	lebre.pousar(Vector3(PONTOS[0].x, 0.5, PONTOS[0].y), 2.2)
	lebre.assustou.connect(_foge)
	_ponto = 0
	_fugas = 0
	_cacando = true
	cap.combate.travado = true


func _foge() -> void:
	if not _cacando:
		return
	_fugas += 1
	cap.pensar(["fugiu", "fugiu_2", "fugiu_3"][mini(_fugas - 1, 2)])
	# o mais longe dele entre os próximos; na terceira vez ela corre para a toca
	var i := (_ponto + 1) % PONTOS.size()
	for k in range(1, PONTOS.size()):
		var c := (_ponto + k) % PONTOS.size()
		if Vector2(lio.global_position.x, lio.global_position.z).distance_to(PONTOS[c]) > 7.5:
			i = c
			break
	if _fugas == 3:
		i = 3
	var de: Vector2 = PONTOS[_ponto]
	var para: Vector2 = PONTOS[i]
	var lado := (para - de).orthogonal().normalized() * (1.6 if _fugas % 2 else -1.6)
	var m := (de + para) * 0.5 + lado
	_ponto = i
	lebre.calma = maxf(0.40, 1.0 - 0.18 * _fugas)       # quem erra muito encontra uma lebre mais cansada
	lebre.fugir(PackedVector3Array([Vector3(m.x, 0.4, m.y), Vector3(para.x, 0.4, para.y)]))


func _unhandled_input(e: InputEvent) -> void:
	if _cacando and not _arremessando and lio.lanca and e.is_action_pressed("golpe") and lio.em_foco():
		arremessar()


## Sem mira na tela, quem ajuda é o braço: perto do centro do olhar, a lança procura a lebre.
func _para_onde() -> Vector3:
	var cam := lio.camera.cam
	var d := -cam.global_basis.z
	var a := lebre.alvo() - cam.global_position
	if a.normalized().dot(d) > cos(deg_to_rad(AJUDA)):
		return lebre.alvo()
	var h := lio.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position + d * 2.0, cam.global_position + d * 40.0, 1, [lio.get_rid()]))
	return h.position if h else cam.global_position + d * 26.0


func arremessar() -> void:
	_arremessando = true
	var s := lio.animador.duracao("arremesso")
	lio.animador.tocar("arremesso")
	await cap.espera(s * SOLTA)
	if not lio.lanca:
		_arremessando = false
		return
	var de := lio.lanca.global_position
	var para := _para_onde()
	var t := de.distance_to(para) / VOO
	_vel = (para - de).normalized() * VOO + Vector3.UP * 0.5 * QUEDA * t
	_vel += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.5 * (1.0 - smoothstep(0.2, 1.0, _firme))
	lio.soltar_lanca()
	_voando = PecasLenha.criar("lanca")
	_voando.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mundo.add_child(_voando)
	_voando.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, _vel.normalized())), de)
	Sons.tocar("assobio_2", de, -6.0, 1.15)
	_firme = 0.0
	await cap.espera(s * (0.95 - SOLTA))
	_arremessando = false


func _physics_process(dt: float) -> void:
	if not _cacando:
		return
	# o capim deita por onde ele passa
	var p := lio.global_position
	if _antes.distance_to(p) > 0.3:
		var v := Vector2(p.x - _antes.x, p.z - _antes.z).normalized() if _antes != Vector3.INF else Vector2.ZERO
		_mapa.capinzal.pisar(p, 0.62, 0.55 if lio.agachado else 0.8, v)
		_antes = p
	var mirando := lio.lanca != null and lio.em_foco()
	_firme = _firme + dt * (1.0 if lio.velocidade_plana() < 0.3 else -1.5) if mirando else 0.0
	_firme = clampf(_firme, 0.0, 1.2)
	lio.camera.aperto = lerpf(lio.camera.aperto, smoothstep(0.1, 1.0, _firme), 1.0 - exp(-5.0 * dt))
	lio.camera.mao = lerpf(0.0085, 0.0018, smoothstep(0.0, 1.0, _firme)) if mirando else 0.0
	if _voando:
		_voa(dt)


func _voa(dt: float) -> void:
	var de := _voando.global_position
	_vel.y -= QUEDA * dt
	var ate := de + _vel * dt
	var alvo := lebre.alvo()
	var perto := Geometry3D.get_closest_point_to_segment(alvo, de, ate)
	if perto.distance_to(alvo) < Lebre.RAIO and lebre.estado != Lebre.E.MORTA:
		_acertou()
		return
	var h := lio.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate + _vel.normalized() * 0.7, 1, [lio.get_rid()]))
	if h or ate.y < -6.0:
		_finca(h.position if h else ate)
		return
	_voando.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, _vel.normalized())), ate)


func _finca(p: Vector3) -> void:
	var v := _vel.normalized()
	_voando.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, v)), p - v * 0.80)
	Sons.tocar("madeira_2", p, -5.0, 0.8)
	EfeitosGolpe.poeira(mundo, p, 0.4, 14, 1.2)
	var l := _voando
	_voando = null
	if lebre.quieta() and p.distance_to(lebre.global_position) < 9.0:
		_foge()
	cap.objetivo("recolher")
	_fincada = cap.coisa("recolher", p - v * 0.5, 2.1, "abaixar", "Recolher a lança")
	await _fincada.usado
	_fincada.ativo = false
	l.queue_free()
	lio.pegar_lanca(PecasLenha.criar("lanca"))
	cap.objetivo("cacar")


func _acertou() -> void:
	var v := _vel.normalized()
	lebre.morrer()
	_voando.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (v + Vector3.DOWN * 0.8).normalized())), lebre.global_position + Vector3(0, 0.62, 0) - v * 0.25)
	Sons.tocar("impacto", lebre.global_position, -8.0, 1.2)
	lio.camera.tremer(0.006)
	_voando.set_meta("na_lebre", true)
	_pegou.emit()


func _agradece() -> void:
	cena.comeca()
	var p := lebre.global_position
	var f := (p - lio.global_position) * Vector3(1, 0, 1)
	f = f.normalized() if f.length() > 0.1 else Vector3(0, 0, -1)
	lio.teleportar(p - f * 0.75, atan2(f.x, f.z))
	if not lio.agachado:
		lio.alternar_agachado()
	var l := f.cross(Vector3.UP)
	cena.plano(p + f * 1.9 + l * 1.2 + Vector3(0, 0.80, 0), p - f * 0.55 + Vector3(0, 0.85, 0), p + f * 1.55 + l * 0.95 + Vector3(0, 0.85, 0), p - f * 0.6 + Vector3(0, 0.98, 0), 6.0, 42, 37)
	await cena.espera(0.8)
	await cena.fala(cap.textos.pensamentos.obrigado[0], 0.4)
	tela.escurecer(1.0, 0.5)
	await cena.espera(0.6)
	guarda_a_caca()
	if lio.agachado:
		lio.alternar_agachado()
	cena.termina()
	tela.escurecer(0.0, 0.8)


## A lança volta para o chão, o cajado para a mão e a lebre vai na cintura.
func guarda_a_caca() -> void:
	_cacando = false
	cap.combate.travado = false
	lio.camera.aperto = 0.0
	lio.camera.mao = 0.0
	for n: Node3D in [lebre, _voando]:
		if is_instance_valid(n):
			n.queue_free()
	lebre = null
	_voando = null
	lio.pegar_lanca(null)
	var m: Node3D = load("res://assets/characters/criaturas/lebre.glb").instantiate()
	Lebre.vestir(m)
	lio.na_cintura(m, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.21, -0.02, -0.04)))
	var t: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	t.get_animation("pendurada").loop_mode = Animation.LOOP_LINEAR
	t.play("pendurada")


# ------------------------------------------------------------------ a fogueira

func _poe_fogo(forca: float) -> void:
	if not is_instance_valid(_fogo):
		_fogo = Fogueira.new()
		_mapa.add_child(_fogo)
		_fogo.position = _mapa.lugares.fogueira
	_fogo.forca = forca


## A chegada: a trilha até a clareira do senhor, a lenha que ele deixou seca e o fogo aceso ainda de tarde.
func fogueira(retomou: bool) -> void:
	if retomou:
		await _retoma("tarde", "entrada", Vector3(0.1, 0, -1))
	var l := _mapa.lugares
	_poe_fogo(0.0)
	cap.objetivo("acampar")
	_trilha_dividida(l)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.clareira) < 12.0)
	cap.pensar("acampamento")
	cap.objetivo("gravetos")
	var monte := cap.coisa("monte_de_lenha", l.monte_de_lenha, 2.2, "abaixar", "Pegar lenha")
	await monte.usado
	monte.ativo = false
	Sons.tocar("lenha", l.monte_de_lenha, -6.0, 1.0)
	var feixe := PecasLenha.criar("gravetos")
	_mapa.add_child(feixe)
	feixe.global_position = l.fogueira + Vector3(0, 0.05, 0)
	await cap.espera(0.9)
	var acender := cap.coisa("acender_fogueira", l.fogueira + Vector3(0, 0.3, 0), 1.9, "", "Acender o fogo")
	cap.objetivo("fogo")
	await acender.usado
	acender.ativo = false
	await _acende(l.fogueira)


## Com o fogo aceso, falta o que comer: a lança, a lebre no campo ao lado, a comida e a noite.
func lebre_e_noite(retomou: bool) -> void:
	if retomou:
		await _retoma("noite" if cap.feito("comeu") else "tarde", "acampamento", Vector3(-1, 0, 0))
	mundo.preparar("lago")
	var l := _mapa.lugares
	_poe_fogo(0.8)
	if not cap.feito("comeu"):
		if not cap.feito("cacou"):
			cap.pensar("fome")
			await _caca(l)
			cap.marcar("cacou")
		else:
			guarda_a_caca()
		cap.objetivo("assar")
		mundo.atmosfera.mudar("crepusculo", 25.0)
		var assar := cap.coisa("assar", l.fogueira + Vector3(0, 0.3, 0), 2.1, "", "Assar a lebre")
		await assar.usado
		assar.ativo = false
		cap.objetivo("")
		cena.comeca()
		tela.escurecer(1.0, 0.7)
		await cena.espera(0.9)
		await _come(l)
		cap.marcar("comeu")
	await _vigilia(l)
	await _a_luz_vem(l)
	cap.objetivo("luz")
	# a trilha continua; o lago é outro cenário
	cap.luz.conduzir(_mapa.caminhos.trilha.slice(_mapa.caminhos.trilha.size() * 3 / 4))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.saida) < 3.6 or lio.global_position.z < l.saida.z)


## O senhor marcou a mata: em cada divisão, a laje de cima aponta o caminho. Os outros dois ramos têm o que achar.
func _trilha_dividida(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.divisa_1) < 5.5)
	cap.pensar("marco_1")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.divisa_2) < 5.5 or lio.global_position.z < l.divisa_2.z - 14.0)
	if lio.global_position.distance_to(l.divisa_2) < 8.0:
		cap.pensar("marco_2")


func _acende(f: Vector3) -> void:
	cena.comeca()
	cap.objetivo("")
	var d := (lio.global_position - f) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.2 else Vector3(-1, 0, 0.3).normalized()
	lio.teleportar(cap.no_chao(f + d * 0.95 + Vector3.UP), atan2(-d.x, -d.z))
	lio.animador.tocar("acender")
	var s := lio.animador.duracao("acender")
	var l := d.cross(Vector3.UP)
	cena.plano(f - d * 1.1 + l * 1.3 + Vector3(0, 0.75, 0), f + d * 0.45 + Vector3(0, 0.50, 0), f - d * 0.9 + l * 1.05 + Vector3(0, 0.66, 0), f + d * 0.40 + Vector3(0, 0.52, 0), 6.5, 48, 42)
	var t := 0.0
	for i in 3:
		await cena.espera(s * FAGULHAS[i] - t)
		t = s * FAGULHAS[i]
		if not cena.pulou:
			Sons.tocar("pederneira", f, -3.0, randf_range(0.94, 1.06))
			EfeitosGolpe.faiscas(mundo, f + Vector3(0, 0.28, 0), Vector3.UP, Color(1.0, 0.50, 0.16), 7, 1.5, 0.005, 60.0)
	_fogo.acender(3.0)
	await cena.espera(0.5)
	cena.plano(f - d * 2.1 + l * 1.9 + Vector3(0, 1.05, 0), f + d * 0.55 + Vector3(0, 0.80, 0), f - d * 2.35 + l * 2.1 + Vector3(0, 1.20, 0), f + d * 0.55 + Vector3(0, 0.95, 0), 3.4, 46, 44)
	await cena.espera(2.8)
	cena.termina()


## Ele come, olha o fogo e cochila.
func _come(l: Dictionary) -> void:
	var f: Vector3 = l.fogueira
	mundo.atmosfera.mudar("noite")
	lio.na_cintura(null)
	lio.cajado_visivel(false)
	var banco := cap.no_chao(f + Vector3(-1.28, 1.0, -0.42)) - Vector3(0, 0.05, 0)
	lio.set_physics_process(false)
	lio.teleportar(banco, atan2(1.28, 0.42))
	lio.sentar(true)
	_fogo.forca = 1.0
	Sons.ate(cap.som_da_noite, -22.0, 2.0)
	cena.plano(f + Vector3(1.9, 0.75, 1.25), banco + Vector3(0.1, 0.85, 0), f + Vector3(1.45, 0.68, 0.95), banco + Vector3(0.1, 0.92, 0), 11.0, 40, 34)
	tela.escurecer(0.0, 1.0)
	await cena.espera(1.4)
	for t: String in cap.textos.pensamentos.fogueira:
		await cena.fala(t, 0.7)
	await cena.espera(1.0)
	tela.escurecer(1.0, 1.6)
	await cena.espera(1.9)
	lio.sentar(false)
	lio.set_physics_process(true)
	lio.cajado_visivel(true)
	cena.termina()


# ------------------------------------------------------------------ a vigília

## Alguma coisa ronda a clareira. Ele ainda não sabe o que é, e não há o que bater: elas investem contra o fogo, uma de cada vez,
## e recuam do galho aceso que ele tira dele.
func _vigilia(l: Dictionary) -> void:
	var f: Vector3 = l.fogueira
	tela.escurecer(1.0, 0.0)
	while true:
		_fogo.forca = 0.85
		cap.combate.reviver()
		cap.combate.travado = true
		_ticao = Ticao.new()
		lio.levar_na_mao(_ticao)
		cap.volta_ao_jogo("noite", cap.no_chao(f + Vector3(-1.9, 1.0, 0.9)) + Vector3(0, 0.1, 0), Vector3(-1, 0, -0.35))
		Sons.ate(cap.som_da_noite, -60.0, 2.5)
		_poe_olhos(f)
		cap.pensar("vigilia")
		cap.objetivo("vigilia")
		var passou: bool = await _aguenta(l, f)
		tela.escurecer(1.0, 1.2)
		await cap.espera(1.3)
		_tira_olhos()
		lio.levar_na_mao(null)
		_ticao.queue_free()
		if passou:
			break
		cap.pensar("vigilia_apagou")
		await cap.espera(1.6)
	cap.combate.travado = false
	cap.objetivo("")
	tela.fecha_licao()


func _aguenta(l: Dictionary, f: Vector3) -> bool:
	var monte := cap.coisa("por_lenha", l.monte_de_lenha, 2.3, "abaixar", "Jogar lenha no fogo")
	monte.ativo = false
	monte.usado.connect(func() -> void:
		if not monte.ativo:
			return
		monte.ativo = false
		create_tween().tween_property(_fogo, "forca", minf(1.0, _fogo.forca + LENHA), 0.6)
		EfeitosGolpe.faiscas(mundo, f + Vector3(0, 0.4, 0), Vector3.UP, Fogueira.COR, 24, 2.4, 0.008, 70.0)
		Sons.tocar("fogo_junta", f, -6.0, 1.0))
	tela.licao("Galho aceso", "vá até a que se aproxima do fogo\ne encare: ela recua da chama", "")
	var espantou := 0
	var soltas := 0
	var falta := 5.0
	var disse := false
	while espantou < INVESTIDAS and _fogo.forca > 0.02 and cap.combate.vida >= 16.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		_fogo.forca = maxf(0.0, _fogo.forca - QUEIMA * dt)
		if _fogo.forca < 0.62 and not monte.ativo:
			monte.ativo = true
		if _fogo.forca < 0.30 and not disse:
			disse = true
			cap.pensar("vigilia_baixa")
		elif _fogo.forca > 0.5:
			disse = false
		_ticao.forca = lerpf(_ticao.forca, 0.45, 1.0 - exp(-2.0 * dt))
		_movem(f, lerpf(5.0, 10.5, _fogo.forca), dt)
		falta -= dt
		var vindo := _olhos.filter(func(n: Node3D) -> bool: return n.get_meta("vem"))
		if (falta <= 0.0 or vindo.is_empty() and falta < 2.5) and vindo.size() < (1 if soltas < 4 else 2) and soltas < INVESTIDAS + 6:
			falta = lerpf(8.0, 4.5, minf(1.0, soltas / 8.0))
			soltas += 1
			_investe(f)
		for n: Node3D in vindo:
			match _enfrenta(n, f, dt):
				"recuou":
					espantou += 1
					soltas = mini(soltas, INVESTIDAS)
					if espantou == 1:
						tela.fecha_licao()
				"chegou":
					create_tween().tween_property(_fogo, "forca", maxf(0.0, _fogo.forca - ABAFA), 0.4)
					Sons.tocar("fervura", f, -2.0, 0.7)
					EfeitosGolpe.poeira(mundo, f + Vector3(0, 0.3, 0), 0.5, 16, 1.4)
					lio.camera.tremer(0.010)
				"tocou":
					await _toca_nele(n)
	tela.fecha_licao()
	monte.ativo = false
	cap._coisas.erase("por_lenha")
	monte.queue_free()
	return espantou >= INVESTIDAS


## Uma delas deixa a ronda e vem: a que estiver mais longe das costas dele, para ele ter tempo de virar.
func _investe(f: Vector3) -> void:
	var livres := _olhos.filter(func(n: Node3D) -> bool: return not n.get_meta("vem") and n.get_meta("calma") <= 0.0)
	if livres.is_empty():
		return
	var n: Node3D = livres.pick_random()
	n.set_meta("vem", true)
	n.set_meta("medo", 0.0)
	Sons.tocar("sombra_estoura", n.position, -4.0, 0.55)


## O que acontece entre ela e ele neste quadro: "recuou" do galho aceso, "chegou" ao fogo, "tocou" nele ou nada.
func _enfrenta(n: Node3D, f: Vector3, dt: float) -> String:
	var v := (n.position - lio.global_position) * Vector3(1, 0, 1)
	var de_frente := v.normalized().dot(Vector3(sin(lio.rumo), 0, cos(lio.rumo)))
	var medo: float = n.get_meta("medo")
	if v.length() < ALCANCE_DO_FOGO and de_frente > 0.35:
		medo += dt * lerpf(1.0, 2.4, 1.0 - v.length() / ALCANCE_DO_FOGO)
		_ticao.forca = 1.0
	n.set_meta("medo", medo)
	if medo > 0.55:
		_recua(n, 0.35)
		EfeitosGolpe.faiscas(mundo, _ticao.ponta(), v.normalized() + Vector3.UP * 0.4, Fogueira.COR, 22, 3.6, 0.009, 34.0)
		Sons.tocar("criatura_grito", n.position, -9.0, 1.35)
		return "recuou"
	if v.length() < 1.25:
		_recua(n, 0.5)
		return "tocou"
	if Vector2(n.position.x - f.x, n.position.z - f.z).length() < 1.5:
		_recua(n, 0.5)
		return "chegou"
	return ""


func _recua(n: Node3D, calma: float) -> void:
	n.set_meta("vem", false)
	n.set_meta("foge", true)
	n.set_meta("calma", 4.0 + 6.0 * calma)


## Pares de olhos roxos no escuro, na altura de gente.
func _poe_olhos(f: Vector3) -> void:
	_tira_olhos()
	for k in OLHOS:
		var n := Node3D.new()
		mundo.add_child(n)
		for lado: float in [-0.045, 0.045]:
			var m := MeshInstance3D.new()
			var b := SphereMesh.new()
			b.radius = 0.017
			b.height = 0.026
			b.radial_segments = 8
			b.rings = 4
			var s := StandardMaterial3D.new()
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s.albedo_color = Color(2.6, 1.1, 4.2)
			s.disable_fog = true
			b.material = s
			m.mesh = b
			m.position.x = lado
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(m)
		n.set_meta("a", lerpf(ARCO.x, ARCO.y, (k + 0.5) / OLHOS))
		n.set_meta("lado", 1.0 if k % 2 else -1.0)
		n.set_meta("d", 19.0)
		n.set_meta("vem", false)
		n.set_meta("foge", false)
		n.set_meta("calma", 0.0)
		n.set_meta("medo", 0.0)
		n.add_child(_vulto())
		n.position = f + Vector3(0, -9, 0)
		_olhos.append(n)


func _tira_olhos() -> void:
	for n in _olhos:
		n.queue_free()
	_olhos.clear()


## O corpo que só se adivinha quando uma delas entra na luz: fumaça preta em volta dos olhos, até o chão.
func _vulto() -> GPUParticles3D:
	var p := Efeitos.particulas(Vector3(0, -0.60, 0), 34, 1.6, Vector2(0.50, 0.62), Color(0.015, 0.008, 0.025, 0.55), Color(0.03, 0.01, 0.05, 0.0), 0.22, 0.30, 1.0, Vector3(0.0, -0.25, 0.0))
	((p.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	p.local_coords = false
	var m := p.process_material as ParticleProcessMaterial      # um vulto em pé, não uma bola
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.20, 0.72, 0.16)
	return p


## Rodeiam a beira da luz, devagar; quando o fogo baixa, chegam mais perto. A que investe vai direto ao fogo; a que recua some no escuro.
func _movem(f: Vector3, clareia: float, dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for k in _olhos.size():
		var n := _olhos[k]
		var vem: bool = n.get_meta("vem")
		var foge: bool = n.get_meta("foge")
		n.set_meta("calma", maxf(0.0, n.get_meta("calma") - dt))
		var a: float = n.get_meta("a") + (0.0 if vem or foge else dt * (0.05 + 0.03 * (k % 3)) * n.get_meta("lado"))
		if a < ARCO.x or a > ARCO.y:
			n.set_meta("lado", 1.0 if a < ARCO.x else -1.0)
		var ronda := clareia + 2.0 + 1.2 * (k % 3)
		var d := move_toward(n.get_meta("d"), 0.0 if vem else 21.0 if foge else ronda, dt * (1.55 if vem else 9.0 if foge else 2.4))
		if foge and n.get_meta("calma") <= 0.0:
			n.set_meta("foge", false)
		n.set_meta("a", a)
		n.set_meta("d", d)
		var o := f + Vector3(cos(a), 0, sin(a)) * d
		if Engine.get_physics_frames() % 6 == k % 6:
			n.set_meta("chao", cap.no_chao(o + Vector3.UP * 2.0).y)
		n.position = Vector3(o.x, n.get_meta("chao", o.y) + 1.45 + 0.12 * (k % 4) + 0.05 * sin(t * 1.3 + k), o.z)
		n.look_at(lio.global_position + Vector3(0, 1.4, 0))
		n.scale.y = 0.06 if not vem and fmod(t + k * 1.7, 4.3 + 0.6 * k) < 0.14 else 1.0
		n.visible = d < 20.0


## No escuro, a mais próxima passa por ele: frio, um empurrão e nada mais.
func _toca_nele(quem: Node3D) -> void:
	cap.combate.apanhar(14, quem.position)
	Sons.tocar("criatura_grito", quem.position, -6.0, 0.7)
	cap.pensar("vigilia_tocou")
	await cap.espera(0.6)


## Horas depois: brasa, frio e uma claridade que não é da fogueira.
func _a_luz_vem(l: Dictionary) -> void:
	var f: Vector3 = l.fogueira
	cena.comeca()
	await cena.espera(0.8)
	tela.legenda(cap.textos.pensamentos.vigilia_passou[0])
	await cena.espera(2.6)
	tela.legenda("")
	Sons.ate(cap.som_da_noite, -22.0, 2.0)
	lio.set_physics_process(false)
	lio.cajado_visivel(false)
	_fogo.forca = 0.22
	lio.teleportar(l.cama - Vector3(0, 0.74, 0), deg_to_rad(-60))     # deitado, o corpo fica 82 cm acima dos pés: aqui a cama é no chão
	lio.animador.tocar("acordar")
	cap.acender_luz(f + Vector3(-4.9, 2.0, -3.3))
	cap.luz.forca = 0.0
	cena.plano(l.cama + Vector3(0.95, 0.42, 0.95), f + Vector3(-2.5, 1.35, -2.7), l.cama + Vector3(0.80, 0.50, 0.90), f + Vector3(-3.3, 1.55, -2.9), 8.0, 56, 50)
	tela.escurecer(0.0, 1.4)
	await cena.espera(0.7)
	cap.luz.acender(1.9)
	Sons.tocar("luz_surge", cap.luz.position, -8.0)
	await cena.espera(1.9)
	await cena.fala(cap.textos.pensamentos.acordou_luz[0], 0.0)      # o gesto dura 6 s: corta antes de ele ficar em pé
	cap.luz.forca = 1.0
	tela.escurecer(1.0, 0.35)
	await cena.espera(0.4)
	lio.set_physics_process(true)
	lio.cajado_visivel(true)
	lio.teleportar(cap.no_chao(l.acampamento + Vector3(-4.2, 1.0, -0.2)), deg_to_rad(-120))
	cena.termina()
	tela.escurecer(0.0, 0.9)

## A caça da lebre e a primeira noite ao relento: o rastro, o galho que vira lança, a espreita no capim, a fogueira e quem o acorda.
class_name Cacada
extends Node

const PONTOS := [Vector2(402.2, -37.6), Vector2(409.8, -34.4), Vector2(402.4, -41.8), Vector2(412.2, -36.7), Vector2(406.9, -31.4)]     ## onde ela para; o quarto é a toca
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

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


# ------------------------------------------------------------------ a lebre

func caca(retomou: bool) -> void:
	if retomou:
		cap.na_jornada("entardecer", 18)
	var j := mundo.jornada
	cap.objetivo("rastro_lebre")
	for i in PONTOS.size():                 # as camas dela: sem isto o capim a esconderia
		j.capinzal.pisar(Vector3(PONTOS[i].x, 0, PONTOS[i].y), 3.2, 0.72)
	_rastro(Vector2(403.5, -26.4), PONTOS[0], 6)
	var rastro := cap.coisa("rastro_lebre", cap.no_chao(Vector3(403.4, 1.5, -27.4)), 2.0, "abaixar", "Examinar o rastro")
	await rastro.usado
	rastro.ativo = false
	cap.objetivo("lanca")
	var g := PecasLenha.criar("galho")
	mundo.add_child(g)
	var onde := cap.no_chao(Vector3(400.6, 1.5, -28.6))
	g.global_transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2 - 0.05), onde + Vector3(0, 0.06, 0))
	var galho := cap.coisa("galho", onde + Vector3(0, 0.1, 0), 1.9, "abaixar", "Pegar o galho")
	await galho.usado
	galho.ativo = false
	g.queue_free()
	await _talha()
	_solta_a_lebre()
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
	lebre.capinzal = mundo.jornada.capinzal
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
		mundo.jornada.capinzal.pisar(p, 0.62, 0.55 if lio.agachado else 0.8, v)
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

func fogueira(retomou: bool) -> void:
	if retomou:
		cap.na_jornada("entardecer", 34)
		guarda_a_caca()
	var j := mundo.jornada
	var l := j.lugares
	cap.objetivo("acampar")
	mundo.atmosfera.mudar("crepusculo", 40.0)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.acampamento) < 6.0)
	cap.pensar("acampamento")
	cap.objetivo("gravetos")
	tela.licao("Juntar galhos secos", "", "0/3")
	var achou := [0]
	for p: Vector3 in [Vector3(415.0, 2, -57.2), Vector3(419.2, 2, -53.0), Vector3(413.7, 2, -52.3)]:
		var chao := cap.no_chao(p)
		var m := PecasLenha.criar("gravetos")
		mundo.add_child(m)
		m.global_transform = Transform3D(Basis(Vector3.UP, p.x * 3.0).scaled(Vector3.ONE * 1.15), chao)
		var g := cap.coisa("graveto_%d" % int(p.x), chao + Vector3(0, 0.1, 0), 1.8, "abaixar", "Juntar")
		g.usado.connect(func() -> void:
			if not g.ativo:
				return
			g.ativo = false
			m.queue_free()
			achou[0] += 1
			Sons.tocar("lenha", chao, -10.0, 1.2)
			tela.contar("%d/3" % achou[0]))
	await cap.ate(func() -> bool: return achou[0] >= 3)
	await cap.espera(0.8)
	tela.fecha_licao()
	cap.objetivo("fogo")
	var acender := cap.coisa("acender_fogueira", l.fogueira + Vector3(0, 0.3, 0), 1.9, "", "Acender o fogo")
	await acender.usado
	acender.ativo = false
	await _acende(l.fogueira)
	await _noite(l)


func _acende(f: Vector3) -> void:
	var j := mundo.jornada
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
	j.fogueira.acender(3.0)
	await cena.espera(0.5)
	cena.plano(f - d * 2.1 + l * 1.9 + Vector3(0, 1.05, 0), f + d * 0.55 + Vector3(0, 0.80, 0), f - d * 2.35 + l * 2.1 + Vector3(0, 1.20, 0), f + d * 0.55 + Vector3(0, 0.95, 0), 3.4, 46, 44)
	await cena.espera(2.6)
	tela.escurecer(1.0, 0.7)
	await cena.espera(0.9)


## Ele come, dorme e não dorme sozinho.
func _noite(l: Dictionary) -> void:
	var j := mundo.jornada
	var f: Vector3 = l.fogueira
	mundo.atmosfera.mudar("noite")
	lio.na_cintura(null)
	lio.cajado_visivel(false)
	var banco := cap.no_chao(f + Vector3(-1.28, 1.0, -0.42)) - Vector3(0, 0.05, 0)
	lio.set_physics_process(false)
	lio.teleportar(banco, atan2(1.28, 0.42))
	lio.sentar(true)
	j.fogueira.forca = 1.0
	Sons.ate(cap.som_da_noite, -22.0, 2.0)
	cena.plano(f + Vector3(1.9, 0.75, 1.25), banco + Vector3(0.1, 0.85, 0), f + Vector3(1.45, 0.68, 0.95), banco + Vector3(0.1, 0.92, 0), 11.0, 40, 34)
	tela.escurecer(0.0, 1.0)
	await cena.espera(1.4)
	for t: String in cap.textos.pensamentos.fogueira:
		await cena.fala(t, 0.7)
	await cena.espera(1.0)
	tela.escurecer(1.0, 1.6)
	await cena.espera(1.9)
	# horas depois: brasa, frio e uma claridade que não é da fogueira
	lio.sentar(false)
	j.fogueira.forca = 0.22
	lio.teleportar(l.cama - Vector3(0, 0.74, 0), deg_to_rad(-60))     # deitado, o corpo fica 82 cm acima dos pés: aqui a cama é no chão
	lio.animador.tocar("acordar")
	cap.acender_luz(Vector3(411.6, 2.4, -57.6))
	cap.luz.forca = 0.0
	cena.plano(l.cama + Vector3(0.95, 0.42, 0.95), Vector3(414.0, 1.75, -57.0), l.cama + Vector3(0.80, 0.50, 0.90), Vector3(413.2, 1.95, -57.2), 8.0, 56, 50)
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

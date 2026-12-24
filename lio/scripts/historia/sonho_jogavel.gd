## O sonho que se joga: o Lio menino atravessa a aldeia em chamas de mãos dadas com a mãe.
## Quem anda é o corpo do jogador de sempre (câmera, colisão e teclas), só que pequeno e com o boneco do menino por cima.
## Perto da mãe as mãos se juntam e ela o leva; se ele fica para trás, ela chama, volta e o puxa.
## O mapa é a aldeia do Capítulo 1 trinta e cinco anos antes (SONHO=1 blender/casa/aldeia.py).
class_name SonhoJogavel
extends Node

const PASTA := "res://assets/characters/sonho/"
const MAO := Vector3(0.52, 0.0, -0.62)              ## onde o menino corre, visto da mãe, quando os dois estão de mãos dadas
const CORRIDA := 3.05                               ## metros por segundo dos dois juntos
const HORA := {
	"topo": Color(0.024, 0.020, 0.028), "horizonte": Color(0.30, 0.125, 0.055), "nevoa": Color(0.190, 0.088, 0.046), "fim": 46.0, "leve": 1.6,
	"astro": Color(0.42, 0.58, 1.0), "energia": 0.45, "ceu": Vector3(1.00, 0.66, 0.52), "longe": Vector3(0.060, 0.030, 0.018),
	"vivo": Color(0.62, 0.44, 0.36), "vivo_e": 0.35, "vivo_fora": 0.30, "saturacao": 0.95, "satur_fora": 0.94, "bancos": Color(0.22, 0.10, 0.055),
	"fora": Color(0.42, 0.27, 0.19, 0.34), "ar": 0.026, "ar_cor": Color(1.0, 0.80, 0.62), "ar_astro": 0.6, "contraste": 1.08, "vinheta": 0.62, "luar": 0.0}
## O caminho, nas medidas do mapa (x, y): da porta de casa ao sino, do sino ao poço, do poço ao portão e à mata.
const CAMINHO := [Vector2(-17.4, 87.0), Vector2(-12.6, 86.2), Vector2(-7.2, 87.4), Vector2(-4.4, 86.6), Vector2(-3.4, 83.2), Vector2(-0.6, 79.0), Vector2(2.2, 74.8), Vector2(3.5, 72.4),
	Vector2(5.9, 72.0), Vector2(5.0, 69.8), Vector2(2.6, 68.3), Vector2(0.5, 66.5), Vector2(0.0, 63.8), Vector2(0.0, 58.4), Vector2(-0.7, 53.2), Vector2(-5.6, 47.2), Vector2(-10.6, 43.0), Vector2(-12.7, 39.6), Vector2(-13.6, 34.4)]
const MEIO := 5                                     ## no meio da praça
const POCO := 8                                     ## agachados atrás das caixas do poço
const PORTAO := 12                                  ## já do outro lado da grade
const DA_COISA := [Vector2(3.2, 98.0), Vector2(0.4, 91.5), Vector2(-5.6, 84.6), Vector2(-4.4, 78.0), Vector2(-1.0, 72.6), Vector2(0.0, 68.6)]

static var agora: SonhoJogavel                      ## o sonho que está sendo jogado, para quem precisa saber (testes)

var cap: Capitulo1
var lio: PlayerController
var mapa: RegiaoMapa
var falas: Dictionary
var caminho := Curve3D.new()
var de_maos := false
var limite := 0.0                                   ## até que ponto do caminho a mãe vai sozinha
var _mae: Node3D
var _menino: Node3D
var _a_mae: AnimationPlayer
var _a_menino: AnimationPlayer
var _s_mae := 0.0
var _giro_mae := 0.0
var _longe_ha := 0.0
var _busca := false                                 ## ela está voltando para buscá-lo
var _puxa := 0.0                                    ## segundos em que ela o leva mesmo sem ele andar
var _sem_mao := 9.0
var _parado := false                                ## escondidos: ninguém anda
var _mexeu := 0.0
var _coisa: Node3D
var _a_coisa: AnimationPlayer
var _rota := Curve3D.new()
var _s_coisa := 0.0
var _v_coisa := 0.0
var _parede: Array[Node3D] = []
var _abre := 0.0
var _fecha_parede := false
var _t := 0.0
var _sons := {}
var _velho := {}
var _cairam: Array = []                             ## fogos presos no sino: [nó, lugar na peça]
var _chamas: Array[ShaderMaterial] = []
var _clarao := SpotLight3D.new()                    ## o fogo da aldeia, que passa pelo portão e corre na frente deles pela mata
var _s_portao := 0.0
var _mira := 0.0                                    ## para onde a câmera é levada, e por quanto tempo ainda
var guiando := 0.0


static func tocar(c: Capitulo1) -> void:
	var s := SonhoJogavel.new()
	s.cap = c
	s.name = "SonhoJogavel"
	c.mundo.add_child(s)
	agora = s
	await s._joga()
	agora = null
	s.queue_free()


# ------------------------------------------------------------------ preparo

func _monta() -> void:
	lio = cap.lio
	falas = cap.textos.sonho_jogavel
	mapa = cap.mundo.ir_para("sonho")
	cap.mundo.atmosfera.aplicar(HORA)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for l: Array in [[caminho, CAMINHO], [_rota, DA_COISA]]:
		var pts: Array = l[1]
		for i in pts.size():
			var t: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.17
			(l[0] as Curve3D).add_point(_ponto(pts[i]), Vector3(-t.x, 0, t.y), Vector3(t.x, 0, -t.y))
	_s_portao = _s_de(CAMINHO[PORTAO])
	_mae = _figura("mae")
	_menino = _figura("menino")
	_a_mae = _mae.find_child("AnimationPlayer")
	_a_menino = _menino.find_child("AnimationPlayer")
	_encolhe_o_lio()
	_cria_coisa()
	_cria_parede()
	mapa.moveis.portao.position.y += 2.75              # naquela noite a grade estava aberta
	for p: Array in [[Vector3(-0.8, 1.4, 0), 0.7], [Vector3(0.7, 3.2, 0), 0.9], [Vector3(0.0, 5.6, 0), 1.5]]:
		var f := CoisasDoFogo.FogoRuina.new(Vector3.ZERO, p[1], false, false)
		mapa.add_child(f)
		_cairam.append([f, p[0]])
	for m: MeshInstance3D in mapa.find_children("*", "MeshInstance3D", true, false):
		var q := m.mesh as QuadMesh
		if q and q.material is ShaderMaterial and (q.material as ShaderMaterial).shader == load("res://shaders/chama.gdshader"):
			_chamas.append(q.material)
	_brasas()
	for n: String in ["incendio", "coracao", "respira"]:
		_sons[n] = Sons.fundo(n, -80.0)
	lio.teleportar(cap.no_chao(_ponto(CAMINHO[0])) + Vector3.UP * 0.05, atan2(0.947, 0.324))
	_s_mae = 2.3
	_mae.global_position = _chao(caminho.sample_baked(_s_mae))
	_giro_mae = _para(_mae.global_position, lio.global_position)


## Do mapa (x para o nascente, y para o norte) para o mundo.
func _ponto(p: Vector2) -> Vector3:
	return _chao(Vector3(p.x - 800.0, 6.0, -p.y))


func _chao(p: Vector3) -> Vector3:
	var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.6, p.z), Vector3(p.x, p.y - 12.0, p.z), 1, [cap.lio.get_rid()])
	var h := mapa.get_world_3d().direct_space_state.intersect_ray(r)
	return h.position if h else p


func _para(de: Vector3, ate: Vector3) -> float:
	return atan2(ate.x - de.x, ate.z - de.z)


func _figura(nome: String) -> Node3D:
	var f: Node3D = load(PASTA + nome + ".glb").instantiate()
	Sonho.vestir(f, nome == "mae")
	add_child(f)
	var a: AnimationPlayer = f.find_child("AnimationPlayer")
	for n in a.get_animation_list():
		a.get_animation(n).loop_mode = Animation.LOOP_LINEAR if n != "despedida" else Animation.LOOP_NONE
	a.playback_default_blend_time = 0.25
	return f


## O corpo do jogador vira o do menino: menor, mais lento e com a câmera na altura dele.
func _encolhe_o_lio() -> void:
	_velho = {"dados": lio.dados, "perfil": lio.camera.exploracao, "agachado": lio.camera.agachado}
	var d: MovementData = lio.dados.duplicate()
	d.andar = 1.25
	d.correr = CORRIDA + 0.25
	d.disparar = CORRIDA + 0.45
	d.aceleracao = 11.0
	d.altura_em_pe = 1.10
	d.velocidade_parada = 99.0                       # sem a freada nem a meia-volta de homem feito
	d.velocidade_minima = 99.0
	d.folego_corrida = 0.0
	d.giro = 8.0
	lio.dados = d
	lio._altura(1.10)
	lio.visual.visible = false
	lio.cajado_visivel(false)
	(lio.get_node("Equipment") as Node3D).visible = false
	lio.guia = _mao_dela
	var c := CameraProfile.new()
	c.distancia = 1.95
	c.altura = 0.98
	c.ombro = 0.24
	c.campo = 62.0
	lio.camera.exploracao = c
	lio.camera.agachado = c


func _devolve_o_lio() -> void:
	lio.guia = Callable()
	lio.dados = _velho.dados
	lio._altura(lio.dados.altura_em_pe)
	lio.camera.exploracao = _velho.perfil
	lio.camera.agachado = _velho.agachado
	lio.visual.visible = true
	(lio.get_node("Equipment") as Node3D).visible = true
	lio.camera.pitch = deg_to_rad(-9.0)


## O que vem atrás deles na fumaça: só um vulto enorme, com brasa por dentro.
func _cria_coisa() -> void:
	_coisa = load("res://assets/characters/criaturas/forjador.glb").instantiate()
	mapa.add_child(_coisa)
	_coisa.scale = Vector3.ONE * 1.85
	var preto := StandardMaterial3D.new()
	preto.albedo_color = Color(0.010, 0.008, 0.008)
	preto.roughness = 1.0
	preto.metallic_specular = 0.05
	var quente := StandardMaterial3D.new()
	quente.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quente.albedo_color = Color(1.0, 0.30, 0.06) * 2.2
	for m: MeshInstance3D in _coisa.find_children("*", "MeshInstance3D", true, false):
		m.material_override = quente if m.name.begins_with("FerroQuente") else preto
		m.extra_cull_margin = 4.0
	_a_coisa = _coisa.find_child("AnimationPlayer")
	for n in ["andar", "parado", "fareja"]:
		_a_coisa.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var f := Efeitos.particulas(Vector3(0, 0.5, 0), 26, 5.0, Vector2(2.6, 2.6), Color(0.035, 0.026, 0.022, 0.55), Color(0.05, 0.035, 0.028, 0.0), 0.35, 0.9, 1.0, Vector3(0.10, 0.10, 0.05))
	((f.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	f.local_coords = false
	_coisa.add_child(f)
	_coisa.visible = false
	_poe_coisa()


func _poe_coisa() -> void:
	var p := _rota.sample_baked(_s_coisa)
	var q := _rota.sample_baked(minf(_s_coisa + 0.8, _rota.get_baked_length()))
	_coisa.global_position = p
	if q.distance_to(p) > 0.2:
		_coisa.rotation.y = lerp_angle(_coisa.rotation.y, _para(p, q), 0.06)


## A parede de fogo no portão: abre para a mãe e o menino, e só para eles.
func _cria_parede() -> void:
	for i in 9:
		var x := -2.3 + 4.6 * i / 8.0
		var f := CoisasDoFogo.FogoRuina.new(_ponto(Vector2(x, 64.3 + 0.25 * (i % 2))), 1.55, false, false)
		f.set_meta("casa", f.position)
		f.set_meta("lado", 1.0 if x > 0.01 or i == 4 else -1.0)
		f.set_meta("x", x)
		mapa.add_child(f)
		_parede.append(f)
		for l: OmniLight3D in f.find_children("*", "OmniLight3D", true, false):
			l.light_volumetric_fog_energy = 0.35
		for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
			if (m.mesh as QuadMesh).material is ShaderMaterial:
				((m.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("forca", 1.15)
	_clarao.light_color = Color(1.0, 0.45, 0.16)
	_clarao.light_energy = 0.0
	_clarao.spot_range = 64.0
	_clarao.spot_angle = 40.0
	_clarao.spot_attenuation = 0.4
	_clarao.light_volumetric_fog_energy = 0.5
	_clarao.shadow_enabled = not MateriaisCenario.leve
	_clarao.shadow_blur = 1.6
	_clarao.position = _ponto(Vector2(0.8, 67.0)) + Vector3.UP * 5.0
	mapa.add_child(_clarao)
	_clarao.look_at(_ponto(Vector2(-7.0, 44.0)) + Vector3.UP * 1.2)


func _brasas() -> void:
	for p: Vector2 in [Vector2(-10, 86), Vector2(0, 80), Vector2(4, 70), Vector2(0, 60)]:
		var b := Efeitos.particulas(_ponto(p) + Vector3.UP * 2.2, 170, 5.0, Vector2(0.020, 0.020), Color(1.0, 0.52, 0.18), Color(1.0, 0.16, 0.02, 0.0), 0.6, 8.0, 3.4, Vector3(0.75, 0.16, 0.30))
		var mat: StandardMaterial3D = b.draw_pass_1.material
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.6
		mat.distance_fade_max_distance = 2.0
		mapa.add_child(b)


# ------------------------------------------------------------------ a história

func _diz(qual: String, s := 0.0) -> void:
	cap.tela.legenda(falas[qual], s)


func _joga() -> void:
	var tela := cap.tela
	tela.escurecer(1.0, 0.0)
	cap.cena.comeca()
	await _monta()
	Sons.ate(_sons.incendio, -14.0, 3.0)
	Sons.ate(_sons.respira, -20.0, 3.0)
	await cap.cena.espera(1.0)
	_diz("acorda", 2.4)
	Sons.tocar("susto", Vector3.INF, -12.0, 1.0, 1.2)
	await cap.cena.espera(2.9)
	cap.cena.termina()
	lio.camera.pitch = deg_to_rad(3.0)
	limite = 2.3
	tela.escurecer(0.0, 1.6)
	_diz("mao", 3.6)
	Sons.ate(_sons.incendio, -9.0, 4.0)
	await _ate_maos()
	limite = 9.6
	# o sino cai no caminho deles
	await _ate_s(8.4)
	await _cai_o_sino()
	_coisa.visible = true
	_passo_da_coisa(1.3)
	Sons.tocar("rosnado", _coisa.global_position, 2.0, 0.55)
	_diz("aquilo", 2.3)
	limite = _s_de(CAMINHO[POCO])
	await cap.espera(2.5)
	_diz("nao_olha", 3.4)
	await _ate_s(_s_de(CAMINHO[MEIO]) - 0.8)
	_diz("vento", 2.6)
	await cap.espera(2.9)
	_diz("medo", 3.6)
	# abaixados atrás do poço, enquanto aquilo atravessa a praça
	await _ate_s(_s_de(CAMINHO[POCO]) - 0.9)
	await _esconde()
	limite = 999.0
	await _ate_s(_s_de(CAMINHO[PORTAO]) + 0.8)
	_fecha_parede = true
	Sons.tocar("fogo_lanca", _parede[4].global_position, -4.0, 0.7)
	await _ate_s(caminho.get_baked_length() - 3.4)
	tela.escurecer(1.0, 1.3)
	for n: String in _sons:
		Sons.ate(_sons[n], -80.0, 1.6)
	await cap.espera(1.5)
	cap.cena.comeca()
	_devolve_o_lio()
	set_physics_process(false)
	for n: String in _sons:
		_sons[n].stop()


## Espera o menino chegar ao ponto `s` do caminho.
func _ate_s(s: float) -> void:
	while _s() < s:
		await get_tree().physics_frame


func _ate_maos() -> void:
	while not de_maos:
		await get_tree().physics_frame


func _s() -> float:
	return caminho.get_closest_offset(lio.global_position)


func _s_de(p: Vector2) -> float:
	return caminho.get_closest_offset(_ponto(p))


## O sino da praça, em chamas, tomba no caminho: eles param, e a passagem para a forja se fecha.
func _cai_o_sino() -> void:
	var sino: Node3D = mapa.moveis.sineira
	_parado = true
	Sons.tocar("rangido", sino.global_position, 4.0, 0.7)
	lio.camera.tremer(0.012)
	await cap.espera(0.45)
	var eixo := Vector3(-0.90, 0, 0.44).cross(Vector3.UP).normalized() * -1.0         # cai para o lado deles
	var base := sino.basis
	var gira := func(a: float) -> void: sino.basis = Basis(eixo, a) * base
	var t := create_tween()
	t.tween_method(gira, 0.0, 1.46, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(gira, 1.46, 1.41, 0.12)
	t.tween_method(gira, 1.41, 1.47, 0.14)
	await cap.espera(1.25)
	var p := sino.to_global(Vector3(0, 4.6, 0))
	lio.camera.tremer(0.085)
	Sons.tocar("chao_bate", p, 6.0, 0.8)
	Sons.tocar("rebate", p, 4.0, 0.42)
	EfeitosGolpe.poeira(mapa, _chao(p), 1.6, 26, 4.5)
	EfeitosGolpe.faiscas(mapa, _chao(p) + Vector3.UP * 0.4, Vector3.UP, Color(1.0, 0.50, 0.16), 70, 9.0, 0.02, 60.0)
	EfeitosGolpe.clarao(mapa, p + Vector3.UP, Color(1.0, 0.5, 0.2), 5.0, 9.0, 0.5)
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2.4, 1.6, 6.6)
	f.shape = b
	c.add_child(f)
	mapa.add_child(c)
	var meio := sino.to_global(Vector3(0, 3.0, 0))
	c.global_transform = Transform3D(Basis.looking_at(Vector3(-0.90, 0, 0.44)), Vector3(meio.x, sino.global_position.y + 0.8, meio.z))
	await cap.espera(0.7)
	_parado = false


## Atrás do poço: a coisa passa pela praça, para, fareja e segue. Se ele se mexe, ela demora mais.
func _esconde() -> void:
	_parado = true
	_mostra(_coisa.global_position, 1.8)
	_mexeu = 0.0
	Sons.ate(_sons.coracao, -10.0, 1.5)
	var para := _rota.get_closest_offset(_ponto(DA_COISA[3]))
	var ja := false
	while _s_coisa < para:
		if _s_coisa > para - 5.0 and not ja:
			ja = true
			_passo_da_coisa(1.0)
		await get_tree().physics_frame
	_v_coisa = 0.0
	_a_coisa.play("fareja", 0.6, 0.8)
	Sons.tocar("rosnado", _coisa.global_position, 6.0, 0.5)
	var espera := 3.2
	while espera > 0.0:
		var dt := get_physics_process_delta_time()
		espera -= dt
		if _mexeu > 0.35 and espera < 3.0:           # ouviu alguma coisa
			_mexeu = -99.0
			espera += 2.2
			_diz("quieto", 1.6)
			Sons.tocar("rosnado", _coisa.global_position, 8.0, 0.62)
			create_tween().tween_property(_coisa, "rotation:y", _para(_coisa.global_position, lio.global_position), 0.9)
		await get_tree().physics_frame
	_passo_da_coisa(-1.3)                            # volta para o meio da fumaça
	_diz("vovo", 2.0)
	Sons.ate(_sons.coracao, -26.0, 4.0)
	await cap.espera(2.4)
	_diz("parte", 3.2)
	_mostra(_ponto(CAMINHO[POCO + 2]), 2.4)
	await cap.espera(2.2)
	_parado = false
	_puxa = 1.2


## Leva a câmera, sem pressa, para o lado de um ponto; quem mexer no mouse continua mandando.
func _mostra(p: Vector3, s: float) -> void:
	_mira = atan2(lio.global_position.x - p.x, lio.global_position.z - p.z)
	guiando = s


# ------------------------------------------------------------------ a cada instante

## O que a mão da mãe faz com a direção que o jogador pede.
func _mao_dela(d: Vector3) -> Vector3:
	if _parado:
		_mexeu += get_physics_process_delta_time() if d.length() > 0.3 else 0.0
		return Vector3.ZERO
	if not de_maos:
		return d
	var forca := maxf(d.length(), 1.0 if _puxa > 0.0 else 0.0)
	if forca < 0.15:
		return Vector3.ZERO
	var s := _s()
	if s > limite - 0.2:                             # daqui ela não passa ainda
		return Vector3.ZERO
	var alvo := caminho.sample_baked(minf(s + 1.8, caminho.get_baked_length()))
	var t := alvo - lio.global_position
	t.y = 0.0
	t = t.normalized()
	if _puxa <= 0.0 and d.normalized().dot(t) < -0.35:
		return Vector3.ZERO
	var lado := clampf(t.signed_angle_to(d.normalized(), Vector3.UP), -1.0, 1.0) * 0.22 if _puxa <= 0.0 else 0.0
	return t.rotated(Vector3.UP, lado) * forca


func _physics_process(dt: float) -> void:
	if not _mae:
		return
	_t += dt
	_puxa = maxf(0.0, _puxa - dt)
	if guiando > 0.0:
		guiando -= dt
		lio.camera.yaw = lerp_angle(lio.camera.yaw, _mira, 1.0 - exp(-2.6 * dt))
	_anda_mae(dt)
	_anda_menino()
	_anda_coisa(dt)
	_fogo(dt)


func _anda_mae(dt: float) -> void:
	var s := _s()
	var m := lio.global_position
	var frente := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	if _parado and _s_mae >= limite - 0.6 and limite > 20.0:                    # abaixada atrás do poço
		_solta()
		var lugar := _chao(caminho.sample_baked(limite))
		_mae.global_position = _mae.global_position.lerp(lugar, 1.0 - exp(-6.0 * dt))
		_giro_mae = lerp_angle(_giro_mae, _para(lugar, _coisa.global_position), 1.0 - exp(-5.0 * dt))
		_toca(_a_mae, "abriga", 1.0)
	elif de_maos:
		_sem_mao = 0.0
		var g := lio.rumo
		_giro_mae = lerp_angle(_giro_mae, g, 1.0 - exp(-12.0 * dt))
		var quer := _chao(m - Basis(Vector3.UP, _giro_mae) * MAO)
		_mae.global_position = _mae.global_position.lerp(quer, 1.0 - exp(-16.0 * dt))
		_s_mae = caminho.get_closest_offset(_mae.global_position)
		var v := lio.velocidade_plana()
		if v > 0.9:
			_longe_ha = 0.0
			_toca(_a_mae, "correr_mao", v / 2.7)
		else:
			_longe_ha += dt
			_toca(_a_mae, "chama", 1.0)
			_giro_mae = lerp_angle(_giro_mae, _para(_mae.global_position, m), 1.0 - exp(-7.0 * dt))
			if _longe_ha > 0.55:
				_solta()
	else:
		_sem_mao += dt
		var longe := _mae.global_position.distance_to(m)
		_longe_ha = _longe_ha + dt if longe > 2.6 else 0.0
		if _longe_ha > 4.5 and not _busca and not _parado:
			_busca = true
			_diz("vem", 1.8)
		var para := maxf(s - 0.2, 0.0) if _busca else minf(maxf(s + 2.4, _s_mae if _s_mae < s + 3.4 else s + 2.4), limite)
		if absf(para - _s_mae) > 0.35 and not _parado:
			_s_mae = move_toward(_s_mae, para, 3.3 * dt)
			var p := _chao(caminho.sample_baked(_s_mae))
			var d := p - _mae.global_position
			_mae.global_position = _mae.global_position.lerp(p, 1.0 - exp(-14.0 * dt))
			if Vector2(d.x, d.z).length() > 0.004:
				_giro_mae = lerp_angle(_giro_mae, atan2(d.x, d.z), 1.0 - exp(-9.0 * dt))
			_toca(_a_mae, "correr", 3.3 / 3.19)
		else:
			_giro_mae = lerp_angle(_giro_mae, _para(_mae.global_position, m), 1.0 - exp(-8.0 * dt))
			_toca(_a_mae, "chama", 1.0)
		if longe < 1.35 and _sem_mao > 0.5 and not _parado:
			de_maos = true
			_longe_ha = 0.0
			if _busca:
				_puxa = 2.4
			_busca = false
	_mae.rotation.y = _giro_mae
	var cam := lio.camera.cam
	_mae.visible = not cam.current or Vector2(cam.global_position.x - _mae.global_position.x, cam.global_position.z - _mae.global_position.z).length() > 1.0


func _solta() -> void:
	if de_maos:
		de_maos = false
		_sem_mao = 0.0
		_longe_ha = 0.0


func _toca(a: AnimationPlayer, nome: String, ritmo: float) -> void:
	if a.assigned_animation != nome:
		a.play(nome)
	a.speed_scale = ritmo


func _anda_menino() -> void:
	var v := lio.velocidade_plana()
	_menino.global_position = lio.get_global_transform_interpolated().origin
	_menino.rotation.y = lio.rumo
	if _parado:
		_toca(_a_menino, "encolhe", 1.0)
	elif v < 0.3:
		_toca(_a_menino, "parado", 1.0)
	elif v < 1.9:
		_toca(_a_menino, "andar", v / 1.17)
	elif de_maos:
		_toca(_a_menino, "correr_mao", v / 2.7)
	else:
		_toca(_a_menino, "correr", v / 2.78)


func _passo_da_coisa(v: float) -> void:
	_v_coisa = v
	_a_coisa.play("andar", 0.5, absf(v) * 0.73)


func _anda_coisa(dt: float) -> void:
	if not _coisa.visible or _v_coisa == 0.0:
		return
	if _v_coisa > 0.0 and not _parado and _coisa.global_position.distance_to(lio.global_position) < 6.5:
		_puxa = maxf(_puxa, 0.4)                                     # perto demais: ela o arrasta, e aquilo para e escuta
		_toca(_a_coisa, "fareja", 0.8)
		return
	_toca(_a_coisa, "andar", absf(_v_coisa) * 0.73)
	var antes := fposmod(_s_coisa, 1.55)
	_s_coisa = clampf(_s_coisa + _v_coisa * dt, 0.0, _rota.get_baked_length())
	if _v_coisa > 0.0:
		_poe_coisa()
	else:
		_coisa.global_position = _rota.sample_baked(_s_coisa)
		_coisa.rotation.y = lerp_angle(_coisa.rotation.y, _para(_coisa.global_position, _rota.sample_baked(maxf(_s_coisa - 0.8, 0.0))), 0.05)
	if absf(fposmod(_s_coisa, 1.55) - antes) > 0.8:                  # cada passo sacode o chão
		var longe := _coisa.global_position.distance_to(lio.global_position)
		lio.camera.tremer(clampf(0.20 / longe, 0.0, 0.03))
		Sons.tocar("sombra_passo", _coisa.global_position, 5.0, 0.5)


## O fogo não obedece ao vento: as línguas se inclinam para o lado daquilo, e a parede do portão se abre para os dois.
func _fogo(dt: float) -> void:
	for f: Array in _cairam:
		(f[0] as Node3D).global_position = (mapa.moveis.sineira as Node3D).to_global(f[1])
	if _coisa.visible and Engine.get_physics_frames() % 6 == 0:
		var alvo := _coisa.global_position
		var eu := lio.global_position
		var d := Vector3(alvo.x - eu.x, 0, alvo.z - eu.z).normalized() * 0.42
		for m in _chamas:
			var a: Vector3 = m.get_shader_parameter("pende") if m.get_shader_parameter("pende") != null else Vector3.ZERO
			m.set_shader_parameter("pende", a.lerp(d, 0.06))
	var saiu := smoothstep(_s_portao - 6.0, _s_portao + 2.0, _s())
	_clarao.light_energy = 22.0 * saiu * (1.0 + 0.16 * sin(_t * 7.3) * sin(_t * 4.1) + 0.08 * sin(_t * 17.0))
	_clarao.visible = saiu > 0.01
	var perto := minf(_mae.global_position.distance_to(_parede[4].get_meta("casa")), lio.global_position.distance_to(_parede[4].get_meta("casa")))
	var quer := 0.0 if _fecha_parede else smoothstep(6.0, 2.6, perto)
	_abre = move_toward(_abre, quer, dt * 1.5)
	for f in _parede:
		var x: float = f.get_meta("x")
		var k := _abre * (1.0 - 0.55 * smoothstep(0.8, 2.3, absf(x)))
		f.position = f.get_meta("casa") + Vector3(f.get_meta("lado") * 1.55 * k, 0, 0)
		f.scale = Vector3.ONE * lerpf(1.0, 0.62, k)


## Para onde alguém jogando empurraria o analógico agora (testes e gravação).
func para_ir() -> Vector3:
	if _parado:
		return Vector3.ZERO
	var alvo := caminho.sample_baked(_s() + 2.0) if de_maos else _mae.global_position
	var d := alvo - lio.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.4 else Vector3.ZERO

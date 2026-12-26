## O sonho do Capítulo 1: o Lio menino atravessa o breu com uma lanterna, ouve a mãe, entra na aldeia em chamas. Os fogos
## morrem atrás dele, um por um, até a mão da Sombra cair na rua; ele corre para a mãe, que o esconde no oco do carvalho. Ele cai por dentro
## do tronco, ela se debruça na boca chamando, a Sombra se ergue atrás dela, e ele acorda.
## Quem anda é o corpo do jogador de sempre, menor e com o boneco do menino por cima (como em sonho_jogavel.gd, que ficou guardado).
## Mapa: blender/casa/breu.py. Imagens de referência: contexto/referencias/sonho_*_24-12.png.
class_name SonhoBreu
extends Node

const PASTA := "res://assets/characters/sonho/"
const ANDA := 1.55                                  ## no escuro ele vai devagar
const LONGE := 8.6                                  ## a que distância dele a Sombra aparece
const BATE := 0.9                                   ## em que segundo do gesto a mão dela chega ao chão
const PRESSA := 2.0                                 ## na aldeia ele aperta o passo
const CORRE := 3.45
const MURCHA := Vector2(45.0, 61.0)                 ## entre estes dois pontos do caminho, a rua atrás dele vai se apagando
const BREU := {
	"topo": Color(0.0, 0.0, 0.0), "horizonte": Color(0.002, 0.002, 0.003), "nevoa": Color(0.0015, 0.0015, 0.002), "fim": 17.0, "leve": 1.0,
	"astro": Color(0.42, 0.58, 1.0), "energia": 0.0, "ceu": Vector3(0.010, 0.011, 0.014), "longe": Vector3(0.0, 0.0, 0.0),
	"vivo": Color(0.20, 0.22, 0.30), "vivo_e": 0.05, "vivo_fora": 0.05, "saturacao": 0.95, "satur_fora": 0.95, "bancos": Color(0.004, 0.004, 0.005),
	"fora": Color(0.02, 0.02, 0.02, 0.02), "ar": 0.018, "ar_cor": Color(1.0, 0.86, 0.72), "ar_astro": 0.0, "contraste": 1.08, "vinheta": 0.85, "luar": 0.0}
const FOGO := {
	"topo": Color(0.016, 0.010, 0.012), "horizonte": Color(0.26, 0.085, 0.030), "nevoa": Color(0.120, 0.045, 0.020), "fim": 58.0, "leve": 1.6,
	"astro": Color(1.0, 0.46, 0.20), "energia": 0.10, "ceu": Vector3(0.70, 0.36, 0.24), "longe": Vector3(0.050, 0.020, 0.010),
	"vivo": Color(0.62, 0.40, 0.30), "vivo_e": 0.22, "vivo_fora": 0.22, "saturacao": 1.0, "satur_fora": 1.0, "bancos": Color(0.13, 0.05, 0.025),
	"fora": Color(0.30, 0.17, 0.11, 0.24), "ar": 0.030, "ar_cor": Color(1.0, 0.74, 0.52), "ar_astro": 0.0, "contraste": 1.10, "vinheta": 0.66, "luar": 0.0}
const ROXO := Color(0.56, 0.20, 1.0)
## Quem foge pela rua: [em que ponto do caminho ele precisa estar, de onde, até onde] nas medidas do mapa.
const GENTE := [[43.0, Vector2(9.0, 49.5), Vector2(-7.5, 51.0)], [46.0, Vector2(-3.6, 47.8), Vector2(6.8, 62.0)], [58.0, Vector2(-9.0, 61.0), Vector2(3.0, 73.5)], [66.0, Vector2(-9.5, 75.5), Vector2(5.0, 72.0)],
	[76.0, Vector2(6.0, 84.0), Vector2(-6.4, 77.5)], [84.0, Vector2(-4.0, 88.0), Vector2(8.4, 85.0)]]

static var agora: SonhoBreu                         ## o sonho que está sendo jogado, para quem precisa saber (testes)

var cap: Capitulo1
var lio: PlayerController
var mapa: RegiaoMapa
var falas: Dictionary
var caminho := Curve3D.new()
var guiando := 0.0                                  ## enquanto passa de zero, a câmera é levada para `_mira`
var perseguindo := false
var escondido := false                              ## a mãe já o pegou: daqui em diante é cena
var vezes_pego := 0
var _mira := 0.0
var _parado := true
var _menino: Node3D
var _a_menino: AnimationPlayer
var _ossos: Skeleton3D
var _mao := -1
var _mae: Node3D
var _a_mae: AnimationPlayer
var _vira := INF                                    ## nas cenas, para onde o menino se vira
var _t := 0.0
var _fim := 0.0                                     ## comprimento do caminho: o pé do carvalho
var _clima := 0.0                                   ## 0 = breu, 1 = a aldeia em chamas
var _sons := {}
var _velho := {}
var _dados: MovementData
var _fogos: Array = []                              ## [nó, ponto do caminho, quando acende, quanto está aceso, apagado]
var _feito := {}
var _s_apaga := -1.0                                ## até este ponto do caminho os fogos já morreram
var _olhando := false                               ## o instante em que se vê a Sombra atrás dele

var _lanterna := Node3D.new()
var _luz := OmniLight3D.new()
var _volta := OmniLight3D.new()
var _chamas: Array[ShaderMaterial] = []
var _balanco := Vector2.ZERO
var _v_balanco := Vector2.ZERO
var _antes := Vector3.ZERO
var _forca := 2.3                                   ## da luz da lanterna
var _chama_dela := 0.0                              ## a chama se inclina para a voz da mãe

var _sombra: Node3D
var _a_sombra: AnimationPlayer
var _pele := ShaderMaterial.new()
var _olhos: Array[MeshInstance3D] = []
var _luz_sombra := OmniLight3D.new()
var _fios: Array[GPUParticles3D] = []
var _s_sombra := 0.0
var _passo := 0.0
var _gente: Array = []


static func tocar(c: Capitulo1) -> void:
	var s := SonhoBreu.new()
	s.cap = c
	s.name = "SonhoBreu"
	c.mundo.add_child(s)
	agora = s
	await s._joga()
	agora = null
	s.queue_free()


# ------------------------------------------------------------------ preparo

func _monta() -> void:
	lio = cap.lio
	falas = cap.textos.sonho_breu
	mapa = cap.mundo.ir_para("breu")
	cap.mundo.atmosfera.aplicar(BREU)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pts: PackedVector3Array = mapa.caminhos.fuga
	for p in pts:
		caminho.add_point(p)
	_fim = caminho.get_baked_length()
	_menino = _figura("menino_breu")
	_a_menino = _menino.find_child("AnimationPlayer")
	_ossos = _menino.find_child("Skeleton3D")
	_mao = _ossos.find_bone("RightHand")
	_empresta(_a_menino, "menino", "encolhe")
	_mae = _figura("mae_breu")
	_a_mae = _mae.find_child("AnimationPlayer")
	_mae.global_position = mapa.lugares.mae
	_mae.rotation.y = _para(_mae.global_position, caminho.sample_baked(_fim))
	_empresta(_a_mae, "mae", "despedida")
	_a_mae.play("chama")
	for m: MeshInstance3D in _mae.find_children("*", "MeshInstance3D", true, false):
		if m.name.contains("Rosto") or m.name.contains("Olho"):         # ele nunca lembra do rosto dela: fica sempre na sombra
			for i in m.mesh.get_surface_count():
				var escuro := m.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
				escuro.albedo_color = Color(0.05, 0.045, 0.045)
				escuro.metallic_specular = 0.0
				m.set_surface_override_material(i, escuro)
	_encolhe_o_lio()
	_cria_lanterna()
	_cria_sombra()
	for f in mapa.fogos:
		var s := _s_de(f.global_position)
		var grande: bool = f._tam > 0.7
		f._luz.light_volumetric_fog_energy = 0.5
		if not grande:
			f._luz.omni_range *= 0.8
		f.forca = 0.0
		f.visible = false
		var lar: bool = f.global_position.z < mapa.lugares.porta.z + 3.0
		_fogos.append([f, s, _fim - 36.0 if lar else maxf(17.0, s - (25.0 if grande else 17.0)), 0.0, false, _materiais(f)])
	for n: String in ["incendio", "gritaria", "coracao", "respira", "vento"]:
		_sons[n] = Sons.fundo(n, -80.0)
	lio.teleportar(_chao(caminho.sample_baked(1.6)) + Vector3.UP * 0.05, _para(caminho.sample_baked(1.6), caminho.sample_baked(5.0)))
	_antes = lio.global_position


func _materiais(n: Node3D) -> Array:
	var l := []
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var q := m.mesh as QuadMesh
		if q and q.material is ShaderMaterial:
			(q.material as ShaderMaterial).set_shader_parameter("macia", 1.0)
			l.append([q.material, float((q.material as ShaderMaterial).get_shader_parameter("forca")) * 0.72])
		elif q and q.material is StandardMaterial3D:
			l.append([q.material, (q.material as StandardMaterial3D).albedo_color])
	return l


func _p(p: Vector2) -> Vector3:
	return _chao(Vector3(p.x - 1200.0, 3.0, -p.y))


func _chao(p: Vector3) -> Vector3:
	var h := mapa.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.6, p.z), Vector3(p.x, p.y - 9.0, p.z), 1, [cap.lio.get_rid()]))
	return h.position if h else p


func _para(de: Vector3, ate: Vector3) -> float:
	return atan2(ate.x - de.x, ate.z - de.z)


func _figura(nome: String) -> Node3D:
	var f: Node3D = load(PASTA + nome + ".glb").instantiate()
	Sonho.vestir(f, nome.begins_with("mae"))
	for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			(m.mesh.surface_get_material(i) as StandardMaterial3D).rim_enabled = false     # em pano fosco ele acende o corpo inteiro
	add_child(f)
	var a: AnimationPlayer = f.find_child("AnimationPlayer")
	for n in a.get_animation_list():
		a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	a.playback_default_blend_time = 0.22
	return f


## Um gesto dos bonecos antigos do sonho, que têm o mesmo esqueleto.
func _empresta(a: AnimationPlayer, de: String, gesto: String) -> void:
	var f: Node3D = load(PASTA + de + ".glb").instantiate()
	var g: Animation = (f.find_child("AnimationPlayer") as AnimationPlayer).get_animation(gesto).duplicate()
	g.loop_mode = Animation.LOOP_LINEAR if gesto == "encolhe" else Animation.LOOP_NONE
	a.get_animation_library("").add_animation(gesto, g)
	f.free()


## O corpo do jogador vira o do menino: menor, mais lento e com a câmera na altura dele.
func _encolhe_o_lio() -> void:
	_velho = {"dados": lio.dados, "perfil": lio.camera.exploracao, "agachado": lio.camera.agachado}
	_dados = lio.dados.duplicate()
	_dados.aceleracao = 9.0
	_dados.altura_em_pe = 1.10
	_dados.velocidade_parada = 99.0                  # sem a freada nem a meia-volta de homem feito
	_dados.velocidade_minima = 99.0
	_dados.folego_corrida = 0.0
	_dados.giro = 8.0
	_ritmo(ANDA)
	lio.dados = _dados
	lio._altura(1.10)
	lio.visual.visible = false
	lio.cajado_visivel(false)
	(lio.get_node("Equipment") as Node3D).visible = false
	lio.guia = _guia
	var c := CameraProfile.new()
	c.distancia = 2.05
	c.altura = 1.02
	c.ombro = 0.30
	c.campo = 60.0
	lio.camera.exploracao = c
	lio.camera.agachado = c


func _ritmo(v: float) -> void:
	_dados.andar = v
	_dados.correr = v
	_dados.disparar = v + 0.05


func _devolve_o_lio() -> void:
	lio.set_physics_process(true)
	lio.guia = Callable()
	lio.dados = _velho.dados
	lio._altura(lio.dados.altura_em_pe)
	lio.camera.exploracao = _velho.perfil
	lio.camera.agachado = _velho.agachado
	lio.visual.visible = true
	(lio.get_node("Equipment") as Node3D).visible = true
	lio.camera.pitch = deg_to_rad(-9.0)


func _cria_lanterna() -> void:
	add_child(_lanterna)
	var m: MeshInstance3D = mapa.moveis.lanterna
	m.reparent(_lanterna, false)
	m.transform = Transform3D()
	m.layers = 1 | Mundo.CAMADA_VIVA
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var v := MeshInstance3D.new()                    # o vidro
	var c := CylinderMesh.new()
	c.top_radius = 0.034
	c.bottom_radius = 0.034
	c.height = 0.118
	c.cap_top = false
	c.cap_bottom = false
	var mv := StandardMaterial3D.new()
	mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mv.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mv.albedo_color = Color(1.0, 0.50, 0.16) * 0.16
	mv.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material = mv
	v.mesh = c
	v.position.y = -0.190
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lanterna.add_child(v)
	for q: Array in [[Vector2(0.062, 0.115), 5.0, 1.0, 2.0], [Vector2(0.085, 0.125), 2.2, 0.0, 9.0]]:
		var f := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = q[0]
		qm.center_offset.y = qm.size.y * 0.5
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/chama.gdshader")
		s.set_shader_parameter("forca", q[1])
		s.set_shader_parameter("vela", q[2])
		s.set_shader_parameter("semente", q[3])
		qm.material = s
		f.mesh = qm
		f.position.y = -0.248
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lanterna.add_child(f)
		_chamas.append(s)
	var b := Efeitos.particulas(Vector3(0, -0.12, 0), 16, 1.3, Vector2(0.011, 0.011), Color(1.0, 0.60, 0.22), Color(1.0, 0.22, 0.04, 0.0), 0.5, 0.03, 4.0, Vector3(0.05, 0.5, 0.0))
	b.local_coords = false
	var mb := (b.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	mb.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # as que passam rente à câmera somem
	mb.distance_fade_min_distance = 0.9
	mb.distance_fade_max_distance = 1.9
	_lanterna.add_child(b)
	_luz.light_color = Color(1.0, 0.56, 0.24)
	_luz.omni_range = 7.0
	_luz.omni_attenuation = 1.25
	_luz.light_size = 0.03
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.light_volumetric_fog_energy = 0.30
	_luz.position.y = -0.18
	_lanterna.add_child(_luz)
	_volta.light_color = Color(1.0, 0.50, 0.22)      # o que o chão devolve: sem ela as costas dele viram um recorte preto
	_volta.omni_range = 3.2
	_volta.omni_attenuation = 1.0
	_volta.light_energy = 0.16
	_volta.light_specular = 0.0
	_volta.light_volumetric_fog_energy = 0.0
	add_child(_volta)


## A Sombra que o persegue: a magra das garras, quatro vezes maior, feita quase só de fumaça roxa.
func _cria_sombra() -> void:
	_sombra = load("res://assets/characters/criaturas/caminhante.glb").instantiate()
	mapa.add_child(_sombra)
	_sombra.scale = Vector3.ONE * 4.1
	_a_sombra = _sombra.find_child("AnimationPlayer")
	for n in ["andar", "correr", "parado"]:
		_a_sombra.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_pele.shader = Leveza.shader("res://shaders/criatura.gdshader")
	_pele.set_shader_parameter("fibra", load("res://assets/efeitos/casca.jpg"))
	_pele.set_shader_parameter("ruido", Caminhante.ruido())
	_pele.set_shader_parameter("pele", Color(0.022, 0.012, 0.036))
	_pele.set_shader_parameter("brasa", ROXO)
	_pele.set_shader_parameter("esvai", 0.95)
	_pele.set_shader_parameter("energia", 1.5)
	for m: MeshInstance3D in _sombra.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _pele
		m.visible = not m.name.begins_with("Placas")
		m.extra_cull_margin = 4.0
		m.layers |= Mundo.CAMADA_VIVA
	var esq: Skeleton3D = _sombra.find_child("Skeleton3D")
	# osso, quantas, raio na medida do osso, tamanho de cada fiapo em metros
	for q: Array in [["UpperChest", 60, 0.24, 2.3], ["Head", 26, 0.12, 1.2], ["LeftLowerArm", 30, 0.14, 1.4], ["RightLowerArm", 30, 0.14, 1.4], ["LeftHand", 26, 0.08, 1.0], ["RightHand", 26, 0.08, 1.0], ["Hips", 50, 0.22, 2.3], ["LeftLowerLeg", 34, 0.14, 1.7], ["RightLowerLeg", 34, 0.14, 1.7]]:
		var b := BoneAttachment3D.new()
		esq.add_child(b)
		b.bone_name = q[0]
		var f := _fumo(q[1], q[2], q[3], 2.6, 0.75)
		b.add_child(f)
		_fios.append(f)
		if q[0] == "Head":
			for x: float in [-1.0, 1.0]:
				var o := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.095, 0.050)
				var mt := StandardMaterial3D.new()
				mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				mt.billboard_keep_scale = true
				mt.disable_fog = true
				mt.albedo_texture = Efeitos.bolinha(true)
				mt.albedo_color = Color(0.86, 0.62, 1.0) * 6.0
				qm.material = mt
				o.mesh = qm
				o.position = Vector3(0.036 * x, 0.075, 0.115)
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b.add_child(o)
				_olhos.append(o)
	for i in 4:                                       # a fumaça que corre pelo chão e passa à frente dele
		var f := _fumo(15, 0.25, 0.80, 1.5, 0.34)
		mapa.add_child(f)
		f.set_meta("chao", i)
		_fios.append(f)
	_luz_sombra.light_color = ROXO
	_luz_sombra.omni_range = 17.0
	_luz_sombra.omni_attenuation = 1.1
	_luz_sombra.light_volumetric_fog_energy = 1.5
	mapa.add_child(_luz_sombra)
	_mostra_sombra(false)


func _fumo(n: int, raio: float, tam: float, vida: float, aceso: float) -> GPUParticles3D:
	var g := Caminhante.fumaca(n if not MateriaisCenario.leve else ceili(n * 0.4), raio)
	g.lifetime = vida
	g.visibility_aabb = AABB(Vector3(-9, -5, -9), Vector3(18, 14, 18))
	var q := (g.draw_pass_1 as QuadMesh).duplicate() as QuadMesh
	q.size = Vector2.ONE * tam
	var s := (q.material as ShaderMaterial).duplicate() as ShaderMaterial
	s.set_shader_parameter("brilho", Color(0.60, 0.17, 0.95))
	s.set_shader_parameter("aceso", aceso)
	s.set_shader_parameter("denso", 1.0)
	q.material = s
	g.draw_pass_1 = q
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(1, 1.25))
	var ct := CurveTexture.new()
	ct.curve = c
	(g.process_material as ParticleProcessMaterial).scale_curve = ct
	return g


func _mostra_sombra(sim: bool) -> void:
	_sombra.visible = sim
	_luz_sombra.visible = sim
	for f in _fios:
		f.emitting = sim


# ------------------------------------------------------------------ a história

func _diz(qual: String, s := 0.0) -> void:
	cap.tela.legenda(falas[qual], s)


## A voz dela vem de onde o caminho vai; a chama da lanterna se inclina para lá.
func _ela_chama(som: String, adiante: float, volume: float, texto := "") -> void:
	Sons.tocar(som, caminho.sample_baked(minf(_s() + adiante, _fim)) + Vector3.UP * 1.4, volume)
	create_tween().tween_property(self, "_chama_dela", 1.0, 0.35)
	create_tween().tween_property(self, "_chama_dela", 0.25, 2.6).set_delay(1.4)
	if texto:
		_diz(texto, 2.4)


func _joga() -> void:
	var tela := cap.tela
	tela.escurecer(1.0, 0.0)
	cap.cena.comeca()
	await _monta()
	Sons.ate(_sons.respira, -22.0, 2.0)
	Sons.ate(_sons.vento, -30.0, 3.0)
	await cap.cena.espera(1.0)
	_ela_chama("mae_longe", 26.0, 2.0, "longe")
	await cap.cena.espera(2.6)
	cap.cena.termina()
	lio.camera.pitch = deg_to_rad(-3.0)
	_parado = false
	tela.escurecer(0.0, 2.2)
	await cap.espera(1.2)
	_diz("mae", 2.4)
	# o breu: a voz primeiro, depois os gritos, depois o clarão
	await _ate_s(11.0)
	_ela_chama("mae_longe", 22.0, 5.0, "onde")
	Sons.ate(_sons.gritaria, -26.0, 5.0)
	await _ate_s(19.0)
	Sons.ate(_sons.incendio, -24.0, 5.0)
	_diz("socorro", 2.4)
	await _ate_s(27.0)
	_ela_chama("mae_longe", 20.0, 6.0, "longe")
	Sons.ate(_sons.gritaria, -17.0, 4.0)
	Sons.ate(_sons.incendio, -15.0, 6.0)
	await _ate_s(37.0)
	_ritmo(PRESSA)
	await _ate_s(41.0)
	_diz("criancas", 2.4)
	# os gritos somem primeiro. Depois os fogos, de trás para a frente.
	await _ate_s(MURCHA.x)
	Sons.ate(_sons.gritaria, -60.0, 6.0)
	Sons.ate(_sons.incendio, -27.0, 8.0)
	Sons.ate(_sons.vento, -16.0, 7.0)
	create_tween().tween_property(self, "_chama_dela", -0.9, 6.0)      # a chama passa a fugir do que vem atrás
	await _ate_s(lerpf(MURCHA.x, MURCHA.y, 0.55))
	Sons.ate(_sons.coracao, -16.0, 3.0)
	_diz("quieto", 2.2)
	await _ate_s(MURCHA.y)
	await _surge()
	await _ate_s(76.0)
	await _olha_para_tras()
	await _ate_s(_fim - 30.0)
	_ela_chama("mae_grita", 28.0, 8.0, "vem")
	await _ate_s(_fim - 12.0)
	_ela_chama("mae_grita", 11.0, 9.0, "grita")
	await _ate_s(_fim - 1.6)
	await _esconde()
	await _no_tronco()
	for n: String in _sons:
		_sons[n].stop()
	_devolve_o_lio()
	set_physics_process(false)
	set_process(false)


## Espera o menino chegar ao ponto `s`.
func _ate_s(s: float) -> void:
	while _s() < s:
		await get_tree().physics_frame


func _s() -> float:
	return _s_de(lio.global_position)


func _s_de(p: Vector3) -> float:
	return caminho.get_closest_offset(p)


func _rumo_em(s: float) -> Vector3:
	var d := caminho.sample_baked(minf(s + 0.6, _fim)) - caminho.sample_baked(maxf(s - 0.6, 0.0))
	d.y = 0.0
	return d.normalized()


## Morre o último fogo atrás dele. Dois olhos se abrem no escuro, muito acima dos telhados, e a mão cai na rua.
func _surge() -> void:
	cap.cena.comeca()
	_parado = true
	var eu := lio.global_position
	var f := _rumo_em(_s())
	var lado := f.cross(Vector3.UP)
	_s_sombra = _s() - LONGE
	_poe_sombra(1.0)
	_a_sombra.play("esmaga")
	_a_sombra.seek(0.0, true)
	_a_sombra.speed_scale = 0.0
	_pele.set_shader_parameter("energia", 0.0)
	_sombra.visible = true
	for o in _olhos:
		o.scale = Vector3(1, 0.02, 1)
	Sons.ate(_sons.coracao, -9.0, 1.0)
	cap.cena.plano(eu + f * 1.9 + lado * 0.80 + Vector3.UP * 0.52, eu - f * 1.0 + Vector3.UP * 1.25, eu + f * 2.5 + lado * 0.95 + Vector3.UP * 0.42, eu - f * 4.0 + Vector3.UP * 2.7, 6.4, 52.0, 60.0)
	await cap.cena.espera(0.6)
	_vira = _para(eu, _sombra.global_position)
	create_tween().tween_property(self, "_s_apaga", _s() + 1.0, 1.0)
	await cap.cena.espera(1.3)
	for o in _olhos:
		create_tween().tween_property(o, "scale:y", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sons.tocar("rosnado", _sombra.global_position, 6.0, 0.42)
	await cap.cena.espera(1.3)
	_mostra_sombra(true)
	_luz_sombra.light_energy = 0.0
	_luz_sombra.global_position = _sombra.global_position + f * 1.2 + lado * 3.2 + Vector3.UP * 4.2     # de lado, para o braço erguido se ler
	create_tween().tween_method(func(k: float) -> void:
		_pele.set_shader_parameter("energia", 2.6 * k)
		_luz_sombra.light_energy = 20.0 * k, 0.0, 1.0, 1.1)
	_a_sombra.speed_scale = 0.62
	Sons.tocar("estranho", _sombra.global_position, 6.0, 0.6)
	await cap.cena.espera(BATE / 0.62)
	Sons.tocar("chao_bate", eu, 12.0, 0.5)
	Sons.tocar("criatura_grito", _sombra.global_position, 12.0, 0.55)
	lio.camera.tremer(0.09)
	_luz_sombra.global_position = eu - f * 2.6 + lado * 1.4 + Vector3.UP * 1.6                         # a pancada acende a rua de roxo
	_luz_sombra.light_energy = 34.0
	create_tween().tween_property(_luz_sombra, "light_energy", 9.0, 0.9)
	var mao: Vector3 = _sombra.global_position + f * 3.4
	Efeitos.uma_vez(mapa, _poeira(mao), 3.4)
	EfeitosGolpe.faiscas(mapa, mao + Vector3.UP * 0.2, Vector3.UP, ROXO, 40, 7.0, 0.02, 60.0)
	await cap.cena.espera(0.9)
	_mostra_sombra(true)
	_pele.set_shader_parameter("energia", 2.6)
	for o in _olhos:
		o.scale = Vector3.ONE
	_vira = INF
	_chama_dela = 0.0
	cap.cena.termina()
	_ritmo(CORRE)
	_parado = false
	perseguindo = true
	lio.camera.yaw = atan2(-f.x, -f.z)
	lio.camera.encaixar()
	_ela_chama("mae_grita", 30.0, 7.0, "corre")
	Sons.ate(_sons.respira, -12.0, 1.0)
	Sons.ate(_sons.incendio, -13.0, 4.0)


func _poeira(onde: Vector3) -> GPUParticles3D:
	var terra := _fumo(26, 1.5, 1.6, 1.9, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	gr.colors = PackedColorArray([Color(0.050, 0.020, 0.030, 0.0), Color(0.050, 0.020, 0.030, 0.55), Color(0.030, 0.010, 0.020, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	var pm := terra.process_material as ParticleProcessMaterial
	pm.color_ramp = gt
	pm.initial_velocity_max = 2.6
	terra.position = onde
	return terra


## No meio da rua, dois segundos vistos de frente: ele correndo, e o tamanho do que vem atrás. As pernas não param.
func _olha_para_tras() -> void:
	_olhando = true
	cap.cena.comeca()
	_ritmo(CORRE * 2.0)                              # nas cenas ele anda com metade do analógico
	var s := _s()
	for i in 18:
		lio.caminho.append(caminho.sample_baked(minf(s + 1.0 + i, _fim - 24.0)))
	Sons.tocar("criatura_grito", _sombra.global_position, 12.0, 0.6)
	var c := Camera3D.new()
	c.fov = 62.0
	c.near = 0.05
	add_child(c)
	c.make_current()
	var t := 0.0
	while t < 2.1 and not cap.cena.pulou:            # a câmera foge junto, sempre à frente dele
		var q := _s() + 4.7
		var p := _chao(caminho.sample_baked(q)) + _rumo_em(q).cross(Vector3.UP) * 0.75 + Vector3.UP * 0.62
		c.global_position = p if t == 0.0 else c.global_position.lerp(p, 1.0 - exp(-10.0 * get_process_delta_time()))
		c.look_at(lio.get_global_transform_interpolated().origin + Vector3.UP * 1.45 + Vector3(randf(), randf(), randf()) * 0.02)
		await get_tree().process_frame
		t += get_process_delta_time()
	cap.cena.termina()
	c.queue_free()
	_ritmo(CORRE)
	var f := _rumo_em(_s())
	lio.camera.yaw = atan2(-f.x, -f.z)
	lio.camera.encaixar()
	_olhando = false


## Alcançado: a escuridão fecha, e ele volta alguns passos. No sonho ninguém morre.
func _pega() -> void:
	perseguindo = false
	_parado = true
	vezes_pego += 1
	Sons.tocar("criatura_grito", _sombra.global_position, 8.0, 0.7)
	cap.tela.escurecer(1.0, 0.35)
	await cap.espera(0.75)
	var s := maxf(_s() - 7.0, MURCHA.y)
	_s_sombra = s - 13.0
	_poe_sombra(1.0)
	lio.teleportar(_chao(caminho.sample_baked(s)) + Vector3.UP * 0.05, _para(caminho.sample_baked(s), caminho.sample_baked(s + 1.5)))
	_diz("corre", 2.0)
	cap.tela.escurecer(0.0, 0.5)
	_parado = false
	perseguindo = true


## Ela se ajoelha, segura o menino e o põe de costas no oco. A rua vai se apagando na direção dos dois.
func _esconde() -> void:
	escondido = true
	perseguindo = false
	_parado = true
	cap.cena.comeca()
	cap.cena.pulou = false
	lio.set_physics_process(false)
	var pe: Vector3 = mapa.lugares.carvalho
	var olha := Vector3(0, 0, 1)                     # para onde o oco se abre: o caminho por onde ele veio
	var chao := _chao(pe + olha * 1.62 + Vector3.UP)
	var de := lio.global_position
	var fica := _chao(pe + olha * 0.95 + Vector3.UP)
	_mae.global_position = chao
	_mae.rotation.y = _para(chao, pe)
	_a_mae.play("despedida", 0.15)
	_a_mae.seek(0.0, true)
	_menino.global_position = fica
	_menino.rotation.y = 0.0
	_toca(_a_menino, "parado_luz", 1.6)
	_s_sombra = minf(_s_sombra, _fim - 15.0)
	_toca(_a_sombra, "andar", 0.55)
	var lado := Vector3(1, 0, 0)
	cap.cena.plano(pe + olha * 2.0 + lado * 2.9 + Vector3.UP * 1.05, pe + olha * 1.5 + Vector3.UP * 0.80, pe + olha * 1.4 + lado * 2.5 + Vector3.UP * 0.95, pe + olha * 1.1 + Vector3.UP * 0.75, 3.6, 46.0, 42.0)
	_sons.respira.volume_db = -9.0
	_diz("aqui", 2.2)
	Sons.tocar("mae_buraco", chao + Vector3.UP, 2.0)
	var t := 0.0
	while t < 3.4 and not cap.cena.pulou:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_vem_vindo(dt, 1.5)
		if t > 1.7 and not _feito.has("entra"):
			_feito.entra = true
			_toca(_a_menino, "encolhe", 1.4)
			Sons.tocar("mexe", fica, 0.0, 0.8)
		_menino.global_position = fica.lerp(pe + olha * 0.42 + Vector3.UP * (fica.y - pe.y + 0.10), smoothstep(1.7, 2.7, t))
	# dos olhos dele: ela no vão, e o escuro engolindo a rua atrás dela
	_menino.visible = false
	_volta.visible = false
	_forca = 0.8                                     # baixa, no colo dele: acende as mãos dela, não o rosto
	var c := Camera3D.new()
	c.near = 0.03
	add_child(c)
	c.make_current()
	_diz("quietinho", 2.6)
	Sons.ate(_sons.incendio, -40.0, 3.0)
	t = 0.0
	while t < 4.6 and not cap.cena.pulou:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_vem_vindo(dt, 2.3)
		var cai := smoothstep(4.0, 4.6, t)
		var olho := pe + olha * 0.36 + Vector3.UP * (0.80 - 1.1 * cai * cai)
		c.global_position = olho + Vector3(sin(t * 1.7), cos(t * 2.3), 0) * 0.008
		c.look_at(chao + Vector3(0.10 * smoothstep(1.0, 3.0, t), 1.10 + 0.5 * cai, 0))
		c.rotate_object_local(Vector3.FORWARD, 0.25 * cai)
		c.fov = 62.0
		_lanterna.global_position = pe + olha * 0.80 + Vector3(-0.30, 0.46 - 0.9 * cai * cai, 0)
		if t > 3.7 and not _feito.has("cede"):       # o fundo do oco cede
			_feito.cede = true
			Sons.tocar("rangido", Vector3.INF, 0.0, 0.6)
			Sons.tocar("chao_bate", Vector3.INF, -6.0, 0.8)
	cap.tela.escurecer(1.0, 0.0)
	c.queue_free()


## A Sombra anda até eles, e os fogos morrem à frente dela.
func _vem_vindo(dt: float, v: float) -> void:
	_t += dt
	_s_sombra = minf(_s_sombra + v * dt, _fim - 6.5)
	_s_apaga = maxf(_s_apaga, _s_sombra + 4.0)
	_poe_sombra(1.0 - exp(-9.0 * dt))
	_acende(dt, _fim)


## Por dentro do tronco: ele cai de costas, a boca do oco vai ficando pequena, e a mãe se debruça nela.
func _no_tronco() -> void:
	_feito.tronco = true
	_forca = 2.3
	_mostra_sombra(false)
	for f: Array in _fogos:
		f[0].visible = false
	cap.mundo.atmosfera.aplicar(BREU)
	var fundo: Vector3 = mapa.lugares.oco
	var boca: Vector3 = mapa.lugares.boca
	var c := Camera3D.new()
	c.near = 0.03
	add_child(c)
	c.make_current()
	var ceu := MeshInstance3D.new()                  # a fumaça acesa pelo fogo, por cima da boca
	var q := QuadMesh.new()
	q.size = Vector2(9.0, 9.0)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.disable_fog = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.albedo_texture = Caminhante.ruido()
	mt.uv1_scale = Vector3(0.7, 0.7, 1.0)
	mt.albedo_color = Color(0.0, 0.0, 0.0)
	q.material = mt
	ceu.mesh = q
	add_child(ceu)
	ceu.global_position = boca + Vector3.UP * 5.0
	ceu.rotation.x = PI * 0.5
	var l := SpotLight3D.new()
	l.spot_range = 17.0
	l.spot_angle = 30.0
	l.light_energy = 0.0
	l.shadow_enabled = not MateriaisCenario.leve
	l.light_volumetric_fog_energy = 1.2
	add_child(l)
	l.global_position = boca + Vector3(0.25, 3.0, 0.5)
	l.look_at(fundo + Vector3(-0.1, 3.0, 0.1), Vector3.FORWARD)
	_a_mae.play("beira", 0.0)
	_a_mae.advance(0.0)
	_mae.scale = Vector3.ONE * 1.25
	_mae.rotation.y = 0.0
	# a Sombra, debruçada por cima dela: só a cabeça e os ombros cabem na boca
	_a_sombra.play("parado", 0.0)
	_a_sombra.advance(0.0)
	_sombra.global_transform = Transform3D(Basis(Vector3.RIGHT, 1.05).scaled(Vector3.ONE * 4.1), Vector3.ZERO)
	var esq: Skeleton3D = _sombra.find_child("Skeleton3D")
	var cabeca := (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Head"))).origin
	Sons.ate(_sons.coracao, -8.0, 1.0)
	Sons.tocar("vento", Vector3.INF, -8.0, 1.5)
	_lanterna.visible = true
	cap.tela.escurecer(0.0, 0.10)
	var falta := [[2.6, "mae_buraco", 2.0, "poco_1"], [4.6, "mae_buraco", 7.0, "poco_2"], [6.9, "mae_grita", 9.0, "poco_3"]]
	var t := 0.0
	while t < 9.6 and not cap.cena.pulou:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var cai := clampf(t / 2.3, 0.0, 1.0)
		var desce := lerpf(1.1, 7.4, 1.0 - pow(1.0 - cai, 1.8)) + 0.10 * maxf(t - 2.3, 0.0)
		var roxo := smoothstep(6.0, 7.6, t)          # o laranja do fogo vira o roxo dela
		var luz := smoothstep(0.0, 0.5, t) * (1.0 + 0.10 * sin(t * 8.3) * sin(t * 3.7)) * (1.0 - 0.65 * smoothstep(8.0, 9.4, t))
		mt.albedo_color = Color(1.25, 0.36, 0.09).lerp(Color(0.30, 0.07, 0.62), roxo) * luz
		mt.uv1_offset = Vector3(t * 0.03, t * 0.05, 0)
		l.light_color = Color(1.0, 0.44, 0.16).lerp(ROXO, roxo)
		l.light_energy = lerpf(6.0, 4.0, roxo) * luz
		_mae.global_position = boca + Vector3(0.0, 0.05, lerpf(-1.9, -0.62, smoothstep(0.1, 0.9, t)))
		if t > 5.9:
			if not _sombra.visible:
				_mostra_sombra(true)
				_luz_sombra.visible = false
				_pele.set_shader_parameter("energia", 2.2)
				Sons.tocar("rosnado", Vector3.INF, -2.0, 0.42)
			_sombra.global_position = boca + Vector3(0.10, 3.3, lerpf(-3.4, -0.75, smoothstep(5.9, 8.2, t))) - cabeca
		c.global_position = boca - Vector3.UP * desce + Vector3(0.10, 0.0, 0.12) + Vector3(sin(t * 0.9), 0, cos(t * 0.7)) * 0.02
		c.look_at(boca + Vector3(0.0, 0.0, -0.05), Vector3.BACK)         # de pé na imagem, como quem se debruça
		c.rotate_object_local(Vector3.FORWARD, 0.55 * (1.0 - cai) * sin(t * 3.0) + 0.06 * sin(t * 0.5))
		c.fov = lerpf(74.0, 40.0, smoothstep(0.0, 3.0, t)) - 3.0 * smoothstep(5.5, 9.0, t)
		_lanterna.global_position = c.global_position + Vector3(0.42, 0.9 - 2.6 * smoothstep(0.5, 2.2, t), 0.30)     # a lanterna passa por ele e some embaixo
		_lanterna.rotate_object_local(Vector3(0.7, 0.2, 0.6).normalized(), 3.2 * dt)
		if falta and t > falta[0][0]:
			var f: Array = falta.pop_front()
			Sons.tocar(f[1], Vector3.INF, f[2] - 6.0)
			_diz(f[3], 1.9)
		if t > 8.7 and not _feito.has("bote"):
			_feito.bote = true
			Sons.tocar("criatura_grito", Vector3.INF, 0.0, 0.6)
	cap.tela.escurecer(1.0, 0.0)
	c.queue_free()
	_feito.fim = true


# ------------------------------------------------------------------ a cada instante

## A direção que o jogador pede; parado nas cenas, e sem voltar para o escuro quando é perseguido.
func _guia(d: Vector3) -> Vector3:
	return Vector3.ZERO if _parado else d


func _physics_process(dt: float) -> void:
	if not _ossos or escondido:
		return
	_t += dt
	if guiando > 0.0:
		guiando -= dt
		lio.camera.yaw = lerp_angle(lio.camera.yaw, _mira, 1.0 - exp(-2.6 * dt))
	var s := _s()
	var quer := smoothstep(20.0, 47.0, s) * 0.9 + 0.1 * smoothstep(_fim - 40.0, _fim - 12.0, s) - (0.0 if perseguindo else 0.45 * smoothstep(MURCHA.x, MURCHA.y, s))
	if absf(quer - _clima) > 0.004:
		_clima = move_toward(_clima, quer, dt * 0.35)
		_aplica(_clima)
	if s > MURCHA.x and not perseguindo:             # o escuro vem devagar atrás dele, e cada vez mais perto
		_s_apaga = maxf(_s_apaga, s - remap(minf(s, MURCHA.y), MURCHA.x, MURCHA.y, 17.0, 4.0))
	_acende(dt, s)
	_persegue(dt, s)
	_corre_gente(dt, s)


func _process(dt: float) -> void:
	if not _ossos or _feito.has("fim"):
		return
	if not escondido:
		_anda_menino(dt)
	if not _feito.has("tronco") and _menino.visible:
		_leva_lanterna(dt)
	var tm := Time.get_ticks_msec() * 0.001
	_luz.light_energy = _forca * (1.0 + 0.09 * sin(tm * 9.1) + 0.07 * sin(tm * 23.7 + 1.3))
	var p := (_rumo_em(_s()) if not escondido else Vector3.ZERO) * (0.10 + 0.75 * _chama_dela)
	for m in _chamas:
		m.set_shader_parameter("pende", p)


func _aplica(k: float) -> void:
	var h := {}
	for c: String in BREU:
		h[c] = lerp(BREU[c], FOGO[c], k)
	cap.mundo.atmosfera.aplicar(h)


func _anda_menino(dt: float) -> void:
	var v := lio.velocidade_plana()
	_menino.global_position = lio.get_global_transform_interpolated().origin
	_menino.rotation.y = lerp_angle(_menino.rotation.y, _vira if _vira != INF else lio.rumo, 1.0 - exp(-(6.0 if _vira != INF else 22.0) * dt))
	if v < 0.25:
		_toca(_a_menino, "parado_luz", 1.6 if perseguindo else 1.0)
	elif v < 2.1:
		_toca(_a_menino, "andar_luz", v / 1.16)
	else:
		_toca(_a_menino, "correr_luz", v / 2.78)


func _toca(a: AnimationPlayer, nome: String, ritmo: float) -> void:
	if a.assigned_animation != nome:
		a.play(nome)
	a.speed_scale = ritmo


## A lanterna pende da mão e balança com o corpo.
func _leva_lanterna(dt: float) -> void:
	var m := _ossos.global_transform * _ossos.get_bone_global_pose(_mao)
	var p := m * Vector3(0.0, 0.052, 0.0)
	var v := (p - _antes) / maxf(dt, 0.001)
	_antes = p
	var b := Basis(Vector3.UP, _menino.rotation.y)
	var vl := b.inverse() * v
	var alvo := Vector2(clampf(vl.z * 0.10, -0.55, 0.55), clampf(-vl.x * 0.10, -0.4, 0.4))
	_v_balanco += ((alvo - _balanco) * 60.0 - _v_balanco * 5.5) * minf(dt, 0.03)
	_balanco += _v_balanco * minf(dt, 0.03)
	_volta.global_position = _menino.global_position + b * Vector3(-0.5, 0.35, -1.1)
	_lanterna.global_transform = Transform3D(b * Basis(Vector3.RIGHT, _balanco.x) * Basis(Vector3.BACK, _balanco.y), p)


## As casas surgem do escuro já em chamas quando ele chega perto; por onde a Sombra passa, o fogo morre.
func _acende(dt: float, s: float) -> void:
	for f: Array in _fogos:
		if not f[4] and f[1] < _s_apaga - 0.5:
			f[4] = true
			if f[3] > 0.3 and f[0]._tam > 0.7:
				Sons.tocar("fogo_frio", f[0].global_position, 2.0, 0.6)
		var quer := 0.0 if f[4] or s < f[2] else 1.0
		if f[3] == quer:
			continue
		f[3] = move_toward(f[3], quer, dt * (1.4 if f[4] else 0.55))
		var n: Node3D = f[0]
		n.visible = f[3] > 0.01
		n.forca = f[3]
		n.scale = Vector3.ONE * lerpf(0.35, 1.0, f[3])
		for m: Array in f[5]:
			if m[0] is ShaderMaterial:
				m[0].set_shader_parameter("forca", m[1] * f[3])
			else:
				m[0].albedo_color = m[1] * f[3]


func _poe_sombra(liga: float) -> void:
	var p := caminho.sample_baked(maxf(_s_sombra, 0.0))
	_sombra.global_position = _sombra.global_position.lerp(p, liga)
	var d := _rumo_em(maxf(_s_sombra, 0.6))
	_sombra.rotation.y = lerp_angle(_sombra.rotation.y, atan2(d.x, d.z), liga)
	_luz_sombra.global_position = _sombra.global_position + Vector3(0, 5.2, 0) - d * 3.4      # atrás dela: o corpo é o escuro no meio do roxo
	_luz_sombra.light_energy = 7.0 * (1.0 + 0.2 * sin(_t * 6.1) * sin(_t * 3.3))


## Ela acompanha o ritmo dele: sempre atrás, nunca longe. Quem para é alcançado.
func _persegue(dt: float, s: float) -> void:
	if not perseguindo:
		return
	var longe := s - _s_sombra
	var v := remap(clampf(longe, 5.0, 13.0), 5.0, 13.0, 2.5, 4.4) if not _olhando else CORRE * clampf(longe / 6.2, 0.7, 1.5)
	_s_sombra += v * dt
	_s_apaga = maxf(_s_apaga, _s_sombra)
	_poe_sombra(1.0 - exp(-9.0 * dt))
	_toca(_a_sombra, "correr", v * 0.17)
	for f in _fios:
		if f.has_meta("chao"):
			var i: int = f.get_meta("chao")
			var a := fposmod(_t * (0.42 + 0.05 * i) + i * 0.25, 1.0)
			var q := clampf(_s_sombra + 1.0 + a * (longe + 3.5), 0.0, _fim)
			var e := _rumo_em(q).cross(Vector3.UP)
			f.global_position = caminho.sample_baked(q) + e * (sin(_t * 2.3 + i * 1.9) * 0.35 + [-2.3, -1.25, 1.25, 2.3][i]) + Vector3.UP * 0.05     # pelos lados: nunca cobre o menino
	_passo += v * dt
	if _passo > 3.4:                                 # cada passada sacode o chão
		_passo = 0.0
		lio.camera.tremer(clampf(0.16 / maxf(longe, 1.0), 0.0, 0.03))
		Sons.tocar("sombra_passo", _sombra.global_position, 8.0, 0.45)
		if randf() < 0.16:
			Sons.tocar("rosnado", _sombra.global_position, 8.0, randf_range(0.5, 0.65))
	if longe < 2.3 and not _olhando and s < _fim - 3.0:
		_pega()


## Vultos que atravessam a rua correndo, sem ver o menino.
func _corre_gente(dt: float, s: float) -> void:
	for i in GENTE.size():
		if s > GENTE[i][0] and not _feito.has(i):
			_feito[i] = true
			var f: Node3D = load(PASTA + ("mae.glb" if i % 2 else "mae_breu.glb")).instantiate()
			add_child(f)
			var preto := StandardMaterial3D.new()
			preto.albedo_color = Color(0.030, 0.022, 0.020)
			preto.roughness = 1.0
			for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
				if m.name.contains("Pelo"):
					m.visible = false
				m.material_override = preto
				m.layers |= Mundo.CAMADA_VIVA
			var a: AnimationPlayer = f.find_child("AnimationPlayer")
			a.get_animation("correr").loop_mode = Animation.LOOP_LINEAR
			a.play("correr", -1, 1.15)
			a.advance(i * 0.13)
			var de := _p(GENTE[i][1])
			f.global_position = de
			_gente.append([f, de, _p(GENTE[i][2]), 0.0])
	for g: Array in _gente.duplicate():
		var d: Vector3 = g[2] - g[1]
		g[3] += 3.9 * dt
		if g[3] > d.length():
			g[0].queue_free()
			_gente.erase(g)
			continue
		var p := _chao((g[1] as Vector3) + d.normalized() * g[3])
		g[0].global_position = p
		g[0].rotation.y = atan2(d.x, d.z)


## Para onde alguém jogando empurraria o analógico agora (testes e gravação).
func para_ir() -> Vector3:
	if _parado or not _ossos:
		return Vector3.ZERO
	var d := caminho.sample_baked(minf(_s() + 2.0, _fim)) - lio.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.15 else _rumo_em(_fim)

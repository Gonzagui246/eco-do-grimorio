## O sonho que abre o Capítulo 1: a mãe corre com o Lio criança, esconde-o no oco do carvalho e volta para o fogo.
## A corrida da aldeia até aqui se joga (sonho_jogavel.gd). No jogo esta cena entra ao vivo, da chegada ao carvalho em diante:
## no oco, o mouse olha em volta. Ela também pode ser filmada quadro a quadro (--sonho). Legendas em textos/capitulo1.json.
class_name Sonho
extends Node

const PASTA := "res://assets/characters/sonho/"
const PASSO := 2.7                                 ## metros por segundo das corridas
const FOGO := Color(1.0, 0.54, 0.26)
const HORA := {
	"topo": Color(0.020, 0.030, 0.052), "horizonte": Color(0.21, 0.115, 0.075), "nevoa": Color(0.185, 0.105, 0.072), "fim": 32.0,
	"astro": Color(0.42, 0.62, 1.0), "energia": 0.45, "ceu": Vector3(0.46, 0.62, 0.90), "longe": Vector3(0.026, 0.030, 0.040),
	"vivo": Color(0.42, 0.48, 0.62), "vivo_e": 0.05, "saturacao": 0.86, "bancos": Color(0.25, 0.14, 0.09),
	"leve": 1.6, "satur_fora": 0.90, "vivo_fora": 0.05, "contraste": 1.06, "vinheta": 0.70}
## instante em que cada plano começa, e o fim
const CORRE := 0.0
const CHEGA := 5.6
const OCO := 8.6
const VAI := 30.2
const FIM := 39.0

var mundo: Mundo
var cam := Camera3D.new()
var _mae: Node3D
var _menino: Node3D
var _t := 0.0
var _fim := FIM
var _fogos: Array[Light3D] = []
var _arvore: Vector3
var _olha: Vector3                                ## para onde o oco se abre
var _vulto: MeshInstance3D
var _sons := {}
var _feito := {}
var ao_vivo := false                              ## no jogo, e não filmando
var acabou := false
var _olhada := Vector2.ZERO                       ## para onde o jogador vira os olhos, dentro do oco
var _apagadas: Array[Light3D] = []
var _palpebras: ColorRect


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mundo.lio.visible = false
	mundo.lio.controlavel = false
	mundo.lio.teleportar(Vector3(0, 0.02, 1.5), 0.0)
	mundo.casa.forca_fogo = 0.25
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(false)
	mundo.atmosfera.aplicar(HORA)
	_arvore = mundo.arredores.lugares.carvalho
	_olha = Vector3(-0.96, 0, 0.28).normalized()
	_mae = _figura("mae")
	_menino = _figura("menino")
	for l: Light3D in mundo.find_children("*", "OmniLight3D", true, false):
		if l.shadow_enabled:
			_apagadas.append(l)
		l.shadow_enabled = false        # sombras de luz em volta custam seis desenhos da mata inteira
	_incendio()
	_vulto = _sombra()
	cam.near = 0.02
	cam.far = 120.0
	add_child(cam)
	cam.make_current()
	for n: String in ["incendio", "passos", "coracao", "respira"]:
		_sons[n] = Sons.fundo(n, -80.0)
	_quadro()


func _figura(nome: String) -> Node3D:
	var f: Node3D = load(PASTA + nome + ".glb").instantiate()
	add_child(f)
	(f.find_child("AnimationPlayer") as AnimationPlayer).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	vestir(f, nome == "mae")
	return f


## Materiais da mãe e do menino.
static func vestir(f: Node3D, mae: bool) -> void:
	for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		m.layers |= Mundo.CAMADA_VIVA
		m.extra_cull_margin = 3.0
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic_specular = 0.2
			if mat.resource_name == "SonhoPelo":
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.45
			elif mat.resource_name == "Rosto":         # o rosto dela se perde na sombra: ele não consegue lembrar
				mat.metallic_specular = 0.08
			elif mat.resource_name == "SonhoOlho":
				if mae:
					mat.albedo_color = Color(0.10, 0.10, 0.11)
			elif mat.resource_name == "Pele":
				if mae:
					mat.albedo_color = Color(0.60, 0.60, 0.62)
				mat.subsurf_scatter_enabled = true
				mat.subsurf_scatter_strength = 0.08
				mat.subsurf_scatter_skin_mode = true
			else:
				mat.rim_enabled = true
				mat.rim = 0.35
				mat.rim_tint = 0.6


## Clarões entre as árvores, brasas no ar e luzes baixas que recortam as figuras.
func _incendio() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for f: Array in [[Vector3(5.0, 1.0, -27.0), 13.0, 1.5], [Vector3(9.5, 1.2, -25.0), 9.0, 1.2], [Vector3(-1.0, 1.0, -29.0), 9.0, 0.9],
			[Vector3(-15.0, 1.2, -9.0), 13.0, 1.3], [Vector3(-13.0, 1.0, -1.0), 10.0, 1.0], [Vector3(-19.0, 1.4, -16.0), 12.0, 0.9]]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(f[1] * 1.5, f[1])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.disable_fog = true
		mat.albedo_texture = Efeitos.bolinha(true)
		mat.albedo_color = Color(1.5 * f[2], 0.52 * f[2], 0.15 * f[2])
		q.material = mat
		m.mesh = q
		m.position = f[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var l := OmniLight3D.new()
		l.position = f[0] + Vector3(0, 2.0, 0)
		l.light_color = FOGO
		l.omni_range = 24.0
		l.omni_attenuation = 0.9
		l.light_energy = 5.0 * f[2]
		l.set_meta("e", 5.0 * f[2])
		l.light_cull_mask = 0xFFFFF & ~Mundo.CAMADA_VIVA if _fogos.size() != 0 else 0xFFFFF        # só o fogo da ruína recorta as figuras
		l.set_meta("s", r.randf() * 20.0)
		add_child(l)
		_fogos.append(l)
	for p: Vector3 in [Vector3(4.6, 1.5, -13.0), Vector3(3.0, 1.5, -7.0)]:
		var brasas := Efeitos.particulas(p, 150, 5.0, Vector2(0.018, 0.018), Color(1.0, 0.50, 0.16), Color(1.0, 0.16, 0.02, 0.0), 0.5, 5.0, 3.2, Vector3(0.35, 0.22, 0.2))
		var mat: StandardMaterial3D = brasas.draw_pass_1.material
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.8
		mat.distance_fade_max_distance = 2.6
		add_child(brasas)
	# contraluz quente e recorte frio na clareira do carvalho
	for l: Array in [[_arvore + _olha * 5.5 + Vector3(-0.8, 2.6, -2.2), FOGO, 4.5, 9.0], [_arvore + _olha * 3.0 + Vector3(1.6, 2.4, 2.4), Color(0.66, 0.72, 0.95), 0.07, 6.0]]:
		var o := SpotLight3D.new()
		o.position = l[0]
		o.basis = Basis.looking_at(_arvore + _olha * 1.3 + Vector3(0, 0.8, 0) - l[0])
		o.light_color = l[1]
		o.light_energy = l[2]
		o.spot_range = l[3]
		o.spot_angle = 48.0
		o.spot_attenuation = 0.9
		o.light_cull_mask = Mundo.CAMADA_VIVA
		o.shadow_enabled = not MateriaisCenario.leve
		o.light_size = 0.10
		o.set_meta("e", l[2])
		o.set_meta("s", 4.0)
		add_child(o)
		if l[1] == FOGO:
			_fogos.append(o)


## O que passa na frente do esconderijo: nunca se vê direito.
func _sombra() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.2, 2.1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	mat.albedo_texture = load(PASTA + "vulto.png")
	mat.albedo_color = Color(0.004, 0.003, 0.004)
	mat.render_priority = 5
	q.material = mat
	m.mesh = q
	m.visible = false
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _pose(f: Node3D, acao: String, s: float) -> void:
	var a: AnimationPlayer = f.find_child("AnimationPlayer")
	var d := a.get_animation(acao).length
	if a.assigned_animation != acao:
		a.play(acao)
	a.seek(s if acao == "despedida" else fmod(s, d), true)


func _chao(p: Vector3) -> Vector3:
	var h := mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 2.0, 1))
	return h.position if h else Vector3(p.x, 0, p.z)


## Põe a mãe e o menino correndo de mãos dadas no ponto `p`, na direção `d`.
func _dupla(p: Vector3, d: Vector3, s: float) -> void:
	var g := atan2(d.x, d.z)
	_mae.position = _chao(p)
	_mae.rotation.y = g
	_menino.position = _chao(p + Basis(Vector3.UP, g) * Vector3(0.52, 0, -0.62))
	_menino.rotation.y = g
	_pose(_mae, "correr_mao", s)
	_pose(_menino, "correr_mao", s)


func _uma_vez(nome: String, quando: float, faz: Callable) -> void:
	if _t >= quando and not _feito.has(nome):
		_feito[nome] = true
		faz.call()


func _process(dt: float) -> void:
	_t += dt
	_quadro()
	if _t >= _fim:
		if not ao_vivo:
			get_tree().quit()
		acabou = true
		set_process(false)


func instante() -> float:
	return _t


## Devolve o que a cena mexeu no mundo.
func desfaz() -> void:
	for l in _apagadas:
		if is_instance_valid(l):
			l.shadow_enabled = true
	mundo.lio.visible = true
	for n: String in _sons:
		_sons[n].stop()


func _unhandled_input(e: InputEvent) -> void:
	if ao_vivo and e is InputEventMouseMotion:
		_vira_olhos(-e.screen_relative.x * 0.0014, -e.screen_relative.y * 0.0014)


func _vira_olhos(h: float, v: float) -> void:
	_olhada = Vector2(clampf(_olhada.x + h, -0.50, 0.50), clampf(_olhada.y + v, -0.26, 0.24))


## Os olhos dele se fechando: duas pálpebras escuras que se encontram.
func _pisca(k: float) -> void:
	if not _palpebras:
		var c := CanvasLayer.new()
		c.layer = 1
		add_child(c)
		_palpebras = ColorRect.new()
		_palpebras.set_anchors_preset(Control.PRESET_FULL_RECT)
		_palpebras.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = "shader_type canvas_item; uniform float k; void fragment(){ float x=(UV.x-0.5)*2.0; float m=(1.0-k)*(0.62-0.20*x*x); float d=abs(UV.y-0.5-0.05*k); COLOR=vec4(0.0,0.0,0.0,smoothstep(m-0.10*(0.3+k),m+0.02,d)*smoothstep(0.0,0.08,k)); }"
		_palpebras.material = s
		c.add_child(_palpebras)
	(_palpebras.material as ShaderMaterial).set_shader_parameter("k", k)


func trecho(de: float, ate: float) -> void:
	_t = de
	_fim = ate


## Vai direto a um instante (fotos de conferência).
func ir_para(t: float) -> void:
	set_process(false)
	_t = t
	_mae.visible = true
	_menino.visible = true
	_quadro()


func _olhar(p: Vector3, alvo: Vector3, campo: float, tremor: float) -> void:
	cam.position = p
	cam.look_at(alvo)
	cam.fov = campo
	var a := FastNoiseLite.new()
	a.seed = 2
	a.frequency = 1.0
	cam.rotate_object_local(Vector3.RIGHT, a.get_noise_1d(_t * 1.6) * tremor)
	cam.rotate_object_local(Vector3.UP, a.get_noise_1d(_t * 1.3 + 50.0) * tremor)
	cam.rotate_object_local(Vector3.FORWARD, a.get_noise_1d(_t * 0.9 + 90.0) * tremor * 0.7)
	if ao_vivo and _t > OCO:
		var o := Input.get_vector("olhar_esq", "olhar_dir", "olhar_cima", "olhar_baixo") * get_process_delta_time()
		_vira_olhos(-o.x * 1.3, -o.y * 0.9)
		_olhada *= exp(-0.35 * get_process_delta_time())            # os olhos voltam sozinhos para a abertura
		cam.global_rotate(Vector3.UP, _olhada.x)
		cam.rotate_object_local(Vector3.RIGHT, _olhada.y)


func _quadro() -> void:
	for l in _fogos:
		var s: float = l.get_meta("s")
		l.light_energy = l.get_meta("e") * (1.0 + 0.20 * sin(_t * 7.3 + s) * sin(_t * 4.1 + s * 2.0) + 0.10 * sin(_t * 17.0 + s))
	_audio()
	if _t < CHEGA:
		_correndo(_t - CORRE)
	elif _t < OCO:
		_chegando(_t - CHEGA)
	elif _t < VAI:
		_dentro(_t - OCO)
	else:
		_sozinho(_t - VAI)


## Fogem na direção da câmera, com a aldeia em chamas atrás.
func _correndo(s: float) -> void:
	var a := Vector3(0.9, 0, -24.4)
	var b := Vector3(4.6, 0, -11.2)
	var d := (b - a).normalized()
	_dupla(a + d * PASSO * (s + 0.05), d, s)
	var k := s / (CHEGA - CORRE)
	_olhar(Vector3(4.75, 0.55, -8.6).lerp(Vector3(4.95, 0.75, -8.1), k), Vector3(4.1, 1.05, -16.0).lerp(Vector3(4.4, 1.0, -13.0), k), 40.0, 0.022)


## De lado e por trás, chegam ao carvalho.
func _chegando(s: float) -> void:
	var fim := _arvore + _olha * 1.9
	var d := (fim - Vector3(1.6, 0, -11.6)).normalized()
	d.y = 0.0
	_dupla(fim - d * PASSO * (OCO - CHEGA - s) * 0.92, d, s)
	var k := s / (OCO - CHEGA)
	_olhar(Vector3(0.6, 1.0, -7.4).lerp(Vector3(2.2, 1.15, -7.0), k), _mae.position.lerp(_arvore, lerpf(0.12, 0.5, k)) + Vector3(0, 1.15, 0), 44.0, 0.03)


## Dos olhos do Lio: ele entra de costas no oco e a mãe se ajoelha na frente.
func _dentro(s: float) -> void:
	_menino.visible = false
	var chao := _chao(_arvore + _olha * 1.54)
	_mae.position = chao
	_mae.rotation.y = atan2(-_olha.x, -_olha.z)
	_pose(_mae, "despedida", minf(s, 21.6))
	var entra := smoothstep(0.0, 1.7, s)
	var olho := _arvore + _olha * lerpf(1.02, 0.36, entra) + Vector3(0, lerpf(1.02, 0.78, entra), 0)
	var alvo := chao + Vector3(0, 1.10, 0)
	# acompanha a mãe quando ela se levanta
	alvo.y += 0.38 * smoothstep(19.4, 21.4, s)
	_olhar(olho, alvo, 60.0, 0.020)


## Sozinho: ela corre para o fogo, alguma coisa passa, ele se encolhe no escuro.
func _sozinho(s: float) -> void:
	_menino.visible = false
	var d := Vector3(-0.985, 0, -0.17).normalized()
	var p := _arvore + _olha * 2.3 + d * PASSO * 1.18 * s
	_mae.visible = s < 5.0
	_mae.position = _chao(p)
	_mae.rotation.y = atan2(d.x, d.z)
	_pose(_mae, "correr", s)
	var k := smoothstep(3.4, 5.4, s)
	_olhar(_arvore + _olha * lerpf(0.42, 0.28, k) + Vector3(0, lerpf(0.84, 0.66, k), 0), _arvore + _olha * 5.0 + Vector3(0, lerpf(1.05, 0.75, k), 0), 64.0, 0.026 + 0.02 * k)
	# o vulto cruza a abertura, bem perto
	var q := (s - 4.2) / 1.9
	_vulto.visible = q > 0.0 and q < 1.0
	var lado := _olha.cross(Vector3.UP)
	if ao_vivo:
		_pisca(smoothstep(6.3, 8.0, s))
	_vulto.position = _arvore + _olha * 2.3 + lado * lerpf(-4.6, 4.6, q) + Vector3(0, 0.92 + 0.07 * sin(q * 20.0), 0)


func _audio() -> void:
	var v := func(n: String, db: float) -> void: _sons[n].volume_db = db
	var dentro := _t > OCO
	v.call("incendio", lerpf(-40.0, -9.0, minf(1.0, _t / 1.5)) - (7.0 if dentro else 0.0))
	v.call("passos", lerpf(-26.0, -6.0, clampf(_t / 4.5, 0, 1)) if _t < OCO else (-12.0 - (_t - VAI) * 7.0 if _t > VAI else -80.0))
	v.call("coracao", -80.0 if not dentro else lerpf(-24.0, -14.0, clampf((_t - OCO) / 20.0, 0, 1)) + (6.0 if _t > VAI + 3.0 else 0.0))
	v.call("respira", -80.0 if not dentro else -15.0)
	_uma_vez("ninar", OCO + 0.8, func() -> void: Sons.tocar("ninar", Vector3.INF, -13.0))
	_uma_vez("estalo", OCO + 4.3, func() -> void: Sons.tocar("rosnado", Vector3.INF, -16.0, 0.8))
	_uma_vez("perto", OCO + 16.2, func() -> void: Sons.tocar("rosnado", Vector3.INF, -9.0, 0.9))
	_uma_vez("vulto", VAI + 3.9, func() -> void: Sons.tocar("rosnado", Vector3.INF, 0.0, 0.7))
	_uma_vez("estranho", VAI + 4.6, func() -> void: Sons.tocar("estranho", Vector3.INF, -4.0))

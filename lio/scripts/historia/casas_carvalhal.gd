## As três casas do Carvalhal: o fogão frio, a brasa que o acende e a fumaça que mostra a última noite de quem morava ali.
## Em cada uma Brás faz um gesto; os três, na ordem do desenho da menina, são os que a praça espera.
class_name CasasCarvalhal
extends Node

const ROXO := Color(0.52, 0.16, 1.0)
const FUMACA := Color(1.0, 0.52, 0.24)
## `centro` e `giro` são os da casa no mapa; tudo dentro dela é medido a partir do centro, com a porta em +z.
const CASAS := {
	"viuva": {"centro": [21.6, 74.4], "giro": 4.547, "porta": Vector3(-1.26, 0, 2.7), "fogao": Vector3(0.7, 0, -2.25), "gesto": "peito",
		"area": [[13.0, 78.5, 17.6, 76.35, 1.1], [17.6, 76.35, 20.4, 75.4, 0.9], [20.6, 74.6, 22.6, 74.2, 2.1]],
		"ondas": [["vulto", "caminhante"], ["caminhante_casca", "vulto"]], "de": [[12.5, 82.0], [12.0, 75.5]], "meio": [12.5, 78.6], "volta": [7.0, 79.5]},
	"padeiro": {"centro": [-21.6, 88.4], "giro": 1.241, "porta": Vector3(-0.82, 0, 2.7), "fogao": Vector3(0.6, 0, -2.25), "gesto": "circulo",
		"area": [[-11.5, 84.0, -17.8, 86.23, 1.3], [-17.8, 86.23, -20.4, 87.5, 0.9], [-21.2, 87.4, -22.0, 89.4, 2.2]],
		"ondas": [["caminhante_casca", "vulto"], ["caminhante", "vulto", "caminhante_casca"]], "de": [[-12.0, 88.0], [-13.0, 81.0]], "meio": [-12.0, 84.5], "volta": [-6.0, 83.0]},
	"menina": {"centro": [-36.4, 60.8], "giro": 2.678, "porta": Vector3(0.0, 0, 2.4), "fogao": Vector3(1.0, 0, -1.9), "gesto": "palma",
		"area": [],
		"ondas": [["vulto", "vulto"], ["caminhante", "vulto"]], "de": [[-31.0, 72.6], [-25.4, 77.4]], "meio": [-28.2, 74.2], "volta": [-23.6, 76.4]},
}

## Vãos das janelas, no espaço da casa: centro, giro, tamanho. A do padeiro perdeu as paredes: dela só sai o clarão.
const VAOS := {
	"viuva": [[Vector3(2.24, 1.35, 2.9), 0.0, Vector2(0.84, 0.8)], [Vector3(-1.74, 3.9, 3.2), 0.0, Vector2(0.8, 0.9)], [Vector3(1.74, 3.9, 3.2), 0.0, Vector2(0.8, 0.9)],
		[Vector3(3.4, 1.35, 0.0), PI / 2, Vector2(0.9, 0.8)], [Vector3(3.7, 3.9, 1.51), PI / 2, Vector2(0.8, 0.9)], [Vector3(3.7, 3.9, -1.51), PI / 2, Vector2(0.8, 0.9)],
		[Vector3(-3.4, 1.35, 0.0), -PI / 2, Vector2(0.9, 0.8)], [Vector3(-3.7, 3.9, 1.51), -PI / 2, Vector2(0.8, 0.9)], [Vector3(-3.7, 3.9, -1.51), -PI / 2, Vector2(0.8, 0.9)]],
	"padeiro": [],
	"menina": [[Vector3(-1.92, 1.35, 2.5), 0.0, Vector2(0.84, 0.8)], [Vector3(1.92, 1.35, 2.5), 0.0, Vector2(0.84, 0.8)], [Vector3(2.9, 1.35, 0.0), PI / 2, Vector2(0.9, 0.8)], [Vector3(-2.9, 1.35, 0.0), -PI / 2, Vector2(0.9, 0.8)]],
}

var aldeia: Aldeia
var cap: Capitulo1
var em_cena := false
var _casa := {}                         ## nome -> Node3D no centro, porta em +z
var _fogo := {}                         ## nome -> Fogueira na boca do fogão
var _risco := {}                        ## nome -> material do gesto no peito do fogão
var _luta := {}
var _acesas := {}                       ## casas com as janelas já claras
var _janela := {}                       ## casa -> [material dos panos, luz da rua]
var _de_cena: Array[Node] = []

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena


static func feitas(c: Capitulo1) -> int:
	return CASAS.keys().filter(func(n: String) -> bool: return c.feito("casa_" + n)).size()


func onde(nome: String, q: Vector3) -> Vector3:
	return _casa[nome].global_transform * q


func dentro(pos: Vector3) -> bool:
	for n: String in _casa:
		var q: Vector3 = _casa[n].global_transform.affine_inverse() * pos
		if absf(q.x) < 4.2 and absf(q.z) < 3.3:
			return true
	return false


# ------------------------------------------------------------------ móveis simples

func montar(mapa: RegiaoMapa) -> void:
	for n: String in CASAS:
		var d: Dictionary = CASAS[n]
		for a: Array in d.area:
			mapa._area.append(PackedFloat32Array([a[0] + Aldeia.DX, -a[1], a[2] + Aldeia.DX, -a[3], a[4]]))
		var c := Node3D.new()
		c.name = "Casa_" + n
		mapa.add_child(c)
		c.global_position = Aldeia.p(d.centro[0], d.centro[1], cap.no_chao(Aldeia.p(d.centro[0], d.centro[1], 2.6)).y)
		c.rotation.y = d.giro
		_casa[n] = c
		for f in mapa.fogos:                    # nestas três o fogo já morreu: está frio lá dentro
			if Vector2(f.global_position.x - c.global_position.x, f.global_position.z - c.global_position.z).length() < 4.6:
				f.visible = false
				f.process_mode = Node.PROCESS_MODE_DISABLED
				for s in f.find_children("*", "AudioStreamPlayer3D", false, false):
					s.stop()
		_fogao(n, d)
		_janelas_apagadas(n)
	_mesa("viuva", Vector3(-0.2, 0, -0.35), Vector2(1.1, 0.7))
	_caixa("viuva", Vector3(0.75, 0.22, -0.35), Vector3(0.34, 0.44, 0.34), "rough_wood_2k")
	_caixa("viuva", Vector3(-1.15, 0.22, -0.35), Vector3(0.34, 0.44, 0.34), "rough_wood_2k")
	_mesa("padeiro", Vector3(2.35, 0, -0.2), Vector2(0.8, 2.2))
	_mesa("padeiro", Vector3(-1.9, 0, -2.0), Vector2(1.7, 0.6))
	_caixa("padeiro", Vector3(-2.7, 0.35, 0.6), Vector3(0.6, 0.7, 0.6), "weathered_brown_planks_2k")
	_mesa("menina", Vector3(-1.7, 0, -1.5), Vector2(0.9, 0.6))
	_caixa("menina", Vector3(2.2, 0.2, 0.6), Vector3(0.8, 0.4, 1.7), "weathered_brown_planks_2k")
	_caixa("menina", Vector3(2.2, 0.44, 0.6), Vector3(0.76, 0.1, 1.6), "hessian_230_1k", false)
	for n: String in CASAS:
		if cap.feito("casa_" + n):
			_aceso(n, 0.05)


# ------------------------------------------------------------------ as janelas

## Os panos claros atrás das janelas nascem apagados com a aldeia, para nada ser criado no meio da cena.
## As medidas são as de `casa()` em blender/casa/construcoes.py.
func _janelas_apagadas(n: String) -> void:
	var v: Array = VAOS[n]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/janela_acesa.gdshader")
	m.set_shader_parameter("cor", Fogueira.COR)
	m.set_shader_parameter("forca", 0.0)
	for j: Array in v:
		var q := QuadMesh.new()
		q.size = j[2]
		var a := MeshInstance3D.new()
		a.mesh = q
		a.material_override = m
		a.position = j[0]
		a.rotation.y = j[1]
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_casa[n].add_child(a)
	var luz := OmniLight3D.new()                # o que escapa para a rua
	luz.light_color = Fogueira.COR
	luz.omni_range = 7.5
	luz.light_energy = 0.0
	luz.position = Vector3(0.8, 2.4, 4.6)
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 45.0
	luz.visible = false
	_casa[n].add_child(luz)
	_janela[n] = [m, luz]


## Acende as janelas de uma das três casas.
func janelas(n: String, s := 0.0) -> void:
	if _acesas.has(n):
		return
	_acesas[n] = true
	var m: ShaderMaterial = _janela[n][0]
	var luz: OmniLight3D = _janela[n][1]
	luz.visible = true
	var t := create_tween().set_parallel()
	t.tween_property(m, "shader_parameter/forca", 1.0, maxf(s, 0.01)).from(0.0)
	t.tween_property(luz, "light_energy", 1.5, maxf(s, 0.01))


func _material(textura: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var pasta := "res://assets/environments/texturas/%s/" % textura
	m.albedo_texture = load(pasta + "cor.jpg")
	m.normal_enabled = true
	m.normal_texture = load(pasta + "normal.jpg")
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	m.albedo_color = Color(0.62, 0.58, 0.55)
	return m


func _caixa(casa: String, q: Vector3, tam: Vector3, textura: String, corpo := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	b.material = _material(textura)
	m.mesh = b
	m.position = q
	_casa[casa].add_child(m)
	if corpo:
		var c := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = tam
		s.shape = f
		c.add_child(s)
		m.add_child(c)
	return m


func _mesa(casa: String, q: Vector3, tam: Vector2) -> void:
	_caixa(casa, q + Vector3(0, 0.74, 0), Vector3(tam.x, 0.06, tam.y), "weathered_brown_planks_2k")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_caixa(casa, q + Vector3(sx * (tam.x * 0.5 - 0.07), 0.36, sz * (tam.y * 0.5 - 0.07)), Vector3(0.07, 0.72, 0.07), "rough_wood_2k")


## Fogão de lenha: base, boca aberta para a sala, chapa e chaminé. O gesto fica no peito da chaminé, apagado até alguém o repetir ali.
func _fogao(n: String, d: Dictionary) -> void:
	var q: Vector3 = d.fogao
	var pedra := "old_stone_wall_2k"
	_caixa(n, q + Vector3(0, 0.14, 0), Vector3(1.3, 0.28, 0.9), pedra)
	_caixa(n, q + Vector3(-0.5, 0.52, 0), Vector3(0.3, 0.48, 0.9), pedra)
	_caixa(n, q + Vector3(0.5, 0.52, 0), Vector3(0.3, 0.48, 0.9), pedra)
	_caixa(n, q + Vector3(0, 0.52, -0.35), Vector3(0.7, 0.48, 0.2), pedra)
	_caixa(n, q + Vector3(0, 0.80, 0), Vector3(1.4, 0.08, 1.0), pedra)
	_caixa(n, q + Vector3(0, 1.75, -0.15), Vector3(0.8, 1.82, 0.5), pedra)
	for i in 3:
		var l := _caixa(n, q + Vector3(0, 0.34 + 0.05 * (i % 2), 0.05), Vector3(0.44, 0.08, 0.08), "pine_bark_1k", false)
		l.rotation = Vector3(0, i * 1.1, 0.1)
	var s := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.56, 0.56)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/escritos/gesto_%s.png" % d.gesto)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.018, 0.016, 0.0)
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Fogueira.COR
	m.emission_energy_multiplier = 0.0
	quad.material = m
	s.mesh = quad
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.position = q + Vector3(0, 1.62, 0.115)
	_casa[n].add_child(s)
	_risco[n] = m
	var f := Fogueira.new()
	f.scale = Vector3.ONE * 0.6
	f.position = q + Vector3(0, 0.30, 0.12)
	_casa[n].add_child(f)
	_fogo[n] = f


func boca(n: String) -> Vector3:
	return onde(n, CASAS[n].fogao + Vector3(0, 0.6, 0.5))


func _aceso(n: String, s: float) -> void:
	_fogo[n].acender(s)
	_mostra_gesto(n, s)
	aldeia.brasa.fonte("fonte_" + n, boca(n))


func _mostra_gesto(n: String, s: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_risco[n], "albedo_color:a", 0.9, maxf(0.05, s))
	t.tween_property(_risco[n], "emission_energy_multiplier", 4.0, maxf(0.05, s))


# ------------------------------------------------------------------ o caminho de cada uma

func comecar() -> void:
	for n: String in CASAS:
		if not cap.feito("casa_" + n):
			_visita(n)


func _visita(n: String) -> void:
	var d: Dictionary = CASAS[n]
	var fogao := cap.coisa("fogao_" + n, boca(n), 1.9, "alcancar", "Encostar a brasa")
	fogao.usado.connect(func() -> void:
		if em_cena or cena.ativa or cap.feito("casa_" + n):
			return
		if not (aldeia.brasa.na_mao and aldeia.brasa.acesa):
			cap.pensar("fogao_frio")
			return
		fogao.ativo = false
		await _noite(n)
		aldeia.conta_as_casas())
	if cap.feito("luta_" + n):
		return
	var ponto := func(a: Array) -> Vector3: return Aldeia.p(a[0], a[1], cap.no_chao(Aldeia.p(a[0], a[1], 6.0)).y)
	var meio: Vector3 = ponto.call(d.meio)
	await cap.ate(func() -> bool: return cap.batalha == null and not cena.ativa and Vector2(lio.global_position.x - meio.x, lio.global_position.z - meio.z).length() < 4.6)
	var volta: Vector3 = ponto.call(d.volta)
	var b := Batalha.criar(cap, volta, (meio - volta).normalized(), aldeia._mapa.fora)
	await b.lutar(d.ondas, d.de.map(ponto))
	cap.marcar("luta_" + n)


# ------------------------------------------------------------------ a fumaça

func _noite(n: String) -> void:
	em_cena = true
	cena.comeca()
	var d: Dictionary = CASAS[n]
	var q: Vector3 = d.fogao
	lio.teleportar(onde(n, q + Vector3(-0.15, 0.05, 1.05)), _casa[n].rotation.y + PI)
	cena.plano(onde(n, q + Vector3(-1.7, 1.5, 2.3)), onde(n, q + Vector3(0, 0.8, 0)), onde(n, q + Vector3(-1.3, 1.4, 2.0)), onde(n, q + Vector3(0, 1.0, 0)), 4.0, 46, 42)
	await cena.espera(0.5)
	_fogo[n].acender(1.4)
	EfeitosGolpe.faiscas(mundo, boca(n), Vector3.UP, Fogueira.COR, 22, 1.4, 0.010, 60.0)
	await cena.espera(1.6)
	var nevoa := Efeitos.particulas(q + Vector3(0, 1.0, 0.9), 46, 5.0, Vector2(1.1, 1.1), Color(0.34, 0.25, 0.19, 0.16), Color(0.24, 0.18, 0.16, 0.0), 0.5, 1.2, 0.0, Vector3(0.0, 0.05, 0.10))
	((nevoa.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_guarda(n, nevoa)
	# ele recua até a parede para a noite caber na sala
	var canto := {"viuva": Vector3(2.4, 0.05, 1.4), "padeiro": Vector3(1.0, 0.05, 2.0), "menina": Vector3(-1.9, 0.05, 1.3)}
	lio.teleportar(onde(n, canto[n]), _casa[n].rotation.y + PI)
	match n:
		"viuva": await _viuva(n)
		"padeiro": await _padeiro(n)
		"menina": await _menina(n)
	for x in _de_cena:
		if is_instance_valid(x):
			x.queue_free()
	_de_cena.clear()
	_aceso(n, 0.6)
	cap.marcar("casa_" + n)
	lio.teleportar(onde(n, q + Vector3(-0.15, 0.05, 1.35)), _casa[n].rotation.y + PI)
	cena.termina()
	lio.camera.yaw = _casa[n].rotation.y
	em_cena = false


func _guarda(n: String, x: Node3D) -> void:
	_casa[n].add_child(x)
	_de_cena.append(x)


## Alguém daquela noite, feito de fumaça acesa por dentro. `q` e `giro` são os da casa; giro 0 olha para a porta.
func _alguem(n: String, q: Vector3, giro: float, escala: float, cor := FUMACA) -> GiganteLuz:
	var g := GiganteLuz.new()
	mundo.add_child(g)
	_de_cena.append(g)
	g.montar(lio, escala)
	g.asas = 0.0
	g.forca = 0.55
	g.global_position = onde(n, q)
	g.rotation.y = _casa[n].rotation.y + giro
	g.tocar("solto_parado", 0.0)
	g._halo.visible = false
	g._luz.omni_range = 2.6
	_cor(g, cor)
	g.create_tween().tween_property(g, "surge", 1.0, 1.5)
	return g


func _cor(g: GiganteLuz, cor: Color) -> void:
	g._corpo.set_shader_parameter("cor", cor)
	g._luz.light_color = cor


func _adoece(g: GiganteLuz, s := 1.6) -> void:
	g.create_tween().tween_method(func(k: float) -> void: _cor(g, FUMACA.lerp(ROXO, k)), 0.0, 1.0, s)


func _some(g: GiganteLuz, s := 1.4) -> void:
	g.create_tween().tween_property(g, "forca", 0.0, s)


func _leva(g: GiganteLuz, n: String, para: Vector3, s: float) -> void:
	g.create_tween().tween_property(g, "global_position", onde(n, para), s).set_trans(Tween.TRANS_SINE)


## Um objeto daquela noite: a mesma fumaça, na forma de tigela, pão ou vela.
func _coisa_de_fumaca(n: String, q: Vector3, raio: float, alto: float, cor := FUMACA) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = alto
	e.radial_segments = 10
	e.rings = 5
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(cor, 0.55)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.emission_enabled = true
	s.emission = cor
	s.emission_energy_multiplier = 0.7
	e.material = s
	m.mesh = e
	m.position = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guarda(n, m)
	return m


## O roxo no meio do fogo, e o fio dele que vai do fogão até quem fica.
func _roxo_no_fogo(n: String) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = ROXO
	l.omni_range = 4.0
	l.light_energy = 0.0
	l.position = CASAS[n].fogao + Vector3(0, 0.55, 0.35)
	_guarda(n, l)
	create_tween().tween_property(l, "light_energy", 3.6, 1.6)
	var c := Efeitos.chamas(18, 0.7, Vector2(0.16, 0.24), 0.6, 0.10, 0.5)
	c.position = CASAS[n].fogao + Vector3(0, 0.42, 0.30)
	_tinge(c)
	_guarda(n, c)
	return l


func _tinge(c: GPUParticles3D) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.45, 1.0, 0.9), Color(ROXO, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var t := GradientTexture1D.new()
	t.gradient = g
	(c.process_material as ParticleProcessMaterial).color_ramp = t


func _fio_roxo(n: String, ate: Vector3) -> void:
	var de := boca(n)
	EfeitosGolpe.faiscas(mundo, de, (ate - de).normalized() + Vector3.UP * 0.15, ROXO, 46, 3.4, 0.014, 14.0)


## Duas tigelas numa casa de uma pessoa só. Ele acende, vai embora contente, e não vê o que ficou no fogo.
func _viuva(n: String) -> void:
	cena.plano(onde(n, Vector3(-2.0, 1.75, 2.3)), onde(n, Vector3(0.4, 0.95, -1.3)), onde(n, Vector3(-1.6, 1.6, 2.0)), onde(n, Vector3(0.5, 1.0, -1.4)), 15.0, 58, 52)
	var ela := _alguem(n, Vector3(-0.2, 0, -1.0), 0.0, 0.98)
	await cena.espera(1.6)
	ela.tocar("fogo_circulo", 0.4, 0.8)
	_coisa_de_fumaca(n, Vector3(-0.5, 0.80, -0.35), 0.10, 0.10)
	await cena.espera(1.0)
	_coisa_de_fumaca(n, Vector3(0.15, 0.80, -0.35), 0.10, 0.10)
	await cena.fala(cap.textos.pensamentos.noite_viuva[0], 0.3)
	ela.tocar("solto_parado", 0.6)
	var bras := _alguem(n, Vector3(-1.2, 0, 1.6), PI, 1.14)
	await cena.espera(0.9)
	_leva(bras, n, Vector3(0.95, 0, -1.25), 1.8)
	await cena.espera(1.9)
	bras.tocar("fogo_peito", 0.3)
	await cena.espera(lio.animador.duracao("fogo_peito") * 0.75)
	_mostra_gesto(n, 1.0)
	EfeitosGolpe.clarao(mundo, boca(n), Fogueira.COR, 1.2, 2.0, 0.6)
	await cena.espera(1.0)
	bras.tocar("solto_parado", 0.4)
	bras.rotation.y += PI
	_leva(bras, n, Vector3(-1.2, 0, 2.2), 1.8)
	await cena.espera(1.4)
	_some(bras, 0.8)
	_roxo_no_fogo(n)
	await cena.espera(1.5)
	_fio_roxo(n, ela.global_position + Vector3.UP * 1.1)
	_adoece(ela)
	await cena.espera(1.8)
	_some(ela, 1.6)
	await cena.fala(cap.textos.pensamentos.noite_viuva[1], 0.8)


## Quarenta pães, dez, um. A fornada encolhe com a família.
func _padeiro(n: String) -> void:
	cena.plano(onde(n, Vector3(-2.6, 1.8, 2.3)), onde(n, Vector3(0.6, 0.95, -1.0)), onde(n, Vector3(-2.2, 1.65, 2.0)), onde(n, Vector3(0.7, 1.0, -1.1)), 18.0, 60, 54)
	var paes: Array[MeshInstance3D] = []
	for i in 40:
		var na_mesa := i < 24
		var q := Vector3(2.12 + 0.22 * (i % 3), 0.82, -1.15 + 0.25 * (i / 3)) if na_mesa else Vector3(-2.6 + 0.19 * ((i - 24) % 8), 0.82, -2.12 + 0.24 * ((i - 24) / 8))
		paes.append(_coisa_de_fumaca(n, q, 0.09, 0.11))
	var gente := [_alguem(n, Vector3(1.75, 0, -1.0), -1.2, 1.02), _alguem(n, Vector3(-1.0, 0, -1.2), 0.3, 0.98), _alguem(n, Vector3(-0.35, 0, -0.5), 0.0, 0.66)]
	var bras := _alguem(n, Vector3(0.6, 0, -1.05), PI, 1.14)
	await cena.espera(1.8)
	bras.tocar("fogo_circulo", 0.3)
	await cena.espera(lio.animador.duracao("fogo_circulo") * 0.75)
	_mostra_gesto(n, 1.0)
	EfeitosGolpe.clarao(mundo, boca(n), Fogueira.COR, 1.2, 2.0, 0.6)
	await cena.espera(0.9)
	bras.tocar("solto_parado", 0.4)
	bras.rotation.y += PI
	_leva(bras, n, Vector3(-0.8, 0, 2.2), 1.9)
	await cena.espera(1.4)
	_some(bras, 0.8)
	_roxo_no_fogo(n)
	await cena.espera(1.2)
	for k in 3:
		_fio_roxo(n, gente[k].global_position + Vector3.UP)
		_adoece(gente[k], 1.0)
		await cena.espera(1.0)
		_some(gente[k], 1.0)
		for i in range([10, 1, 0][k], paes.size()):
			if paes[i].visible and k < 2:
				paes[i].visible = false
		if k == 0:
			await cena.fala(cap.textos.pensamentos.noite_padeiro[0], 0.2)
		else:
			await cena.espera(0.9)
	await cena.espera(0.6)
	await cena.fala(cap.textos.pensamentos.noite_padeiro[1], 0.8)


## A casa sem marca. Aqui ele chegou, ergueu a mão, viu a própria mão, e não acendeu nada.
func _menina(n: String) -> void:
	cena.plano(onde(n, Vector3(-1.9, 1.5, -1.7)), onde(n, Vector3(0.2, 0.95, 1.6)), onde(n, Vector3(-1.6, 1.4, -1.5)), onde(n, Vector3(0.2, 1.0, 1.7)), 9.0, 58, 52)
	var ela := _alguem(n, Vector3(0.35, 0, -0.3), 0.0, 0.62)
	var bras := _alguem(n, Vector3(0.0, 0, 2.0), PI, 1.14)
	await cena.espera(1.8)
	bras.tocar("fogo_palma", 0.3, 0.8)
	await cena.espera(lio.animador.duracao("fogo_palma") * 0.8)
	var mao := OmniLight3D.new()
	mao.light_color = ROXO
	mao.omni_range = 2.6
	mao.light_energy = 0.0
	mao.position = Vector3(0.1, 1.35, 1.6)
	_guarda(n, mao)
	create_tween().tween_property(mao, "light_energy", 3.4, 0.7)
	_mostra_gesto(n, 1.0)
	await cena.fala(cap.textos.pensamentos.noite_menina[0], 0.2)
	bras.tocar("solto_parado", 0.3)
	_leva(bras, n, Vector3(0.0, 0, 3.4), 1.6)
	create_tween().tween_property(mao, "light_energy", 0.0, 1.4)
	await cena.espera(1.2)
	_some(bras, 0.8)
	# ela acende a vela com o dedo e o desenha no chão, com duas sombras
	cena.plano(onde(n, Vector3(1.7, 1.35, 0.9)), onde(n, Vector3(-0.1, 0.35, -0.7)), onde(n, Vector3(1.3, 1.2, 0.6)), onde(n, Vector3(-0.1, 0.3, -0.75)), 7.0, 50, 44)
	ela.rotation.y += PI
	ela.tocar("fogo_palma", 0.4)
	await cena.espera(1.0)
	_coisa_de_fumaca(n, Vector3(0.25, 0.10, -0.95), 0.03, 0.12, LuzGuia.COR)
	var vela := OmniLight3D.new()
	vela.light_color = LuzGuia.COR
	vela.omni_range = 2.8
	vela.light_energy = 2.4
	vela.position = Vector3(0.25, 0.32, -0.95)
	_guarda(n, vela)
	await cena.fala(cap.textos.pensamentos.noite_menina[1], 0.4)
	# alguém a leva pela mão, para o lado da estrada
	cena.plano(onde(n, Vector3(-1.9, 1.5, -1.7)), onde(n, Vector3(0.2, 0.95, 1.6)), onde(n, Vector3(-1.6, 1.4, -1.5)), onde(n, Vector3(0.2, 1.0, 1.9)), 7.0, 56, 50)
	var azul := Color(0.35, 0.62, 1.0)
	var ines := _alguem(n, Vector3(0.5, 0, 1.7), PI, 1.02, azul)
	await cena.espera(1.3)
	ela.rotation.y += PI
	_leva(ela, n, Vector3(0.05, 0, 1.4), 1.2)
	await cena.espera(1.3)
	ines.rotation.y += PI
	_leva(ines, n, Vector3(0.4, 0, 3.6), 2.4)
	_leva(ela, n, Vector3(-0.1, 0, 3.4), 2.4)
	await cena.espera(1.4)
	_some(ines)
	_some(ela)
	await cena.fala(cap.textos.pensamentos.noite_menina[2], 0.8)

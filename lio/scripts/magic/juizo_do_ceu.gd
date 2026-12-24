## Juízo do céu, a magia do Mago de Luz: rodas de escrita se abrem lá em cima, um raio desce até o inimigo e a luz corre pelo chão.
## Nível 2: lanças de luz caem em volta do raio. Nível 3: o céu gira e se abre em cima, e as lanças vêm em dobro.
## O mesmo desenho, sem ferir ninguém, desce sobre o Lio quando ele se transforma.
class_name JuizoDoCeu
extends Node3D

const LONGE := 18.0
const ALTO := 8.5                       ## onde as rodas se abrem
const CEU := 34.0                       ## de onde o raio vem
const DESCE := 0.62                     ## segundos até tocar o chão
const FICA := 0.75
const RAIO := [3.2, 4.4, 6.0]
const DANO := [85, 120, 165]
const LANCAS := [0, 9, 16]
const LANCA_DANO := 34
const LANCA_RAIO := 1.7
const LANCA_CAI := 0.24                 ## segundos do céu ao chão
const CEU_RAIO := [5.0, 8.5, 13.0]
const CEU_ALTO := 14.0
const ONDAS := [1, 2, 3]                ## quantas vezes a luz fere enquanto o raio está aceso

var lio: PlayerController
var nivel := 1
var fere := true
var cor := EspecialLuz.COR
var _raio := 3.2
var _t := 0.0
var _bateu := 0
var _alvo: Node3D
var _rodas: Array[MeshInstance3D] = []
var _feixes: Array[MeshInstance3D] = []
var _luz := OmniLight3D.new()
var _ceu := MeshInstance3D.new()
var _lancas: Array[Dictionary] = []     ## {no, onde, quando, caiu}
static var _malha_lanca: Mesh


## Sobre quem o mago encara; sem ninguém, no chão à frente dele.
static func cair(l: PlayerController, n: int) -> void:
	var o := l.global_position
	var f := Feitico.frente(l)
	var alvo: Node3D = null
	var nota := INF
	for a: Node3D in l.get_tree().get_nodes_in_group("alvo"):
		var v := (a.global_position - o).slide(Vector3.UP)
		var k := v.length() + rad_to_deg(v.angle_to(f)) * 0.08
		if a.is_in_group("criatura") and v.length() < LONGE and k < nota:
			nota = k
			alvo = a
	_novo(l, n, true, alvo, alvo.global_position if alvo else Feitico.chao(l, o + f * 7.0))


## A chegada do mago: o céu se abre sobre ele.
static func apresentar(l: PlayerController, n: int) -> void:
	_novo(l, n, false, l, l.global_position)


static func _novo(l: PlayerController, n: int, ferir: bool, alvo: Node3D, p: Vector3) -> void:
	var j := JuizoDoCeu.new()
	j.lio = l
	j.nivel = clampi(n, 1, 3)
	j.fere = ferir
	j._alvo = alvo
	j.position = p
	l.get_parent().add_child(j)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cor = EspecialLuz.CORES[nivel - 1]
	_raio = RAIO[nivel - 1] * (1.0 if fere else 0.7)
	var n := 2 + nivel
	for i in n:
		var m := MeshInstance3D.new()
		var r := _raio * lerpf(0.42, 1.05, float(i) / (n - 1))
		m.mesh = AneisMagia._elipse(1.0, 1.0, 0.16 if i % 2 == 0 else 0.10)
		m.material_override = RodasLuz.material(cor, 2.0 + i, 0.03 * (1 if i % 2 else -1), 8.0 if nivel == 3 and i % 2 == 0 else 0.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_meta("raio", r)
		add_child(m)
		_rodas.append(m)
	for f: Array in [[0.30, 1.1], [0.62, 2.6]]:         # um miolo branco e um véu em volta
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = _raio * f[0] * 0.75
		c.bottom_radius = _raio * f[0]
		c.height = CEU
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 40
		c.rings = 1
		m.mesh = c
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/feixe_luz.gdshader")
		s.set_shader_parameter("ruido", Caminhante.ruido())
		s.set_shader_parameter("cor", cor)
		s.set_shader_parameter("macio", f[1])
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		s.set_shader_parameter("escrita", 0.35 * (nivel - 1) if _feixes.is_empty() else 0.0)
		m.material_override = s
		m.position.y = CEU * 0.5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_feixes.append(m)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 2.0 * CEU_RAIO[nivel - 1]
	_ceu.mesh = plano
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://shaders/ceu_aberto.gdshader")
	ceu.set_shader_parameter("ruido", Caminhante.ruido())
	ceu.set_shader_parameter("cor", cor)
	ceu.set_shader_parameter("gira", [0.5, 1.0, 1.8][nivel - 1])
	_ceu.material_override = ceu
	_ceu.position.y = CEU_ALTO
	_ceu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ceu)
	_arma_lancas()
	_luz.light_color = cor
	_luz.omni_range = 4.5 * _raio
	_luz.position.y = 3.0
	_luz.light_energy = 0.0
	_luz.light_volumetric_fog_energy = 2.0 if fere else 0.5
	add_child(_luz)
	EfeitosGolpe.selo(get_parent(), global_position, _raio, cor, 1.0, DESCE + FICA + 0.5 + 0.035 * LANCAS[nivel - 1])
	Sons.tocar("luz_surge", global_position, 0.0, 1.15)


## Onde e quando cada lança cai: a primeira volta perto do raio, as outras mais para fora. Na chegada do mago elas fazem um círculo.
func _arma_lancas() -> void:
	var n: int = LANCAS[nivel - 1]
	if n == 0:
		return
	if not _malha_lanca:
		_malha_lanca = MagoCeleste.peca("LancaCeleste")
	for i in n:
		var a := TAU * i / n * (1.0 if not fere else 2.4) + 0.4
		var r := _raio * (1.15 if not fere else lerpf(0.55, 1.45, fmod(i * 0.618, 1.0)))
		var m := MeshInstance3D.new()
		m.mesh = _malha_lanca
		m.material_override = MagoCeleste.material()
		m.material_override.set_shader_parameter("quente", 1.0)
		m.material_override.set_shader_parameter("forca", 2.2)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.basis = Basis(Vector3(cos(a), 0, -sin(a)), 0.16 + 0.10 * sin(i * 2.1)) * Basis(Vector3.UP, a)
		add_child(m)
		_lancas.append({"no": m, "onde": Vector3(sin(a) * r, 0, cos(a) * r), "quando": DESCE + 0.12 + 0.055 * i, "caiu": false})


func _cai_lancas(fim: float) -> void:
	for l in _lancas:
		var m: MeshInstance3D = l.no
		var k := (_t - float(l.quando)) / LANCA_CAI
		if k < 0.0:
			continue
		m.visible = true
		var alto: Vector3 = m.basis.y.normalized()
		if k < 1.0:
			m.position = l.onde + alto * CEU_ALTO * (1.0 - k)
			continue
		if not l.caiu:
			l.caiu = true
			_finca(l)
		m.position = l.onde - alto * 0.32
		var some := smoothstep(fim + 0.35, fim - 0.25, _t)
		m.material_override.set_shader_parameter("surge", some)
		m.visible = some > 0.02


func _finca(l: Dictionary) -> void:
	var pai: Node3D = get_parent()
	var p := Feitico.chao(lio, global_position + l.onde + Vector3.UP)
	l.onde = to_local(p)
	EfeitosGolpe.onda(pai, p, LANCA_RAIO, cor, 0.7, 0.0)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP * 0.2, Vector3.UP, cor, 22, 6.0, 0.013, 60.0)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 0.5, cor, 1.6, 3.0, 0.22)
	EfeitosGolpe.coluna(pai, p, 0.16, CEU_ALTO, cor, 0.45)
	Sons.tocar("chao_bate", p, -6.0, 1.25)
	lio.camera.tremer(0.018)
	if not fere:
		return
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - p
		if Vector2(v.x, v.z).length() < LANCA_RAIO and absf(v.y) < 3.0:
			a.levar_golpe("voz", p + Vector3(0.01, 0, 0), LANCA_DANO, {"postura": 0.8, "poder": "luz", "empurra": 1.2})


func _process(dt: float) -> void:
	_t += dt
	if _bateu == 0 and is_instance_valid(_alvo):        # até tocar o chão, segue quem escolheu
		var p := _alvo.global_position
		global_position = global_position.lerp(Vector3(p.x, global_position.y, p.z), 1.0 - exp(-7.0 * dt))
	var fim: float = DESCE + FICA + (0.035 * LANCAS[nivel - 1])
	_cai_lancas(fim)
	(_ceu.material_override as ShaderMaterial).set_shader_parameter("forca", smoothstep(0.0, 0.45, _t) * (1.0 - smoothstep(fim, fim + 0.65, _t)))
	var abre := smoothstep(0.0, DESCE * 0.8, _t)
	var desce := smoothstep(DESCE, DESCE + 0.42, _t)     # quando o raio bate, as rodas escorregam por ele e ficam girando em andares
	var apaga := 1.0 - smoothstep(fim - 0.1, fim + 0.55, _t)
	for i in _rodas.size():
		var m := _rodas[i]
		var vira := _t * (1.1 + 0.25 * i) * (1.0 if i % 2 else -1.0)
		var r: float = m.get_meta("raio") * lerpf(0.15, 1.0, abre) * lerpf(1.0, 1.25, desce)
		var y := lerpf(ALTO + 0.75 * i, 0.12 + 1.15 * i, smoothstep(0.0, 1.0, clampf(desce * 1.3 - 0.06 * i, 0.0, 1.0)))
		m.transform = Transform3D((Basis(Vector3.UP, vira) * Basis(Vector3.RIGHT, -PI * 0.5)).scaled(Vector3.ONE * r), Vector3(0, y, 0))
		var s: ShaderMaterial = m.material_override
		s.set_shader_parameter("acende", smoothstep(0.05 * i, 0.05 * i + 0.40, _t))
		s.set_shader_parameter("forca", (1.0 + 0.4 * nivel) * apaga)
	var k := smoothstep(DESCE - 0.07, DESCE + 0.02, _t) * (1.0 - smoothstep(fim - 0.15, fim + 0.35, _t))
	for i in 2:
		var m := _feixes[i]
		m.visible = k > 0.004
		var treme := 1.0 + 0.05 * sin(_t * 71.0 + i)
		var largo := k * treme * (1.0 + 0.9 * exp(-pow((_t - DESCE) / 0.10, 2.0)))
		m.scale = Vector3(largo, 1.0, largo)
		(m.material_override as ShaderMaterial).set_shader_parameter("forca", [1.9, 0.9][i] * (1.0 if fere else 0.30) * k * (0.75 + 0.25 * nivel))
	_luz.light_energy = (1.2 * abre * apaga + (6.0 + 2.5 * nivel) * k) * (1.0 if fere else 0.35)
	while fere and _bateu < ONDAS[nivel - 1] and _t >= DESCE + 0.26 * _bateu or not fere and _bateu == 0 and _t >= DESCE:
		_bate(_bateu)
		_bateu += 1
	if _t > fim + 0.7:
		queue_free()


func _bate(vez: int) -> void:
	var pai: Node3D = get_parent()
	var p := global_position
	EfeitosGolpe.onda(pai, p, _raio * (0.8 + 0.25 * vez), cor, 1.0, 1.0)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP * 0.4, Vector3.UP, cor, 60 + 40 * nivel, 9.0, 0.014, 70.0)
	lio.camera.tremer(0.05 + 0.02 * nivel if vez == 0 else 0.03)
	if vez == 0:
		EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.2, cor, _raio * 1.5, 7.0, 0.45)
		Sons.tocar("chao_bate", p, 5.0, 0.62)
		Sons.tocar("luz_presenca", p, 2.0, 0.8)
		lio.camera.empurrar(-0.14)
		EfeitosGolpe.poeira(pai, p, _raio * 0.6, 18, 3.4)
		var penas := Efeitos.particulas(Vector3(0, 4.0, 0), 30 * nivel if not MateriaisCenario.leve else 14, 2.6, Vector2(0.030, 0.090), cor, Color(cor, 0.0), 0.5, _raio * 0.65, 5.0, Vector3(0, -1.1, 0))
		penas.position += p
		Efeitos.uma_vez(pai, penas, 3.4)
		if fere:
			EfeitosGolpe.marca(pai, p, _raio * 0.75, cor, 1.0, 30.0)
			EfeitosGolpe.entulho(pai, p, 8 + 3 * nivel, 5.0, 0.10)
		if nivel == 3:                      # em volta do grande, os menores
			EfeitosGolpe.pilares(pai, p, _raio, cor, 12 if not MateriaisCenario.leve else 6)
			for i in 6:
				var a := TAU * i / 6.0
				EfeitosGolpe.coluna(pai, p + Vector3(sin(a), 0, cos(a)) * _raio * 0.9, 0.28, 16.0, cor, 0.8, 0.10 + 0.05 * i, -1.4)
	if not fere:
		return
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - p
		var d := Vector2(v.x, v.z).length()
		if d < _raio + 0.3 and absf(v.y) < 4.0:
			var perto := lerpf(1.0, 0.55, clampf(d / _raio, 0.0, 1.0))
			a.levar_golpe("voz", p + Vector3(0.01, 0, 0), roundi(DANO[nivel - 1] * perto * (1.0 if vez == 0 else 0.35)), {"postura": 1.8, "poder": "luz", "ergue": 3.0 if vez == ONDAS[nivel - 1] - 1 else 0.8, "empurra": 2.0})

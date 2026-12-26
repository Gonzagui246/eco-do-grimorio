## A brasa que passa de casa em casa: um carvão vivo num caco de telha, na mão esquerda do Lio.
## Com ela o cajado fica nas costas e ele luta com a outra mão. Puxar o cajado pousa a brasa no chão, e ali ela se conserva.
## Só o vento a apaga; apagada, ela volta a acender na fonte mais próxima. Na luta ela não se perde: vencida a última, volta acesa para a mão dele.
class_name BrasaNaMao
extends Node3D

signal apagou
signal acendeu

const CALMA := Vector2(11.0, 16.0)      ## segundos entre as rajadas
const AVISO := 1.3
const RAJADA := 2.2
const PERDE := {"abrigado": 0.08, "andando": 0.27, "correndo": 0.50}     ## por segundo de rajada
const LONGE := 14.0                     ## pousada e deixada para trás desta distância, ela também volta
const REFAZ := 0.022
const COR := Color(1.0, 0.42, 0.13)

var cap: Capitulo1
var na_mao := false
var acesa := true
var vida := 1.0
var no_chao: Interagivel
var abrigo := Callable()                ## recebe a posição e diz se ali não venta
var com_vento := true
var vento := 0.0                        ## 0 calma, 1 rajada cheia; o aviso fica no meio
var fontes: Array[Interagivel] = []
var _falta := 14.0
var _lutava := false
var _pega := false                      ## ele já a pegou uma vez
var _forca := 0.0
var _t := 0.0
var _e: Skeleton3D
var _osso := -1
var _luz := OmniLight3D.new()
var _carvao := StandardMaterial3D.new()
var _faiscas: GPUParticles3D
var _cinza: GPUParticles3D


func _init() -> void:
	name = "Brasa"


func montar(c: Capitulo1, pai: Node3D, onde: Vector3) -> void:
	cap = c
	pai.add_child(self)
	global_position = onde
	_e = cap.lio.visual.find_child("Skeleton3D", true, false)
	_osso = _e.find_bone("LeftHand")
	var barro := StandardMaterial3D.new()
	barro.albedo_texture = load("res://assets/environments/texturas/pine_bark_1k/cor.jpg")
	barro.albedo_color = Color(0.62, 0.36, 0.26)
	barro.roughness = 0.95
	var caco := MeshInstance3D.new()            # o fundo de uma telha partida
	var prato := CylinderMesh.new()
	prato.top_radius = 0.078
	prato.bottom_radius = 0.046
	prato.height = 0.030
	prato.radial_segments = 7
	prato.material = barro
	caco.mesh = prato
	add_child(caco)
	_carvao.albedo_color = Color(0.05, 0.04, 0.04)
	_carvao.roughness = 1.0
	_carvao.emission_enabled = true
	_carvao.emission = COR
	for i in 5:
		var m := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = [0.030, 0.024, 0.022, 0.019, 0.017][i]
		b.height = b.radius * 1.6
		b.radial_segments = 6
		b.rings = 3
		b.material = _carvao
		m.mesh = b
		m.position = Vector3(0.028 * cos(i * 2.1), 0.022 + 0.008 * (i % 2), 0.028 * sin(i * 2.1)) * (0.4 if i == 0 else 1.0)
		m.rotation = Vector3(i * 0.7, i * 1.3, 0)
		add_child(m)
	_luz.light_color = COR
	_luz.omni_range = 6.5
	_luz.omni_attenuation = 1.2
	_luz.shadow_enabled = false
	_luz.light_volumetric_fog_energy = 0.8
	_luz.position.y = 0.22
	add_child(_luz)
	_faiscas = Efeitos.particulas(Vector3.ZERO, 12, 1.1, Vector2(0.008, 0.008), Color(1.0, 0.62, 0.24), Color(1.0, 0.25, 0.05, 0.0), 0.35, 0.03, 3.0, Vector3(0.04, 0.5, 0.02))
	_faiscas.local_coords = false
	_faiscas.position.y = 0.04
	add_child(_faiscas)
	_cinza = Efeitos.particulas(Vector3.ZERO, 60, 0.9, Vector2(0.03, 0.008), Color(0.72, 0.70, 0.68, 0.5), Color(0.6, 0.6, 0.62, 0.0), 6.0, 1.6, 0.0, Vector3(5.0, -0.2, 1.2))
	_cinza.local_coords = false
	_cinza.position = Vector3(-1.8, 0.2, -0.5)
	_cinza.emitting = false
	add_child(_cinza)
	no_chao = cap.coisa("brasa", onde, 1.9, "abaixar", "Pegar a brasa")
	no_chao.usado.connect(func() -> void:
		if no_chao.ativo:
			pegar())


## Um fogo onde a brasa se refaz. `coisa` só aparece com ela apagada na mão.
func fonte(nome: String, onde: Vector3) -> void:
	if fontes.any(func(f: Interagivel) -> bool: return f.name == nome):
		return
	var f := cap.coisa(nome, onde, 1.9, "alcancar", "Acender a brasa")
	f.name = nome
	f.ativo = false
	f.usado.connect(func() -> void:
		if f.ativo:
			acender())
	fontes.append(f)


func fonte_perto() -> Vector3:
	var p := cap.lio.global_position
	var r := Vector3.INF
	for f in fontes:
		if f.global_position.distance_to(p) < r.distance_to(p):
			r = f.global_position
	return r


func pegar(gesto := true) -> void:
	na_mao = true
	_pega = true
	no_chao.ativo = false
	if gesto:
		cap.lio.cajado_costas.levar(true)
	else:
		cap.lio.cajado_costas.ja(true)


## Pousada, nem o vento nem as sombras a alcançam: ela fica como está.
func pousar() -> void:
	if not na_mao:
		return
	na_mao = false
	var lio := cap.lio
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	global_position = cap.no_chao(lio.global_position + f * 0.35 + f.cross(Vector3.UP) * -0.45 + Vector3.UP * 0.6) + Vector3(0, 0.02, 0)
	global_rotation = Vector3.ZERO
	no_chao.global_position = global_position + Vector3(0, 0.25, 0)
	no_chao.ativo = true


## Acabou o serviço dela.
func largar() -> void:
	na_mao = false
	no_chao.ativo = false
	for f in fontes:
		f.ativo = false
	acesa = false
	com_vento = false
	visible = false
	set_process(false)


func acender() -> void:
	vida = 1.0
	if acesa:
		return
	acesa = true
	_falta = randf_range(CALMA.x, CALMA.y)
	EfeitosGolpe.faiscas(cap.mundo, global_position, Vector3.UP, COR, 18, 1.6, 0.010, 60.0)
	acendeu.emit()


func perder(quanto: float) -> void:
	if not acesa:
		return
	vida = maxf(0.0, vida - quanto)
	if vida <= 0.0:
		acesa = false
		EfeitosGolpe.poeira(cap.mundo, global_position, 0.15, 6)
		apagou.emit()


func _ao_vento() -> bool:
	return com_vento and na_mao and cap.lio.controlavel and not cap.cena.ativa and cap.batalha == null \
		and not (abrigo.is_valid() and abrigo.call(cap.lio.global_position))


func _process(dt: float) -> void:
	_t += dt
	_sopra(dt)
	if na_mao:
		if not cap.lio.cajado_costas.guardado and not cap.cena.ativa:
			pousar()                                # ele puxou o cajado
		else:
			var f := Vector3(sin(cap.lio.rumo), 0, cos(cap.lio.rumo))
			global_position = (_e.global_transform * _e.get_bone_global_pose(_osso)).origin + f * 0.10 + Vector3.UP * 0.07
			global_rotation = Vector3(0, cap.lio.rumo, 0)
	if cap.batalha:
		_lutava = na_mao or _pega or _lutava
	elif _pega and cap.lio.controlavel and not cap.cena.ativa and (_lutava or not na_mao and global_position.distance_to(cap.lio.global_position) > LONGE):
		_lutava = false
		acender()
		if not na_mao:
			pegar()
	for f in fontes:
		f.ativo = na_mao and not acesa and cap.batalha == null
	_pinta(dt)


func _sopra(dt: float) -> void:
	if not _ao_vento():
		vento = move_toward(vento, 0.0, dt * 2.0)
		_cinza.emitting = false
		_falta = maxf(_falta, 3.0)
		return
	_falta -= dt
	_cinza.emitting = _falta < AVISO
	if _falta > AVISO:
		vento = move_toward(vento, 0.0, dt)
		vida = minf(1.0, vida + REFAZ * dt) if acesa else 0.0
	elif _falta > 0.0:
		vento = 0.5 * (1.0 - _falta / AVISO)
	else:
		vento = 1.0
		var v := cap.lio.velocidade_plana()
		var como := "correndo" if v > cap.lio.dados.andar * 1.3 else "abrigado" if v < 0.4 or cap.lio.agachado else "andando"
		perder(PERDE[como] * dt)
		if _falta < -RAJADA:
			_falta = randf_range(CALMA.x, CALMA.y)


func _pinta(dt: float) -> void:
	_forca = move_toward(_forca, (0.35 + 0.65 * vida) if acesa else 0.0, dt * 1.8)
	var treme := 0.90 + 0.06 * sin(_t * 7.3) + 0.05 * sin(_t * 15.7 + 1.0) - 0.35 * vento * absf(sin(_t * 23.0))
	_luz.light_energy = 1.9 * _forca * treme
	_carvao.emission_energy_multiplier = 1.7 * _forca * treme
	_faiscas.emitting = _forca > 0.3

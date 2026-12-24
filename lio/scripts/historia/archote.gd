## Um archote de verdade: pau, trapo e resina. Acende no fogo que já existe, leva a chama na mão e encosta nela o que for queimar.
## Com ele na mão o Lio não luta: golpear ou trocar de arma finca o archote no chão e devolve o cajado.
class_name Archote
extends Node3D

const PONTA := Vector3(0, 0.62, 0)

var cap: Capitulo1
var aceso := false
var na_mao := false
var no_chao: Interagivel
var _luz := OmniLight3D.new()
var _linguas: Array[MeshInstance3D] = []
var _fogo: GPUParticles3D
var _brasas: GPUParticles3D
var _som: AudioStreamPlayer3D
var _forca := 0.0
var _t := 0.0
var _onde: Node3D


func _init() -> void:
	name = "Archote"


## Deixa o archote encostado em `t`, à espera de alguém.
func montar(c: Capitulo1, pai: Node3D, t: Transform3D) -> void:
	cap = c
	_onde = pai
	pai.add_child(self)
	transform = t
	var pau := MeshInstance3D.new()
	var v := CylinderMesh.new()
	v.height = 0.92
	v.top_radius = 0.021
	v.bottom_radius = 0.016
	v.radial_segments = 9
	v.material = _material("pine_bark_1k", Color(0.50, 0.42, 0.36), Vector3(1.0, 3.0, 1.0))
	pau.mesh = v
	pau.position.y = 0.10
	add_child(pau)
	for i in 4:                                     # o trapo, em voltas, preto de resina
		var m := MeshInstance3D.new()
		var q := CylinderMesh.new()
		q.height = 0.062
		q.top_radius = [0.036, 0.044, 0.045, 0.030][i]
		q.bottom_radius = [0.028, 0.041, 0.046, 0.040][i]
		q.radial_segments = 11
		q.material = _material("hessian_230_1k", Color(0.20, 0.15, 0.11), Vector3(2.0, 0.5, 1.0))
		m.mesh = q
		m.position = Vector3(0, 0.45 + 0.048 * i, 0)
		m.rotation = Vector3(0.10 * (1 if i % 2 else -1), i * 1.1, 0.07)
		add_child(m)
	_luz.light_color = Fogueira.COR
	_luz.omni_range = 9.5
	_luz.omni_attenuation = 1.15
	_luz.light_size = 0.04
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_CASA | Mundo.CAMADA_VIVA)
	_luz.light_volumetric_fog_energy = 1.2
	_luz.position = PONTA + Vector3(0, 0.16, 0)
	add_child(_luz)
	for i in 3:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = [Vector2(0.20, 0.36), Vector2(0.15, 0.26), Vector2(0.13, 0.22)][i]
		q.center_offset.y = q.size.y * 0.42
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/chama.gdshader")
		s.set_shader_parameter("semente", 3.0 + i * 5.1)
		q.material = s
		m.mesh = q
		m.extra_cull_margin = 0.3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_linguas.append(m)
	_fogo = Efeitos.chamas(6 if MateriaisCenario.leve else 18, 0.5, Vector2(0.10, 0.16), 0.6, 0.04, 0.34)
	_fogo.local_coords = false
	add_child(_fogo)
	_fogo.position = PONTA
	_brasas = Efeitos.particulas(Vector3.ZERO, 16, 1.4, Vector2(0.010, 0.010), Color(1.0, 0.62, 0.24), Color(1.0, 0.25, 0.05, 0.0), 0.5, 0.04, 3.5, Vector3(0.05, 0.6, 0.02))
	_brasas.local_coords = false
	add_child(_brasas)
	_brasas.position = PONTA
	_som = Sons.ambiente("fogo", self, PONTA, -80.0, 9.0)
	no_chao = cap.coisa("archote", global_position + Vector3(0, 0.3, 0), 1.9, "abaixar", "Pegar o archote")
	no_chao.usado.connect(func() -> void:
		if no_chao.ativo:
			pegar())
	_pinta()


func _material(pasta: String, cor: Color, escala: Vector3) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	var t := "res://assets/environments/texturas/" + pasta
	s.albedo_texture = load(t + "/cor.jpg")
	s.normal_enabled = true
	s.normal_texture = load(t + "/normal.jpg")
	s.albedo_color = cor
	s.uv1_scale = escala
	s.roughness = 0.95
	return s


func pegar() -> void:
	na_mao = true
	no_chao.ativo = false
	get_parent().remove_child(self)
	transform = Transform3D(Basis(), Vector3(0, 0.02, 0))
	cap.lio.levar_na_mao(self)
	_volta_o_som()
	cap.combate.travado = true


## Finca no chão ao lado dele e devolve o cajado à mão.
func fincar() -> void:
	if not na_mao:
		return
	na_mao = false
	var lio := cap.lio
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var p := cap.no_chao(lio.global_position + f * 0.35 + f.cross(Vector3.UP) * 0.65 + Vector3.UP * 0.6)
	get_parent().remove_child(self)
	lio.levar_na_mao(null)
	_onde.add_child(self)
	_volta_o_som()
	global_transform = Transform3D(Basis(f.cross(Vector3.UP), 0.12), p + Vector3(0, 0.32, 0))
	no_chao.global_position = p + Vector3(0, 0.6, 0)
	no_chao.ativo = true
	cap.combate.travado = false
	Sons.tocar("lenha", p, -8.0, 0.9)


## Não serve mais: apaga e some da história.
func largar() -> void:
	fincar()
	no_chao.ativo = false
	aceso = false


func _volta_o_som() -> void:
	if _som and not _som.playing:
		_som.play()


func acender() -> void:
	aceso = true
	Sons.tocar("fogo_lanca", global_position, -10.0, 1.3)


func ponta() -> Vector3:
	return global_transform * PONTA


func _unhandled_input(e: InputEvent) -> void:
	if na_mao and cap.lio.controlavel and cap.lio.estados.livre():
		for a: String in ["golpe", "golpe_forte", "arma_cajado", "arma_maos"]:
			if e.is_action_pressed(a):
				fincar()
				return


func _process(dt: float) -> void:
	_t += dt
	_forca = move_toward(_forca, 1.0 if aceso else 0.0, dt * 1.6)
	_pinta()


func _pinta() -> void:
	var viva := _forca > 0.01
	_luz.visible = viva
	_luz.light_energy = 2.3 * _forca * (0.86 + 0.09 * sin(_t * 9.7) + 0.06 * sin(_t * 18.1 + 1.0) + 0.05 * sin(_t * 32.0))
	for i in _linguas.size():
		var m := _linguas[i]
		m.visible = viva
		if viva and is_inside_tree():                 # a chama sobe sempre, por mais que a mão balance
			m.global_transform = Transform3D(Basis().scaled(Vector3.ONE * maxf(0.05, sqrt(_forca))), ponta() + Vector3(0.02 * (i - 1), -0.03, 0.015 * (i % 2)))
		((m.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("forca", [1.8, 1.5, 1.4][i] * _forca)
	_fogo.emitting = _forca > 0.2
	_brasas.emitting = _forca > 0.2
	if _som:
		_som.volume_db = linear_to_db(maxf(0.0001, _forca)) - 12.0

## O senhor e a cadeira de balanço. A cadeira sai da malha da sala para poder balançar com ele, que nunca se levanta dela.
## O fogo da sala não o alcança: a luz dele vem de lado, de dentro da lareira, e deixa metade do rosto na sombra.
class_name Senhor
extends Node3D

const LUGAR := Vector3(-0.82, 0.015, -1.12)       ## onde a cadeira fica na sala
const VIRADA := -0.42
const RAIO := 0.92                                ## da curva dos pés da cadeira
const EIXO := 0.11
const ESCALA := 0.94
const CAMADA := 512
const TIGELA := Vector3(-0.18, 0.631, -0.42)      ## a dele, na mesinha: a face da sopa, um dedo abaixo da borda
const TIGELA_DO_LIO := Vector3(-0.20, 0.631, -0.10)

var embalo := 1.5                                 ## graus para cada lado
var pende := -1.0                                 ## graus: negativo, encostado
var ritmo := 0.27                                 ## idas e vindas por segundo
var alvo: Node3D                                  ## quem ele acompanha com a cabeça
var vazia := false
var _fumega := false                              ## a sopa dele quente na casa morta
var _vai := Node3D.new()
var _corpo: Node3D
var _anima: AnimationPlayer
var _luzes: Array[OmniLight3D] = []
var _sala: CasaVelho
var _fase := 0.0
var _embalo := 1.5
var _pende := -1.0
var _antes := 0.0
var _vapor: Node3D
var _sopa_do_lio: Node3D


## Tira a cadeira da malha `escaneados` e senta o senhor nela.
static func sentar_em(sala: CasaVelho, escaneados: MeshInstance3D) -> Senhor:
	var s := Senhor.new()
	s._sala = sala
	s.position = LUGAR
	s.rotation.y = VIRADA
	sala.add_child(s)
	s.add_child(s._vai)
	var ela := []
	var resto := []
	for i in escaneados.mesh.get_surface_count():
		(ela if escaneados.mesh.surface_get_material(i).resource_name.begins_with("Rockingchair") else resto).append(i)
	if not ela.is_empty():
		var c := MeshInstance3D.new()
		c.mesh = Leveza.simplificar(escaneados.mesh, 0.012 if MateriaisCenario.leve else 0.0, ela)
		escaneados.mesh = Leveza.simplificar(escaneados.mesh, 0.0, resto)
		c.layers = Mundo.CAMADA_CASA
		c.visibility_range_end = 30.0
		c.transform = s.transform.affine_inverse()
		s._vai.add_child(c)
		s.set_meta("cadeira", c)
	return s


func _ready() -> void:
	_corpo = load("res://assets/characters/senhor/senhor.glb").instantiate()
	var veste := Node3D.new()
	veste.set_script(load("res://scripts/player/character_model.gd"))
	veste.scale = Vector3.ONE * ESCALA
	veste.add_child(_corpo)
	_vai.add_child(veste)
	for m: MeshInstance3D in _corpo.find_children("*", "MeshInstance3D", true, false):
		m.layers = CAMADA
		m.visibility_range_end = 30.0
		if m.material_override is ShaderMaterial:           # fios brancos
			var f := m.material_override as ShaderMaterial
			f.set_shader_parameter("escuro", Color(0.42, 0.40, 0.37))
			f.set_shader_parameter("claro", Color(0.60, 0.58, 0.54))
			f.set_shader_parameter("cinza", Color(0.80, 0.78, 0.74))
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and not mat.resource_name in ["LioPele", "LioOlho", "LioOsso"]:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.metallic_specular = 0.22
	_anima = _corpo.find_child("AnimationPlayer")
	for n: String in ["quieto", "falando", "gesticula", "perto"]:
		_anima.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anima.play("quieto")
	var olhar := OlharSenhor.new()
	olhar.dono = self
	(_corpo.find_child("Skeleton3D") as Skeleton3D).add_child(olhar)
	_montar_luzes()
	_vapor = _sopa(TIGELA)
	_sopa_do_lio = _sopa(TIGELA_DO_LIO)


## O caldo na tigela, com o vapor subindo.
func _sopa(onde: Vector3) -> Node3D:
	var m := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 0.054
	d.bottom_radius = 0.050
	d.height = 0.006
	d.radial_segments = 28
	d.rings = 1
	m.mesh = d
	m.material_override = PecasLenha._material("caldo")
	m.position = onde
	m.layers = Mundo.CAMADA_CASA | Mundo.CAMADA_VIVA
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sala.add_child(m)
	m.add_child(Efeitos.vapor(Vector3(0, 0.02, 0), 0.13, 0.30, 0.30))
	return m


## Do fundo da lareira, de lado; e um fio de luz das velas da estante, atrás dele.
func _montar_luzes() -> void:
	for a: Array in [[Vector3(-1.78, 0.62, -1.18), CasaVelho.COR_FOGO, 1.9, 3.2, 1.0, true], [Vector3(-0.70, 1.95, -1.78), CasaVelho.COR_VELA, 0.55, 1.6, 1.0, false]]:
		var l := OmniLight3D.new()
		l.position = a[0]
		l.light_color = a[1]
		l.set_meta("energia", a[2])
		l.omni_range = a[3]
		l.omni_attenuation = a[4]
		l.light_size = 0.06
		l.light_cull_mask = CAMADA
		l.shadow_enabled = a[5] and not MateriaisCenario.leve
		l.shadow_caster_mask = CAMADA
		l.shadow_bias = 0.02
		l.light_volumetric_fog_energy = 0.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 9.0
		l.distance_fade_length = 3.0
		_sala.add_child(l)
		_luzes.append(l)


## quieto, falando, gesticula, perto (em laço); debruca e oferece (uma vez, e emendam em `depois`).
func faz(gesto: String, passa := 0.6, depois := "") -> void:
	_anima.play(gesto, passa)
	_anima.clear_queue()
	if depois != "":
		_anima.queue(depois)
	match gesto:
		"debruca", "perto":
			pende = 2.6
			embalo = 0.35
		_:
			pende = -1.0
			embalo = 1.5 if gesto == "quieto" else 0.8


func gesto() -> String:
	return _anima.current_animation


## Ele não está ali; a cadeira balança sozinha (`balanco`, em graus) e, na casa morta, só a tigela dele fumega.
func some(balanco := 4.2) -> void:
	vazia = true
	_corpo.visible = false
	pende = 0.0
	_pende = 0.0
	embalo = 0.0
	_embalo = balanco


## Deixa algo no assento, para balançar junto. O lugar dele está nas medidas da sala, com a cadeira parada.
func pousa(n: Node3D) -> void:
	n.reparent(_vai, false)
	n.transform = transform.affine_inverse() * n.transform


## A sopa dele continua quente depois que a casa morre, até alguém voltar ali.
func fumega(sim: bool) -> void:
	_fumega = sim


func volta() -> void:
	vazia = false
	_fumega = false
	_corpo.visible = true
	embalo = 1.5
	faz("quieto", 0.0)


func _process(dt: float) -> void:
	_fase += dt * ritmo * TAU
	_embalo = lerpf(_embalo, embalo if _sala.forca > 0.01 else 0.0, 1.0 - exp(-(0.16 if vazia else 1.6) * dt))
	_pende = lerpf(_pende, pende, 1.0 - exp(-1.7 * dt))
	var g := deg_to_rad(_pende + sin(_fase) * _embalo)
	# rola sobre a curva dos pés, sem escorregar
	var c := Vector3(0, RAIO, EIXO)
	_vai.transform = Transform3D(Basis(Vector3.RIGHT, g), c + Vector3(0, 0, RAIO * g)) * Transform3D(Basis(), -c)
	var s := sin(_fase)
	if _antes < 0.0 and s >= 0.0 and _embalo > 0.7 and _sala.forca + float(vazia) > 0.2:
		Sons.tocar("rangido", global_position + Vector3.UP * 0.3, -19.0 + _embalo * 2.0, 1.25)
	_antes = s
	var viva := _sala.forca * (1.0 + 0.10 * sin(_fase * 5.3) * sin(_fase * 3.1) + 0.05 * sin(_fase * 13.0))
	for l in _luzes:
		l.light_energy = l.get_meta("energia") * viva
		l.visible = _sala.forca > 0.01 and not vazia
	_corpo.visible = not vazia and _sala.forca > 0.01
	_vapor.visible = _fumega or _sala.forca > 0.3
	_sopa_do_lio.visible = _sala.forca > 0.3


class OlharSenhor extends SkeletonModifier3D:
	var dono: Senhor
	var _lado := 0.0
	var _alto := 0.0

	func _process_modification_with_delta(dt: float) -> void:
		var e := get_skeleton()
		var cab := e.find_bone("Head")
		var quer := Vector2.ZERO
		if is_instance_valid(dono.alvo):
			var d := e.global_transform.affine_inverse() * (dono.alvo.global_position + Vector3.UP * 1.25) - e.get_bone_global_pose(cab).origin
			quer = Vector2(clampf(atan2(d.x, d.z), -0.85, 0.85), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.10, 0.30))
		_lado = lerpf(_lado, quer.x, 1.0 - exp(-1.8 * dt))         # devagar: ele não tem pressa nenhuma
		_alto = lerpf(_alto, quer.y, 1.0 - exp(-1.8 * dt))
		for par: Array in [[e.find_bone("Neck"), 0.4], [cab, 0.6]]:
			var t := e.get_bone_global_pose(par[0])
			t.basis = Basis(Vector3.UP, _lado * par[1]) * Basis(Vector3.RIGHT, -_alto * par[1]) * t.basis
			e.set_bone_global_pose(par[0], t)

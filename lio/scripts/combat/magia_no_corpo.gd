## A magia das mãos incorporada: quando o Lio luta sem o cajado, veias acesas sobem dos dedos pelos braços e os olhos mudam.
## Nível 1: até o meio do antebraço. Nível 2: passa do cotovelo e solta brasas. Nível 3: chega ao ombro, com um aro de letras em cada pulso.
class_name MagiaNoCorpo
extends Node3D

const ATE := [0.55, 0.80, 1.08]
const OSSOS := ["MiddleProximal", "Hand", "LowerArm", "UpperArm"]

var combate: CombatComponent
var visual: Node3D                      ## o modelo; no caderno é a cópia que fica no palco
var parado := -1.0                      ## no caderno: força fixa, sem olhar para o combate
var _e: Skeleton3D
var _mat := ShaderMaterial.new()
var _pele: Array[MeshInstance3D] = []
var _olhos: Array[MeshInstance3D] = []
var _pulsos: Array[MeshInstance3D] = []
var _brasas: Array[GPUParticles3D] = []
var _forca := 0.0
var _vestido := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 60
	_e = visual.find_child("Skeleton3D", true, false)
	_mat.shader = preload("res://shaders/veias_luz.gdshader")
	_mat.set_shader_parameter("ruido", GiganteLuz._ruido())
	_mat.set_shader_parameter("cor", Poderes.MAOS.cor)
	for m: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, true):
		if not ["Olho", "Pelo", "Fio", "Cabelo", "Barba", "Franja"].any(func(x: String) -> bool: return x.to_lower() in m.name.to_lower()):
			_pele.append(m)
	for lado in 2:
		var o := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		o.mesh = q
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/luz.gdshader")
		s.set_shader_parameter("ruido", Caminhante.ruido())
		s.set_shader_parameter("cor", Poderes.MAOS.cor)
		o.material_override = s
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.top_level = true
		add_child(o)
		_olhos.append(o)
		var p := MeshInstance3D.new()
		p.mesh = RodasLuz.aro(0.35)
		p.material_override = RodasLuz.material(Poderes.MAOS.cor, 2.0, 0.06)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.top_level = true
		add_child(p)
		_pulsos.append(p)
		var b := Efeitos.particulas(Vector3.ZERO, 26 if not MateriaisCenario.leve else 8, 0.9, Vector2(0.008, 0.008), Color(1.0, 0.72, 0.30), Color(1.0, 0.25, 0.04, 0.0), 0.18, 0.05, 6.0, Vector3(0, 0.8, 0))
		b.top_level = true
		b.local_coords = false
		b.preprocess = 0.0
		b.emitting = false
		add_child(b)
		_brasas.append(b)


## A pele só leva a camada de luz enquanto ela existe: a aura do Mago de Luz usa o mesmo lugar.
func _veste(sim: bool) -> void:
	if sim == _vestido:
		return
	_vestido = sim
	for m in _pele:
		if is_instance_valid(m) and (sim or m.material_overlay == _mat):
			m.material_overlay = _mat if sim else null


func _process(dt: float) -> void:
	var alvo := parado
	var nivel := Progresso.nivel_da("maos")
	if parado < 0.0:
		var lio := combate.lio
		var comum := combate.especial.fase == EspecialLuz.F.COMUM
		alvo = 0.0
		if Progresso.maos and comum and combate.arma == "maos":
			var conjura := lio.estados.atual == PlayerStateMachine.State.CAST
			alvo = 1.35 if conjura else 1.0 if lio.encarando(10.0) != null or combate._golpe != "" else 0.30
		if not comum:
			_forca = 0.0
	_forca = lerpf(_forca, alvo, 1.0 - exp(-4.0 * dt))
	var acesa := _forca > 0.02
	_veste(acesa)
	for i in 2:
		_olhos[i].visible = acesa
		_pulsos[i].visible = acesa and nivel == 3
		_brasas[i].emitting = acesa and nivel >= 2 and _forca > 0.6
	if not acesa:
		return
	var treme := 0.90 + 0.10 * sin(Time.get_ticks_msec() * 0.013)
	_mat.set_shader_parameter("forca", _forca * treme * (0.75 + 0.35 * nivel))
	_mat.set_shader_parameter("ate", ATE[nivel - 1])
	var pontos := PackedVector3Array()
	for i in 2:
		var lado: String = ["Left", "Right"][i]
		for o: String in OSSOS:
			pontos.append(_osso(lado + o))
		var olho := _osso(lado + "Eye") + (_e.global_basis * _e.get_bone_global_pose(_e.find_bone("Head")).basis.z).normalized() * 0.022
		_olhos[i].global_transform = Transform3D(Basis().scaled(Vector3.ONE * [0.075, 0.105, 0.15][nivel - 1]), olho)
		(_olhos[i].material_override as ShaderMaterial).set_shader_parameter("forca", _forca * treme * [0.45, 0.65, 0.95][nivel - 1])
		var pulso := pontos[i * 4 + 1]
		var ao_longo := (pontos[i * 4 + 2] - pulso).normalized()
		_brasas[i].global_position = pulso
		if nivel == 3:
			var gira := Time.get_ticks_msec() * 0.0016 * (1 if i == 0 else -1)
			_pulsos[i].global_transform = Transform3D((Basis(Quaternion(Vector3.UP, ao_longo)) * Basis(Vector3.UP, gira)).scaled(Vector3.ONE * 0.105), pulso + ao_longo * 0.05)
			(_pulsos[i].material_override as ShaderMaterial).set_shader_parameter("forca", 0.9 * _forca * treme)
	_mat.set_shader_parameter("pontos", pontos)


func _osso(nome: String) -> Vector3:
	return _e.global_transform * _e.get_bone_global_pose(_e.find_bone(nome)).origin

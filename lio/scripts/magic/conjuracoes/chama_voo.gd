## A Chama em voo: a cabeça de fogo, as letras que rodam em volta dela, a cauda de fitas e os sopros que ficam queimando no caminho.
class_name ChamaVoo
extends Node3D

signal bateu(onde: Vector3, normal: Vector3)

const VELOCIDADE := 17.0
const ALCANCE := 26.0
const RAIO := 2.6                       ## quem está perto do estouro também queima

var alvo: Node3D
var dono: CollisionObject3D
var dano := 34.0
var rumo := Vector3.FORWARD
var tamanho := 1.0
var _peca := PecaConjurada.new()
var _fogo := FogoFolha.new()
var _nucleo := MeshInstance3D.new()
var _luz := OmniLight3D.new()
var _brasas: GPUParticles3D
var _sopros: Array[FogoFolha] = []
var _t := 0.0
var _andou := 0.0
var _proximo := 0.0
var _apaga := 0.0


static func lancar(pai: Node, de: Vector3, para: Vector3, quem: CollisionObject3D, mira: Node3D, forca := 34.0) -> ChamaVoo:
	var v := ChamaVoo.new()
	v.dono = quem
	v.alvo = mira
	v.dano = forca
	v.rumo = (para - de).normalized()
	v.position = de
	pai.add_child(v)
	return v


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_peca.cor = ChamaConjurada.COR
	_peca.montar("chama_voo", 0.0, 1.6, true)
	add_child(_peca)
	for k: String in ["Anel", "Fita"]:
		_peca.luz(k, 1.0)
	_peca.fita(1.6, -0.4)
	_fogo.montar("voo", 0.50, ChamaConjurada.COR, 3)
	_fogo.mat.set_shader_parameter("fumo", 0.35)
	add_child(_fogo)
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/luz.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("cor", ChamaConjurada.COR)
	s.set_shader_parameter("forca", 0.55)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.8
	q.material = s
	_nucleo.mesh = q
	_nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_nucleo)
	_luz.light_color = Color(1.0, 0.50, 0.18)
	_luz.omni_range = 10.0
	_luz.omni_attenuation = 1.2
	_luz.shadow_enabled = PecaConjurada.ultra()
	_luz.light_volumetric_fog_energy = 1.3
	add_child(_luz)
	_brasas = ChamaConjurada.brasas(200 if PecaConjurada.ultra() else 40, 1.1, 0.9, 0.12, Vector3(0, 0.3, 0), 0.005)
	add_child(_brasas)
	_vira()


func _vira() -> void:
	# +Z da peça é a frente do voo
	global_basis = Basis.looking_at(-rumo, Vector3.UP if absf(rumo.y) < 0.95 else Vector3.RIGHT)
	_fogo.mat.set_shader_parameter("rumo", -rumo)


func _process(dt: float) -> void:
	_t += dt
	for s in _sopros.duplicate():
		s.tocar(dt * 1.25, clampf(1.0 - (s.quadro - 9.0) / 24.0, 0.0, 1.0))
		s.global_position += Vector3.UP * 0.35 * dt
		if s.quadro > 33.0:
			_sopros.erase(s)
			s.queue_free()
	if _apaga > 0.0:
		_apaga -= dt
		_luz.light_energy = 0.0
		if _apaga <= 0.0:
			queue_free()
		return
	_peca.passa(dt)
	_fogo.tocar(dt)
	var k := smoothstep(0.0, 0.14, _t)
	_fogo.scale = Vector3.ONE * lerpf(0.35, 1.0, k) * tamanho
	_peca.scale = Vector3.ONE * lerpf(0.4, 1.0, k) * tamanho
	_fogo.forca(1.0)
	_luz.light_energy = 2.6 * (1.0 + 0.2 * sin(_t * 41.0) * sin(_t * 17.0))


func _physics_process(dt: float) -> void:
	if _apaga > 0.0:
		return
	if is_instance_valid(alvo) and alvo.is_inside_tree():
		var d := alvo.global_position + Vector3.UP * 1.05 - global_position
		if d.length() > 0.8:
			rumo = rumo.slerp(d.normalized(), 1.0 - exp(-4.0 * dt)).normalized()
	var passo := rumo * VELOCIDADE * dt
	var r := PhysicsRayQueryParameters3D.create(global_position, global_position + passo * 1.7, 1 | 4)
	if dono:
		r.exclude = [dono.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	if h:
		_bate(h.position, h.normal)
		return
	global_position += passo
	_vira()
	_andou += passo.length()
	_proximo -= passo.length()
	if _proximo <= 0.0:
		_sopro()
		_proximo = 0.42 if PecaConjurada.ultra() else 1.3
	if _andou > ALCANCE:
		_bate(global_position, Vector3.UP)


## Um pedaço do fogo que fica para trás, incha e se apaga em fumaça.
func _sopro() -> void:
	var s := FogoFolha.new()
	s.montar("estouro", randf_range(0.10, 0.15) * tamanho, ChamaConjurada.COR)
	s.top_level = true
	add_child(s)
	s.global_position = global_position - rumo * 0.35 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.07
	s.quadro = 5.0
	s.mat.set_shader_parameter("fumo", 0.4)
	s.mat.set_shader_parameter("rumo", (Vector3.UP - rumo * 0.7).normalized())
	s.mat.set_shader_parameter("brilho", 2.0)
	s.tocar(0.0)
	_sopros.append(s)


func _bate(p: Vector3, normal: Vector3) -> void:
	_apaga = 1.2
	for n: Node3D in [_peca, _fogo, _nucleo]:
		n.hide()
	_brasas.emitting = false
	ChamaEstouro.criar(get_parent(), p, tamanho)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var d := (a.global_position + Vector3.UP).distance_to(p)
		if d < RAIO * tamanho:
			a.levar_golpe("chama", global_position - rumo, roundi(dano * lerpf(1.0, 0.5, smoothstep(0.9, RAIO * tamanho, d))), {"arma": "cajado", "postura": 2.6, "empurra": 4.5, "poder": "chama", "feitico": true})
	bateu.emit(p, normal)

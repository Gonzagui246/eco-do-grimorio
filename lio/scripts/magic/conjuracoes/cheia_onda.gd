## A onda da Travessia: levanta, corre com o lábio se enrolando e se quebra numa coroa de água.
## A forma e as gotas vêm animadas do Blender (cheia_onda.glb e cheia_quebra.glb); aqui ela anda pelo chão, com a luz dela.
class_name CheiaOnda
extends Node3D

signal andou(passo: float)
signal quebrou(onde: Vector3)

const COR := Color(0.08, 0.80, 0.74)
const VEL := 11.5
const DURA := 1.9                       ## a animação do arquivo; ela corre conforme a onda avança
const LARGURA := 3.2
const ALTURA := 1.5

var rumo := Vector3.FORWARD
var longe := 9.0
var larg := LARGURA
var alto := ALTURA
var andado := 0.0
var _t := 0.0
var _peca := PecaConjurada.new()
var _luz := OmniLight3D.new()
var _espuma: GPUParticles3D
var _ultima := 0.0


static func criar(pai: Node, p: Vector3, d: Vector3, ate: float, largura: float, altura: float) -> CheiaOnda:
	var o := CheiaOnda.new()
	o.rumo = d
	o.longe = ate
	o.larg = largura
	o.alto = altura
	o.position = p
	pai.add_child(o)
	return o


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var u := PecaConjurada.ultra()
	basis = Basis(Vector3.UP, atan2(rumo.x, rumo.z))
	_peca.cor = COR
	_peca.montar("cheia_onda")
	_peca.scale = Vector3(larg / LARGURA, alto / ALTURA, lerpf(1.0, alto / ALTURA, 0.7))
	add_child(_peca)
	_peca.materiais.Agua.set_shader_parameter("grao", Vector2(larg / LARGURA, 1.0))
	_luz.light_color = Color(0.20, 0.95, 0.88)
	_luz.omni_range = 5.0 + larg
	_luz.omni_attenuation = 1.1
	_luz.shadow_enabled = u
	_luz.light_volumetric_fog_energy = 1.0
	_luz.position = Vector3(0, alto * 0.55, 0.9)
	add_child(_luz)
	_espuma = MaoConjurada.po_de_luz(Color(0.55, 0.95, 0.92), 320 if u else 50, 0.7, 1.6, 0.5, Vector3(0, -5.0, 0), 0.009)
	(_espuma.process_material as ParticleProcessMaterial).emission_shape_scale = Vector3(larg * 0.85, 0.3, 0.5)
	_espuma.local_coords = true
	_espuma.position = Vector3(0, alto * 0.85, 0.35)
	add_child(_espuma)
	_anima(0.0)


func _anima(k: float) -> void:
	_peca.ir(DURA * pow(k, 0.9))
	for m: String in ["Agua", "Gota"]:
		if _peca.materiais.has(m):
			_peca.materiais[m].set_shader_parameter("some", _peca.ctl("some") if m == "Agua" else 0.0)
			_peca.materiais[m].set_shader_parameter("relogio", _t)
	_peca.luz("Anel", _peca.ctl("aneis"))
	_peca.luz("Fita", 0.75)
	_peca.fita(_peca.ctl("fita_ponta"), _peca.ctl("fita_cauda"))
	_luz.light_energy = 2.4 * _peca.ctl("luz")


func _physics_process(dt: float) -> void:
	_t += dt
	var passo := VEL * dt * (0.45 + 0.55 * smoothstep(0.0, 0.25, _t))
	var p := global_position + Vector3.UP * 0.9
	var parede := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + rumo * (passo + 0.6), 1))
	global_position = Feitico.chao(self, global_position + rumo * passo)
	andado += passo
	andou.emit(passo)
	_anima(clampf(andado / longe, 0.0, 1.0) * 0.86)
	if andado - _ultima > 1.3:
		_ultima = andado
		Sopro.bater(global_position, larg * 0.8, 1.3)
		FogoFolha.poeira(get_parent(), global_position - rumo * 0.5, 0.15 * larg, Color(0.10, 0.34, 0.34), Color(0.22, 0.30, 0.32), 0.30, 1.4)
	if parede or andado >= longe:
		set_physics_process(false)
		_quebra()


func _quebra() -> void:
	quebrou.emit(global_position)
	CheiaQuebra.criar(get_parent(), global_position + rumo * 0.4, clampf(sqrt(larg / LARGURA * alto / ALTURA), 0.9, 2.0))
	_espuma.emitting = false
	var t := create_tween()             # o que sobra da onda se rasga por cima da coroa
	t.tween_method(func(k: float) -> void:
		_t += get_process_delta_time()
		_anima(lerpf(0.86, 1.0, k)), 0.0, 1.0, 0.22)
	t.tween_property(_luz, "light_energy", 0.0, 0.1)
	t.tween_callback(_peca.hide)
	t.tween_interval(0.7)
	t.tween_callback(queue_free)

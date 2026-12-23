## A Chama, do primeiro calor na palma ao estouro. Corpo, dedos, fogo, letras e fitas vêm animados do Blender (blender/conjuracoes/);
## aqui se prende a peça à mão, se acendem as luzes e se manda o fogo embora quando a animação empurra.
class_name ChamaConjurada
extends Node3D

signal soltou(de: Vector3, rumo: Vector3)

const COR := Color(1.0, 0.40, 0.09)
const SOLTA := 2.06                     ## os instantes de lio_chama.py, em segundos da animação inteira
const FIM := 3.8

var peca := PecaConjurada.new()
var _fogo := FogoFolha.new()
var _luz := OmniLight3D.new()
var _calor := OmniLight3D.new()
var _brasas: GPUParticles3D
var _fumo: GPUParticles3D
var _esq: Skeleton3D
var _visual: Node3D
var _mao: int
var _dedo: int
var _ind: int
var _min: int
var _normal := Vector3.UP
var _antes := Vector3.INF
var _arrasto := Vector3.ZERO
var _foi := false


## `visual` = o corpo do Lio (frente = +Z dele). `comeco` e `ritmo` são os mesmos com que o corpo toca a animação.
static func criar(pai: Node, visual: Node3D, esqueleto: Skeleton3D, comeco := 0.0, ritmo := 1.0) -> ChamaConjurada:
	var c := ChamaConjurada.new()
	c._visual = visual
	c._esq = esqueleto
	c.peca.cor = COR
	c.peca.montar("chama_mao", comeco, ritmo)
	pai.add_child(c)
	return c


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 50                # depois do corpo: a mão já está no lugar deste quadro
	_mao = _esq.find_bone("LeftHand")
	_dedo = _esq.find_bone("LeftMiddleProximal")
	_ind = _esq.find_bone("LeftIndexProximal")
	_min = _esq.find_bone("LeftLittleProximal")
	add_child(peca)
	_fogo.montar("mao", 0.31, COR, 2)
	add_child(_fogo)
	_luz.light_color = Color(1.0, 0.50, 0.19)
	_luz.omni_range = 7.5
	_luz.omni_attenuation = 1.25
	_luz.shadow_enabled = PecaConjurada.ultra()
	_luz.light_volumetric_fog_energy = 1.2
	add_child(_luz)
	_calor.light_color = Color(1.0, 0.36, 0.10)
	_calor.omni_range = 0.34
	add_child(_calor)
	var u := PecaConjurada.ultra()
	_brasas = brasas(110 if u else 26, 1.3, 0.45, 0.07, Vector3(0, 0.9, 0))
	add_child(_brasas)
	_fumo = Caminhante.fumaca(10 if u else 4, 0.03)
	_fumo.one_shot = false
	_fumo.emitting = false
	add_child(_fumo)
	_segue(0.0)


## Brasas que sobem rodando com o ar quente e esfriam de amarelo a vermelho.
static func brasas(n: int, vida: float, vel: float, raio: float, puxa: Vector3, tam := 0.0035) -> GPUParticles3D:
	var g := Efeitos.particulas(Vector3.ZERO, n, vida, Vector2(tam, tam * 3.6), Color(1.0, 0.50, 0.14), Color(1.0, 0.14, 0.02, 0.0), vel, raio, 1.7, puxa)
	g.local_coords = false
	g.preprocess = 0.0
	g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	var m: ParticleProcessMaterial = g.process_material
	m.turbulence_noise_strength = 1.6
	m.turbulence_noise_scale = 2.6
	m.turbulence_influence_min = 0.06
	m.turbulence_influence_max = 0.22
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.lifetime_randomness = 0.6
	g.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	return g


func _osso(i: int) -> Vector3:
	return _esq.global_transform * _esq.get_bone_global_pose(i).origin


func _segue(dt: float) -> void:
	var palma := _osso(_mao).lerp(_osso(_dedo), 0.85)
	var n := (_osso(_ind) - _osso(_min)).cross(_osso(_dedo) - _osso(_mao)).normalized()
	if n.dot(_visual.global_basis.z + Vector3.UP * 1.2) < 0.0:             # a palma, não as costas da mão
		n = -n
	_normal = n if dt == 0.0 else _normal.slerp(n, 1.0 - exp(-16.0 * dt)).normalized()
	global_position = palma + _normal * 0.165
	global_basis = _visual.global_basis.orthonormalized()
	if _antes != Vector3.INF and dt > 0.0:
		_arrasto = _arrasto.lerp(((_antes - global_position) / dt * 0.075).limit_length(0.34), 1.0 - exp(-10.0 * dt))
	_antes = global_position
	_fogo.global_position = palma + _normal * 0.045
	_calor.global_position = palma + _normal * 0.07


func _process(dt: float) -> void:
	var viva := peca.passa(dt)
	_segue(dt)
	_fogo.tocar(dt)
	var f := peca.ctl("fogo")
	_fogo.forca(f)
	_fogo.scale = Vector3.ONE * maxf(0.02, peca.ctl("fogo_tam"))
	_fogo.mat.set_shader_parameter("arrasto", _arrasto + Vector3(sin(peca.t * 5.1), 0, cos(peca.t * 4.3)) * 0.02)
	_fogo.mat.set_shader_parameter("rumo", (Vector3.UP + _arrasto * 1.2).normalized())
	var a := peca.ctl("aneis")
	for k: String in ["Anel", "Fio", "Selo"]:
		peca.luz(k, a * (0.8 if k == "Selo" else 1.0))
	peca.luz("tiro", peca.ctl("tiro"))
	peca.luz("Fita", 0.9)
	peca.fita(peca.ctl("fita_ponta"), peca.ctl("fita_cauda"))
	_luz.light_energy = 1.7 * peca.ctl("luz")
	_calor.light_energy = 1.6 * peca.ctl("calor")
	var b := peca.ctl("brasas")
	_brasas.emitting = b > 0.05
	_brasas.amount_ratio = clampf(b, 0.05, 1.0)
	_fumo.emitting = peca.ctl("fumo") > 0.3
	if not _foi and peca.t >= SOLTA:
		_foi = true
		_empurra()
	if not viva:
		queue_free()


func _empurra() -> void:
	var d := _visual.global_basis.z.normalized()
	var p := _osso(_dedo) + d * 0.25
	var pai: Node3D = get_parent()
	EfeitosGolpe.clarao(pai, p, COR, 0.9, 2.0, 0.16)
	EfeitosGolpe.faiscas(pai, p, d, COR, 60, 11.0, 0.009, 28.0)
	EfeitosGolpe.ar(pai, p + d * 0.4, 1.9, COR, 0.35, 1.1)
	soltou.emit(p, d)


## A esquiva, a queda ou um golpe levado cortam o gesto: o fogo que ainda está na mão se apaga.
func mudou_o_estado(_de: int, para: int) -> void:
	if peca.t < SOLTA and para != PlayerStateMachine.State.CAST:
		queue_free()

## O círculo do Peso: o chão se parte em placas que sobem com a fenda acesa por baixo, tudo fica no ar e desaba de uma vez.
## Placas, pedras, letras, selos e fios vêm animados do Blender (peso_campo.glb); aqui, as luzes, a poeira e a marca que fica.
class_name PesoCampo
extends Node3D

signal caiu

const COR := Color(0.20, 0.44, 1.0)
const CAI := 1.36                       ## os instantes de conjuras_malhas.py
const BAQUE := 1.47
const RAIO := 3.9                       ## o do arquivo; outros raios saem dele por escala

var raio := RAIO
var ritmo := 1.0                        ## até a queda; depois tudo corre no tempo normal
var _peca := PecaConjurada.new()
var _luz := OmniLight3D.new()
var _alto := OmniLight3D.new()          ## desce com o selo de cima e mostra as placas
var _po: GPUParticles3D
var _caiu := false


static func criar(pai: Node, p: Vector3, r := RAIO, vel := 1.0) -> PesoCampo:
	var c := PesoCampo.new()
	c.raio = r
	c.ritmo = vel
	c.position = p
	pai.add_child(c)
	return c


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var u := PecaConjurada.ultra()
	var k := raio / RAIO
	_peca.cor = COR
	_peca.montar("peso_campo", 0.0, ritmo)
	_peca.scale = Vector3(k, sqrt(k), k)
	add_child(_peca)
	_luz.light_color = Color(0.30, 0.52, 1.0)
	_luz.omni_range = raio * 2.3
	_luz.omni_attenuation = 1.1
	_luz.shadow_enabled = u
	_luz.light_volumetric_fog_energy = 1.1
	_luz.position.y = 0.55
	add_child(_luz)
	_alto.light_color = Color(0.55, 0.70, 1.0)
	_alto.omni_range = raio * 2.0
	_alto.omni_attenuation = 0.9
	add_child(_alto)
	_po = MaoConjurada.po_de_luz(COR, 260 if u else 50, 1.6, 0.5, raio * 0.75, Vector3(0, 1.9, 0), 0.006)
	(_po.process_material as ParticleProcessMaterial).emission_shape_scale = Vector3(1, 0.08, 1)
	_po.position.y = 0.1
	add_child(_po)
	EfeitosGolpe.poeira(get_parent(), position, raio, 12, 0.6)
	Sopro.bater(position, raio * 1.4, 0.7)
	_process(0.0)


func _process(dt: float) -> void:
	_peca.ritmo = ritmo if _peca.t < BAQUE else 1.0
	var viva := _peca.passa(dt)
	_peca.luz("Selo", _peca.ctl("selo") * 0.8)
	_peca.luz("Anel", _peca.ctl("aneis"))
	_peca.luz("fenda", _peca.ctl("fenda"))
	_peca.luz("Fita", 0.9)
	_peca.fita(_peca.ctl("fita_ponta"), _peca.ctl("fita_cauda"))
	_luz.light_energy = 2.6 * _peca.ctl("luz")
	var no_ar := smoothstep(0.1, 1.0, _peca.t) * (1.0 - smoothstep(CAI, BAQUE, _peca.t))
	_alto.position.y = 0.8 + 3.4 * no_ar
	_alto.light_energy = 3.2 * no_ar + 1.4 * _peca.ctl("luz") * float(_peca.t >= CAI)
	_po.emitting = _peca.t < CAI
	if not _caiu and _peca.t >= BAQUE:
		_caiu = true
		_desaba()
		caiu.emit()
	if not viva:
		queue_free()


func _desaba() -> void:
	var pai: Node3D = get_parent()
	var u := PecaConjurada.ultra()
	var k := raio / RAIO
	FogoFolha.poeira(pai, position + Vector3.UP * 0.05, 1.7 * k, COR, Color(0.42, 0.40, 0.38), 1.0)
	for i in (4 if u else 0):               # nuvens menores na beira, para o anel ter volume de qualquer lado
		var a := TAU * (i + randf() * 0.6) / 4.0
		FogoFolha.poeira(pai, position + Vector3(cos(a), 0, sin(a)) * raio * 0.72, randf_range(0.55, 0.85) * k, COR, Color(0.40, 0.38, 0.36), 0.9, randf_range(0.7, 0.95))
	EfeitosGolpe.clarao(pai, position + Vector3.UP * 0.4, COR, raio * 1.3, 5.0, 0.30)
	EfeitosGolpe.marca(pai, position, raio, COR, 1.0, 30.0)
	EfeitosGolpe.entulho(pai, position, 8, 4.6, 0.11)
	EfeitosGolpe.faiscas(pai, position + Vector3.UP * 0.15, Vector3.UP, COR, 110 if u else 30, 8.0, 0.010, 82.0)
	EfeitosGolpe.ar(pai, position + Vector3.UP * 0.8, 10.0 * k, COR, 0.6, 1.4)
	Sopro.bater(position, raio * 2.2, 1.7)
	Sons.tocar("peso_bate", position, 5.0)

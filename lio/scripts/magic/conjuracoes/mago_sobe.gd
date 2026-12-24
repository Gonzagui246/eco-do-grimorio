## O Lio virando o Mago de Luz: selos e andares de letras que sobem do chão, a luz que entra no peito, o estouro e as asas riscadas no ar.
## Vem animado do Blender (mago_sobe.glb), com o crescimento já dentro dele; o corpo gigante é o de GiganteLuz.
class_name MagoSobe
extends Node3D

signal estourou

const COR := GiganteLuz.COR
const SOLTA := 1.62                     ## os instantes de conjuras_malhas.py
const CRESCE := 1.0                     ## segundos do corpo crescendo depois do estouro

var peca := PecaConjurada.new()
var _visual: Node3D
var _ritmo := 1.0
var _luz := OmniLight3D.new()
var _po: GPUParticles3D
var _foi := false


static func criar(pai: Node, visual: Node3D, comeco := 0.0, ritmo := 1.0) -> MagoSobe:
	var m := MagoSobe.new()
	m._visual = visual
	m._ritmo = ritmo
	m.peca.cor = COR
	m.peca.montar("mago_sobe", comeco, ritmo)
	pai.add_child(m)
	return m


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 50
	add_child(peca)
	var u := PecaConjurada.ultra()
	_luz.light_color = Color(1.0, 0.76, 0.38)
	_luz.omni_range = 13.0
	_luz.omni_attenuation = 1.1
	_luz.shadow_enabled = u
	_luz.light_volumetric_fog_energy = 1.2
	add_child(_luz)
	_po = MaoConjurada.po_de_luz(COR, 300 if u else 60, 1.7, 0.4, 1.7, Vector3(0, 1.6, 0), 0.006)
	(_po.process_material as ParticleProcessMaterial).emission_shape_scale = Vector3(1, 0.1, 1)
	_po.position.y = 0.1
	add_child(_po)
	_process(0.0)


func _process(dt: float) -> void:
	peca.ritmo = _ritmo if peca.t < SOLTA else 1.0
	var viva := peca.passa(dt)
	global_position = _visual.global_position
	global_basis = Basis(_visual.global_basis.get_rotation_quaternion())
	peca.luz("Selo", 0.75 * peca.ctl("selo"))
	peca.luz("Anel", 0.85 * peca.ctl("aneis"))
	peca.luz("Fita", 0.85)
	peca.luz("Asa", 1.0)
	peca.luz("Raio", 0.9)
	for f: Array in [["Fita", "fita"], ["Asa", "asa"], ["Raio", "raio"]]:
		peca.fita(peca.ctl(f[1] + "_ponta"), peca.ctl(f[1] + "_cauda"), f[0])
	_luz.light_energy = 1.9 * peca.ctl("luz")
	_luz.position = Vector3(0.35, 1.0, 1.15) if peca.t < SOLTA else Vector3(0, 2.2, 0.6)          # diante dele, para o rosto aparecer
	_po.emitting = peca.ctl("po") > 0.05
	if not _foi and peca.t >= SOLTA:
		_foi = true
		_estoura()
		estourou.emit()
	if not viva:
		queue_free()


func _estoura() -> void:
	var pai: Node3D = get_parent()
	var p := global_position
	var u := PecaConjurada.ultra()
	EfeitosGolpe.coluna(pai, p, 1.5, 14.0, COR, 1.0)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.4, COR, 4.6, 6.0, 0.45)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP * 1.0, Vector3.UP, COR, 200 if u else 40, 10.0, 0.011, 85.0)
	EfeitosGolpe.marca(pai, p, 3.4, COR, 1.0, 24.0)
	FogoFolha.poeira(pai, p + Vector3.UP * 0.05, 1.5, COR, Color(0.22, 0.20, 0.17), 0.55, 0.8)
	for i in (4 if u else 0):
		var a := TAU * (i + randf() * 0.5) / 4.0
		FogoFolha.poeira(pai, p + Vector3(cos(a), 0.02, sin(a)) * 2.3, randf_range(0.6, 0.9), COR, Color(0.22, 0.20, 0.17), 0.5, randf_range(0.7, 0.9))
	Sopro.bater(p, 9.0, 1.7)

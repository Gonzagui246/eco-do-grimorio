## O que nasce na mão (ou na boca) do Lio enquanto ele conjura. As peças vêm animadas do Blender; aqui se prendem ao corpo e se acendem.
## `soltou` avisa o instante em que o efeito passa a existir no mundo.
class_name MaoConjurada
extends Node3D

signal soltou(de: Vector3, rumo: Vector3)

## quando = instante do `soltou`, em segundos da animação inteira (blender/conjuracoes/lio_conjuras.py); estala = o do clarão, se for outro.
const FICHAS := {
	"peso": {"peca": "peso_mao", "cor": Color(0.20, 0.44, 1.0), "quando": 0.78, "estala": 2.14, "onde": "palma", "longe": 0.10},
	"cheia": {"peca": "cheia_mao", "cor": Color(0.10, 0.85, 0.78), "quando": 1.66, "estala": 1.66, "onde": "palma", "longe": 0.12},
	"voz": {"peca": "voz_mao", "cor": Color(1.0, 0.70, 0.28), "quando": 1.48, "estala": 1.48, "onde": "boca", "longe": 0.0},
}

var peca := PecaConjurada.new()
var quando := 0.0
var _ficha := {}
var _luz := OmniLight3D.new()
var _po: GPUParticles3D
var _esq: Skeleton3D
var _visual: Node3D
var _mao: int
var _dedo: int
var _ind: int
var _min: int
var _cabeca: int
var _normal := Vector3.UP
var _foi := false
var _estalou := false


## `visual` = o corpo do Lio (frente = +Z dele). `comeco` e `ritmo` são os mesmos com que o corpo toca a animação.
static func criar(qual: String, pai: Node, visual: Node3D, esqueleto: Skeleton3D, comeco := 0.0, ritmo := 1.0) -> MaoConjurada:
	var c := MaoConjurada.new()
	c._ficha = FICHAS[qual]
	c._visual = visual
	c._esq = esqueleto
	c.quando = c._ficha.quando
	c.peca.cor = c._ficha.cor
	c.peca.montar(c._ficha.peca, comeco, ritmo)
	pai.add_child(c)
	return c


## No combate: presa ao Lio de quem conjura, e se apaga se o gesto for cortado.
static func na_luta(qual: String, m: MagicComponent, comeco: float, ritmo: float) -> MaoConjurada:
	var visual: Node3D = m.lio.get_node("VisualRoot")
	var c := criar(qual, m.lio.get_parent(), visual, visual.find_child("Skeleton3D", true, false), comeco, ritmo)
	m.lio.estados.mudou.connect(c.mudou_o_estado)
	return c


func _prende() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 50                # depois do corpo: a mão já está no lugar deste quadro
	_mao = _esq.find_bone("LeftHand")
	_dedo = _esq.find_bone("LeftMiddleProximal")
	_ind = _esq.find_bone("LeftIndexProximal")
	_min = _esq.find_bone("LeftLittleProximal")
	_cabeca = _esq.find_bone("Head")


func _ready() -> void:
	_prende()
	add_child(peca)
	_luz.light_color = _ficha.cor
	_luz.omni_range = 6.5
	_luz.omni_attenuation = 1.25
	_luz.shadow_enabled = PecaConjurada.ultra()
	_luz.light_volumetric_fog_energy = 1.1
	add_child(_luz)
	_po = po_de_luz(_ficha.cor, 90 if PecaConjurada.ultra() else 22, 1.2, 0.35, 0.16)
	add_child(_po)
	_process(0.0)


## Grãos de luz que rodam no ar, da cor do poder.
static func po_de_luz(cor: Color, n: int, vida: float, vel: float, raio: float, puxa := Vector3(0, 0.5, 0), tam := 0.0035) -> GPUParticles3D:
	var g := ChamaConjurada.brasas(n, vida, vel, raio, puxa, tam)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([cor.lerp(Color.WHITE, 0.45), Color(cor, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	(g.process_material as ParticleProcessMaterial).color_ramp = gt
	return g


func _osso(i: int) -> Vector3:
	return _esq.global_transform * _esq.get_bone_global_pose(i).origin


## O meio da palma; `_normal` fica sendo para onde ela olha.
func _palma(dt: float) -> Vector3:
	var n := (_osso(_ind) - _osso(_min)).cross(_osso(_dedo) - _osso(_mao)).normalized()
	if n.dot(_visual.global_basis.z + Vector3.UP * 1.2) < 0.0:             # a palma, não as costas da mão
		n = -n
	_normal = n if dt == 0.0 else _normal.slerp(n, 1.0 - exp(-16.0 * dt)).normalized()
	return _osso(_mao).lerp(_osso(_dedo), 0.85)


func _process(dt: float) -> void:
	var viva := peca.passa(dt)
	global_basis = _visual.global_basis.orthonormalized()
	if _ficha.onde == "boca":
		global_position = _osso(_cabeca) + global_basis.z * 0.13 + Vector3.UP * 0.02
	else:
		global_position = _palma(dt) + Vector3.UP * float(_ficha.longe)
	var a := peca.ctl("aneis")
	for k: String in ["Anel", "Fio", "Selo"]:
		peca.luz(k, a * (0.8 if k == "Selo" else 1.0))
	peca.luz("tiro", peca.ctl("tiro"))
	peca.luz("Fita", 0.9)
	peca.fita(peca.ctl("fita_ponta"), peca.ctl("fita_cauda"))
	_luz.light_energy = 1.8 * peca.ctl("luz")
	var b := peca.ctl("po")
	_po.emitting = b > 0.05
	_po.amount_ratio = clampf(b, 0.05, 1.0)
	if not _estalou and peca.t >= _ficha.estala:
		_estalou = true
		_estala()
	if not _foi and peca.t >= quando:
		_foi = true
		soltou.emit(global_position, _visual.global_basis.z.normalized())
	if not viva:
		queue_free()


func _estala() -> void:
	var d := _visual.global_basis.z.normalized()
	var pai: Node3D = get_parent()
	EfeitosGolpe.clarao(pai, global_position + d * 0.15, _ficha.cor, 0.9, 1.8, 0.16)
	EfeitosGolpe.faiscas(pai, global_position, Vector3.DOWN if _ficha.peca == "peso_mao" else d, _ficha.cor, 50, 9.0, 0.008, 34.0)
	EfeitosGolpe.ar(pai, global_position + d * 0.3, 1.9, _ficha.cor, 0.35, 1.1)


## A esquiva, a queda ou um golpe levado cortam o gesto: o que ainda está na mão se apaga.
func mudou_o_estado(_de: int, para: int) -> void:
	if peca.t < quando and para != PlayerStateMachine.State.CAST:
		queue_free()

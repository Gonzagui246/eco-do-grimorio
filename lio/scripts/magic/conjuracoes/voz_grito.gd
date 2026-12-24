## O grito: frentes de ar que correm até `longe`, com letras, cordas que vibram, fitas em funil e o que estava no chão indo junto.
## Tudo vem animado do Blender (voz_grito.glb), da boca para +Z; aqui, a luz que corre com ele, o ar e a poeira.
class_name VozGrito
extends Node3D

const COR := Color(1.0, 0.66, 0.22)
const LONGE := 10.0                     ## o do arquivo; mais longe sai por escala
const CHEGA := 0.62                     ## segundos até lá

var longe := LONGE
var _peca := PecaConjurada.new()
var _luz := OmniLight3D.new()
var _boca := OmniLight3D.new()
var _pe := 1.35                         ## altura da boca
var _poeiras := 0


static func criar(pai: Node, boca: Vector3, chao: float, d: Vector3, ate := LONGE) -> VozGrito:
	var v := VozGrito.new()
	v.longe = ate
	v._pe = boca.y - chao
	v.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), boca)
	pai.add_child(v)
	return v


func frente() -> float:
	return longe * sqrt(clampf(_peca.t / CHEGA, 0.0, 1.0))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var u := PecaConjurada.ultra()
	var pai: Node3D = get_parent()
	var d := basis.z
	_peca.cor = COR
	_peca.montar("voz_grito")
	_peca.scale = Vector3(1.0, 1.0, longe / LONGE)
	add_child(_peca)
	for l: OmniLight3D in [_luz, _boca]:
		l.light_color = Color(1.0, 0.74, 0.36)
		l.light_volumetric_fog_energy = 1.4
		add_child(l)
	_luz.omni_range = 7.5
	_luz.shadow_enabled = u
	_boca.omni_range = 4.0
	_boca.position.z = 0.35
	EfeitosGolpe.clarao(pai, position + d * 0.2, COR, 1.5, 2.2, 0.28)
	EfeitosGolpe.faiscas(pai, position, d, COR, 130 if u else 30, 15.0, 0.009, 24.0)
	Sopro.bater(position - Vector3.UP * _pe + d * 2.0, longe, 1.7)
	for i in 3:
		get_tree().create_timer(0.05 + 0.12 * i, false).timeout.connect(_ar.bind(1.2 + 2.6 * i, 3.0 + 2.4 * i))
	_process(0.0)


func _ar(z: float, tam: float) -> void:
	EfeitosGolpe.ar(get_parent(), position + basis.z * z, tam, COR, 0.45, 1.5)


func _process(dt: float) -> void:
	var viva := _peca.passa(dt)
	_peca.luz("Anel", _peca.ctl("aneis"))
	_peca.luz("Fio", 0.8 * _peca.ctl("aneis"))
	_peca.luz("Onda", _peca.ctl("onda"))
	_peca.luz("Selo", 0.8 * _peca.ctl("selo"))
	_peca.luz("Fita", 0.55)
	_peca.fita(_peca.ctl("fita_ponta"), _peca.ctl("fita_cauda"))
	var z := frente()
	_luz.position.z = z * 0.75
	_luz.light_energy = 1.7 * _peca.ctl("luz")
	_boca.light_energy = 0.7 * _peca.ctl("luz")
	var passo := 0.17 if PecaConjurada.ultra() else 0.34
	if z > longe * passo * (_poeiras + 0.6) and _peca.t < CHEGA * 1.1:       # a poeira se levanta por onde a voz passa
		_poeiras += 1
		var s := -1.0 if _poeiras % 2 else 1.0
		var p := global_position + basis.z * z + basis.x * s * z * randf_range(0.04, 0.16) - Vector3.UP * _pe
		FogoFolha.poeira(get_parent(), Feitico.chao(self, p), 0.16 + 0.045 * z, COR, Color(0.20, 0.18, 0.16), 0.6, 1.0)
	if not viva:
		queue_free()

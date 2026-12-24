## Onde a onda se quebra: a coroa de água, as gotas, o selo e as fitas (cheia_quebra.glb), com borrifo por cima.
class_name CheiaQuebra
extends Node3D

var _peca := PecaConjurada.new()
var _luz := OmniLight3D.new()


static func criar(pai: Node, p: Vector3, tam := 1.0) -> CheiaQuebra:
	var c := CheiaQuebra.new()
	c.position = p
	c.scale = Vector3.ONE * tam
	pai.add_child(c)
	return c


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pai: Node3D = get_parent()
	var u := PecaConjurada.ultra()
	var tam := scale.x
	_peca.cor = CheiaOnda.COR
	_peca.montar("cheia_quebra")
	_peca.materiais.Agua.set_shader_parameter("labio", 0.42)
	add_child(_peca)
	_luz.light_color = Color(0.20, 0.95, 0.88)
	_luz.omni_range = 9.0 * tam
	_luz.shadow_enabled = u
	_luz.position.y = 0.8
	add_child(_luz)
	for i in (3 if u else 1):
		var d := Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5)) * float(i > 0)
		FogoFolha.poeira(pai, position + d * tam, (0.85 - 0.18 * i) * tam, Color(0.12, 0.42, 0.42), Color(0.30, 0.42, 0.44), 0.45, 1.1)
	EfeitosGolpe.clarao(pai, position + Vector3.UP * 0.6, CheiaOnda.COR, 3.0 * tam, 3.2, 0.25)
	EfeitosGolpe.faiscas(pai, position + Vector3.UP * 0.3, Vector3.UP, CheiaOnda.COR, 90 if u else 24, 7.0, 0.009, 70.0)
	EfeitosGolpe.ar(pai, position + Vector3.UP * 0.8, 5.5 * tam, CheiaOnda.COR, 0.5, 1.3)
	EfeitosGolpe.marca(pai, position, 1.8 * tam, CheiaOnda.COR, 0.0, 14.0)
	_process(0.0)


func _process(dt: float) -> void:
	var viva := _peca.passa(dt)
	for m: String in ["Agua", "Gota"]:
		if _peca.materiais.has(m):
			_peca.materiais[m].set_shader_parameter("some", _peca.ctl("some"))
	_peca.luz("Selo", _peca.ctl("selo") * 0.8)
	_peca.luz("Anel", _peca.ctl("aneis"))
	_peca.luz("Fita", 0.9)
	_peca.fita(_peca.ctl("fita_ponta"), _peca.ctl("fita_cauda"))
	_luz.light_energy = 1.6 * _peca.ctl("luz")
	if not viva:
		queue_free()

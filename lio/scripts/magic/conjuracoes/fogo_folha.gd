## Cartões com o fogo e a poeira simulados no Blender. `qual`: mao (laço, em pé), voo (laço, cauda para trás), estouro ou poeira (uma vez).
class_name FogoFolha
extends Node3D

const QPS := 30.0
## O que cada folha enquadra: largura e altura do quadro e a altura do ponto de origem acima da borda de baixo, na medida da simulação.
const QUADRO := {"mao": [1.45, 2.9, 0.45], "voo": [2.0, 4.0, 0.65], "estouro": [4.9, 4.9, 0.95], "poeira": [4.9, 4.9, 0.95]}

static var _mats := {}

var mat: ShaderMaterial
var quadro := 0.0
var _cartoes: Array[MeshInstance3D] = []
var _desvios: Array[float] = []
var _laco := true
var _sozinha := 0.0                     ## ritmo com que ela se toca até acabar; 0 = quem criou é que toca


## Poeira que se levanta do chão e some sozinha. `luz` = a cor da magia que a acende por dentro.
static func poeira(pai: Node, p: Vector3, escala: float, luz: Color, barro := Color(0.20, 0.19, 0.18), denso := 0.8, ritmo := 0.8) -> FogoFolha:
	var f := FogoFolha.new()
	f.montar("poeira", escala, luz)
	f.mat.set_shader_parameter("luz_fumo", barro)
	f.mat.set_shader_parameter("fumo", denso)
	f.mat.set_shader_parameter("forca", 0.6)
	f.mat.set_shader_parameter("macio", 0.4)
	f.position = p
	f._sozinha = ritmo
	pai.add_child(f)
	f._cartoes[0].set_instance_shader_parameter("espelho", -1.0 if randf() < 0.5 else 1.0)
	return f


func _process(dt: float) -> void:
	if _sozinha <= 0.0:
		return
	tocar(dt * _sozinha)
	mat.set_shader_parameter("forca", 0.6 * smoothstep(34.0, 2.0, quadro))
	if acabou():
		queue_free()


## `escala` = metros para cada unidade da simulação; `camadas` = cartões sobrepostos, cada um noutro momento do fogo.
func montar(qual: String, escala: float, cor: Color, camadas := 1) -> void:
	var ultra := PecaConjurada.ultra()
	_laco = not qual in ["estouro", "poeira"]
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/fogo_folha.gdshader")
	var pre := PecaConjurada.PASTA + "fogo_" + qual
	mat.set_shader_parameter("folha", load(pre + (".png" if ultra else "_leve.png")))
	if ultra:
		mat.set_shader_parameter("movimento", load(pre + "_mov.png"))
	mat.set_shader_parameter("com_movimento", 1.0 if ultra else 0.0)
	mat.set_shader_parameter("lado", 8.0 if ultra else 6.0)
	mat.set_shader_parameter("quadros", 64.0 if ultra else 36.0)
	mat.set_shader_parameter("cor", cor)
	var q: Array = QUADRO[qual]
	var tam := Vector2(q[0], q[1]) * escala
	mat.set_shader_parameter("tamanho", tam)
	var malha := QuadMesh.new()
	malha.size = Vector2.ONE
	malha.center_offset = Vector3(0, 0.5 - q[2] / q[1], 0)
	for i in (camadas if ultra else 1):
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = tam.y
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		m.sorting_offset = 0.05 * i
		m.scale = Vector3.ONE * (1.0 - 0.18 * i)
		m.set_instance_shader_parameter("espelho", -1.0 if i % 2 else 1.0)
		add_child(m)
		_cartoes.append(m)
		_desvios.append(23.0 * i if _laco else 0.0)
	tocar(0.0)


func tocar(dt: float, vida := 1.0) -> void:
	quadro += dt * QPS
	var k := 1.0 if PecaConjurada.ultra() else 36.0 / 64.0
	for i in _cartoes.size():
		var q := quadro + _desvios[i]
		if not _laco:
			q = minf(q, 62.9)
		_cartoes[i].set_instance_shader_parameter("quadro", q * k)
		_cartoes[i].set_instance_shader_parameter("vida", vida)


func acabou() -> bool:
	return not _laco and quadro >= 63.0


func forca(f: float) -> void:
	visible = f > 0.004
	mat.set_shader_parameter("forca", f)

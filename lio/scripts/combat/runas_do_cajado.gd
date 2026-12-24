## As runas que o Lio achou, presas na madeira como luzes: um aro de letras para cada uma. A acesa pulsa e brilha mais.
## O nível do cajado solta aros da madeira: um no segundo, dois no terceiro.
class_name RunasDoCajado
extends Node3D

## runa -> [meio da madeira naquela altura, grossura]
const LUGAR := {"chama": [Vector3(0.015, 0.54, 0.001), 0.040], "peso": [Vector3(0.023, 0.42, -0.012), 0.044], "travessia": [Vector3(0.029, 0.30, 0.002), 0.029], "voz": [Vector3(0.015, 0.18, -0.002), 0.032]}
const NO_ALTO := Vector3(0.015, 0.62, 0.0)

var lio: PlayerController                ## no caderno não há: o cajado aparece sempre inteiro
var _aros := {}                         ## runa -> [material do aro, material do brilho]
var _soltos: Array[MeshInstance3D] = []
var _forca := {}
var _t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for r: String in LUGAR:
		var cor: Color = Poderes.FICHAS[r].cor
		var n := Node3D.new()
		n.name = r
		n.position = LUGAR[r][0]
		add_child(n, false, INTERNAL_MODE_BACK)          # interno: a cópia do cajado, no caderno, faz as dela
		var aro := _aro(cor, LUGAR[r][1] * 1.12, 1.15, 1.0)
		n.add_child(aro)
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.30, 0.30)
		b.mesh = q
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/luz.gdshader")
		s.set_shader_parameter("ruido", Caminhante.ruido())
		s.set_shader_parameter("cor", cor)
		b.material_override = s
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(b)
		_aros[r] = [aro.material_override, s]
		_forca[r] = 0.0
	for i in 2:
		var m := _aro(Color.WHITE, 0.105 + 0.045 * i, 0.40, 2.0)
		add_child(m, false, INTERNAL_MODE_BACK)
		_soltos.append(m)


func _aro(cor: Color, raio: float, alto: float, voltas: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = RodasLuz.aro(alto)
	m.scale = Vector3.ONE * raio
	m.material_override = RodasLuz.material(cor, voltas, 0.05)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	var nivel := Progresso.nivel_da("cajado")
	var pulsa := 0.85 + 0.15 * sin(_t * 3.1)
	for r: String in _aros:
		var alvo := 0.0 if not r in Progresso.poderes else 0.30 if r != Progresso.poder else 0.85 + 0.25 * nivel
		_forca[r] = lerpf(_forca[r], alvo, 1.0 - exp(-5.0 * dt))
		var f: float = _forca[r] * (pulsa if r == Progresso.poder else 1.0)
		get_node(r).visible = f > 0.01
		_aros[r][0].set_shader_parameter("forca", f * 1.3)
		_aros[r][1].set_shader_parameter("forca", f * 0.16)
	var na_mao := lio == null or not lio.luta_com_as_maos()       # nas costas os aros soltos passariam pela cabeça dele
	for i in 2:
		var m := _soltos[i]
		m.visible = Progresso.poder != "" and nivel > i + 1 and na_mao
		if not m.visible:
			continue
		var gira := _t * (1.3 if i == 0 else -0.9)
		m.position = NO_ALTO + Vector3(0, -0.10 * i + 0.012 * sin(_t * 1.7 + i), 0)
		m.basis = (Basis(Vector3.RIGHT, 0.22 * sin(_t * 0.8 + i * 2.0)) * Basis(Vector3.UP, gira)).scaled(Vector3.ONE * (0.105 + 0.045 * i))
		var s: ShaderMaterial = m.material_override
		s.set_shader_parameter("cor", Poderes.FICHAS[Progresso.poder].cor)
		s.set_shader_parameter("forca", 0.75 * pulsa)

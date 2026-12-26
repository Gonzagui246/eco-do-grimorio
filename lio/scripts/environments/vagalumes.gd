## Vaga-lumes que se juntam ao longo de um caminho e piscam em onda na direção de quem segue: mostram por onde ir sem seta na tela.
## `guiar(pontos)` leva o bando para outro caminho; os que ficam para trás do Lio se apagam.
class_name Vagalumes
extends Node3D

const PASSO := 1.15                      ## metros entre dois
const VE := 26.0                        ## só os próximos se acendem: o caminho se revela andando
const COR := Color(1.0, 0.86, 0.40)

var lio: Node3D
var _malha := MultiMeshInstance3D.new()
var _curva := Curve3D.new()
var _chao: PackedFloat32Array = []
var _t := 0.0
var _forca := 0.0
var _quer := 0.0
var _aqui := 0.0                        ## até onde ele já andou


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.24)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Efeitos.bolinha()
	m.disable_fog = true
	q.material = m
	_malha.multimesh = MultiMesh.new()
	_malha.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_malha.multimesh.use_colors = true
	_malha.multimesh.mesh = q
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malha.top_level = true
	add_child(_malha)


## `pousa` recebe um ponto e devolve o mesmo ponto no chão (ou na água).
func guiar(pontos: PackedVector3Array, pousa: Callable) -> void:
	_curva = Curve3D.new()
	for p in pontos:
		_curva.add_point(p * Vector3(1, 0, 1))
	var n := int(_curva.get_baked_length() / PASSO)
	_chao.resize(n)
	for i in n:
		_chao[i] = pousa.call(_curva.sample_baked((i + 1) * PASSO)).y
	_malha.multimesh.instance_count = n
	_malha.custom_aabb = AABB(Vector3(-400, -40, -400) + (pontos[0] if not pontos.is_empty() else Vector3.ZERO), Vector3(800, 80, 800))
	_aqui = 0.0
	_forca = 0.0
	_quer = 1.0


func apagar() -> void:
	_quer = 0.0


func _process(dt: float) -> void:
	_t += dt
	_forca = move_toward(_forca, _quer, dt * 0.7)
	_malha.visible = _forca > 0.01
	if not _malha.visible or not is_instance_valid(lio):
		return
	_aqui = _curva.get_closest_offset(lio.global_position * Vector3(1, 0, 1))
	for i in _malha.multimesh.instance_count:
		var s := (i + 1) * PASSO
		var p := _curva.sample_baked(s)
		p += Vector3(sin(i * 2.4 + _t * 0.7) * 0.55, 0.75 + 0.35 * sin(i * 1.7 + _t * 0.9), cos(i * 3.1 + _t * 0.6) * 0.55)
		p.y += _chao[i]
		var d := s - _aqui
		var perto := smoothstep(-2.0, 1.5, d) * (1.0 - smoothstep(VE * 0.7, VE, d))
		var onda := 0.55 + 2.2 * pow(maxf(0.0, sin(_t * 2.6 - s * 0.42)), 4.0)
		_malha.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.6 + 0.35 * onda)), p))
		var k := perto * onda * _forca
		_malha.multimesh.set_instance_color(i, Color(COR.r * k, COR.g * k, COR.b * k, minf(k, 1.0)))

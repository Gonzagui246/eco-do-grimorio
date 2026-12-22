## Flor de anéis: elipses finas com símbolos que giram em eixos diferentes em volta de um núcleo.
## A luz-guia e os feitiços usam a mesma peça, cada um com a sua cor.
class_name AneisMagia
extends Node3D

const PARTES := 72
const RUNAS := preload("res://assets/efeitos/runas.png")

static var _malhas := {}

var forca := 0.0
var abre := 1.0                     ## tamanho da flor; os feitiços crescem ao preparar
var ritmo := 1.0                    ## velocidade do giro
var _aneis: Array[MeshInstance3D] = []
var _dados: Array[Array] = []       ## [ângulo na flor, inclinação, fase, giro]
var _t := 0.0
var _frente := Basis()


## `raio` é o da flor inteira; `com_runas` e `fios` dizem quantos anéis de cada tipo.
func montar(cor: Color, raio: float, com_runas := 5, fios := 7, semente := 3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	_t = r.randf() * 20.0
	for i in com_runas + fios:
		var faixa := i < com_runas
		var m := MeshInstance3D.new()
		m.mesh = _elipse(1.0, r.randf_range(0.46, 0.62) if faixa else r.randf_range(0.30, 0.72), 0.105 if faixa else 0.030)
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/anel.gdshader")
		s.set_shader_parameter("cor", cor)
		s.set_shader_parameter("runas", RUNAS)
		s.set_shader_parameter("simbolos", 1.0 if faixa else 0.0)
		s.set_shader_parameter("fase", r.randf())
		s.set_shader_parameter("gira", r.randf_range(0.02, 0.05) * (1 if i % 2 else -1))
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_aneis.append(m)
		_dados.append([PI * i / float(com_runas) if faixa else r.randf() * PI, r.randf_range(0.35, 0.8), r.randf() * TAU, r.randf_range(0.10, 0.22), raio * (r.randf_range(0.86, 1.0) if faixa else r.randf_range(0.70, 1.12))])


## Faixa plana em volta de uma elipse; uma malha serve para todos os anéis iguais.
static func _elipse(a: float, b: float, larg: float) -> ArrayMesh:
	b = snappedf(b, 0.04)
	var chave := Vector3(a, b, larg)
	if _malhas.has(chave):
		return _malhas[chave]
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in PARTES + 1:
		var t := TAU * i / PARTES
		var p := Vector3(cos(t) * a, sin(t) * b, 0)
		var n := Vector3(cos(t) * b, sin(t) * a, 0).normalized()
		for k in 2:
			v.append(p + n * larg * (k - 0.5))
			u.append(Vector2(float(i) / PARTES, k))
		if i < PARTES:
			var q := i * 2
			idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_malhas[chave] = m
	return m


func _process(dt: float) -> void:
	visible = forca > 0.004
	if not visible:
		return
	_t += dt * ritmo
	# a flor acompanha a câmera com atraso: de qualquer lado ela se lê, mas continua no espaço
	var cam := get_viewport().get_camera_3d()
	if cam:
		_frente = _frente.slerp(cam.global_basis.orthonormalized(), 1.0 - exp(-1.6 * dt)).orthonormalized()
	global_basis = _frente
	for i in _aneis.size():
		var d := _dados[i]
		var a: float = d[0] + _t * 0.16
		var inc: float = d[1] * sin(_t * d[3] * 2.4 + d[2])
		var b := Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, inc) * Basis(Vector3.UP, 0.5 * inc)
		var e: float = d[4] * abre * (1.0 + 0.04 * sin(_t * 1.3 + d[2]))
		_aneis[i].basis = b.scaled(Vector3.ONE * maxf(0.001, e))
		(_aneis[i].material_override as ShaderMaterial).set_shader_parameter("forca", forca)

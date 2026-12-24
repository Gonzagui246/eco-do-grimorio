## Rodas de escrita, uma dentro da outra, que giram em eixos diferentes em volta do Mago de Luz. No nível 3 elas se abrem em olhos,
## como as rodas da visão de Ezequiel.
class_name RodasLuz
extends Node3D

## Por nível: [raio, largura da faixa, olhos, giro próprio, eixo, passeio do eixo]
const RODAS := [
	[[1.18, 0.10, 0, 0.35, Vector3(0.25, 1.0, 0.1), 0.10]],
	[[1.16, 0.12, 0, 0.45, Vector3(0.9, 0.5, 0.0), 0.16], [1.42, 0.12, 0, -0.35, Vector3(-0.6, 0.8, 0.3), 0.13]],
	[[0.80, 0.11, 0, 0.60, Vector3(0.34, 1.0, 0.1), 0.25], [1.06, 0.15, 12, -0.42, Vector3(-0.38, 1.0, 0.2), 0.20], [1.42, 0.12, 0, 0.36, Vector3(1.0, 0.25, 0.0), 0.14], [1.84, 0.22, 16, -0.26, Vector3(0.12, 1.0, 0.05), 0.08]],
]
const VOLTAS := 96

static var _malhas := {}

var abre := 0.0                         ## 0 = fechadas no peito, 1 = abertas
var forca := 1.0
var some_perto := 0.0
var _rodas: Array[MeshInstance3D] = []
var _dados: Array = []
var _t := 0.0


func montar(nivel: int, cor: Color) -> void:
	for r in _rodas:
		r.queue_free()
	_rodas.clear()
	_dados = RODAS[clampi(nivel, 1, 3) - 1]
	for d: Array in _dados:
		var m := MeshInstance3D.new()
		m.mesh = aro(d[1] / d[0])
		m.material_override = material(cor, 3.0 if d[2] == 0 else d[2] * 0.25, 0.02, d[2])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_rodas.append(m)


static func material(cor: Color, voltas: float, gira: float, olhos := 0.0) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/roda_luz.gdshader")
	s.set_shader_parameter("runas", AneisMagia.RUNAS)
	s.set_shader_parameter("cor", cor)
	s.set_shader_parameter("voltas", voltas)
	s.set_shader_parameter("gira", gira)
	s.set_shader_parameter("olhos", olhos)
	return s


## Faixa em pé em volta de Y, de raio 1: a escrita fica do lado de fora, como no aro de uma roda de carro de boi.
static func aro(larg: float) -> ArrayMesh:
	larg = snappedf(larg, 0.005)
	if _malhas.has(larg):
		return _malhas[larg]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in VOLTAS + 1:
		var t := TAU * i / VOLTAS
		for k in 2:
			v.append(Vector3(sin(t), (0.5 - k) * larg, cos(t)))
			n.append(Vector3(sin(t), 0, cos(t)))
			u.append(Vector2(float(i) / VOLTAS, k))
		if i < VOLTAS:
			var q := i * 2
			idx.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3.ONE * -1.1, Vector3.ONE * 2.2)
	_malhas[larg] = m
	return m


func _process(dt: float) -> void:
	visible = abre > 0.01 and forca > 0.01
	if not visible:
		return
	_t += dt
	for i in _rodas.size():
		var d: Array = _dados[i]
		var chega := smoothstep(0.18 * i, 0.18 * i + 0.46, abre)              # abrem uma depois da outra, da menor para a maior
		var eixo: Vector3 = (d[4] as Vector3).normalized().rotated(Vector3.UP, _t * float(d[5])).rotated(Vector3.RIGHT, 0.13 * sin(_t * float(d[5]) * 1.7 + i))
		var b := Basis(Quaternion(Vector3.UP, eixo)) * Basis(Vector3.UP, _t * float(d[3]))
		_rodas[i].basis = b.scaled(Vector3.ONE * maxf(0.001, float(d[0]) * lerpf(0.25, 1.0, chega)))
		var s: ShaderMaterial = _rodas[i].material_override
		s.set_shader_parameter("acende", chega)
		s.set_shader_parameter("forca", forca * smoothstep(0.0, 0.2, chega))
		s.set_shader_parameter("some_perto", some_perto)

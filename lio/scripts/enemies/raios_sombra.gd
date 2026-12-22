## Raios roxos que correm pelos braços da criatura, em rajadas curtas e tortas.
class_name RaiosSombra
extends MeshInstance3D

const PONTOS := 11

var forca := 1.0
var _malha := ImmediateMesh.new()
var _mat := ShaderMaterial.new()
var _ossos: Array = []                  ## pares [osso, osso]
var _raios: Array = []                  ## [par, vida, desvios]
var _esqueleto: Skeleton3D
var _falta := 0.0


func montar(e: Skeleton3D, pares: Array, cor: Color) -> void:
	_esqueleto = e
	for p: Array in pares:
		_ossos.append([e.find_bone(p[0]), e.find_bone(p[1])])
	mesh = _malha
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.0
	_mat.shader = preload("res://shaders/fita.gdshader")
	_mat.set_shader_parameter("cor", cor)
	_mat.set_shader_parameter("largura", 0.0065)
	_mat.set_shader_parameter("forca", 2.2)


func _process(dt: float) -> void:
	_falta -= dt * forca
	if _falta <= 0.0:
		_falta = randf_range(0.05, 0.55)
		var d := PackedVector3Array()
		for i in PONTOS:
			d.append(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.075 if i % 2 else 0.045))
		_raios.append([randi() % _ossos.size(), randf_range(0.07, 0.20), d])
	_malha.clear_surfaces()
	visible = not _raios.is_empty()
	if not visible:
		return
	global_transform = Transform3D(Basis(), _esqueleto.global_position)
	for r: Array in _raios.duplicate():
		r[1] -= dt
		if r[1] <= 0.0:
			_raios.erase(r)
			continue
		var a := _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_ossos[r[0]][0]).origin - global_position
		var b := _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_ossos[r[0]][1]).origin - global_position
		var pts := PackedVector3Array()
		for i in PONTOS:
			var u := float(i) / (PONTOS - 1)
			pts.append(a.lerp(b, u) + r[2][i] * (0.35 + 0.65 * sin(PI * u)) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.010)
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
		for i in PONTOS:
			var tg := pts[mini(i + 1, PONTOS - 1)] - pts[maxi(i - 1, 0)]
			for lado in 2:
				_malha.surface_set_normal(tg)
				_malha.surface_set_color(Color(0.5 + 0.5 * sin(PI * i / (PONTOS - 1.0)), 0, 0, 1.0))
				_malha.surface_set_uv(Vector2(lado, float(i) / PONTOS))
				_malha.surface_add_vertex(pts[i])
		_malha.surface_end()

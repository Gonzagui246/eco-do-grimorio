## Fitas de luz que saem de um ponto, dão voltas umas nas outras e somem no ar atrás dele.
class_name FitasLuz
extends MeshInstance3D

const PONTOS := 44

var forca := 0.0
var comprimento := 1.7              ## metros de fita quando o ponto está parado
var volta := 0.17                   ## quanto uma fita se afasta da outra
var saida := 0.20                   ## de que distância do centro elas nascem
var sopro := Vector3(0.45, 0.38, 0.25)      ## para onde as fitas correm quando ele está parado
var _linhas := 5
var _malha := ImmediateMesh.new()
var _materiais: Array[ShaderMaterial] = []
var _rastro := PackedVector3Array()         ## posições passadas, uma a cada 1/30 s
var _resto := 0.0
var _antes := Vector3.INF               ## onde ele estava no quadro anterior
var _t := 0.0


func montar(cor: Color, linhas := 5, largura := 0.011) -> void:
	_linhas = linhas
	mesh = _malha
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 6.0
	for i in linhas:
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/fita.gdshader")
		s.set_shader_parameter("cor", cor)
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		# uma das fitas é larga e leva os símbolos
		s.set_shader_parameter("simbolos", 1.0 if i == 0 else 0.0)
		s.set_shader_parameter("largura", largura * (2.8 if i == 0 else [1.0, 0.7, 1.3, 0.55][i % 4]))
		_materiais.append(s)


func recomecar() -> void:
	_rastro.clear()


func _process(dt: float) -> void:
	visible = forca > 0.004
	var o: Vector3 = get_parent().global_position
	global_transform = Transform3D(Basis(), o)
	_t += dt
	_resto += dt
	if _rastro.is_empty() or _rastro[0].distance_to(o) > 4.0:
		_rastro.clear()
		_rastro.resize(PONTOS + 1)
		_rastro.fill(o)
	if not _antes.is_finite() or _antes.distance_to(o) > 4.0:
		_antes = o
	while _resto > 1.0 / 30.0:
		_resto -= 1.0 / 30.0
		_rastro.insert(0, o.lerp(_antes, clampf(_resto / maxf(dt, 0.001), 0.0, 1.0)))
		_rastro.resize(PONTOS + 1)
	_antes = o
	if not visible:
		return
	_malha.clear_surfaces()
	var vento := Vector3(sopro.x + 0.25 * sin(_t * 0.31), sopro.y + 0.12 * sin(_t * 0.43), sopro.z + 0.25 * cos(_t * 0.27)).normalized() * comprimento
	# linha do meio: por onde ele passou, mais o sopro
	var meio := PackedVector3Array()
	var k := _resto * 30.0
	for i in PONTOS:
		var u := float(i) / (PONTOS - 1)
		meio.append(_rastro[i].lerp(_rastro[maxi(i - 1, 0)], k) - o + vento * u * u * 0.6 + vento * u * 0.4)
	# amacia as quinas de quando a mão muda de direção
	for vez in 12:
		for i in range(1, PONTOS - 1):
			meio[i] = meio[i] * 0.4 + (meio[i - 1] + meio[i + 1]) * 0.3
	for j in _linhas:
		var f := TAU * j / _linhas
		var pts := PackedVector3Array()
		for i in PONTOS:
			var u := float(i) / (PONTOS - 1)
			var d := meio[mini(i + 1, PONTOS - 1)] - meio[maxi(i - 1, 0)]
			d = d.normalized() if d.length_squared() > 1e-8 else Vector3.UP
			var x := d.cross(Vector3(0.31, 0.9, 0.3)).normalized()
			var y := d.cross(x)
			var g := f + u * (5.5 + j % 3) - _t * (0.9 + 0.15 * j)
			var raio := lerpf(saida, volta * (1.0 + 0.45 * sin(_t * 0.5 + f)), smoothstep(0.0, 0.35, u)) * (1.0 - 0.55 * u)
			pts.append(meio[i] + (x * cos(g) + y * sin(g)) * raio + Vector3(0, 0.10 * sin(u * 6.0 - _t * 1.1 + f), 0) * u)
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _materiais[j])
		for i in PONTOS:
			var u := float(i) / (PONTOS - 1)
			var tg := pts[mini(i + 1, PONTOS - 1)] - pts[maxi(i - 1, 0)]
			var c := Color(1.0 - 0.6 * u, 0, 0, smoothstep(0.0, 0.07, u) * pow(1.0 - u, 1.4))
			for lado in 2:
				_malha.surface_set_normal(tg)
				_malha.surface_set_color(c)
				_malha.surface_set_uv(Vector2(lado, u))
				_malha.surface_add_vertex(pts[i])
		_malha.surface_end()
		_materiais[j].set_shader_parameter("forca", forca * (0.45 if j == 0 else 1.0))

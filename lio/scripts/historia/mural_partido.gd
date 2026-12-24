## Os murais do templo quebrados: os pedaços de reboco pintado caídos no chão, o buraco que cada um deixou na parede e a emenda de ouro que
## acende quando ele volta para o lugar. A pintura é a mesma da parede (blender/casa/afresco.py); aqui se recorta cada pedaço dela.
class_name MuralPartido
extends Node3D

const LADO := Vector2(1.5, 3.0)         ## tamanho de cada pintura, em metros
const GROSSO := 0.045
## Canto de baixo, à esquerda de quem olha, e a faixa da imagem que está naquela parede.
const PAINEIS := {
	"mural_cajado": {"canto": Vector3(1996.05, 10.65, -168.215), "faixa": 0},
	"mural_capuz": {"canto": Vector3(2003.10, 10.65, -168.215), "faixa": 1},
	"mural_perdido": {"canto": Vector3(2002.60, 10.65, -176.22), "faixa": 2},
}
## A tinta da moldura de cada pintura, na beira de cada pedaço e do buraco dele: há três que pelo desenho serviriam em duas paredes.
const MOLDURA := {"mural_cajado": Color(0.62, 0.17, 0.07), "mural_capuz": Color(0.10, 0.24, 0.55), "mural_perdido": Color(0.30, 0.42, 0.12)}
## contorno em metros a partir do canto do painel; chao = onde caiu; deita = [giro no chão, inclinação]; virado = com a pintura para baixo;
## alto = em cima da laje, na altura certa já escrita (a laje só existe depois).
const PECAS := {
	"brasa_do_cajado": {"painel": "mural_cajado", "chao": Vector3(2005.0, 11.0, -160.9), "deita": Vector2(0.7, 0.10),
		"contorno": [Vector2(0.92, 2.14), Vector2(1.10, 2.06), Vector2(1.31, 2.12), Vector2(1.42, 2.33), Vector2(1.39, 2.62), Vector2(1.20, 2.76), Vector2(0.98, 2.70), Vector2(0.88, 2.45)]},
	"mao_no_peito": {"painel": "mural_cajado", "chao": Vector3(2001.2, 11.4, -171.2), "deita": Vector2(2.2, -0.08),
		"contorno": [Vector2(0.28, 1.45), Vector2(0.47, 1.30), Vector2(0.78, 1.33), Vector2(1.00, 1.47), Vector2(1.03, 1.77), Vector2(0.86, 2.00), Vector2(0.60, 1.96), Vector2(0.33, 1.86)]},
	"circulo_do_capuz": {"painel": "mural_capuz", "chao": Vector3(1993.2, 10.3, -153.6), "deita": Vector2(-0.5, 0.06),
		"contorno": [Vector2(0.33, 1.06), Vector2(0.55, 0.86), Vector2(0.86, 0.84), Vector2(1.14, 0.98), Vector2(1.24, 1.30), Vector2(1.12, 1.58), Vector2(0.88, 1.70), Vector2(0.55, 1.68), Vector2(0.31, 1.44)]},
	"cajado_quebrado": {"painel": "mural_perdido", "chao": Vector3(1995.6, 11.4, -171.0), "deita": Vector2(1.4, 0.07),
		"contorno": [Vector2(0.14, 1.12), Vector2(0.40, 1.21), Vector2(0.76, 1.14), Vector2(0.70, 1.42), Vector2(0.80, 1.66), Vector2(0.73, 1.94), Vector2(0.46, 1.86), Vector2(0.18, 1.95), Vector2(0.21, 1.52)]},
	"luz_da_mao": {"painel": "mural_perdido", "chao": Vector3(2006.2, 11.4, -173.6), "deita": Vector2(-1.1, -0.06),
		"contorno": [Vector2(0.80, 1.66), Vector2(1.08, 1.54), Vector2(1.33, 1.48), Vector2(1.40, 1.92), Vector2(1.14, 2.02), Vector2(0.94, 1.90), Vector2(0.73, 1.94)]},
	"manto_de_um_lado": {"painel": "mural_perdido", "chao": Vector3(1986.3, 10.2, -155.4), "deita": Vector2(0.2, 0.09),
		"contorno": [Vector2(0.14, 1.12), Vector2(0.10, 0.80), Vector2(0.18, 0.55), Vector2(0.12, 0.31), Vector2(0.44, 0.27), Vector2(0.79, 0.33), Vector2(0.72, 0.58), Vector2(0.82, 0.86), Vector2(0.76, 1.14), Vector2(0.40, 1.21)]},
	"manto_do_outro": {"painel": "mural_perdido", "chao": Vector3(2006.4, 10.3, -152.6), "deita": Vector2(2.7, -0.07),
		"contorno": [Vector2(0.79, 0.33), Vector2(1.08, 0.26), Vector2(1.40, 0.32), Vector2(1.33, 0.56), Vector2(1.41, 0.83), Vector2(1.38, 1.13), Vector2(1.05, 1.05), Vector2(0.76, 1.14), Vector2(0.82, 0.86), Vector2(0.72, 0.58)]},
	"rosto_do_velho": {"painel": "mural_cajado", "chao": Vector3(1998.9, 11.4, -172.6), "deita": Vector2(0.4, 0.05), "virado": true,
		"contorno": [Vector2(0.46, 2.10), Vector2(0.66, 2.04), Vector2(0.82, 2.10), Vector2(0.85, 2.32), Vector2(0.80, 2.52), Vector2(0.62, 2.58), Vector2(0.44, 2.50), Vector2(0.40, 2.28)]},
	"barra_vermelha": {"painel": "mural_cajado", "chao": Vector3(2012.6, 10.6, -164.1), "deita": Vector2(1.9, 0.08),
		"contorno": [Vector2(0.30, 0.62), Vector2(0.55, 0.52), Vector2(0.86, 0.58), Vector2(1.02, 0.82), Vector2(0.96, 1.10), Vector2(0.74, 1.20), Vector2(0.44, 1.16), Vector2(0.28, 0.90)]},
	"cajado_de_baixo": {"painel": "mural_cajado", "chao": Vector3(2012.2, 11.0, -155.4), "deita": Vector2(0.9, 0.0), "alto": true,
		"contorno": [Vector2(1.12, 0.92), Vector2(1.28, 0.88), Vector2(1.38, 1.14), Vector2(1.34, 1.46), Vector2(1.36, 1.74), Vector2(1.20, 1.84), Vector2(1.11, 1.60), Vector2(1.14, 1.24)]},
	"capuz_sem_rosto": {"painel": "mural_capuz", "chao": Vector3(2013.4, 11.0, -156.5), "deita": Vector2(-0.7, 0.0), "alto": true,
		"contorno": [Vector2(0.50, 2.08), Vector2(0.76, 2.02), Vector2(1.02, 2.10), Vector2(1.06, 2.36), Vector2(0.94, 2.62), Vector2(0.72, 2.68), Vector2(0.52, 2.56), Vector2(0.44, 2.32)]},
	"ombro_esquerdo": {"painel": "mural_capuz", "chao": Vector3(2009.9, 11.0, -173.0), "deita": Vector2(2.4, 0.06),
		"contorno": [Vector2(0.18, 1.62), Vector2(0.36, 1.78), Vector2(0.56, 1.76), Vector2(0.64, 1.94), Vector2(0.44, 2.02), Vector2(0.24, 2.00), Vector2(0.14, 1.82)]},
	"ombro_direito": {"painel": "mural_capuz", "chao": Vector3(1986.3, 10.2, -152.4), "deita": Vector2(-1.6, -0.05),
		"contorno": [Vector2(0.90, 1.80), Vector2(1.14, 1.68), Vector2(1.32, 1.60), Vector2(1.40, 1.82), Vector2(1.30, 2.02), Vector2(1.10, 2.00), Vector2(0.92, 1.96)]},
	"barra_azul": {"painel": "mural_capuz", "chao": Vector3(1997.2, 10.3, -160.6), "deita": Vector2(1.1, 0.05),
		"contorno": [Vector2(0.36, 0.34), Vector2(0.66, 0.28), Vector2(1.00, 0.32), Vector2(1.14, 0.54), Vector2(1.04, 0.76), Vector2(0.80, 0.74), Vector2(0.52, 0.76), Vector2(0.32, 0.58)]},
	"braco_do_perdido": {"painel": "mural_perdido", "chao": Vector3(2000.4, 11.0, -179.0), "deita": Vector2(0.6, -0.05),
		"contorno": [Vector2(0.76, 1.14), Vector2(1.05, 1.05), Vector2(1.38, 1.13), Vector2(1.33, 1.48), Vector2(1.08, 1.54), Vector2(0.80, 1.66), Vector2(0.70, 1.42)]},
}

var no_lugar: Array[String] = []
var _malhas := {}                       ## nome -> MeshInstance3D com a origem no meio do pedaço
var _emendas := {}                      ## nome -> material da linha de ouro
var _molduras := {}                     ## nome -> [faixa no pedaço, faixa no buraco]
var _tinta: ShaderMaterial              ## a pintura da parede
var _inteira: ShaderMaterial            ## a mesma, com o terceiro mago antes de o quebrarem
var _luz := {}                          ## painel -> luz rebatida daquele trecho da parede (cor do vértice)
var _treme := FastNoiseLite.new()


## `jornada` já montada: tira dela o material e a luz da parede, para o pedaço ficar igual a ela.
func montar(jornada: Node3D) -> void:
	_treme.seed = 62
	_treme.frequency = 3.2
	for m: MeshInstance3D in jornada.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and mat.resource_name == "afresco":
				_tinta = mat
				_mede(m, i)
	_inteira = _tinta.duplicate()
	_inteira.set_shader_parameter("cor", load("res://assets/environments/texturas/afresco/perdido.jpg"))
	for n: String in PECAS:
		var p: Dictionary = PECAS[n]
		var c := centro(n)
		var pt := _contorno(p.contorno)
		if p.painel != "mural_perdido":                     # no terceiro o buraco já está pintado na parede
			var buraco := MeshInstance3D.new()
			buraco.mesh = _fatia(pt, Vector2.ZERO, 0.0, p.painel, true)
			buraco.position = _canto(n) + Vector3(0, 0, 0.012)
			add_child(buraco)
		var m := MeshInstance3D.new()
		m.mesh = _fatia(pt, c, GROSSO, p.painel, false)
		m.name = n
		add_child(m)
		_malhas[n] = m
		var e := MeshInstance3D.new()
		e.mesh = _fio(pt, c)
		var ouro := StandardMaterial3D.new()
		ouro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ouro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ouro.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ouro.vertex_color_use_as_albedo = true
		ouro.cull_mode = BaseMaterial3D.CULL_DISABLED
		ouro.albedo_color = Color.BLACK
		ouro.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # de longe o fio some na neblina, como a parede
		ouro.distance_fade_max_distance = 6.0
		ouro.distance_fade_min_distance = 11.0
		e.material_override = ouro
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.position.z = 0.006
		m.add_child(e)
		_emendas[n] = ouro
		_molduras[n] = []
		for onde: Array in [[m, c, Vector3(0, 0, 0.003)], [self, Vector2.ZERO, _canto(n) + Vector3(0, 0, 0.015)]]:
			var f := MeshInstance3D.new()
			f.mesh = _faixa(pt, c, onde[1])
			f.material_override = _cor_da_moldura(p.painel)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.position = onde[2]
			onde[0].add_child(f)
			_molduras[n].append(f)


static func centro(n: String) -> Vector2:
	var a := Vector2.INF
	var b := -Vector2.INF
	for v: Vector2 in PECAS[n].contorno:
		a = a.min(v)
		b = b.max(v)
	return (a + b) * 0.5


func _canto(n: String) -> Vector3:
	return PAINEIS[PECAS[n].painel].canto


func peca(n: String) -> MeshInstance3D:
	return _malhas[n]


## Onde o pedaço fica quando está no lugar dele.
func lugar(n: String) -> Vector3:
	var c := centro(n)
	return _canto(n) + Vector3(c.x, c.y, 0.026)


static func do_painel(painel: String) -> Array:
	return PECAS.keys().filter(func(n: String) -> bool: return PECAS[n].painel == painel)


func completo(painel: String) -> bool:
	return do_painel(painel).all(func(n: String) -> bool: return n in no_lugar)


## Deitado no chão, com a pintura para cima; o virado parece uma pedra.
func cair(n: String, chao: Vector3) -> void:
	var d: Vector2 = PECAS[n].deita
	_malhas[n].transform = Transform3D(Basis(Vector3.UP, d.x) * Basis(Vector3.RIGHT, (PI / 2 if PECAS[n].get("virado", false) else -PI / 2) + d.y), chao + Vector3(0, GROSSO + 0.03, 0))


func encaixar(n: String) -> void:
	no_lugar.append(n)
	for f: MeshInstance3D in _molduras[n]:
		f.visible = false
	var m: MeshInstance3D = _malhas[n]
	m.visible = true
	m.transform = Transform3D(Basis(), lugar(n))
	var ouro: StandardMaterial3D = _emendas[n]
	var t := create_tween()
	t.tween_property(ouro, "albedo_color", LuzGuia.COR * 2.6, 0.12)
	t.tween_property(ouro, "albedo_color", LuzGuia.COR * 0.55, 1.8)
	EfeitosGolpe.faiscas(self, m.global_position + Vector3(0, 0, 0.1), Vector3.BACK, LuzGuia.COR, 26, 1.6, 0.010, 80.0)
	EfeitosGolpe.poeira(self, m.global_position, 0.3, 8, 0.8)
	Sons.tocar("mexe", m.global_position, 4.0, 0.7)
	Sons.tocar("titulo", m.global_position, -14.0, 1.25 + 0.08 * no_lugar.size())


## O brilho de todas as emendas de uma vez.
func acende(forca: float, s: float) -> void:
	for n: String in no_lugar:
		create_tween().tween_property(_emendas[n], "albedo_color", LuzGuia.COR * forca, s).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ a forma

## Média da luz que o Blender calculou em cada pintura.
func _mede(m: MeshInstance3D, i: int) -> void:
	var a := m.mesh.surface_get_arrays(i)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for n: String in PAINEIS:
		var k: Vector3 = PAINEIS[n].canto
		var soma := Color(0, 0, 0, 0)
		var q := 0
		for j in v.size():
			var p := m.global_transform * v[j] - k
			if p.x > -0.1 and p.x < 1.6 and p.y > -0.1 and p.y < 3.1 and absf(p.z) < 0.3:
				soma += c[j]
				q += 1
		if q > 0:
			_luz[n] = soma / float(q)


## Beira de reboco quebrado: cada lado vira vários, tortos. O desvio depende só do lugar, para dois pedaços vizinhos casarem.
func _contorno(c: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in c.size():
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % c.size()]
		var n := maxi(2, int(a.distance_to(b) / 0.045))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			r.append(p + Vector2(_treme.get_noise_2d(p.x * 3.0, p.y * 3.0), _treme.get_noise_2d(p.x * 3.0 + 40.0, p.y * 3.0)) * 0.035)
	if Geometry2D.is_polygon_clockwise(r):
		r.reverse()
	return r


func _uv(p: Vector2, painel: String) -> Vector2:
	var s := 0.012 + 0.976 * p.x / LADO.x
	return Vector2(s if painel == "mural_perdido" else (PAINEIS[painel].faixa + s) / 4.0, 1.0 - (0.006 + 0.988 * p.y / LADO.y))


## Pedaço de parede com a frente pintada; `buraco` = só a face, com o reboco nu.
func _fatia(pt: PackedVector2Array, c: Vector2, grosso: float, painel: String, buraco: bool) -> ArrayMesh:
	var cor: Color = _luz.get(painel, Color(0.0, 0.35, 0.0, 0.5))
	var tri := Geometry2D.triangulate_polygon(pt)
	var malha := ArrayMesh.new()
	# reboco nu: um trecho sem tinta da terceira faixa da imagem
	var nu := func(p: Vector2) -> Vector2: return Vector2((2.42 + 0.36 * p.x / LADO.x) / 4.0, 0.62 + 0.24 * p.y / LADO.y)
	var frente := SurfaceTool.new()
	frente.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tri.size(), 3):
		for k in [0, 2, 1]:
			var p := pt[tri[i + k]]
			frente.set_normal(Vector3.BACK)
			frente.set_color(Color(cor, cor.a * (0.62 if buraco else 1.0)))
			frente.set_uv(nu.call(p) if buraco else _uv(p, painel))
			frente.add_vertex(Vector3(p.x - c.x, p.y - c.y, 0))
	frente.generate_tangents()
	frente.commit(malha)
	malha.surface_set_material(0, _tinta if buraco or painel != "mural_perdido" else _inteira)
	if grosso <= 0.0:
		return malha
	var resto := SurfaceTool.new()
	resto.begin(Mesh.PRIMITIVE_TRIANGLES)
	resto.set_color(Color(cor, cor.a * 0.8))
	for i in pt.size():
		var a := pt[i]
		var b := pt[(i + 1) % pt.size()]
		var n := (b - a).orthogonal().normalized()
		var fora := Vector3(-n.x, -n.y, 0) if n.dot((a + b) * 0.5 - c) < 0.0 else Vector3(n.x, n.y, 0)
		var q := [Vector3(a.x - c.x, a.y - c.y, 0), Vector3(b.x - c.x, b.y - c.y, 0), Vector3(b.x - c.x, b.y - c.y, -grosso) * Vector3(0.95, 0.95, 1), Vector3(a.x - c.x, a.y - c.y, -grosso) * Vector3(0.95, 0.95, 1)]
		var uv := [Vector2(i * 0.02, 0), Vector2(i * 0.02 + 0.02, 0), Vector2(i * 0.02 + 0.02, 0.05), Vector2(i * 0.02, 0.05)]
		for k in [0, 2, 1, 0, 3, 2]:
			resto.set_normal(fora)
			resto.set_uv(Vector2(0.61, 0.62) + Vector2(fmod(uv[k].x, 0.08), uv[k].y))
			resto.add_vertex(q[k])
	for i in range(0, tri.size(), 3):
		for k in 3:
			var p := pt[tri[i + k]] - c
			resto.set_normal(Vector3.FORWARD)
			resto.set_uv(nu.call(p + c))
			resto.add_vertex(Vector3(p.x * 0.95, p.y * 0.95, -grosso))
	resto.generate_tangents()
	resto.commit(malha)
	malha.surface_set_material(1, _sem_lado(_tinta))
	return malha


var _dois_lados: ShaderMaterial

func _sem_lado(m: ShaderMaterial) -> ShaderMaterial:
	if not _dois_lados:
		_dois_lados = m.duplicate()
	return _dois_lados


## A faixa pintada junto da beira, do lado de dentro.
func _faixa(pt: PackedVector2Array, meio: Vector2, origem: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for i in pt.size():
		var a := pt[i]
		var b := pt[(i + 1) % pt.size()]
		var a2 := a.move_toward(meio, 0.024)
		var b2 := b.move_toward(meio, 0.024)
		for v: Vector2 in [a, b, b2, a, b2, a2]:
			st.add_vertex(Vector3(v.x - origem.x, v.y - origem.y, 0))
	return st.commit()


var _tintas := {}

func _cor_da_moldura(painel: String) -> StandardMaterial3D:
	if not _tintas.has(painel):
		var s := StandardMaterial3D.new()
		s.albedo_color = MOLDURA[painel]
		s.roughness = 1.0
		s.metallic_specular = 0.1
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.emission_enabled = true                 # um resto de cor mesmo longe da luz dela
		s.emission = MOLDURA[painel]
		s.emission_energy_multiplier = 0.10
		_tintas[painel] = s
	return _tintas[painel]


## A linha de ouro na beira: some para fora e para dentro.
func _fio(pt: PackedVector2Array, c: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pt.size():
		var a := pt[i] - c
		var b := pt[(i + 1) % pt.size()] - c
		for par: Array in [[0.0, 0.014], [0.0, -0.014]]:
			var a2: Vector2 = a - a.normalized() * par[1]
			var b2: Vector2 = b - b.normalized() * par[1]
			for v: Array in [[a, 1.0], [b, 1.0], [b2, 0.0], [a, 1.0], [b2, 0.0], [a2, 0.0]]:
				st.set_color(Color(v[1], v[1], v[1]))
				st.add_vertex(Vector3(v[0].x, v[0].y, 0))
	return st.commit()

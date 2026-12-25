## Região ao ar livre: terreno, plantas e árvores repetidas, floresta ao longe, névoa baixa, colisões e até onde se pode andar.
## Cada região é gravada pelo Blender (<nome>.glb, .json e tabelas) e herda daqui o que é igual em todas.
class_name Regiao
extends Node3D

signal bateu_no_limite

const NEVOA_FECHA := 32.0   ## modo leve: distância em que nada mais se distingue
const CELULA := 8.0         ## plantas agrupadas por quadrado, para a câmera só desenhar o que vê
const PLANTAS_ALCANCE := [24.0, 30.0, 46.0, 30.0, 20.0, 22.0, 24.0, 22.0, 16.0, 30.0,      ## capim, samambaia, arbusto, urtiga, vinca, mato, pedrinhas, gravetos, folhas, cogumelos
	34.0, 40.0]              ## capim alto, junco

const SOMBRA_LEVE := preload("res://scripts/systems/sombra_leve.gd")

static var recorte := ""            ## a prova de celular põe aqui a pasta das malhas reduzidas (celular/recorta.gd)
static var moldes := {}             ## árvores e plantas: as malhas de arredores servem às outras regiões

var bonecos: Array[Node3D] = []
var lugares := {}
var curva := PackedVector3Array()
var limite_z := -INF                ## até onde a história deixa ir agora
var lio: PlayerController
var luares: Array[SpotLight3D] = []         ## contraluz das clareiras; a atmosfera muda a força
var _pasta := ""
var _dados: Dictionary
var _area: Array[PackedFloat32Array] = []
var _materiais: MateriaisCenario


func _init() -> void:
	process_physics_priority = 10       # depois do Lio


## Lê os dados da região e devolve a cena com as malhas, já dentro da árvore.
func _ler(nome: String) -> Node3D:
	_pasta = "res://assets/environments/%s/" % nome
	_dados = JSON.parse_string(FileAccess.get_file_as_string(_pasta + nome + ".json"))
	_materiais = MateriaisCenario.new(_dados.materiais, true)
	for a: Array in _dados.area:
		_area.append(PackedFloat32Array(a))
	for p: Array in _dados.curva:
		curva.append(Vector3(p[0], p[1], p[2]))
	for n: String in _dados.lugares:
		lugares[n] = ponto(_dados.lugares[n])
	var tudo: Node3D = load(_pasta + nome + ".glb" if recorte == "" else recorte + nome + ".scn").instantiate()
	add_child(tudo)
	return tudo


## As peças pesadas passam a fazer sombra por uma malha simples. Chame depois de acertar as camadas e o alcance delas.
func _sombras(tudo: Node3D) -> void:
	SOMBRA_LEVE.trocar(tudo, _pasta + "sombra.dat")


static func ponto(p: Array) -> Vector3:
	return Vector3(p[0], p[1], p[2])


func _corpo(f: Shape3D, t: Transform3D) -> StaticBody3D:
	var c := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = f
	c.add_child(s)
	c.transform = t
	add_child(c)
	return c


## Uma malha do chão: colisão, material misturado e camada certa.
func _chao(m: MeshInstance3D, material: ShaderMaterial) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if MateriaisCenario.leve:
		m.layers = Mundo.CAMADA_FORA
	_corpo(m.mesh.create_trimesh_shape(), Transform3D())
	if MateriaisCenario.leve:
		m.mesh = Leveza.simplificar(m.mesh, Leveza.erro(0.06))
	m.mesh.surface_set_material(0, material)


func _caixas() -> void:
	for c: Array in _dados.caixas:
		var f := BoxShape3D.new()
		f.size = Vector3(c[3], c[4], c[5])
		_corpo(f, Transform3D(Basis(Vector3.UP, c[6]) * Basis(Vector3.RIGHT, c[7]), Vector3(c[0], c[1], c[2])))


func _terreno() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Leveza.shader("res://shaders/terreno.gdshader", true)
	for par in [["terra", "", "tinta"], ["trilha", "2", "tinta2"]]:
		var d := _materiais.dados(par[0])
		_materiais.texturas(m, d.tex, par[1])
		m.set_shader_parameter(par[2], Vector3(d.cor[0], d.cor[1], d.cor[2]))
	if MateriaisCenario.leve:
		m.set_shader_parameter("minima", Vector3(0.26, 0.27, 0.30))
	return m


# ------------------------------------------------------------------ plantas e árvores

## Como cada planta aparece: até que distância e com que sombra.
func _planta(n: MultiMeshInstance3D, tipo: int) -> void:
	n.layers = Mundo.CAMADA_MATA
	n.visibility_range_end = PLANTAS_ALCANCE[tipo] * (0.6 if MateriaisCenario.leve else 1.0)
	n.visibility_range_end_margin = 4.0
	n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if not MateriaisCenario.leve else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if tipo != 2:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _multimalha(malha: Mesh, quantas: int, meio: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = quantas
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = meio
	return n


## Floresta distante: cada pinheiro são duas imagens cruzadas.
func _pinheiros_longe() -> void:
	var st := [SurfaceTool.new(), SurfaceTool.new()]
	for s: SurfaceTool in st:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in _dados.pinheiros:
		var s: SurfaceTool = st[int(p[5])]
		var alto: float = p[3]
		for k in 2:
			var d := Vector3(cos(p[4] + k * PI * 0.5), 0, sin(p[4] + k * PI * 0.5)) * alto * 0.25
			var o := Vector3(p[0], p[1], p[2])
			var v := [o - d, o + d, o + d + Vector3.UP * alto, o - d + Vector3.UP * alto]
			var u := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for i in [0, 1, 2, 0, 2, 3]:
				s.set_uv(u[i])
				s.set_normal(Vector3.UP)
				s.add_vertex(v[i])
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = st[i].commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/pinheiro.gdshader")
		mat.set_shader_parameter("cor", load("res://assets/environments/arredores/pinheiro_%d.png" % i))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


# ------------------------------------------------------------------ ar, água e luz

## Bancos de névoa baixos que andam devagar. `lugar` recebe o sorteio e diz onde pôr cada um; sem ele, ao longo da trilha.
func _nevoa(atmosfera: Atmosfera, quantos: int, semente := 5, lugar := Callable()) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	for i in quantos:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.albedo_texture = Efeitos.bolinha()
		mat.albedo_color = Color(0.16, 0.24, 0.34, r.randf_range(0.20, 0.38))
		mat.disable_fog = true
		mat.proximity_fade_enabled = not MateriaisCenario.leve
		mat.proximity_fade_distance = 0.8
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 2.0
		mat.distance_fade_max_distance = 6.0
		atmosfera.bancos.append(mat)
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r.randf_range(6, 11), r.randf_range(1.2, 2.4))
		q.material = mat
		m.mesh = q
		if lugar.is_valid():
			m.position = lugar.call(r)
		else:
			var c := curva[r.randi_range(6, curva.size() - 1)]
			m.position = c + Vector3(r.randf_range(-9, 9), r.randf_range(0.3, 0.9), r.randf_range(-5, 5))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var t := create_tween().set_loops()
		var x := m.position.x
		t.tween_property(m, "position:x", x + 1.6, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "position:x", x, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)


## Feixe de luar que vem de trás de um lugar: a névoa acende e as copas recortam raios.
func _luar(de: Vector3, para: Vector3) -> void:
	if MateriaisCenario.leve:
		return
	var l := SpotLight3D.new()
	l.light_color = Color(0.52, 0.74, 0.95)
	l.spot_range = 26.0
	l.spot_angle = 34.0
	l.spot_attenuation = 0.6
	l.spot_angle_attenuation = 0.7
	l.light_volumetric_fog_energy = 1.1
	l.shadow_enabled = true
	l.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 8.0
	l.distance_fade_shadow = 34.0
	add_child(l)
	l.look_at_from_position(de, para)
	luares.append(l)


## Relevo de ondas para a água, em mosaico.
static func ondas(frequencia := 0.022, forca := 5.0) -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.frequency = frequencia
	ruido.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = forca
	t.noise = ruido
	return t


## Chama de vela ou de lampião.
func _chama(p: Vector3, tam: Vector2, forca: float, apoiada := true) -> MeshInstance3D:
	var m := chama(p, tam, forca, apoiada)
	add_child(m)
	return m


static func chama(p: Vector3, tam: Vector2, forca: float, apoiada := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	if apoiada:
		q.center_offset.y = tam.y * 0.5
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0)
	s.set_shader_parameter("forca", forca)
	s.set_shader_parameter("semente", p.x * 7.0)
	q.material = s
	m.mesh = q
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# ------------------------------------------------------------------ limites

## Distância até a área onde se pode andar; negativa quando está dentro.
func fora(x: float, z: float) -> float:
	var m := INF
	for a in _area:
		var d := Vector2(a[2] - a[0], a[3] - a[1])
		var p := Vector2(x - a[0], z - a[1])
		var t := clampf(p.dot(d) / maxf(d.length_squared(), 1e-9), 0.0, 1.0)
		m = minf(m, (p - d * t).length() - a[4])
	return maxf(m, limite_z - z)


## Onde os limites não valem (dentro da casa do Lio, por exemplo).
func _livre(_p: Vector3) -> bool:
	return false


func _physics_process(_dt: float) -> void:
	if not lio or _livre(lio.global_position):
		return
	var p := lio.global_position
	var d := fora(p.x, p.z)
	if d <= 0.0:
		return
	if p.z < limite_z + 0.05:
		bateu_no_limite.emit()
	var e := 0.05
	var n := Vector3(fora(p.x + e, p.z) - d, 0, fora(p.x, p.z + e) - d).normalized()
	lio.global_position -= n * minf(d, 0.4)
	lio.velocity -= n * maxf(0.0, lio.velocity.dot(n))

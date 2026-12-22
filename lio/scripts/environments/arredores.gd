## Arredores da casa: quintal com os bonecos, árvore oca, ruínas, trilha e a casa do velho.
## Tudo vem de blender/casa/arredores.py; aqui entram plantas repetidas, colisões, limites e luzes.
class_name Arredores
extends Node3D

const PASTA := "res://assets/environments/arredores/"
const CELULA := 8.0         ## plantas agrupadas por quadrado, para a câmera só desenhar o que vê
const PLANTAS_ALCANCE := [24.0, 30.0, 46.0, 30.0]      ## capim, samambaia, arbusto, urtiga

signal bateu_no_limite

var bonecos: Array[Node3D] = []
var lugares := {}
var curva := PackedVector3Array()
var limite_z := -INF                ## até onde a história deixa ir agora
var lio: PlayerController
var _dados: Dictionary
var _area: Array[PackedFloat32Array] = []
var _luzes_velho: Array[Light3D] = []
var _lampiao: Array[Node3D] = []
var _materiais: MateriaisCenario


func _init() -> void:
	name = "Arredores"
	process_physics_priority = 10       # depois do Lio


func montar(atmosfera: Atmosfera) -> void:
	_dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "arredores.json"))
	_materiais = MateriaisCenario.new(_dados.materiais)
	for a: Array in _dados.area:
		_area.append(PackedFloat32Array(a))
	for p: Array in _dados.curva:
		curva.append(Vector3(p[0], p[1], p[2]))
	for n: String in _dados.lugares:
		lugares[n] = Vector3(_dados.lugares[n][0], _dados.lugares[n][1], _dados.lugares[n][2])
	var tudo: Node3D = load(PASTA + "arredores.glb").instantiate()
	add_child(tudo)
	var moldes := {}
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n == "terreno":
			m.mesh.surface_set_material(0, _terreno())
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_corpo(m.mesh.create_trimesh_shape(), Transform3D())
			continue
		_materiais.vestir_malha(m.mesh)
		if not n.begins_with("boneco"):
			m.layers = Mundo.CAMADA_FORA
		if n.begins_with("arvore") or n.begins_with("planta"):
			moldes[n] = m.mesh
			m.queue_free()
		elif n.begins_with("boneco"):
			bonecos.append(m)
	bonecos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	for c: Array in _dados.caixas:
		var f := BoxShape3D.new()
		f.size = Vector3(c[3], c[4], c[5])
		_corpo(f, Transform3D(Basis(Vector3.UP, c[6]) * Basis(Vector3.RIGHT, c[7]), Vector3(c[0], c[1], c[2])))
	_arvores(moldes)
	_plantas(moldes)
	_pinheiros_longe()
	_nevoa(atmosfera)
	_casa_do_velho()
	_lampiao_da_varanda()


func _corpo(f: Shape3D, t: Transform3D) -> void:
	var c := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = f
	c.add_child(s)
	c.transform = t
	add_child(c)


func _terreno() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terreno.gdshader")
	for par in [["terra", "", "tinta"], ["trilha", "2", "tinta2"]]:
		var d := _materiais.dados(par[0])
		_materiais.texturas(m, d.tex, par[1])
		m.set_shader_parameter(par[2], Vector3(d.cor[0], d.cor[1], d.cor[2]))
	if MateriaisCenario.leve:
		m.set_shader_parameter("minima", Vector3(0.26, 0.27, 0.30))
	return m


# ------------------------------------------------------------------ plantas e árvores

func _tabela(nome: String, colunas: int) -> Array[PackedFloat32Array]:
	var t := FileAccess.get_file_as_bytes(PASTA + nome + ".dat").to_float32_array()
	var r: Array[PackedFloat32Array] = []
	for i in range(0, t.size(), colunas):
		r.append(t.slice(i, i + colunas))
	return r


## Agrupa as cópias por quadrado do mapa e cria um MultiMesh para cada grupo.
func _repetir(linhas: Array[PackedFloat32Array], malhas: Array, celula: float, tipo: Callable, pronto: Callable) -> void:
	var grupos := {}
	for l in linhas:
		var k := Vector3i(floori(l[0] / celula), floori(l[2] / celula), int(tipo.call(l)))
		if not grupos.has(k):
			grupos[k] = []
		grupos[k].append(l)
	for k: Vector3i in grupos:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = malhas[k.z]
		mm.instance_count = grupos[k].size()
		var meio := Vector3((k.x + 0.5) * celula, 0, (k.y + 0.5) * celula)
		for i in mm.instance_count:
			var l: PackedFloat32Array = grupos[k][i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l[4]).scaled(Vector3.ONE * l[3]), Vector3(l[0], l[1], l[2]) - meio))
			mm.set_instance_color(i, Color(1, 1, 1, l[6] / 0.5 if l.size() > 6 else 1.0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = meio
		pronto.call(n, k.z)
		add_child(n)


func _arvores(moldes: Dictionary) -> void:
	var linhas := _tabela("arvores", 6)
	_repetir(linhas, [moldes.arvore_0, moldes.arvore_1, moldes.arvore_2], CELULA * 2.0, func(l: PackedFloat32Array) -> int: return int(l[5]),
		func(n: MultiMeshInstance3D, _t: int) -> void: n.layers = Mundo.CAMADA_MATA)
	for l in linhas:
		var f := CylinderShape3D.new()
		f.radius = 0.24 * l[3]
		f.height = 5.0
		_corpo(f, Transform3D(Basis(), Vector3(l[0], l[1] + 2.4, l[2])))


func _plantas(moldes: Dictionary) -> void:
	var malhas := []
	for i in 16:
		malhas.append(moldes["planta_%d" % i])
	var linhas := _tabela("plantas", 7)
	if MateriaisCenario.leve:
		var menos: Array[PackedFloat32Array] = []
		for i in range(0, linhas.size(), 3):
			menos.append(linhas[i])
		linhas = menos
	_repetir(linhas, malhas, CELULA, func(l: PackedFloat32Array) -> int: return int(l[5]),
		func(n: MultiMeshInstance3D, t: int) -> void:
			n.layers = Mundo.CAMADA_MATA
			n.visibility_range_end = PLANTAS_ALCANCE[t / 4] * (0.6 if MateriaisCenario.leve else 1.0)
			n.visibility_range_end_margin = 4.0
			n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if t / 4 != 2:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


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
		mat.set_shader_parameter("cor", load(PASTA + "pinheiro_%d.png" % i))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## Bancos de névoa baixos que andam devagar.
func _nevoa(atmosfera: Atmosfera) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 34:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.albedo_texture = Efeitos.bolinha()
		mat.albedo_color = Color(0.16, 0.24, 0.34, r.randf_range(0.20, 0.38))
		mat.disable_fog = true
		mat.proximity_fade_enabled = true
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
		var c := curva[r.randi_range(6, curva.size() - 1)]
		m.position = c + Vector3(r.randf_range(-9, 9), r.randf_range(0.3, 0.9), r.randf_range(-5, 5))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var t := create_tween().set_loops()
		var x := m.position.x
		t.tween_property(m, "position:x", x + 1.6, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "position:x", x, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ casa do velho

func _casa_do_velho() -> void:
	var c: Vector3 = lugares.velho
	for d in [[Vector3(0.3, 1.5, -0.4), 2.6, 6.0], [Vector3(1.5, 1.3, 1.6), 1.6, 3.2], [Vector3(-0.85, 1.75, 2.75), 0.7, 3.2]]:
		var l := OmniLight3D.new()
		l.position = c + d[0]
		l.light_color = Color(1.0, 0.60, 0.31)
		l.set_meta("energia", d[1])
		l.omni_range = d[2]
		l.shadow_enabled = _luzes_velho.is_empty() and not MateriaisCenario.leve
		l.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_MATA | Mundo.CAMADA_CASA)
		add_child(l)
		_luzes_velho.append(l)
	acender_velho(false)


func acender_velho(sim: bool, s := 0.0) -> void:
	for l in _luzes_velho:
		var e: float = l.get_meta("energia") if sim else 0.0
		l.visible = true
		if s > 0.0:
			create_tween().tween_property(l, "light_energy", e, s).set_trans(Tween.TRANS_SINE)
		else:
			l.light_energy = e
			l.visible = sim


# ------------------------------------------------------------------ lampião na varanda do Lio

func _lampiao_da_varanda() -> void:
	var l := OmniLight3D.new()
	l.position = lugares.lampiao
	l.light_color = Color(1.0, 0.60, 0.30)
	l.light_energy = 1.7
	l.omni_range = 7.0
	l.omni_attenuation = 1.25
	l.light_size = 0.03
	l.shadow_enabled = not MateriaisCenario.leve
	l.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_MATA | Mundo.CAMADA_CASA)
	add_child(l)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.075)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0)
	s.set_shader_parameter("forca", 5.0)
	q.material = s
	m.mesh = q
	m.position = lugares.lampiao
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_lampiao = [l, m]


func acender_lampiao(sim: bool, s := 0.0) -> void:
	var l: OmniLight3D = _lampiao[0]
	for n in _lampiao:
		n.visible = true
	if s > 0.0:
		var t := create_tween()
		# falha duas vezes antes de apagar
		if not sim:
			for k: float in [0.4, 1.2, 0.2, 0.8]:
				t.tween_property(l, "light_energy", k, s * 0.15)
		t.tween_property(l, "light_energy", 1.7 if sim else 0.0, s * 0.4)
		await t.finished
	l.light_energy = 1.7 if sim else 0.0
	for n in _lampiao:
		n.visible = sim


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


func _physics_process(_dt: float) -> void:
	if lio and not MateriaisCenario.leve:         # a sombra do lampião só interessa com o Lio lá fora
		(_lampiao[0] as Light3D).shadow_enabled = lio.global_position.z < -3.0
	if not lio or lio.global_position.z > -3.6:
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

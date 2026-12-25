## Arredores da casa: quintal com os bonecos, árvore oca, ruínas, trilha e a casa do velho.
## Tudo vem de blender/casa/arredores.py; aqui entram plantas repetidas, colisões, limites e luzes.
class_name Arredores
extends Regiao

const CAMERAS := [Vector2(-2.2, -14.5), Vector2(-1.0, -14.0), Vector2(-8.6, -28.3), Vector2(-9.7, -27.9), Vector2(0.8, -16.9), Vector2(3.0, -16.1), Vector2(2.6, -48.8)]      ## de onde as cenas filmam: sem mato na frente

var velho := CasaVelho.new()
var casca: MeshInstance3D                   ## modo leve: pedras e telhas da casa, que de dentro não se veem
var _lampiao: Array[Node3D] = []
var _lampiao_galpao: Array[Node3D] = []


func _init() -> void:
	super()
	name = "Arredores"


func montar(atmosfera: Atmosfera) -> void:
	var tudo := _ler("arredores")
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n == "terreno":
			_chao(m, _terreno())
			continue
		if MateriaisCenario.leve and not n.begins_with("arvore") and not n.begins_with("planta"):
			if n == "casa_fora":
				casca = MeshInstance3D.new()
				var pesadas := []
				var resto := []
				for i in m.mesh.get_surface_count():
					(pesadas if m.mesh.surface_get_material(i).resource_name in ["entulho", "telha"] else resto).append(i)
				casca.mesh = Leveza.simplificar(m.mesh, Leveza.erro(0.14), pesadas)
				casca.transform = m.transform
				casca.layers = Mundo.CAMADA_FORA
				_materiais.vestir_malha(casca.mesh)
				add_child(casca)
				m.mesh = Leveza.simplificar(m.mesh, Leveza.erro(0.06), resto)
			else:
				m.mesh = Leveza.simplificar(m.mesh, Leveza.erro(0.06))
		_materiais.vestir_malha(m.mesh)
		if not n.begins_with("boneco"):
			m.layers = Mundo.CAMADA_FORA
		if MateriaisCenario.leve:           # daí para a frente é tudo névoa
			m.visibility_range_end = NEVOA_FECHA * (0.8 if n.begins_with("detalhes") or n.begins_with("escaneados") else 1.0) + m.get_aabb().size.length() * 0.5
		if n.begins_with("arvore") or n.begins_with("planta"):
			moldes[n] = m.mesh
			m.queue_free()
		elif n.begins_with("boneco"):
			bonecos.append(m)
	bonecos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	_sombras(tudo)
	_caixas()
	_arvores()
	_plantas()
	_mata_fechada(tudo)
	_pinheiros_longe()
	_nevoa(atmosfera, 34 if not MateriaisCenario.leve else 12)
	_casa_do_velho()
	_contraluz()
	_riacho()
	_velas_do_marco()
	atmosfera.luares = luares
	_lampiao_da_varanda()
	_lampiao_do_galpao()


# ------------------------------------------------------------------ plantas e árvores

func _tabela(nome: String, colunas: int) -> Array[PackedFloat32Array]:
	var t := FileAccess.get_file_as_bytes(_pasta + nome + ".dat").to_float32_array()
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
		var meio := Vector3((k.x + 0.5) * celula, 0, (k.y + 0.5) * celula)
		var n := _multimalha(malhas[k.z], grupos[k].size(), meio)
		var mm := n.multimesh
		for i in mm.instance_count:
			var l: PackedFloat32Array = grupos[k][i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l[4]).scaled(Vector3.ONE * l[3]), Vector3(l[0], l[1], l[2]) - meio))
			mm.set_instance_color(i, Color(1, 1, 1, l[6] / 0.5 if l.size() > 6 else 1.0))
		pronto.call(n, k.z)
		add_child(n)


func _arvores() -> void:
	var linhas := _tabela("arvores", 6)
	_repetir(linhas, [moldes.arvore_0, moldes.arvore_1, moldes.arvore_2], CELULA * 2.0, func(l: PackedFloat32Array) -> int: return int(l[5]),
		func(n: MultiMeshInstance3D, _t: int) -> void:
			n.layers = Mundo.CAMADA_MATA
			if MateriaisCenario.leve:
				n.visibility_range_end = NEVOA_FECHA + CELULA)
	for l in linhas:
		var f := CylinderShape3D.new()
		f.radius = 0.24 * l[3]
		f.height = 5.0
		_corpo(f, Transform3D(Basis(), Vector3(l[0], l[1] + 2.4, l[2]))).add_to_group("tronco")


func _plantas() -> void:
	var malhas := []
	for i in 40:
		malhas.append(moldes["planta_%d" % i])
	var linhas := _tabela("plantas", 7)
	if MateriaisCenario.leve:
		var menos: Array[PackedFloat32Array] = []
		for i in range(0, linhas.size(), 4):
			linhas[i][5] = floorf(linhas[i][5] / 4.0) * 4.0       # um molde só por planta: um quarto dos desenhos
			menos.append(linhas[i])
		linhas = menos
	_repetir(linhas, malhas, CELULA if not MateriaisCenario.leve else CELULA * 1.5, func(l: PackedFloat32Array) -> int: return int(l[5]),
		func(n: MultiMeshInstance3D, t: int) -> void: _planta(n, t / 4))


## O mato fecha dos dois lados da trilha e em volta das clareiras, e galhos com folhas se debruçam por cima.
func _mata_fechada(tudo: Node3D) -> void:
	var alturas := {}
	var v: PackedVector3Array = (tudo.find_child("terreno", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in v:
		alturas[Vector2i(roundi(p.x), roundi(p.z))] = p.y
	var r := RandomNumberGenerator.new()
	r.seed = 22
	var postos: Array[Vector2] = []
	var copias := {}                      # [molde, quadrado do mapa] -> transformações
	var por := func(k: int, t: Transform3D) -> void:
		if MateriaisCenario.leve:
			k = 8
		var c := Vector3i(floori(t.origin.x / CELULA), floori(t.origin.z / CELULA), k)
		if not copias.has(c):
			copias[c] = []
		copias[c].append(t)
	for i in 5200 if not MateriaisCenario.leve else 1800:
		var c := curva[r.randi_range(0, curva.size() - 1)]
		var p := Vector2(c.x + r.randf_range(-13, 13), c.z + r.randf_range(-6, 6))
		var d := fora(p.x, p.y)
		if d < 0.55 or d > 3.4 or _ocupado(p) or not alturas.has(Vector2i(p.round())):
			continue
		var longe := true
		for q in postos:
			longe = longe and q.distance_squared_to(p) > 0.95
		if not longe:
			continue
		postos.append(p)
		# baixo na beira, alto atrás
		var e := lerpf(0.62, 1.55, smoothstep(0.5, 2.2, d)) * r.randf_range(0.8, 1.25)
		var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.14, 0.14))
		por.call(r.randi_range(8, 11), Transform3D(b.scaled(Vector3(e, e * r.randf_range(0.9, 1.25), e)), Vector3(p.x, alturas[Vector2i(p.round())] - 0.10, p.y)))
	# aveleiras: arbustos altos inclinados que fecham a trilha como um túnel
	for i in range(6, curva.size() - 5, 2):
		var ao_longo := (curva[i + 1] - curva[i - 1]).normalized()
		var lado := ao_longo.cross(Vector3.UP) * (1.0 if i % 4 == 0 else -1.0)
		for n in 2:
			var p := curva[i] + lado * r.randf_range(2.5, 3.3) + ao_longo * r.randf_range(-0.8, 0.8)
			var chao := Vector2(p.x, p.z)
			if fora(p.x, p.z) < 0.5 or _ocupado(chao) or not alturas.has(Vector2i(chao.round())):
				continue
			var cima := (Vector3.UP - lado * r.randf_range(0.22, 0.50) + ao_longo * r.randf_range(-0.15, 0.15)).normalized()
			var b := Basis(Quaternion(Vector3.UP, cima)) * Basis(Vector3.UP, r.randf() * TAU)
			por.call(r.randi_range(8, 11), Transform3D(b.scaled(Vector3.ONE * r.randf_range(1.75, 2.35)), Vector3(p.x, alturas[Vector2i(chao.round())] - 0.15, p.z)))
	for l in _tabela("arvores", 6):
		var d := fora(l[0], l[2])
		if d > 2.6 or d < 0.0 or l[2] > -5.0 and absf(l[0]) < 4.0:
			continue
		var perto := curva[0]
		for c in curva:
			if Vector2(c.x - l[0], c.z - l[2]).length_squared() < Vector2(perto.x - l[0], perto.z - l[2]).length_squared():
				perto = c
		var rumo := Vector3(perto.x - l[0], 0, perto.z - l[2]).normalized()
		for n in 4:
			# o arbusto deitado vira um galho: a ponta aponta para a trilha e pende
			var q := rumo.rotated(Vector3.UP, r.randf_range(-0.9, 0.9))
			var cima := (q + Vector3.UP * r.randf_range(-0.10, 0.28)).normalized()
			var b := Basis(Quaternion(Vector3.UP, cima)) * Basis(Vector3.UP, r.randf() * TAU)
			por.call(r.randi_range(8, 11), Transform3D(b.scaled(Vector3.ONE * r.randf_range(1.0, 1.55)), Vector3(l[0], l[1] + r.randf_range(2.7, 4.6), l[2])))
	for c: Vector3i in copias:
		var meio := Vector3((c.x + 0.5) * CELULA, 0, (c.y + 0.5) * CELULA)
		var n := _multimalha(moldes["planta_%d" % c.z], copias[c].size(), meio)
		var mm := n.multimesh
		for i in mm.instance_count:
			var t: Transform3D = copias[c][i]
			mm.set_instance_transform(i, Transform3D(t.basis, t.origin - meio))
			mm.set_instance_color(i, Color(1, 1, 1, r.randf_range(0.55, 0.95)))
		n.layers = Mundo.CAMADA_MATA
		n.visibility_range_end = 40.0 if not MateriaisCenario.leve else 24.0
		n.visibility_range_end_margin = 4.0
		n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if not MateriaisCenario.leve else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		add_child(n)


## Lugares que o mato não cobre: construções, bonecos, o que se examina.
func _ocupado(p: Vector2) -> bool:
	if absf(p.x) < 4.6 and p.y > -4.2:
		return true
	for c: Vector2 in CAMERAS:
		if c.distance_to(p) < 1.5:
			return true
	for c: Array in _dados.caixas:
		if Vector2(c[0], c[2]).distance_to(p) < maxf(c[3], c[5]) * 0.5 + 0.7:
			return true
	for b in bonecos:
		if Vector2(b.position.x, b.position.z).distance_to(p) < 1.6:
			return true
	for n: String in lugares:
		if Vector2(lugares[n].x, lugares[n].z).distance_to(p) < 1.9:
			return true
	return false


## Luar atrás da casa do Lio, da ruína e da casa do velho: a névoa acende e as copas recortam feixes.
func _contraluz() -> void:
	_luar(Vector3(-3.5, 10.5, 9.5), Vector3(0.5, 0.5, -6.5))
	_luar(lugares.ruina + Vector3(5.5, 9.5, -8.0), lugares.ruina + Vector3(-1.5, 0.0, 3.5))
	_luar(lugares.velho + Vector3(-4.0, 10.0, -9.0), lugares.velho + Vector3(-0.5, 0.0, 6.0))
	_luar(lugares.ponte + Vector3(3.5, 9.0, -8.5), lugares.ponte + Vector3(0.0, -0.5, 1.5))


## Água do riacho, uma fita que segue o leito gravado pelo Blender.
func _riacho() -> void:
	var pts := PackedVector3Array()
	for p: Array in _dados.riacho:
		pts.append(Vector3(p[0], p[1], p[2]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var s := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		s += pts[i].distance_to(pts[maxi(i - 1, 0)])
		for lado: float in [-1.5, 1.5]:
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(d.cross(Vector3.UP), 1.0))
			st.set_uv(Vector2(lado, s))
			st.add_vertex(pts[i] + d.cross(Vector3.UP) * lado)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/agua.gdshader")
	mat.set_shader_parameter("ondas", ondas())
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.layers = Mundo.CAMADA_FORA
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	Sons.ambiente("riacho", self, lugares.ponte + Vector3(0, -0.4, 0), -4.0, 22.0)


# ------------------------------------------------------------------ casa do velho

func _casa_do_velho() -> void:
	velho.position = lugares.velho
	add_child(velho)


func acender_velho(sim: bool, s := 0.0) -> void:
	velho.acender(sim, s)


# ------------------------------------------------------------------ lampião na varanda do Lio

func _lampiao_da_varanda() -> void:
	var l := OmniLight3D.new()
	l.position = lugares.lampiao
	l.light_color = Color(1.0, 0.60, 0.30)
	l.light_energy = 1.7
	l.light_volumetric_fog_energy = 0.6
	l.omni_range = 7.0
	l.omni_attenuation = 1.25
	l.light_size = 0.03
	l.shadow_enabled = not MateriaisCenario.leve
	l.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_MATA | Mundo.CAMADA_CASA)
	add_child(l)
	var m := _chama(lugares.lampiao, Vector2(0.035, 0.075), 5.0, false)
	_lampiao = [l, m]


## O do galpão é mais fraco e não projeta sombra: ele só tira a lenha do escuro.
func _lampiao_do_galpao() -> void:
	var p: Vector3 = lugares.lampiao_galpao + Vector3(0, 0.10, 0)
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color(1.0, 0.60, 0.30)
	l.light_energy = 1.25
	l.light_volumetric_fog_energy = 0.5
	l.omni_range = 4.2
	l.omni_attenuation = 1.1
	l.light_cull_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	add_child(l)
	var m: MeshInstance3D = _lampiao[1].duplicate()
	m.position = p
	add_child(m)
	_lampiao_galpao = [l, m]


func acender_lampiao(sim: bool, s := 0.0) -> void:
	for n in _lampiao_galpao:
		n.visible = sim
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


## Duas velas acesas no marco da encruzilhada: alguém passou por ali há pouco.
func _velas_do_marco() -> void:
	for p: Vector3 in [lugares.marco + Vector3(-0.01, 0.895, 0.14), lugares.marco + Vector3(0.138, 0.87, 0.052)]:
		_chama(p, Vector2(0.030, 0.070), 4.5)
	var l := OmniLight3D.new()
	l.position = lugares.marco + Vector3(0.18, 1.02, 0.22)
	l.light_color = Color(1.0, 0.58, 0.26)
	l.light_energy = 0.9
	l.light_volumetric_fog_energy = 0.35
	l.omni_range = 4.5
	add_child(l)


# ------------------------------------------------------------------ limites

## Dentro de casa quem segura o Lio são as paredes.
func _livre(p: Vector3) -> bool:
	return p.z > -3.6 or velho.contem(p)


func _physics_process(dt: float) -> void:
	if lio and not MateriaisCenario.leve:         # a sombra do lampião só interessa com o Lio lá fora
		(_lampiao[0] as Light3D).shadow_enabled = lio.global_position.z < -3.0
	super(dt)

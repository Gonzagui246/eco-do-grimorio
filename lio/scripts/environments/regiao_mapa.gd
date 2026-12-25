## Região feita pelo construtor do Blender (blender/casa/regiao.py): a aldeia queimada, o Moinho e as que vierem depois.
## O arquivo do mapa diz onde ficam fogos, braseiros, raízes, resina, baús e as peças que a história mexe.
class_name RegiaoMapa
extends Regiao

const COR_VELA := Color(1.0, 0.62, 0.32)
const MUSGO := {"namaqualand_cliff_01": 0.45, "namaqualand_cliff_02": 0.45, "rock_face_01": 0.45, "rock_face_02": 0.45, "boulder_01": 0.55, "ardosia": 0.55, "fuligem": 0.0, "ferro": 0.0}
## Até onde cada peça é desenhada; o que não está aqui aparece sempre.
const ALCANCE := {"trilha": 60.0, "escaneados": 64.0, "descida": 80.0, "menina": 80.0, "saidas": 70.0, "candeias": 80.0, "juncos": 44.0, "vau": 60.0, "cabana_dentro": 26.0, "queimadas": 95.0, "braseiros": 80.0, "campo": 80.0, "acampamento": 70.0, "marcos": 70.0, "abrigo": 80.0}

var nome := ""
var moveis := {}                    ## peças soltas (portões, cordas, tampas): nome -> MeshInstance3D
var raizes := {}
var braseiros := {}
var resinas := {}
var baus := {}
var fogos: Array[Node3D] = []
var caminhos := {}
var rios: Array[MeshInstance3D] = []
var giros: Array = []               ## o que gira sozinho: [nó, eixo, voltas por segundo]
var cinza_forca := 1.0
var candeias := {}                  ## postes com fogo que o Lio acende: nome -> Candeia
var lago: Lago                      ## só onde o mapa marca um
var agua_baixa := PackedFloat32Array()      ## as alturas a que a água desce, em ordem
var capinzal: Capinzal              ## só onde o mapa marca um campo de capim alto
var velas: VelasDaCasa              ## as que acendem sozinhas, da porta para o fundo
var _cinza: GPUParticles3D
var _camas: Array = []              ## camas de brasa: [material da chama, material das faíscas, luz]
var _frio := 0.0


func montar(qual: String, atmosfera: Atmosfera) -> void:
	nome = qual
	name = qual.capitalize()
	var tudo := _ler(qual)
	_materiais.musgo = MateriaisCenario.MUSGO.merged(MUSGO, true)
	var chao := _terreno()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n.begins_with("terreno"):
			_chao(m, chao)
			continue
		if n.begins_with("planta"):         # plantas que só este mapa tem (o capim alto)
			_materiais.vestir_malha(m.mesh)
			moldes[n] = m.mesh
			m.queue_free()
			continue
		if MateriaisCenario.leve:
			m.mesh = Leveza.simplificar(m.mesh, Leveza.erro(0.06))
		_materiais.vestir_malha(m.mesh)
		if n.begins_with("boneco"):
			bonecos.append(m)
			continue
		m.layers = Mundo.CAMADA_FORA
		if n.begins_with("movel_"):
			moveis[n.trim_prefix("movel_")] = m
			continue
		var peca := n.rstrip("0123456789-").trim_suffix("_").rstrip("0123456789-").trim_suffix("_")       # escaneados_52_18 -> escaneados
		if ALCANCE.has(peca):
			m.visibility_range_end = ALCANCE[peca] * (0.55 if MateriaisCenario.leve else 1.0) + m.get_aabb().size.length() * 0.5
	bonecos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	_sombras(tudo)
	for c: String in _dados.caminhos:
		var l := PackedVector3Array()
		for p: Array in _dados.caminhos[c]:
			l.append(ponto(p))
		caminhos[c] = l
	_caixas()
	for t: Array in _dados.troncos:
		var f := CylinderShape3D.new()
		f.radius = t[3]
		f.height = 5.0
		_corpo(f, Transform3D(Basis(), Vector3(t[0], t[1] + 2.4, t[2]))).add_to_group("tronco")
	for f: Array in _lista("campo"):
		capinzal = Capinzal.new()
		capinzal.preparar(ponto(f), [moldes.planta_40, moldes.planta_41, moldes.planta_42, moldes.planta_43] as Array[Mesh])
		add_child(capinzal)
	_copias()
	_pinheiros_longe()
	_nevoa(atmosfera, 40 if not MateriaisCenario.leve else 12)
	for r: Dictionary in _dados.rios:
		_rio(r)
	_coisas()
	atmosfera.luares.append_array(luares)
	atmosfera.repor()


## As cópias vêm agrupadas por molde e quadrado do mapa; os moldes são os da mata da casa (arredores.gd).
func _copias() -> void:
	var tudo := FileAccess.get_file_as_bytes(_pasta + "copias.dat").to_float32_array()
	var ini := 0
	for g: Array in _dados.copias:
		var molde := int(g[0])
		var n := int(g[3])
		var de := ini
		ini += n * 16
		var qual := "arvore_%d" % (molde - 100) if molde >= 100 else "planta_%d" % (molde - 40 if molde >= 48 else molde)
		if not moldes.has(qual):
			continue
		if capinzal and molde >= 40 and molde < 44:
			capinzal.contar(tudo.slice(de, ini), Vector2(g[1], g[2]))
		if MateriaisCenario.leve and molde < 100:
			n = ceili(n / (4.0 if molde < 48 else 2.5))
		var m := _multimalha(moldes[qual], n, Vector3(g[1], 0, g[2]))
		m.multimesh.buffer = tudo.slice(de, de + n * 16)
		if molde >= 100:
			m.layers = Mundo.CAMADA_MATA
			m.visibility_range_end = 78.0 if not MateriaisCenario.leve else NEVOA_FECHA + CELULA
		elif molde >= 48:
			_planta(m, 2)
			m.visibility_range_end = 44.0 if not MateriaisCenario.leve else 24.0
		else:
			_planta(m, molde / 4)
		add_child(m)


# ------------------------------------------------------------------ o que o arquivo do mapa marca

func _lista(qual: String) -> Array:
	return _dados.extras.get(qual, [])


func _coisas() -> void:
	for f: Array in _lista("fogos"):
		var n := CoisasDoFogo.FogoRuina.new(ponto(f), f[3], f[3] > 0.45 and (f[5] > 0 if f.size() > 5 else nome != "sonho"), false)
		add_child(n)
		fogos.append(n)
		if nome == "aldeia" and f[3] > 0.6:
			n.com_som()
	for f: Array in _lista("raizes"):
		var r := CoisasDoFogo.Raizes.new(f[3], moveis[f[3]], f[4], Vector2(f[5], f[6]))
		add_child(r)
		raizes[f[3].trim_prefix("raizes_")] = r
	for f: Array in _lista("braseiros"):
		var b := CoisasDoFogo.Braseiro.new(f[3], ponto(f), f[4])
		add_child(b)
		braseiros[f[3]] = b
	for f: Array in _lista("resina"):
		var pts := PackedVector3Array()
		var q: Array = f[4]
		for i in range(0, q.size() - 2, 3):
			pts.append(Vector3(q[i], q[i + 1], q[i + 2]))
		var r := CoisasDoFogo.Resina.new(f[3], pts)
		add_child(r)
		resinas[f[3]] = r
	for f: Array in _lista("velas"):
		_chama(ponto(f), Vector2(0.032, 0.075), 4.5)
	for f: Array in _lista("lampioes"):
		_lampiao(ponto(f), f[3] if f.size() > 3 else 1.0)
	for f: Array in _lista("brasas"):
		_brasas(ponto(f), Vector2(f[3], f[4]))
	for f: Array in _lista("baus"):
		var b := Bau.new(f[3], ponto(f), moveis.get("tampa_" + f[3]), f[4] if f.size() > 4 else 0.0)
		add_child(b)
		baus[f[3]] = b
	for f: Array in _lista("luares"):
		_luar(ponto(f), Vector3(f[3], f[4], f[5]))
	for f: Array in _lista("candeias"):
		var c := Candeia.new(f[3], ponto(f))
		add_child(c)
		candeias[f[3]] = c
	for f: Array in _lista("lago"):
		lago = Lago.new()
		add_child(lago)
		lago.montar(ponto(f), Vector2(f[3], f[4]))
		agua_baixa = [f[5], f[6]]
	if _lista("velas_cabana"):
		velas = VelasDaCasa.new(_lista("velas_cabana").map(func(f: Array) -> Vector3: return ponto(f)), lugares.manual + Vector3(-0.30, 0.42, -0.10), lugares.porta)
		add_child(velas)


func _lampiao(p: Vector3, forca: float) -> void:
	_chama(p, Vector2(0.05, 0.10), 5.0)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 0.08, 0)
	l.light_color = COR_VELA
	l.omni_range = 7.0
	l.omni_attenuation = 1.25
	l.light_energy = 2.4 * forca
	l.light_volumetric_fog_energy = 1.1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 48.0
	l.distance_fade_length = 10.0
	add_child(l)


## Cama de brasas de uma forja: chamas baixas, fagulhas e luz de baixo para cima.
func _brasas(p: Vector3, tam: Vector2) -> void:
	var g := Efeitos.chamas(12 if MateriaisCenario.leve else 40, 0.9, Vector2(0.24, 0.30), 0.5, 0.2, 0.30)
	var m: ParticleProcessMaterial = g.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(tam.x * 0.45, 0.02, tam.y * 0.42)
	g.position = p
	add_child(g)
	var b := Efeitos.particulas(p + Vector3(0, 0.2, 0), 26, 2.6, Vector2(0.014, 0.014), Color(1.0, 0.62, 0.24), Color(1.0, 0.25, 0.05, 0.0), 1.2, tam.x * 0.4, 3.0, Vector3(0.08, 0.6, 0.05))
	add_child(b)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 0.7, 0)
	l.light_color = Fogueira.COR
	l.omni_range = 9.0
	l.omni_attenuation = 1.2
	l.light_energy = 3.2
	l.light_volumetric_fog_energy = 1.4
	add_child(l)
	_camas.append([(g.draw_pass_1 as QuadMesh).material, (b.draw_pass_1 as QuadMesh).material, l])


## Fita de água ao longo dos pontos, com a largura que o mapa pede.
func _rio(r: Dictionary) -> void:
	var pts := PackedVector3Array()
	for p: Array in r.pontos:
		pts.append(ponto(p))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var s := 0.0
	var meio: float = r.largura * 0.5
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		s += pts[i].distance_to(pts[maxi(i - 1, 0)])
		for lado: float in [-meio, meio]:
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
	rios.append(m)


## Dá corpo a uma peça solta (portão, porta): uma caixa do tamanho dela, que anda junto.
func tranca(qual: String) -> StaticBody3D:
	var m: MeshInstance3D = moveis[qual]
	var cx := m.get_aabb()
	var f := BoxShape3D.new()
	f.size = cx.size.max(Vector3.ONE * 0.3)
	var s := CollisionShape3D.new()
	s.shape = f
	var c := StaticBody3D.new()
	c.position = cx.get_center()
	c.add_child(s)
	m.add_child(c)
	return c


# ------------------------------------------------------------------ ar da região

## Cinza que cai em volta de quem anda, com uma fagulha ou outra.
## O fogo tomado não aquece: arde roxo e escuro. `s` segundos para mudar.
func frio(k: float, s := 0.0) -> void:
	if s > 0.0:
		create_tween().tween_method(_esfria, _frio, k, s).set_trans(Tween.TRANS_SINE)
	else:
		_esfria(k)


func frio_agora() -> float:
	return _frio


## O calor volta em roda, a partir de `de`: até `raio` já é fogo de verdade, dali para fora ainda é o tomado.
func calor(raio: float, de: Vector3) -> void:
	_pinta(func(q: Vector3) -> float: return smoothstep(raio, raio + 4.0, Vector2(q.x - de.x, q.z - de.z).length()))


func _esfria(k: float) -> void:
	_frio = k
	_pinta(func(_q: Vector3) -> float: return k)


func _pinta(quanto: Callable) -> void:
	for f in fogos:
		if is_instance_valid(f) and f is CoisasDoFogo.FogoRuina:
			(f as CoisasDoFogo.FogoRuina).frio(quanto.call(f.global_position))
	for c: Array in _camas:
		var k: float = quanto.call((c[2] as OmniLight3D).global_position)
		(c[0] as ShaderMaterial).set_shader_parameter("frio", k)
		(c[1] as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color(0.35, 0.32, 3.2), k)
		(c[2] as OmniLight3D).light_color = Fogueira.COR.lerp(Color(0.46, 0.20, 1.0), k)


func cinza(quanta := 1.0) -> void:
	if _cinza:
		_cinza.amount_ratio = quanta
		return
	_cinza = Efeitos.particulas(Vector3.ZERO, 60 if MateriaisCenario.leve else 260, 9.0, Vector2(0.030, 0.030), Color(0.42, 0.41, 0.42, 0.75), Color(0.30, 0.30, 0.32, 0.0), 1.0, 13.0, 0.6, Vector3(0.18, -0.55, 0.10))
	var q: StandardMaterial3D = (_cinza.draw_pass_1 as QuadMesh).material
	q.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_cinza.local_coords = false
	_cinza.amount_ratio = quanta
	_cinza.visibility_aabb = AABB(Vector3(-16, -10, -16), Vector3(32, 24, 32))
	add_child(_cinza)


func _process(dt: float) -> void:
	if _cinza and lio:
		_cinza.global_position = lio.global_position + Vector3(0, 4.6, 0)
	for g: Array in giros:
		g[0].rotate(g[1], TAU * g[2] * dt)


# ------------------------------------------------------------------ baús

## Baú de tampa: abre uma vez e mostra um brilho por dentro.
class Bau extends Node3D:
	var nome := ""
	var aberto := false
	var _tampa: MeshInstance3D
	var _eixo: Vector3

	func _init(qual: String, p: Vector3, tampa: Variant, ang: float) -> void:
		nome = qual
		position = p
		_tampa = tampa
		_eixo = Vector3(cos(ang), 0, -sin(ang))

	func abrir(s := 0.9) -> void:
		if aberto:
			return
		aberto = true
		if _tampa:
			var de := _tampa.transform.basis
			create_tween().tween_method(func(k: float) -> void: _tampa.transform.basis = Basis(_eixo, deg_to_rad(-102.0 * k)) * de, 0.0, 1.0, maxf(0.01, s)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if s <= 0.0:
			return
		Sons.tocar("rangido", global_position, -4.0, 1.2)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.36)
		l.omni_range = 2.6
		l.position.y = 0.25
		add_child(l)
		var t := create_tween()
		t.tween_property(l, "light_energy", 2.2, 0.5).from(0.0)
		t.tween_property(l, "light_energy", 0.0, 2.6)
		t.tween_callback(l.queue_free)

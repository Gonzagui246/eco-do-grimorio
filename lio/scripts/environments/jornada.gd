## A jornada: a trilha que sobe da mata até a montanha, com o campo da lebre, o acampamento, o lago, a cabana e o templo dos magos de luz.
## Fica 400 m a leste, no mesmo mundo, e só existe quando a história chega lá: mundo.gd troca uma região pela outra.
## Tudo vem de blender/casa/jornada.py; aqui entram plantas, colisões, água, fogo, velas e runas.
class_name Jornada
extends Regiao

const COR_VELA := Color(1.0, 0.62, 0.32)
const MUSGO := {"boulder_01": 0.6, "mountainside": 0.35, "drone_rock_01": 0.4, "drone_rock_02": 0.4, "rock_face_01": 0.45, "rock_face_02": 0.45, "ardosia": 0.55, "madeira": 0.25, "modular_wooden_pier_planks": 0.4, "modular_wooden_pier_poles": 0.4}
const ALCANCE := {"trilha": 62.0, "escaneados": 74.0, "campo": 70.0, "acampamento": 60.0, "lago": 66.0, "cabana": 80.0, "cabana_dentro": 24.0, "cabana_moveis": 24.0}     ## até onde cada peça é desenhada; o resto, sempre

var lago := Lago.new()
var fogueira := Fogueira.new()
var capinzal := Capinzal.new()
var marcos: Array[MeshInstance3D] = []      ## as runas sobre as pilhas de pedra
var luz: LuzGuia                            ## quando ela passa, as runas do caminho acendem
var _velas: Array[Node3D] = []              ## chama e luz, aos pares
var _velas_forca := 0.0


func _init() -> void:
	super()
	name = "Jornada"


func montar(atmosfera: Atmosfera) -> void:
	var tudo := _ler("jornada")
	_materiais.musgo = MateriaisCenario.MUSGO.merged(MUSGO)
	var chao := _terreno()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n.begins_with("terreno"):
			_chao(m, chao)
			continue
		if n.begins_with("planta"):
			_materiais.vestir_malha(m.mesh)
			moldes[n] = m.mesh
			m.queue_free()
			continue
		if MateriaisCenario.leve:
			m.mesh = Leveza.simplificar(m.mesh, 0.012 if n.begins_with("cabana_") else Leveza.erro(0.06))
		_materiais.vestir_malha(m.mesh)
		if n.begins_with("boneco"):
			bonecos.append(m)
		else:
			m.layers = Mundo.CAMADA_FORA
		var peca := n.rstrip("0123456789").trim_suffix("_")          # escaneados_03 -> escaneados
		if ALCANCE.has(peca):
			m.visibility_range_end = ALCANCE[peca] * (0.55 if MateriaisCenario.leve else 1.0) + m.get_aabb().size.length() * 0.5
	bonecos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	_sombras(tudo)
	_caixas()
	for t: Array in _dados.troncos:
		var f := CylinderShape3D.new()
		f.radius = t[3]
		f.height = 5.0
		_corpo(f, Transform3D(Basis(), Vector3(t[0], t[1] + 2.4, t[2]))).add_to_group("tronco")
	capinzal.preparar(lugares.campo, [moldes.planta_40, moldes.planta_41, moldes.planta_42, moldes.planta_43] as Array[Mesh])
	add_child(capinzal)
	_copias()
	_pinheiros_longe()
	var c := ponto(_dados.lago.centro)
	_nevoa(atmosfera, 46 if not MateriaisCenario.leve else 14)
	_nevoa(atmosfera, 14 if not MateriaisCenario.leve else 5, 9, func(r: RandomNumberGenerator) -> Vector3: return c + Vector3(r.randf_range(-11, 13), r.randf_range(0.4, 1.1), r.randf_range(-10, 10)))
	add_child(lago)
	lago.montar(c, Vector2(_dados.lago.raio[0], _dados.lago.raio[1]))
	fogueira.position = lugares.fogueira
	add_child(fogueira)
	_contraluz()
	atmosfera.luares.append_array(luares)
	atmosfera.repor()
	_velas_da_cabana()
	_runas()


## As cópias vêm prontas do Blender, agrupadas por molde e quadrado do mapa, no formato que o MultiMesh lê direto.
func _copias() -> void:
	var tudo := FileAccess.get_file_as_bytes(_pasta + "copias.dat").to_float32_array()
	var ini := 0
	for g: Array in _dados.copias:
		var molde := int(g[0])
		var n := int(g[3])
		var de := ini
		ini += n * 16
		if molde >= 40 and molde < 44:
			capinzal.contar(tudo.slice(de, ini), Vector2(g[1], g[2]))
		if MateriaisCenario.leve and molde < 100:
			n = ceili(n / (4.0 if molde < 48 else 2.5))       # a ordem é sorteada: o começo do grupo já é uma amostra
		var malha: Mesh = moldes["arvore_%d" % (molde - 100) if molde >= 100 else "planta_%d" % (molde - 40 if molde >= 48 else molde)]
		var m := _multimalha(malha, n, Vector3(g[1], 0, g[2]))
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


## Luar atrás de cada lugar do caminho.
func _contraluz() -> void:
	var l := lugares
	_luar(l.campo + Vector3(-6.0, 11.0, -14.0), l.campo + Vector3(1.0, 0.0, 2.0))
	_luar(l.acampamento + Vector3(6.0, 10.0, -9.0), l.acampamento + Vector3(-2.0, 0.0, 3.0))
	_luar(l.pier + Vector3(14.0, 11.0, -8.0), l.pier + Vector3(2.0, 0.0, 2.0))
	_luar(l.cabana + Vector3(-8.0, 10.0, 8.5), l.porta + Vector3(0.0, 0.8, 0.4))          # de frente: a porta precisa ser vista
	_luar(l.templo + Vector3(1.0, 13.0, -9.0), l.templo + Vector3(-0.5, 0.0, 9.0))
	_luar(l.patio + Vector3(13.0, 11.0, -4.0), l.patio + Vector3(-1.0, 0.0, 1.0))


# ------------------------------------------------------------------ cabana

func _velas_da_cabana() -> void:
	for v: Array in _dados.velas:
		var p := ponto(v)
		var m := _chama(p, Vector2(0.032, 0.075), 4.5)
		_velas.append(m)
	var l := OmniLight3D.new()
	l.position = lugares.manual + Vector3(-0.30, 0.42, -0.10)
	l.light_color = COR_VELA
	l.omni_range = 5.5
	l.omni_attenuation = 1.2
	l.shadow_enabled = not MateriaisCenario.leve
	l.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	l.light_volumetric_fog_energy = 0.7
	add_child(l)
	_velas.append(l)
	# a ordem em que acendem: da porta para o fundo
	var longe := 0.01
	for n in _velas:
		longe = maxf(longe, n.position.distance_to(lugares.porta))
	for n in _velas:
		n.set_meta("ordem", n.position.distance_to(lugares.porta) / longe)
	acender_velas(false)


func acender_velas(sim: bool, s := 0.0) -> void:
	if s > 0.0:
		create_tween().tween_method(_poe_velas, _velas_forca, 1.0 if sim else 0.0, s).set_trans(Tween.TRANS_SINE)
	else:
		_poe_velas(1.0 if sim else 0.0)


func _poe_velas(k: float) -> void:
	_velas_forca = k
	for n in _velas:
		var meu := smoothstep(0.0, 0.12, k - n.get_meta("ordem") * 0.88)
		n.visible = meu > 0.01
		if n is OmniLight3D:
			n.light_energy = 3.2 * k * k
			n.visible = k > 0.05
		else:
			n.scale = Vector3.ONE * maxf(0.05, meu)


# ------------------------------------------------------------------ runas do caminho

func _runas() -> void:
	for i in _dados.marcos.size():
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.62, 0.62)
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/runa.gdshader")
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		s.set_shader_parameter("qual", float((i * 7 + 3) % 24))
		q.material = s
		m.mesh = q
		m.position = ponto(_dados.marcos[i]) + Vector3(0, 0.34, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		var l := OmniLight3D.new()
		l.light_color = LuzGuia.COR
		l.omni_range = 3.0
		l.light_energy = 0.0
		l.light_volumetric_fog_energy = 0.8
		m.add_child(l)
		marcos.append(m)


func acender_runa(i: int, s := 1.2) -> void:
	var m := marcos[i]
	if m.visible:
		return
	m.visible = true
	var mat: ShaderMaterial = (m.mesh as QuadMesh).material
	var l: OmniLight3D = m.get_child(0)
	create_tween().tween_method(func(k: float) -> void:
		mat.set_shader_parameter("forca", k)
		l.light_energy = 0.8 * k, 0.0, 1.0, s).set_trans(Tween.TRANS_BACK)
	Sons.tocar("luz_surge", m.position, -16.0, 1.5)


func _process(_dt: float) -> void:
	if luz and luz.forca > 0.5:
		for i in marcos.size():
			if not marcos[i].visible and marcos[i].position.distance_to(luz.position) < 4.0:
				acender_runa(i)

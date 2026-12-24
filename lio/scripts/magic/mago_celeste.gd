## O Mago de Luz em que o Lio se transforma, em três níveis (contexto/referencias/mago_de_luz_niveis_24-12.png).
## 1, Despertar da Luz: manto creme e ouro, asas pequenas ainda transparentes, uma faixa de escrita.
## 2, Ressonância Divina: asas de ouro, coroa de pontas e quatro selos que pairam em volta.
## 3, Julgamento Celestial: seis asas, rodas de escrita com olhos e penas que caem.
## `surge` forma o corpo dos pés à cabeça, `abre` estende as asas, `forca` é o brilho geral. A pose é a do Lio, osso por osso.
class_name MagoCeleste
extends Node3D

const CORPO := "res://assets/characters/luz/mago_celeste.glb"
const PECAS := "res://assets/characters/luz/pecas_celestes.glb"
const FILEIRAS := [[15, 1.30, 0.23, 0.0], [14, 0.95, 0.22, 0.25], [12, 0.62, 0.20, 0.6], [10, 0.38, 0.17, 1.0]]       ## penas, comprimento, largura, 1 = coberta
const BRACO := [Vector2(0.04, 0.0), Vector2(0.42, 0.40), Vector2(0.98, 0.92), Vector2(1.42, 1.04)]     ## osso da asa aberta (para fora, para cima)
## Por nível, os pares de asas: [tamanho, giro para fora em graus, altura da raiz, distância das costas]
const ASAS := [
	[[0.66, 4.0, 0.02, 0.0]],
	[[1.12, 0.0, 0.02, 0.0]],
	[[1.16, -14.0, 0.10, 0.0], [1.02, 34.0, -0.02, 0.07], [0.86, 84.0, -0.16, 0.14]],
]
const VEU_DO_PAR := [0.25, 0.75, 1.0]
const SELOS := [Vector3(-0.74, 1.98, -0.25), Vector3(0.74, 1.98, -0.25), Vector3(-0.98, 1.38, -0.10), Vector3(0.98, 1.38, -0.10)]
const CHAO := [1.15, 1.45, 1.90]        ## raio do círculo aos pés dele, em tamanhos do Lio

var surge := 0.0
var abre := 0.0
var porte := 1.0                        ## tamanho das asas; menores enquanto ele anda e luta
var forca := 1.0
var veu := 0.0                          ## 0 a 1: no jogo as asas deixam ver a luta por trás, mais as de baixo
var some_perto := 0.0
var nivel := 1
var rodas := RodasLuz.new()
var _corpo := ShaderMaterial.new()
var _pena: Array[ShaderMaterial] = []   ## um por par de asas
var _costas := BoneAttachment3D.new()
var _cabeca := BoneAttachment3D.new()
var _asas: Array[Dictionary] = []       ## {no, mm, lado, giro}
var _coroa: MeshInstance3D
var _selos: Array[MeshInstance3D] = []
var _circulo := MeshInstance3D.new()
var _penas: GPUParticles3D
var _malha_pena: Mesh
var _luz := OmniLight3D.new()
var _t := 0.0
var _abriu := -1.0                      ## a abertura em que as penas foram postas pela última vez
var _de: Skeleton3D
var _para: Skeleton3D
var _pares := PackedInt32Array()


static func peca(nome: String) -> Mesh:
	var tudo: Node = (load(PECAS) as PackedScene).instantiate()
	var m: Mesh = (tudo.find_child(nome, true, false) as MeshInstance3D).mesh
	tudo.free()
	return m


static func material() -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/mago_celeste.gdshader")
	s.set_shader_parameter("ruido", GiganteLuz._ruido())
	s.set_shader_parameter("runas", AneisMagia.RUNAS)
	return s


## `de` é o esqueleto do Lio que ele copia.
func montar(de: Skeleton3D) -> void:
	var mago: Node3D = load(CORPO).instantiate()
	add_child(mago)
	_corpo = material()
	_de = de
	_para = mago.find_child("Skeleton3D", true, false)
	for m: MeshInstance3D in mago.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _corpo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4.0
	for i in _de.get_bone_count():
		var o := _para.find_bone(_de.get_bone_name(i))
		if o >= 0:
			_pares.append_array([i, o])
	_costas.bone_name = "UpperChest"
	_para.add_child(_costas)
	_cabeca.bone_name = "Head"
	_para.add_child(_cabeca)
	_malha_pena = peca("PenaCeleste")
	_coroa = MeshInstance3D.new()
	_coroa.mesh = peca("CoroaCeleste")
	_coroa.material_override = material()
	_coroa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_coroa)
	for i in SELOS.size():
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.36
		m.mesh = q
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/selo_ar.gdshader")
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		s.set_shader_parameter("qual", [2.0, 9.0, 14.0, 21.0][i])
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_selos.append(m)
	var c := ShaderMaterial.new()
	c.shader = preload("res://shaders/selo.gdshader")
	c.set_shader_parameter("ruido", Caminhante.ruido())
	c.set_shader_parameter("runas", AneisMagia.RUNAS)
	c.set_shader_parameter("simbolos", 1.0)
	c.set_shader_parameter("racha", 0.0)
	c.set_shader_parameter("aberto", 1.0)
	_circulo.mesh = _disco()
	_circulo.material_override = c
	_circulo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_circulo.position.y = 0.035
	add_child(_circulo)
	rodas.position.y = 1.02
	add_child(rodas)
	_luz.omni_range = 13.0
	_luz.omni_attenuation = 1.1
	_luz.position = Vector3(0, 1.1, 0.35)
	_luz.light_volumetric_fog_energy = 0.9
	add_child(_luz)
	_aplicar()


## Quadro deitado com UV de -1 a 1, como o selo do chão espera.
func _disco() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Veste o que o nível tem: asas, coroa, selos, rodas, penas no ar.
func por_nivel(n: int) -> void:
	nivel = n
	var cor: Color = EspecialLuz.CORES[n - 1]
	var quente: float = [0.0, 0.45, 1.0][n - 1]
	rodas.montar(n, cor)
	for m: ShaderMaterial in [_corpo, _coroa.material_override]:
		m.set_shader_parameter("quente", quente)
	for s in _selos:
		(s.material_override as ShaderMaterial).set_shader_parameter("cor", cor)
	(_circulo.material_override as ShaderMaterial).set_shader_parameter("cor", cor)
	_circulo.scale = Vector3(CHAO[n - 1], 1.0, CHAO[n - 1])
	_luz.light_color = LuzGuia.COR.lerp(cor, 0.35 * n)
	for a in _asas:
		a.no.queue_free()
	_asas.clear()
	_pena.clear()
	for par: Array in ASAS[n - 1]:
		var pena := ShaderMaterial.new()
		pena.shader = preload("res://shaders/pena_luz.gdshader") if n == 1 else preload("res://shaders/pena_celeste.gdshader")      # no primeiro nível a asa ainda é transparente
		if n == 1:
			pena.set_shader_parameter("cor", cor)
		else:
			pena.set_shader_parameter("quente", quente)
		_pena.append(pena)
		for lado in 2:
			var no := Node3D.new()
			add_child(no)
			var total := 0
			for f: Array in FILEIRAS:
				total += f[0]
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_colors = true
			m.mesh = _malha_pena
			m.instance_count = total
			m.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = m
			mi.material_override = pena
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.add_child(mi)
			RenderingServer.multimesh_set_physics_interpolated(m.get_rid(), false)
			_asas.append({"no": no, "mm": m, "lado": 1.0 if lado == 0 else -1.0, "par": par})
	if _penas:
		_penas.queue_free()
		_penas = null
	if n >= 2:
		_penas = Efeitos.particulas(Vector3(0, 1.9, 0), (14 if n == 2 else 34) if not MateriaisCenario.leve else 8, 4.5, Vector2(0.035, 0.11), Color(1.0, 0.80, 0.36), Color(1.0, 0.50, 0.10, 0.0), 0.10, 1.5, 0.9, Vector3(0.05, -0.16, 0))
		add_child(_penas)
	_abriu = -1.0
	_aplicar()


func _osso(s: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * (BRACO.size() - 1)
	var i := mini(int(x), BRACO.size() - 2)
	return (BRACO[i] as Vector2).lerp(BRACO[i + 1], x - i)


## As penas só mudam de lugar quando a asa abre ou fecha; o bater é o giro da asa inteira.
func _poe_penas(a: Dictionary) -> void:
	var sg: float = a.lado
	var i := 0
	for f in FILEIRAS.size():
		var fila: Array = FILEIRAS[f]
		for k in int(fila[0]):
			var s := float(k) / (int(fila[0]) - 1)
			var chega := smoothstep(s * 0.45, s * 0.45 + 0.55, abre)              # a asa se desdobra da raiz para a ponta
			var o := _osso(s * (1.0 - 0.03 * f)) * Vector2(lerpf(0.30, 1.0, chega), lerpf(0.25, 1.0, chega))
			var ang := lerpf(deg_to_rad(176.0), deg_to_rad(lerpf(162.0, 26.0 + 13.0 * f, pow(s, 0.80))), chega)
			var y := Vector3(sin(ang) * sg, cos(ang), -0.10 - 0.08 * s).normalized()
			var c: float = float(fila[1]) * lerpf(0.55, 1.0, chega) * (0.78 + 0.50 * sin(PI * (0.22 + 0.62 * s)))
			var x := y.cross(Vector3.BACK).normalized()
			var p := Vector3(o.x * sg, o.y, -0.07 * s + 0.030 * f + 0.004 * k)
			a.mm.set_instance_transform(i, Transform3D(Basis(x * float(fila[2]) * (1.0 + 0.25 * s), y * c, x.cross(y) * c), p))
			a.mm.set_instance_color(i, Color(fmod(k * 0.37 + f * 0.21, 1.0), fila[3], 0, smoothstep(0.0, 0.20, abre) * lerpf(0.5, 1.0, chega)))
			i += 1


func _poe_asas() -> void:
	var raiz := to_local(_costas.global_position) + Vector3(0, 0.06, -0.20)
	if absf(abre - _abriu) > 0.002:
		_abriu = abre
		for a in _asas:
			_poe_penas(a)
	for i in _asas.size():
		var a := _asas[i]
		var par: Array = a.par
		var bate := deg_to_rad(4.5) * sin(_t * 1.6 - 0.7 * (i / 2)) * abre
		var giro := deg_to_rad(float(par[1])) * smoothstep(0.1, 0.9, abre) + bate
		var b := Basis(Vector3.BACK, -giro * a.lado) * Basis(Vector3.UP, a.lado * (0.20 + 1.6 * bate))
		a.no.transform = Transform3D(b.scaled(Vector3.ONE * float(par[0]) * porte), raiz + Vector3(0.05 * a.lado, par[2], -float(par[3])))


func _process(dt: float) -> void:
	_t += dt
	for i in range(0, _pares.size(), 2):
		_para.set_bone_pose_position(_pares[i + 1], _de.get_bone_pose_position(_pares[i]))
		_para.set_bone_pose_rotation(_pares[i + 1], _de.get_bone_pose_rotation(_pares[i]))
	_aplicar()


func _aplicar() -> void:
	var brilho: float = EspecialLuz.BRILHO[nivel - 1]
	_corpo.set_shader_parameter("forca", (0.92 + 0.20 * brilho) * forca)
	_corpo.set_shader_parameter("surge", surge)
	_corpo.set_shader_parameter("some_perto", some_perto * 0.36)
	for i in _pena.size():
		_pena[i].set_shader_parameter("forca", (1.5 if nivel == 1 else 0.80 + 0.20 * brilho) * forca)
		_pena[i].set_shader_parameter("some_perto", some_perto * 1.3)
		if nivel > 1:
			_pena[i].set_shader_parameter("veu", veu * VEU_DO_PAR[i])
	var h := smoothstep(0.80, 1.0, surge)
	if _cabeca.is_inside_tree():
		_poe_asas()
		_coroa.position = to_local(_cabeca.global_position) + Vector3(0, 0.14, -0.22)
	_coroa.visible = h > 0.01 and nivel >= 2
	_coroa.basis = Basis(Vector3.BACK, 0.12 * sin(_t * 0.7)).scaled(Vector3.ONE * lerpf(0.3, 1.05 if nivel == 2 else 1.2, h))
	(_coroa.material_override as ShaderMaterial).set_shader_parameter("forca", 1.35 * forca)
	for i in _selos.size():
		var k := h * forca if nivel >= 2 else 0.0
		_selos[i].visible = k > 0.01
		_selos[i].position = SELOS[i] * Vector3(1.0 + 0.10 * (nivel - 2), 1, 1) + Vector3(0, 0.05 * sin(_t * 1.3 + i * 1.7), 0)
		(_selos[i].material_override as ShaderMaterial).set_shader_parameter("forca", 0.9 * k)
	_circulo.visible = surge > 0.02
	(_circulo.material_override as ShaderMaterial).set_shader_parameter("forca", (0.55 + 0.30 * nivel) * forca * smoothstep(0.0, 0.4, surge))
	if _penas:
		_penas.emitting = h > 0.5 and forca > 0.4
	rodas.some_perto = some_perto
	rodas.forca = 0.95 * forca * brilho
	_luz.light_energy = 2.4 * forca * brilho * brilho * smoothstep(0.0, 0.5, surge)

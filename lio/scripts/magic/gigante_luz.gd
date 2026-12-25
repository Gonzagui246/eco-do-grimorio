## O mago gigante de luz em que o Lio se transforma: corpo translúcido, auréola de runas e asas de penas acesas.
## `surge` forma o corpo dos pés à cabeça, `abre` estende as asas, `forca` é o brilho geral. Usa as animações do Lio.
class_name GiganteLuz
extends Node3D

const COR := Color(1.0, 0.65, 0.10)
const FILEIRAS := [[14, 1.45, 0.30, 0.9], [12, 0.98, 0.27, 0.75], [10, 0.60, 0.23, 0.7]]     ## penas, comprimento, largura, brilho
const BRACO := [Vector2(0.05, 0.0), Vector2(0.55, 0.42), Vector2(1.20, 0.98), Vector2(1.62, 1.08)]     ## osso da asa aberta (para fora, para cima)

var surge := 0.0
var abre := 0.0
var forca := 1.0
var nivel_forca := 1.0                  ## brilho do nível do Mago de Luz
var rodas := RodasLuz.new()
var halo := true
var asas := 1.0                         ## brilho das penas em relação ao corpo
var _corpo := ShaderMaterial.new()
var _pena := ShaderMaterial.new()
var _tocador := AnimationPlayer.new()
var _costas := BoneAttachment3D.new()
var _cabeca := BoneAttachment3D.new()
var _asas: Array[MultiMesh] = []
var _halo := Node3D.new()
var _aneis: Array[ShaderMaterial] = []
var _luz := OmniLight3D.new()
var _t := 0.0
var _de: Skeleton3D                     ## com ele, o gigante copia a pose do Lio em vez de tocar as próprias animações
var _para: Skeleton3D
var _pares := PackedInt32Array()


## `espelho` = no jogo: filho do corpo do Lio, que é quem cresce; cada osso segue o dele. Sem isso, numa cena, `tocar` escolhe a animação.
func montar(lio: PlayerController, escala := 4.2, espelho := false) -> void:
	if not espelho:
		scale = Vector3.ONE * escala
	var mago: Node3D = load("res://assets/characters/luz/mago_luz.glb").instantiate()
	add_child(mago)
	var esq: Skeleton3D = mago.find_child("Skeleton3D", true, false)
	_corpo.shader = load("res://shaders/mago_luz.gdshader")
	_corpo.set_shader_parameter("cor", COR)
	_corpo.set_shader_parameter("ruido", _ruido())
	for m: MeshInstance3D in mago.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _corpo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4.0
	if espelho:
		_de = lio.visual.get_node("CharacterModel").find_child("Skeleton3D", true, false)
		_para = esq
		for i in _de.get_bone_count():
			if esq.find_bone(_de.get_bone_name(i)) >= 0:
				_pares.append_array([i, esq.find_bone(_de.get_bone_name(i))])
	else:
		mago.add_child(_tocador)
		_tocador.root_node = _tocador.get_path_to(mago)
		_tocador.add_animation_library("", _biblioteca(lio, mago, esq))
	_costas.bone_name = "UpperChest"
	esq.add_child(_costas)
	_cabeca.bone_name = "Head"
	esq.add_child(_cabeca)
	_pena.shader = load("res://shaders/pena_luz.gdshader")
	_pena.set_shader_parameter("cor", COR)
	for lado in 2:
		add_child(_asa())
	add_child(_halo)
	for d: Array in [[0.34, 0.12, 1.0, 0.035, 2.0], [0.43, 0.035, 0.0, -0.02, 1.0], [0.27, 0.030, 0.0, 0.03, 1.0]]:
		_halo.add_child(_anel(d))
	var raios := MultiMeshInstance3D.new()
	raios.multimesh = _penas(24)
	raios.material_override = _pena
	for i in 24:
		var a := TAU * i / 24.0
		var y := Vector3(sin(a), cos(a), 0)
		var c := 0.34 if i % 2 == 0 else 0.20
		raios.multimesh.set_instance_transform(i, Transform3D(Basis(y.cross(Vector3.BACK) * 0.045, y * c, Vector3.BACK), y * 0.46))
		raios.multimesh.set_instance_color(i, Color(i / 24.0, 0, 0, 0.8))
	_halo.add_child(raios)
	rodas.position.y = 1.02
	add_child(rodas)
	_luz.light_color = LuzGuia.COR
	_luz.omni_range = 5.5 * escala
	_luz.omni_attenuation = 1.1
	_luz.position.y = 1.0
	_luz.light_volumetric_fog_energy = 0.9
	add_child(_luz)
	for a in _asas:
		RenderingServer.multimesh_set_physics_interpolated(a.get_rid(), false)          # as penas mudam a cada quadro
	_aplicar()


## No jogo: quanta luz e quantas rodas ele tem. Nas visões ele fica como sempre foi, sem rodas.
func por_nivel(n: int) -> void:
	var cor: Color = EspecialLuz.CORES[n - 1]
	nivel_forca = EspecialLuz.BRILHO[n - 1]
	rodas.montar(n, cor)
	for m: ShaderMaterial in [_corpo, _pena] + _aneis:
		m.set_shader_parameter("cor", cor)
	_luz.light_color = LuzGuia.COR.lerp(cor, 0.35 * n)


func tocar(nome: String, mistura := 0.5, ritmo := 1.0) -> void:
	_tocador.play(nome, mistura, ritmo)


static func _ruido() -> NoiseTexture2D:
	var n := NoiseTexture2D.new()
	n.seamless = true
	n.width = 256
	n.height = 256
	n.noise = FastNoiseLite.new()
	n.noise.frequency = 0.018
	return n


## As animações do Lio valem aqui: mesmo esqueleto, só muda o caminho até ele.
func _biblioteca(lio: PlayerController, mago: Node, esq: Skeleton3D) -> AnimationLibrary:
	var dele: AnimationPlayer = lio.visual.find_child("AnimationPlayer", true, false)
	var l := AnimationLibrary.new()
	for n in ["solto_parado", "solto_andar", "fogo_peito", "fogo_circulo", "fogo_palma", "feitico"]:
		var a: Animation = dele.get_animation(n).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var osso := a.track_get_path(i).get_concatenated_subnames()
			if esq.find_bone(osso) < 0:
				a.remove_track(i)
			else:
				a.track_set_path(i, NodePath("%s:%s" % [mago.get_path_to(esq), osso]))
		l.add_animation(n, a)
	return l


func _penas(n: int) -> MultiMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset.y = 0.5
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = q
	m.instance_count = n
	m.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	return m


func _asa() -> MultiMeshInstance3D:
	var n := 0
	for f: Array in FILEIRAS:
		n += f[0]
	var m := MultiMeshInstance3D.new()
	m.multimesh = _penas(n)
	m.material_override = _pena
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_asas.append(m.multimesh)
	return m


func _anel(d: Array) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = AneisMagia._elipse(1.0, 1.0, d[1] / d[0])
	m.scale = Vector3.ONE * d[0]
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/anel.gdshader")
	s.set_shader_parameter("cor", COR)
	s.set_shader_parameter("runas", AneisMagia.RUNAS)
	s.set_shader_parameter("simbolos", d[2])
	s.set_shader_parameter("gira", d[3])
	s.set_shader_parameter("voltas", d[4])
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aneis.append(s)
	return m


func _osso(s: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * (BRACO.size() - 1)
	var i := mini(int(x), BRACO.size() - 2)
	return (BRACO[i] as Vector2).lerp(BRACO[i + 1], x - i)


func _poe_asas() -> void:
	var raiz := to_local(_costas.global_position) + Vector3(0, 0.08, -0.17)
	var bate := 0.05 * sin(_t * 1.5) * abre
	for lado in 2:
		var sg := 1.0 if lado == 0 else -1.0
		var i := 0
		for f in FILEIRAS.size():
			var fila: Array = FILEIRAS[f]
			for k in int(fila[0]):
				var s := float(k) / (int(fila[0]) - 1)
				var chega := smoothstep(s * 0.45, s * 0.45 + 0.55, abre)              # a asa se desdobra da raiz para a ponta
				var o := _osso(s) * Vector2(lerpf(0.30, 1.0, chega), lerpf(0.25, 1.0, chega))
				var ang := lerpf(deg_to_rad(176.0), deg_to_rad(lerpf(168.0, 38.0 + 12.0 * f, pow(s, 0.85))), chega) + bate * (0.6 + s)
				var y := Vector3(sin(ang) * sg, cos(ang), -0.16 - 0.10 * s).normalized()
				var p := raiz + Vector3(o.x * sg, o.y + bate * s, -0.10 * s - 0.03 * (2 - f))
				var c: float = fila[1] * lerpf(0.55, 1.0, chega) * (0.82 + 0.45 * sin(PI * (0.25 + 0.65 * s)))
				var x := y.cross(Vector3.BACK).normalized()
				_asas[lado].set_instance_transform(i, Transform3D(Basis(x * float(fila[2]), y * c, x.cross(y)), p))
				_asas[lado].set_instance_color(i, Color(fmod(k * 0.37 + f * 0.21, 1.0), 0, 0, float(fila[3]) * smoothstep(0.0, 0.25, abre) * lerpf(0.35, 1.0, chega)))
				i += 1


func _process(dt: float) -> void:
	_t += dt
	for i in range(0, _pares.size(), 2):
		_para.set_bone_pose_position(_pares[i + 1], _de.get_bone_pose_position(_pares[i]))
		_para.set_bone_pose_rotation(_pares[i + 1], _de.get_bone_pose_rotation(_pares[i]))
	_aplicar()


func _aplicar() -> void:
	_corpo.set_shader_parameter("forca", 1.35 * forca * nivel_forca)
	_corpo.set_shader_parameter("surge", surge)
	_pena.set_shader_parameter("forca", 0.78 * forca * asas * nivel_forca)
	if _cabeca.is_inside_tree():
		_poe_asas()
		_halo.position = to_local(_cabeca.global_position) + Vector3(0, 0.13, -0.20)
	var h := smoothstep(0.80, 1.0, surge)
	_halo.visible = halo and h > 0.01
	_halo.scale = Vector3.ONE * lerpf(0.4, 1.0, h)
	for s in _aneis:
		s.set_shader_parameter("forca", 1.3 * forca * h * nivel_forca)
	rodas.forca = 0.95 * forca * nivel_forca
	_luz.light_energy = 2.6 * forca * nivel_forca * nivel_forca * smoothstep(0.0, 0.5, surge)

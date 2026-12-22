## A luz: um ponto dourado que flutua, ilumina o que está em volta e conduz o Lio.
class_name LuzGuia
extends Node3D

const COR := Color(1.0, 0.74, 0.36)

var lio: PlayerController
var forca := 0.0                    ## 0 = apagada, 1 = acesa
var chegou := false                 ## terminou o caminho
var _caminho: PackedVector3Array
var _comprimento: PackedFloat32Array
var _s := 0.0                       ## metros já percorridos no caminho
var _seguindo := false
var _onde := Vector3.ZERO           ## posição sem a flutuação
var _tempo := 0.0
var _luz := OmniLight3D.new()
var _nucleo: MeshInstance3D
var _halo: MeshInstance3D
var _rastro: GPUParticles3D
var _som: AudioStreamPlayer3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_onde = position
	_luz.light_color = COR
	_luz.omni_range = 11.0
	_luz.omni_attenuation = 1.3
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.light_size = 0.05
	add_child(_luz)
	_halo = _bola(1.5, 0.35)
	_nucleo = _chama_viva(1.1)
	_rastro = Efeitos.particulas(Vector3.ZERO, 70, 2.6, Vector2(0.012, 0.012), Color(1.0, 0.78, 0.42), Color(1.0, 0.5, 0.15, 0.0), 0.22, 0.09, 3.2, Vector3(0, 0.05, 0))
	_rastro.local_coords = false
	add_child(_rastro)
	_som = Sons.ambiente("luz_presenca", self, Vector3.ZERO, -80.0, 26.0)
	_atualiza()


func _bola(tam: float, brilho: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.disable_fog = true
	mat.albedo_texture = Efeitos.bolinha(true)
	mat.albedo_color = Color(COR.r * brilho, COR.g * brilho, COR.b * brilho)
	mat.proximity_fade_enabled = tam > 1.0
	mat.proximity_fade_distance = 0.5
	q.material = mat
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## O corpo da luz: um quadro só, com a forma desenhada no shader.
func _chama_viva(tam: float) -> MeshInstance3D:
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.018
	ruido.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = ruido
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/luz.gdshader")
	mat.set_shader_parameter("ruido", t)
	mat.set_shader_parameter("cor", COR)
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = mat
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func acender(s := 2.0) -> void:
	create_tween().tween_property(self, "forca", 1.0, s).set_trans(Tween.TRANS_SINE)


func apagar(s := 2.0) -> void:
	create_tween().tween_property(self, "forca", 0.0, s).set_trans(Tween.TRANS_SINE)


func colocar(p: Vector3) -> void:
	_onde = p
	_seguindo = false
	position = p


## Vai flutuando por uma lista de pontos em `s` segundos.
func passear(pontos: Array[Vector3], s: float) -> void:
	_seguindo = false
	var c := Curve3D.new()
	var todos := [_onde] + pontos
	for i in todos.size():
		var tan: Vector3 = (todos[mini(i + 1, todos.size() - 1)] - todos[maxi(i - 1, 0)]) / 6.0
		c.add_point(todos[i], -tan, tan)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: _onde = c.sample_baked(k * c.get_baked_length(), true), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Conduz o Lio pelo caminho: anda quando ele se aproxima e espera quando ele fica para trás.
func conduzir(caminho: PackedVector3Array) -> void:
	_caminho = caminho
	_comprimento = PackedFloat32Array([0.0])
	for i in range(1, caminho.size()):
		_comprimento.append(_comprimento[i - 1] + caminho[i - 1].distance_to(caminho[i]))
	_s = _mais_perto(_onde)
	chegou = false
	_seguindo = true


func _mais_perto(p: Vector3) -> float:
	var melhor := 0
	for i in _caminho.size():
		if _caminho[i].distance_to(p) < _caminho[melhor].distance_to(p):
			melhor = i
	return _comprimento[melhor]


func _ponto(s: float) -> Vector3:
	var i := clampi(_comprimento.bsearch(s), 1, _caminho.size() - 1)
	return _caminho[i - 1].lerp(_caminho[i], clampf(inverse_lerp(_comprimento[i - 1], _comprimento[i], s), 0, 1))


## Metros do caminho que o Lio já fez.
func progresso_do_lio() -> float:
	return _mais_perto(lio.global_position) if _caminho else 0.0


func _process(dt: float) -> void:
	_tempo += dt
	if _seguindo:
		var folga := _s - _mais_perto(lio.global_position)
		# quanto mais perto ele chega, mais depressa ela se afasta
		var v := 5.2 * (1.0 - smoothstep(4.0, 8.5, folga))
		_s = minf(_s + v * dt, _comprimento[-1])
		chegou = _s >= _comprimento[-1] - 0.05
		var p := _ponto(_s) + Vector3(sin(_tempo * 0.6) * 0.35, 1.55, 0)
		_onde = _onde.lerp(p, 1.0 - exp(-2.2 * dt))
	position = _onde + Vector3(sin(_tempo * 1.3) * 0.07, sin(_tempo * 1.9) * 0.10 + sin(_tempo * 0.7) * 0.05, cos(_tempo * 1.1) * 0.07)
	_atualiza()


func _atualiza() -> void:
	var k := forca * (1.0 + 0.10 * sin(_tempo * 3.1) + 0.06 * sin(_tempo * 7.7))
	visible = forca > 0.004
	_luz.light_energy = 3.0 * k
	# lá fora ela não redesenha o interior da casa, e vice-versa
	_luz.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_CASA if position.z < -4.0 else Mundo.CAMADA_MATA | Mundo.CAMADA_FORA)
	_nucleo.scale = Vector3.ONE * maxf(0.01, sqrt(maxf(k, 0.0)))
	(_nucleo.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("forca", k)
	_halo.scale = Vector3.ONE * maxf(0.01, sqrt(maxf(k, 0.0))) * (1.0 + 0.06 * sin(_tempo * 1.7))
	_rastro.amount_ratio = clampf(forca, 0.0, 1.0)
	if _som:
		_som.volume_db = linear_to_db(maxf(0.0001, forca)) - 6.0

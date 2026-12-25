## Uma meda de carvão: queima por dentro e respira por bocas em volta do pé. O vento entra por um lado; quem tapa as bocas desse lado
## e deixa abertas as do outro faz o fogo sossegar. A tira de pano no mastro, a fumaça e o clarão das bocas dizem de onde ele vem.
class_name Meda
extends Node3D

signal mexeu(certas: int, total: int)

const FUMO := Color(0.20, 0.21, 0.23, 0.34)
const BRASA := Color(1.0, 0.42, 0.12)

var nome := ""
var raio := 2.0
var alto := 2.0
var bocas: Array[Boca] = []
var vento := 0.0                        ## de onde ele vem, em graus a partir do leste, para o norte
var quieta := false
var tapar_tudo := false                 ## o fogo que não apaga: só sossega com todas as bocas tapadas
var cor := BRASA
var _fita: Fita
var _fumo: GPUParticles3D
var _luz := OmniLight3D.new()
var _t := randf() * 9.0


## `angulos` são os das bocas, os mesmos de blender/casa/carvoaria.py; `fechadas`, as que já começam tapadas.
func montar(qual: String, r: float, h: float, angulos: Array, de_onde: float, fechadas: Array, mastro: Vector3) -> void:
	nome = qual
	raio = r
	alto = h
	vento = de_onde
	for a: int in angulos:
		var b := Boca.new()
		b.angulo = a
		b.aberta = a not in fechadas
		b.position = rumo(a) * (r + 0.24)
		b.rotation.y = deg_to_rad(a) + PI * 0.5
		add_child(b)
		bocas.append(b)
	_fumo = fumaca(34 if not MateriaisCenario.leve else 12, 6.5, 2.6, r * 0.35)
	_fumo.position.y = h
	add_child(_fumo)
	_luz.light_color = BRASA
	_luz.omni_range = r + 5.5
	_luz.omni_attenuation = 1.3
	_luz.position.y = 0.7
	_luz.light_volumetric_fog_energy = 0.9
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 45.0
	_luz.distance_fade_length = 8.0
	add_child(_luz)
	_fita = Fita.new()
	add_child(_fita)
	_fita.global_position = mastro
	_fita.girar(vento, 0.0)
	_mostra()


static func rumo(graus: float) -> Vector3:
	return Vector3(cos(deg_to_rad(graus)), 0, -sin(deg_to_rad(graus)))


## Fumaça que se mistura com o ar, em vez de brilhar.
static func fumaca(n: int, vida: float, tam: float, r: float, cor := FUMO) -> GPUParticles3D:
	var g := Efeitos.particulas(Vector3.ZERO, n, vida, Vector2(tam, tam), cor, Color(cor, 0.0), 0.7, r, 1.0, Vector3(0, 0.16, 0))
	((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	g.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 18, 28))
	return g


## Está do lado por onde o vento entra?
func contra_o_vento(b: Boca) -> bool:
	return tapar_tudo or cos(deg_to_rad(b.angulo - vento)) > 0.0


func certas() -> int:
	return bocas.filter(func(b: Boca) -> bool: return b.aberta != contra_o_vento(b)).size()


func mexer(b: Boca) -> void:
	b.trocar()
	_mostra()
	mexeu.emit(certas(), bocas.size())


## O vento muda de lado, e o que estava certo deixa de estar.
func virar(de_onde: float, s := 3.0) -> void:
	vento = de_onde
	_fita.girar(vento, s)
	_mostra()


## O fogo muda de cor e arranca as tampas todas.
func estoura(nova: Color, s := 1.5) -> void:
	tapar_tudo = true
	for b in bocas:
		if s > 0.0 and not b.aberta:
			EfeitosGolpe.poeira(get_parent(), b.global_position + Vector3(0, 0.2, 0), 0.4, 14, 1.4)
			EfeitosGolpe.faiscas(get_parent(), b.global_position + Vector3(0, 0.3, 0), rumo(b.angulo) + Vector3.UP * 0.4, nova, 22, 3.4, 0.010, 40.0)
		b.por(true)
	var t := create_tween()
	t.tween_method(func(c: Color) -> void:
		cor = c
		_luz.light_color = c
		_mostra(), cor, nova, maxf(0.01, s))


## O fogo sossega: fica o calor, um fio de fumaça e quase nenhuma luz.
func sossegar(s := 4.0) -> void:
	quieta = true
	if s <= 0.0:
		for b in bocas:
			b.por(not contra_o_vento(b))
	_mostra()


func _mostra() -> void:
	var falta := 1.0 - float(certas()) / bocas.size()
	var para := rumo(vento) * -1.0
	# errada, ela se espalha com o vento; certa, junta-se num fio só e sobe
	var mat := _fumo.process_material as ParticleProcessMaterial
	mat.gravity = para * lerpf(0.04, 0.34, falta) + Vector3(0, lerpf(0.34, 0.08, falta), 0)
	mat.emission_sphere_radius = raio * lerpf(0.10, 0.45, falta)
	mat.spread = lerpf(8.0, 45.0, falta)
	mat.initial_velocity_max = lerpf(2.4, 0.7, falta)
	mat.initial_velocity_min = lerpf(1.7, 0.3, falta)
	mat.color = Color(1, 1, 1, lerpf(0.55, 0.45, falta))
	mat.scale_min = lerpf(0.30, 1.0, falta)
	mat.scale_max = lerpf(0.50, 1.0, falta)
	_fumo.amount_ratio = 0.10 if quieta else lerpf(0.60, 1.0, falta)
	for b in bocas:
		b.sopra(para, contra_o_vento(b), quieta, cor)


func _process(dt: float) -> void:
	_t += dt
	var alvo := (1.7 if tapar_tudo else 0.35) if quieta else 1.1 + 2.0 * (1.0 - float(certas()) / bocas.size())
	_luz.light_energy = lerpf(_luz.light_energy, alvo * (0.90 + 0.07 * sin(_t * 5.3) + 0.05 * sin(_t * 11.7)), 1.0 - exp(-3.0 * dt))


## Uma boca: aberta, mostra a brasa; tapada, um torrão de terra.
class Boca extends Node3D:
	var angulo := 0
	var aberta := true
	var _brasa := MeshInstance3D.new()
	var _tampa := MeshInstance3D.new()
	var _mat := StandardMaterial3D.new()
	var _sopro: GPUParticles3D

	func _init() -> void:
		var q := QuadMesh.new()
		q.size = Vector2(0.56, 0.52)
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_texture = Efeitos.bolinha(true)
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = _mat
		_brasa.mesh = q
		_brasa.position = Vector3(0, 0.26, -0.02)
		_brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_brasa)
		_tampa.mesh = EfeitosGolpe.pedra()
		var m := EfeitosGolpe.material_pedra().duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.20, 0.16, 0.12)
		_tampa.material_override = m
		var cx := _tampa.mesh.get_aabb()
		_tampa.scale = Vector3(0.72, 0.62, 0.44) / cx.size
		_tampa.position = Vector3(0, 0.27, 0.10) - cx.get_center() * _tampa.scale
		add_child(_tampa)
		_sopro = Meda.fumaca(7, 2.6, 0.8, 0.10, Color(0.24, 0.24, 0.25, 0.34))
		_sopro.position = Vector3(0, 0.35, 0.15)
		add_child(_sopro)

	func _ready() -> void:
		por(aberta)

	func por(abre: bool) -> void:
		aberta = abre
		_brasa.visible = abre
		_tampa.visible = not abre

	func trocar() -> void:
		por(not aberta)
		Sons.tocar("fervura" if aberta else "lenha", global_position, -8.0, 0.8)
		EfeitosGolpe.poeira(get_parent().get_parent(), global_position + Vector3(0, 0.2, 0), 0.35, 12, 0.9)
		if aberta:
			EfeitosGolpe.faiscas(get_parent().get_parent(), global_position + Vector3(0, 0.3, 0), global_basis.z, Meda.BRASA, 10, 1.6, 0.007, 50.0)

	## Do lado do vento a boca puxa ar e a brasa clareia; do outro, sai fumaça.
	func sopra(para: Vector3, contra: bool, quieta: bool, cor: Color) -> void:
		var forte := 2.6 if contra else 1.1
		_mat.albedo_color = Color(cor.r * forte, cor.g * forte, cor.b * forte, 0.55 if quieta else 1.0)
		_sopro.emitting = aberta and not contra
		(_sopro.process_material as ParticleProcessMaterial).gravity = global_basis.inverse() * (para * 0.9 + Vector3(0, 0.35, 0))


## Tira de pano na ponta do mastro.
class Fita extends Node3D:
	const PARTES := 7
	var _elos: Array[Node3D] = []
	var _t := randf() * 9.0

	func _init() -> void:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.46, 0.10, 0.07)
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var pai: Node3D = self
		for i in PARTES:
			var elo := Node3D.new()
			elo.position.x = 0.0 if i == 0 else 0.24
			pai.add_child(elo)
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.25, 0.30 - 0.022 * i)
			q.center_offset.x = 0.12
			q.material = mat
			m.mesh = q
			elo.add_child(m)
			_elos.append(elo)
			pai = elo

	## A tira voa para longe do vento.
	func girar(de_onde: float, s: float) -> void:
		var y := deg_to_rad(de_onde + 180.0)
		if s <= 0.0:
			rotation.y = y
		else:
			create_tween().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, y), s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(dt: float) -> void:
		_t += dt
		for i in _elos.size():
			_elos[i].rotation = Vector3(0, 0.26 * sin(_t * 5.2 - i * 0.9) * (0.3 + 0.12 * i), -0.07 + 0.05 * sin(_t * 3.1 - i * 0.7))

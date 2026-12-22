## A lebre do campo: come, ergue a cabeça, escuta e foge pelo capim. O que ela percebe depende de o Lio correr, andar em pé,
## ir agachado ou ficar parado, do capim que o cobre e do que há entre os dois.
class_name Lebre
extends Node3D

signal assustou                         ## quem cuida dela responde com `fugir`
signal chegou
signal morreu

enum E { COMENDO, ATENTA, FUGINDO, MORTA }

const PASSO := 7.2                      ## m/s correndo
const RAIO := 0.35                      ## acerto da lança
const CAMADAS := 6                      ## de pelo

var estado := E.COMENDO
var atencao := 0.0                      ## 0 = tranquila, 1 = foge
var calma := 1.0                        ## menor que 1 = percebe mais devagar
var lio: PlayerController
var capinzal: Capinzal
var _tempo := 0.0                       ## no estado atual
var _olha_em := 5.0                     ## segundos até erguer a cabeça sozinha
var _caminho := PackedVector3Array()
var _tocador: AnimationPlayer
var _rumo := 0.0


func _ready() -> void:
	var m: Node3D = preload("res://assets/characters/criaturas/lebre.glb").instantiate()
	add_child(m)
	_tocador = m.find_child("AnimationPlayer", true, false)
	for a: String in ["comer", "alerta", "saltitar", "correr", "pendurada"]:
		_tocador.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	vestir(m)
	tocar("comer")


## Pelo em camadas no corpo; no modo leve, só a pele.
static func vestir(m: Node3D) -> void:
	var corpo: MeshInstance3D = m.find_child("Lebre", true, false)
	var proxima: ShaderMaterial = null
	for i in range(0 if MateriaisCenario.leve else CAMADAS, -1, -1):
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/lebre.gdshader")
		s.set_shader_parameter("camada", float(i) / CAMADAS)
		s.next_pass = proxima
		proxima = s
	corpo.material_override = proxima
	var olho := StandardMaterial3D.new()
	olho.albedo_color = Color(0.035, 0.018, 0.008)
	olho.roughness = 0.08
	(m.find_child("Olhos", true, false) as MeshInstance3D).material_override = olho
	for g: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		g.layers = 1 | Mundo.CAMADA_VIVA


func tocar(nome: String, mistura := 0.12) -> void:
	_tocador.play(nome, mistura)


## O meio do corpo, onde a lança precisa chegar.
func alvo() -> Vector3:
	return global_position + Vector3.UP * (0.26 if estado == E.ATENTA else 0.17)


func quieta() -> bool:
	return estado in [E.COMENDO, E.ATENTA]


func _mudar(e: E) -> void:
	estado = e
	_tempo = 0.0


## Aparece em `p`, comendo.
func pousar(p: Vector3, rumo: float) -> void:
	global_position = _no_chao(p)
	_rumo = rumo
	basis = Basis(Vector3.UP, rumo)
	atencao = 0.0
	visible = true
	_olha_em = randf_range(4.0, 7.0)
	_mudar(E.COMENDO)
	tocar("comer")
	reset_physics_interpolation()


## Corre pelos pontos dados e para no último.
func fugir(pontos: PackedVector3Array) -> void:
	_caminho = pontos
	_mudar(E.FUGINDO)
	atencao = 1.0
	tocar("correr", 0.05)


func morrer() -> void:
	_mudar(E.MORTA)
	capinzal.bicho = Vector4.ZERO
	tocar("morre", 0.05)
	morreu.emit()


func _physics_process(dt: float) -> void:
	_tempo += dt
	match estado:
		E.COMENDO, E.ATENTA:
			_perceber(dt)
		E.FUGINDO:
			_correr(dt)


# ------------------------------------------------------------------ percepção

func _perceber(dt: float) -> void:
	var a := ameaca()
	var atenta := estado == E.ATENTA
	atencao = clampf(atencao + (a * (1.5 if atenta else 1.0) * calma if a > 0.0 else -0.22) * dt, 0.0, 1.0)
	if atencao >= 1.0:
		assustou.emit()
	elif not atenta and (atencao > 0.45 or _tempo > _olha_em):
		_mudar(E.ATENTA)
		_tocador.play("levanta", 0.1)
		_tocador.queue("alerta")
	elif atenta:
		if atencao > 0.3:               # procura de onde veio
			var d := lio.global_position - global_position
			_rumo = rotate_toward(_rumo, atan2(d.x, d.z) + 0.5, dt * 2.0)
			basis = Basis(Vector3.UP, _rumo)
		if _tempo > 2.2 and atencao < 0.25:
			_olha_em = randf_range(4.0, 7.0)
			_mudar(E.COMENDO)
			tocar("comer", 0.4)


## Quanto o Lio a assusta agora, por segundo.
func ameaca() -> float:
	var d := lio.global_position.distance_to(global_position)
	if d < 1.9:
		return 9.0
	var v := lio.velocidade_plana()
	var ouve := 0.0
	if v > lio.dados.andar * 1.5:
		ouve = 14.0
	elif v > 0.25:
		ouve = 4.2 if lio.agachado else 8.5
	var ve := 11.0
	if lio.agachado:
		ve = lerpf(7.0, 2.6, capinzal.cobertura(lio.global_position)) * (1.0 if v > 0.25 else 0.6)
	if ve > d and _tapado():
		ve = 0.0
	return maxf(_perto(d, ouve), _perto(d, ve)) * 1.9


static func _perto(d: float, alcance: float) -> float:
	return clampf((1.0 - d / alcance) * 1.6, 0.0, 1.0) if alcance > d else 0.0


## Uma pedra ou um tronco entre os dois.
func _tapado() -> bool:
	var r := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.36, lio.global_position + Vector3.UP * (0.95 if lio.agachado else 1.6), 1, [lio.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(r).is_empty()


# ------------------------------------------------------------------ fuga

func _correr(dt: float) -> void:
	if _caminho.is_empty():
		capinzal.bicho = Vector4.ZERO
		_mudar(E.COMENDO)
		chegou.emit()
		return
	var d := _caminho[0] - global_position
	d.y = 0.0
	var anda := PASSO * dt * minf(1.0, 0.45 + _tempo * 2.5)
	if d.length() <= anda + 0.05:
		_caminho.remove_at(0)
		if _caminho.is_empty():
			return
	_rumo = lerp_angle(_rumo, atan2(d.x, d.z), 1.0 - exp(-13.0 * dt))
	var frente := Vector3(sin(_rumo), 0, cos(_rumo))
	# as curvas abertas nunca a deixam girando em volta do ponto
	var p := global_position + (frente * 0.6 + d.normalized() * 0.4).normalized() * anda
	global_position = _no_chao(p)
	basis = Basis(Vector3.UP, _rumo)
	capinzal.pisar(p, 0.42, 0.62, Vector2(frente.x, frente.z))
	capinzal.bicho = Vector4(p.x, p.z, 1.15, 1.0)


func _no_chao(p: Vector3) -> Vector3:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 2.5, 1, [lio.get_rid()]))
	return h.position if h else p

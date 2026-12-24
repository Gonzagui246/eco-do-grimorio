## CameraController: câmera próxima sobre o ombro direito.
## O SpringArm3D encurta quando há parede atrás; um raio lateral recolhe o ombro quando a parede está do lado.
class_name CameraController
extends Node3D

@export_group("Enquadramentos")
@export var exploracao: CameraProfile
@export var foco: CameraProfile
@export var agachado: CameraProfile
@export var espreita: CameraProfile        ## agachado com a lança: por cima do capim
@export var mira: CameraProfile            ## com a lança erguida

@export_group("Controle")
@export var sensibilidade := 0.0022        ## radianos por pixel do mouse
@export var sensibilidade_controle := 2.6  ## radianos por segundo no analógico
@export var sensibilidade_foco := 0.65
@export var inverter_y := false
@export var olhar_baixo_max := -58.0       ## graus
@export var olhar_cima_max := 48.0

@export_group("Suavização")
@export var seguir := 16.0
@export var seguir_altura := 9.0
@export var girar := 30.0
@export var volta_da_parede := 2.2         ## m/s com que a câmera se afasta de novo
@export var balanco := 0.010               ## respiração da câmera ao correr (0 desliga)

@onready var braco: SpringArm3D = $SpringArm3D
@onready var cam: Camera3D = $SpringArm3D/Camera3D

var yaw := 0.0
var pitch := deg_to_rad(-9.0)
var perfil: CameraProfile
var _alvo: PlayerController
var _yaw := 0.0
var _pitch := 0.0
var _altura := 1.56
var _ombro := 0.5
var _dist := 2.35
var _livre := 2.35                         # alcance do braço depois de uma parede
var _fase := 0.0
var _tremor := 0.0
var _empurrao := 0.0
var _campo := 54.0
var _subida := 0.0                         # quanto ela sobe por cima do que está atrás do gigante
var aperto := 0.0                          ## 0 a 1: o campo de visão fecha quando ele prende o fôlego para mirar
var mao := 0.0                             ## balanço da mira, em radianos
var _tempo := 0.0
var _malhas: Array[Node]
var _sumido := 0.0


func preparar(a: PlayerController) -> void:
	_alvo = a
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	braco.add_excluded_object(a.get_rid())
	_malhas = a.find_children("*", "MeshInstance3D", true, false)
	yaw = a.visual.global_rotation.y + PI
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	encaixar()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and _alvo.controlavel and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := sensibilidade * (sensibilidade_foco if perfil in [foco, mira] else 1.0) * (1.0 - 0.45 * aperto)
		virar(-e.screen_relative.x * s, -e.screen_relative.y * s)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("tela_cheia"):
		var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Tranco curto de um impacto; `forca` em metros.
func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


## A câmera avança (positivo) ou recua com o golpe e volta sozinha; `quanto` é fração do campo de visão.
func empurrar(quanto: float) -> void:
	if absf(quanto) > absf(_empurrao):
		_empurrao = quanto


func virar(h: float, v: float) -> void:
	yaw = wrapf(yaw + h, -PI, PI)
	pitch = clampf(pitch + v * (-1.0 if inverter_y else 1.0), deg_to_rad(olhar_baixo_max), deg_to_rad(olhar_cima_max))


## Vai direto para o lugar certo, sem transição.
func encaixar() -> void:
	perfil = _escolher()
	_yaw = yaw
	_pitch = pitch
	_altura = perfil.altura
	_ombro = perfil.ombro
	_dist = perfil.distancia
	_livre = _dist
	cam.fov = perfil.campo
	_campo = perfil.campo
	global_position = _alvo.global_position + Vector3.UP * _altura
	rotation = Vector3(_pitch, _yaw, 0)
	braco.position.x = _ombro
	braco.spring_length = _dist


func _escolher() -> CameraProfile:
	if _alvo.lanca:
		if _alvo.em_foco():
			return mira
		if _alvo.agachado:
			return espreita
	if _alvo.agachado:
		return agachado
	return foco if _alvo.em_foco() else exploracao


func _process(dt: float) -> void:
	if not _alvo:
		return
	var o := Input.get_vector("olhar_esq", "olhar_dir", "olhar_cima", "olhar_baixo")
	if o != Vector2.ZERO and _alvo.controlavel:
		var s := sensibilidade_controle * dt * o.length()
		virar(-o.x * s, -o.y * s * 0.7)
	perfil = _escolher()

	var kg := 1.0 - exp(-girar * dt)
	_yaw = lerp_angle(_yaw, yaw, kg)
	_pitch = lerpf(_pitch, pitch, kg)
	_tempo += dt
	rotation = Vector3(_pitch - _subida + mao * (sin(_tempo * 1.7) + 0.5 * sin(_tempo * 4.1)), _yaw + mao * (sin(_tempo * 1.1 + 1.0) + 0.4 * sin(_tempo * 3.3)), 0)

	var kp := 1.0 - exp(-perfil.suavizacao * dt)
	# o gigante pede distância: a câmera sobe e recua junto com ele
	var grande := (_alvo.escala - 1.0) / 1.6
	_altura = lerpf(_altura, (perfil.altura - (0.34 if perfil == mira and _alvo.agachado else 0.0)) * (1.0 + 1.55 * grande), kp)
	# na luta ela abre: cabem o Lio, o alvo e o que vem do lado
	var luta := 0.0 if perfil == agachado or not _alvo.encarando(8.0) else 1.0
	_dist = lerpf(_dist, (perfil.distancia + 0.95 * luta) * (1.0 + 2.3 * grande), kp)
	var v := _alvo.velocidade_plana()
	var pressa := smoothstep(_alvo.dados.correr, _alvo.dados.disparar, v)
	_campo = lerpf(_campo, perfil.campo + 6.0 * pressa, kp)
	_empurrao *= exp(-7.0 * dt)
	cam.fov = _campo * (1.0 - _empurrao) * (1.0 - 0.20 * aperto)

	_subida = lerpf(_subida, _caminho_por_cima() if grande > 0.3 else 0.0, 1.0 - exp(-3.0 * dt))

	# segue o corpo: rápido no plano, mais macio na altura (degraus não sacodem a imagem)
	var p := _alvo.get_global_transform_interpolated().origin + Vector3.UP * _altura
	global_position.x = lerpf(global_position.x, p.x, 1.0 - exp(-seguir * dt))
	global_position.z = lerpf(global_position.z, p.z, 1.0 - exp(-seguir * dt))
	global_position.y = lerpf(global_position.y, p.y, 1.0 - exp(-seguir_altura * dt))

	# parede ao lado: recolhe o ombro antes que a câmera entre nela
	var lado := perfil.ombro * (1.0 + 1.3 * grande)
	var dir := Basis(Vector3.UP, _yaw).x
	var hit := _raio(global_position, global_position + dir * (lado + 0.28))
	if hit:
		lado = maxf(0.0, global_position.distance_to(hit.position) - 0.28)
	_ombro = lado if lado < _ombro - 0.25 else lerpf(_ombro, lado, 1.0 - exp(-9.0 * dt))
	braco.position.x = _ombro

	# parede atrás: encurta na hora, volta devagar
	var bateu := braco.get_hit_length()
	if bateu < braco.spring_length - 0.01:
		_livre = bateu + 0.08
	_livre = minf(_dist, _livre + volta_da_parede * (1.0 + 3.5 * grande) * dt)
	braco.spring_length = _livre

	_fase += dt * (4.0 + v * 1.9)
	var b := balanco * smoothstep(0.5, 5.0, v)
	_tremor *= exp(-9.0 * dt)
	cam.h_offset = sin(_fase) * b + randf_range(-1, 1) * _tremor
	cam.v_offset = absf(cos(_fase)) * b + randf_range(-1, 1) * _tremor
	_esmaecer(minf(bateu, braco.spring_length))


## Câmera encostada no Lio: ele sai da frente de uma vez. Meio transparente, apareceria o corpo por baixo da roupa.
func _esmaecer(d: float) -> void:
	var t := 1.0 if d < 0.58 and cam.current else 0.0        # numa cutscene quem filma é outra câmera
	var some := maxf(t, _alvo.virou_luz)
	if some != _sumido:
		_sumido = some
		var modelo := _alvo.visual.get_node_or_null("CharacterModel")
		for m: Variant in _malhas + (modelo.find_children("Lio*", "MeshInstance3D", true, false) if modelo else []):
			if is_instance_valid(m):                         # a F2 do Campo de prova troca peças dele
				m.transparency = some
	if _alvo.levando:
		for m: GeometryInstance3D in _alvo.levando.find_children("*", "GeometryInstance3D", true, false):
			m.transparency = t


## Atrás do gigante quase sempre há um barranco ou um muro. Em vez de entrar no corpo dele, a câmera sobe até o caminho abrir.
func _caminho_por_cima() -> float:
	var melhor := 0.0
	var longe := 0.0
	for i in 5:
		var a := 0.20 * i
		var hit := _raio(global_position, global_position + Basis.from_euler(Vector3(_pitch - a, _yaw, 0)) * Vector3.BACK * _dist)
		if not hit:
			return a
		var d := global_position.distance_to(hit.position)
		if d > longe + 0.6:
			longe = d
			melhor = a
	return melhor


func _raio(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [_alvo.get_rid()]))

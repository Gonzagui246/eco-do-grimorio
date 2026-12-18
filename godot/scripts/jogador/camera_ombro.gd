# Câmera em terceira pessoa sobre o ombro direito. O braço com mola evita atravessar paredes;
# com a mira ligada ela aproxima, fecha o campo de visão e o Lio passa a encarar o ponto mirado.
class_name CameraOmbro
extends Node3D

@export var sensibilidade := 0.0026
@export var sensibilidade_mira := 0.6     ## multiplicador enquanto mira
@export var pitch_min := -1.1
@export var pitch_max := 0.75
@export var altura := 1.62
@export var ombro := 0.62
@export var ombro_mira := 0.72
@export var distancia := 4.0
@export var distancia_mira := 2.1
@export var fov_normal := 64.0
@export var fov_mira := 48.0
@export var alcance_mira := 60.0
@export var ajuda_graus := 10.0           ## sem mira na tela, o tiro busca o inimigo dentro deste ângulo (0 desliga)

@onready var braco: SpringArm3D = $Braco
@onready var cam: Camera3D = $Braco/Camera

var alvo: CharacterBody3D
var mirando := false
var tremor := 0.0
var yaw := PI
var pitch := -0.18
var _yaw := PI            # valores suavizados
var _pitch := -0.18
var _ombro := 0.62

func preparar(a: CharacterBody3D) -> void:
	alvo = a
	top_level = true
	braco.add_excluded_object(a.get_rid())
	encaixar()

func girar(rel: Vector2) -> void:
	var s := sensibilidade * (sensibilidade_mira if mirando else 1.0)
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s, pitch_min, pitch_max)

func zoom(d: float) -> void:
	distancia = clampf(distancia + d, 2.6, 6.5)

# Vai direto para a posição final (início, renascimento, fotos).
func encaixar() -> void:
	_yaw = yaw; _pitch = pitch
	global_position = alvo.global_position + Vector3(0, altura, 0)
	braco.spring_length = distancia

func _process(dt: float) -> void:
	if not alvo:
		return
	var k := minf(1.0, dt * 28.0)
	_yaw = lerp_angle(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	rotation = Vector3(_pitch, _yaw, 0)
	var meta := alvo.global_position + Vector3(0, altura, 0)
	global_position = global_position.lerp(meta, minf(1.0, dt * 14.0))
	# ombro: encolhe se houver parede colada do lado direito
	var lado := ombro_mira if mirando else ombro
	var dir := Basis(Vector3.UP, _yaw).x
	var hit := _raio(global_position, global_position + dir * (lado + 0.3), 1)
	if hit:
		lado = maxf(0.0, global_position.distance_to(hit.position) - 0.3)
	_ombro = lerpf(_ombro, lado, minf(1.0, dt * 10.0))
	braco.position.x = _ombro
	var z := minf(1.0, dt * 9.0)
	braco.spring_length = lerpf(braco.spring_length, distancia_mira if mirando else distancia, z)
	cam.fov = lerpf(cam.fov, fov_mira if mirando else fov_normal, z)
	tremor = maxf(0.0, tremor - dt * 2.5)
	cam.h_offset = randf_range(-1, 1) * tremor * 0.2
	cam.v_offset = randf_range(-1, 1) * tremor * 0.2

func frente() -> Vector3:
	return -Basis(Vector3.UP, yaw).z

# O que está no centro da tela: {ponto, alvo}. Ignora o que fica entre a câmera e o Lio.
func mira() -> Dictionary:
	var d := -cam.global_basis.z
	var o := cam.global_position
	var pulo := maxf(0.0, (alvo.global_position + Vector3(0, altura, 0) - o).dot(d)) + 0.3
	var a := o + d * pulo
	var hit := _raio(a, a + d * alcance_mira, 1 | 4)
	if hit:
		return {"ponto": hit.position, "alvo": hit.collider}
	return {"ponto": a + d * alcance_mira, "alvo": null}

# Para onde o projétil vai: o inimigo visível mais perto do centro da tela, ou o próprio centro se não houver.
func ponto_de_tiro(alcance: float) -> Vector3:
	var melhor := deg_to_rad(ajuda_graus)
	var ponto: Vector3 = mira().ponto
	var peito := alvo.global_position + Vector3(0, 1.2, 0)
	for e in get_tree().get_nodes_in_group("inimigo"):
		var p: Vector3 = e.global_position + Vector3(0, 0.6, 0)
		if peito.distance_to(p) > alcance or (p - alvo.global_position).dot(frente()) < 0.0:
			continue
		var ang := (-cam.global_basis.z).angle_to(p - cam.global_position)
		if ang < melhor and _raio(peito, p, 1).is_empty():      # atrás de parede não conta
			melhor = ang; ponto = p
	return ponto

func _raio(a: Vector3, b: Vector3, mascara: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mascara, [alvo.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

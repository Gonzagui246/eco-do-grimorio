## O fogo em voo: sai da mão, curva um pouco para o alvo e estoura no que encontrar.
class_name FeiticoFogo
extends Node3D

const VELOCIDADE := 15.0
const ALCANCE := 26.0
const DANO := 27
const RAIO := 1.7                   ## quem está perto do estouro também queima

var alvo: Node3D
var direcao := Vector3.FORWARD
var dono: CollisionObject3D
var tamanho := 1.0                  ## o da mão é 1; o do cajado é bem maior
var dano := DANO
var _bola := BolaFogo.new()
var _andou := 0.0
var _t := 0.0


static func lancar(pai: Node, de: Vector3, para: Vector3, quem: CollisionObject3D, mira: Node3D, tam := 1.0, forca := DANO) -> FeiticoFogo:
	var f := FeiticoFogo.new()
	f.dono = quem
	f.alvo = mira
	f.tamanho = tam
	f.dano = forca
	f.direcao = (para - de).normalized()
	f.position = de
	pai.add_child(f)
	return f


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bola.forca = 1.0
	_bola.abre = 1.25 * tamanho
	add_child(_bola)
	_bola.fitas.comprimento = 0.35 * tamanho


func _physics_process(dt: float) -> void:
	_t += dt
	if is_instance_valid(alvo) and alvo.is_inside_tree():
		var d := (alvo.global_position + Vector3.UP * 1.15 - global_position)
		if d.length() > 0.8:
			direcao = direcao.slerp(d.normalized(), 1.0 - exp(-3.4 * dt)).normalized()
	var passo := direcao * VELOCIDADE * dt
	var r := PhysicsRayQueryParameters3D.create(global_position, global_position + passo * 1.6, 1 | 4)
	r.exclude = [dono.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	if h:
		_estourar(h.position, h.normal)
		return
	# o voo balança: ele ainda não sabe domar isso
	global_position += passo + (direcao.cross(Vector3.UP) * cos(_t * 19.0) + Vector3.UP * sin(_t * 23.0)) * 0.55 * dt
	_andou += passo.length()
	if _andou > ALCANCE:
		_estourar(global_position, Vector3.UP)


func _estourar(p: Vector3, normal: Vector3) -> void:
	ImpactoFogo.criar(get_parent(), p, normal, tamanho)
	if tamanho > 1.5:
		var chao := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 3.0, 1))
		if chao:
			EfeitosGolpe.onda(get_parent(), chao.position, RAIO * tamanho, BolaFogo.COR, 1.0, 1.0)
			FogoNoChao.criar(get_parent(), chao.position, RAIO * tamanho * 0.6)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var d := (a.global_position + Vector3.UP * 1.0).distance_to(p)
		if d < RAIO * tamanho:
			a.levar_golpe("fogo", global_position - direcao, int(dano * lerpf(1.0, 0.5, smoothstep(0.9, RAIO * tamanho, d))), {"postura": 1.0 + 0.5 * (tamanho - 1.0), "empurra": 3.0 * (tamanho - 1.0), "poder": "chama", "feitico": true})
	queue_free()

## Seta de sombra: voa devagar, curva pouco e pode ser rebatida com um golpe de cajado.
class_name SetaSombra
extends Node3D

const VEL := 10.5
const ALCANCE := 24.0

var dano := 13
var dono: Node3D
var cor := Color(0.70, 0.28, 1.0)
var direcao := Vector3.FORWARD
var rebatida := false
var _lio: PlayerController
var _andou := 0.0
var _mat := ShaderMaterial.new()
var _aneis := AneisMagia.new()
var _fitas := FitasLuz.new()
var _luz := OmniLight3D.new()


static func lancar(pai: Node, de: Vector3, quem: Node3D, lio: PlayerController, forca: int, c: Color) -> void:
	var s := SetaSombra.new()
	s.dono = quem
	s._lio = lio
	s.dano = forca
	s.cor = c
	s.direcao = (lio.global_position + Vector3.UP * 1.1 - de).normalized()
	s.position = de
	pai.add_child(s)
	Sons.tocar("sombra_seta", de, 2.0, randf_range(0.95, 1.05))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("projetil")
	_mat.shader = preload("res://shaders/luz.gdshader")
	_mat.set_shader_parameter("ruido", Caminhante.ruido())
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	q.material = _mat
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_fitas.montar(cor, 5, 0.012)
	_fitas.comprimento = 0.25
	_fitas.volta = 0.12
	_fitas.forca = 1.2
	add_child(_fitas)
	_aneis.montar(cor, 0.24, 2, 3, 11)
	_aneis.ritmo = 5.0
	_aneis.forca = 0.9
	add_child(_aneis)
	var f := Caminhante.fumaca(8 if MateriaisCenario.leve else 26, 0.10)
	f.lifetime = 1.0
	add_child(f)
	_luz.omni_range = 5.0
	add_child(_luz)
	_pinta(cor)


func _pinta(c: Color) -> void:
	_mat.set_shader_parameter("cor", c)
	_mat.set_shader_parameter("forca", 0.9)
	_luz.light_color = c
	_luz.light_energy = 2.2


## O cajado pegou: volta para quem mandou, mais rápida.
func rebater(c: Color) -> void:
	if rebatida:
		return
	rebatida = true
	_andou = 0.0
	dano = int(dano * 2.4)
	_pinta(c)
	if is_instance_valid(dono):
		direcao = (dono.global_position + Vector3.UP * 1.2 - global_position).normalized()
	else:
		direcao = -direcao


func _physics_process(dt: float) -> void:
	var a: Node3D = dono if rebatida else _lio
	if is_instance_valid(a) and a.is_inside_tree():
		var d := a.global_position + Vector3.UP * 1.1 - global_position
		if d.length() > 1.6:
			direcao = direcao.slerp(d.normalized(), 1.0 - exp(-(4.0 if rebatida else 0.9) * dt)).normalized()
		if d.length() < 0.62:
			if rebatida:
				a.levar_golpe("rebatida", global_position - direcao, dano, {"postura": 3.0, "poder": "voz"})
				_estoura()
				return
			if _lio.get_node("CombatComponent").apanhar(dano, global_position - direcao):
				_estoura()
				return
	var passo := direcao * VEL * (1.9 if rebatida else 1.0) * dt
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + passo * 2.0, 1))
	global_position += passo
	_andou += passo.length()
	if h or _andou > ALCANCE:
		_estoura()


func _estoura() -> void:
	EfeitosGolpe.clarao(get_parent(), global_position, cor, 1.6, 3.5)
	EfeitosGolpe.faiscas(get_parent(), global_position, Vector3.UP, cor, 34, 5.0, 0.012, 90.0)
	EfeitosGolpe.ar(get_parent(), global_position, 1.8, cor)
	Sons.tocar("sombra_estoura", global_position, 0.0, randf_range(0.95, 1.08))
	queue_free()

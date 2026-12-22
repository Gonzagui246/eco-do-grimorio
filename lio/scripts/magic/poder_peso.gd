## Peso: um círculo onde o chão solta o que segurava. Pedras e corpos sobem, ficam um instante no ar e desabam.
extends Node3D

const RAIO := 3.9
const SEGURA := 0.62                    ## segundos no ar; a queda bate junto com o cajado no chão
const DANO := 48

var lio: PlayerController
var _t := 0.0
var _caiu := false
var _cor: Color = Poderes.FICHAS.peso.cor
var _selo: MeshInstance3D
var _parede: MeshInstance3D
var _pedras := MultiMeshInstance3D.new()
var _onde: Array[Vector4] = []          ## x, z, tamanho, sorte
var _luz := OmniLight3D.new()
var _presos: Array[Node3D] = []
var _semente := RandomNumberGenerator.new()


static func soltar(m: MagicComponent) -> void:
	var c: Vector3 = m.mira.global_position if is_instance_valid(m.mira) else m.ponto
	var ate := c - m.lio.global_position
	if ate.length() > 13.0:
		c = m.lio.global_position + ate.normalized() * 13.0
	var chao := m.lio.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 1.5, c + Vector3.DOWN * 5.0, 1))
	var n: Node3D = load("res://scripts/magic/poder_peso.gd").new()
	n.lio = m.lio
	n.position = chao.position if chao else Vector3(c.x, m.lio.global_position.y, c.z)
	m.lio.get_parent().add_child(n)


func _ready() -> void:
	var pai: Node3D = get_parent()
	_selo = EfeitosGolpe.selo(pai, position, RAIO, _cor, 1.0, 1.0, 0.0, true)
	(_selo.material_override as ShaderMaterial).set_shader_parameter("aberto", 1.0)
	_parede = EfeitosGolpe.coluna(self, Vector3.ZERO, RAIO * 0.96, 4.2, _cor, 0.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = EfeitosGolpe.pedra()
	mm.instance_count = 18 if MateriaisCenario.leve else 46
	for i in mm.instance_count:
		var a := _semente.randf() * TAU
		var r := sqrt(_semente.randf()) * RAIO * 0.92
		_onde.append(Vector4(sin(a) * r, cos(a) * r, _semente.randf_range(0.035, 0.17) * (2.0 if i % 11 == 0 else 1.0), _semente.randf()))
	_pedras.multimesh = mm
	_pedras.material_override = EfeitosGolpe.material_pedra()
	add_child(_pedras)
	_luz.light_color = _cor
	_luz.omni_range = RAIO * 2.4
	_luz.position.y = 1.6
	add_child(_luz)
	var po := Efeitos.particulas(Vector3(0, 0.2, 0), 60 if not MateriaisCenario.leve else 20, 1.1, Vector2(0.02, 0.02), _cor.lerp(Color.WHITE, 0.4), Color(_cor, 0.0), 2.4, RAIO * 0.7, 6.0, Vector3(0, 1.4, 0))
	po.one_shot = true
	po.explosiveness = 0.3
	po.preprocess = 0.0
	add_child(po)
	EfeitosGolpe.poeira(pai, position, RAIO, 12, 0.6)
	for a: Node3D in get_tree().get_nodes_in_group("criatura"):
		if a.is_in_group("alvo") and Vector2(a.global_position.x - position.x, a.global_position.z - position.z).length() < RAIO + 0.3:
			a.suspender(SEGURA + 0.05, 1.5)
			_presos.append(a)
	_physics_process(0.0)


func _physics_process(dt: float) -> void:
	_t += dt
	var sobe := 1.0 - pow(1.0 - clampf(_t / SEGURA, 0.0, 1.0), 2.6)
	var cai := clampf((_t - SEGURA) / 0.10, 0.0, 1.0)
	var some := smoothstep(SEGURA + 1.3, SEGURA + 0.15, _t)
	(_selo.material_override as ShaderMaterial).set_shader_parameter("forca", sobe * some * (1.0 + 1.2 * (1.0 - cai) * smoothstep(0.35, SEGURA, _t)))
	var p: ShaderMaterial = _parede.material_override
	p.set_shader_parameter("forca", 1.5 * sobe * (1.0 - cai * 0.6) * some)
	p.set_shader_parameter("corre", 0.7 if _t < SEGURA else -4.0)
	_luz.light_energy = (3.5 * sobe + 9.0 * cai) * some
	for i in _onde.size():
		var o := _onde[i]
		var alto := (0.7 + 2.3 * o.w) * sobe * (1.0 - cai * cai) + o.z * 0.3
		var b := Basis(Vector3(o.w - 0.5, 0.4, 0.5 - o.w).normalized(), o.w * 9.0 + minf(_t, SEGURA + 0.1) * (1.5 + 3.0 * o.w))
		var t := o.z * smoothstep(0.0, 0.15, _t) * smoothstep(SEGURA + 1.4, SEGURA + 0.9, _t)
		_pedras.multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * maxf(t, 0.0001)), Vector3(o.x, alto, o.y)))
	if _t >= SEGURA + 0.08 and not _caiu:
		_caiu = true
		_desaba()
	if _t > SEGURA + 1.5:
		_selo.queue_free()
		queue_free()


func _desaba() -> void:
	var pai: Node3D = get_parent()
	EfeitosGolpe.onda(pai, position, RAIO * 1.15, _cor, 1.0)
	EfeitosGolpe.ar(pai, position + Vector3.UP * 0.8, 10.0, _cor, 0.6, 1.4)
	Sons.tocar("peso_bate", position, 5.0)
	lio.camera.tremer(0.10 * smoothstep(20.0, 3.0, position.distance_to(lio.global_position)))
	for a: Node3D in _presos:
		if is_instance_valid(a) and a.is_in_group("alvo"):
			a.levar_golpe("peso", position + Vector3(0.01, 0, 0), DANO, {"postura": 2.2, "poder": "peso", "derruba": true})
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		if not a.is_in_group("criatura") and a.global_position.distance_to(position) < RAIO:
			a.levar_golpe("peso", position, DANO, {})

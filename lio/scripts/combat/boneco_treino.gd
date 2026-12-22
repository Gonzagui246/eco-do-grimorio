## Boneco de madeira do quintal: balança para longe do golpe, solta lascas e volta para o lugar.
class_name BonecoTreino
extends Node3D

signal golpeado(golpe: String)

const RIGIDEZ := 95.0
const FREIO := 5.5
const LIMITE := 0.24        ## radianos

var _malha: Node3D
var _inclina := Vector2.ZERO        ## inclinação em x e z
var _vel := Vector2.ZERO
var _lascas: GPUParticles3D


## Assume a malha do cenário e cria a colisão no lugar dela.
func preparar(malha: Node3D, tamanho: float) -> void:
	position = malha.position
	malha.reparent(self, false)
	malha.position = Vector3.ZERO
	_malha = malha
	add_to_group("alvo")
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = CylinderShape3D.new()
	f.shape.radius = 0.26 * tamanho
	f.shape.height = 1.9 * tamanho
	f.position.y = 0.95 * tamanho
	c.add_child(f)
	add_child(c)
	_lascas = GPUParticles3D.new()
	_lascas.amount = 22
	_lascas.lifetime = 0.9
	_lascas.one_shot = true
	_lascas.explosiveness = 0.95
	_lascas.emitting = false
	_lascas.position.y = 1.1 * tamanho
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.14
	m.direction = Vector3(0, 0.5, 1)
	m.spread = 42.0
	m.initial_velocity_min = 1.2
	m.initial_velocity_max = 3.6
	m.gravity = Vector3(0, -8.5, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -500.0
	m.angular_velocity_max = 500.0
	m.scale_min = 0.4
	m.scale_max = 1.2
	_lascas.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.055)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.34, 0.25)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mat
	_lascas.draw_pass_1 = q
	add_child(_lascas)


func levar_golpe(golpe: String, de_onde: Vector3, dano: int, _como := {}) -> void:
	var d := global_position - de_onde
	d.y = 0.0
	d = d.normalized()
	_vel += Vector2(d.z, -d.x) * (0.9 + dano * 0.055)
	_lascas.look_at(_lascas.global_position + d)       # as lascas voam de volta para quem bateu
	_lascas.amount_ratio = clampf(dano / 32.0, 0.4, 1.0)
	_lascas.restart()
	Sons.tocar("madeira_%d" % (3 if dano > 15 else randi_range(1, 2)), global_position + Vector3.UP, 0.0 if dano > 15 else -3.0, randf_range(0.93, 1.07))
	golpeado.emit(golpe)


func _physics_process(dt: float) -> void:
	if _vel.length() < 0.001 and _inclina.length() < 0.0005:
		return
	_vel += (-_inclina * RIGIDEZ - _vel * FREIO) * dt
	_inclina = (_inclina + _vel * dt).limit_length(LIMITE)
	_malha.rotation = Vector3(_inclina.x, 0, _inclina.y)

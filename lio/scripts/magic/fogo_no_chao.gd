## Labaredas que ficam no lugar da explosão e queimam quem pisa.
class_name FogoNoChao
extends Node3D

const DURA := 4.0

var raio := 1.8
var frio := 0.0                         ## o fogo tomado de Brás
var branco := 0.0                       ## o fogo dele mesmo
var _t := 0.0
var _proxima := 0.4
var _chamas: GPUParticles3D
var _luz := OmniLight3D.new()


static func criar(pai: Node, p: Vector3, r: float, gelado := 0.0, claro := 0.0) -> void:
	var f := FogoNoChao.new()
	f.frio = gelado
	f.branco = claro
	f.raio = r
	f.position = p
	pai.add_child(f)


func _ready() -> void:
	_chamas = Efeitos.chamas(20 if MateriaisCenario.leve else int(clampf(60.0 * raio, 34, 120)), 0.75, Vector2(0.36, 0.52), 0.8, raio, 0.13)
	var m: ParticleProcessMaterial = _chamas.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_height = 0.05
	m.emission_ring_radius = raio
	m.emission_ring_inner_radius = 0.0
	_chamas.position.y = 0.2
	add_child(_chamas)
	var s: ShaderMaterial = (_chamas.draw_pass_1 as QuadMesh).material
	s.set_shader_parameter("frio", frio)
	s.set_shader_parameter("branco", branco)
	_luz.light_color = Color(1.0, 0.5, 0.18).lerp(Forjador.TOMADO, frio).lerp(Forjador.BRANCO, branco)
	_luz.omni_range = raio * 4.0
	_luz.position.y = 0.7
	add_child(_luz)


func _physics_process(dt: float) -> void:
	_t += dt
	var k := smoothstep(DURA, DURA - 1.2, _t)
	_chamas.emitting = _t < DURA - 0.8
	_luz.light_energy = 1.7 * k * (0.85 + 0.15 * sin(_t * 23.0))
	_proxima -= dt
	if _proxima <= 0.0 and k > 0.3:
		_proxima = 0.5
		for a: Node3D in get_tree().get_nodes_in_group("criatura"):
			if a.is_in_group("alvo") and a.global_position.distance_to(global_position) < raio:
				a.queimar(1.2)
	if _t > DURA + 0.6:
		queue_free()

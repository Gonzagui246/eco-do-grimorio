# Semente espinhosa da Cuspidora: voa devagar o bastante para desviar ou rebater.
extends Node3D

var dir := Vector3.FORWARD
var dano := 5.0
var mundo: Node3D
var autor: Node3D
var devolvida := false
var t := 0.0

func setup(de: Vector3, ate: Vector3, d: float, w: Node3D, a: Node3D) -> void:
	position = de; dir = (ate - de).normalized(); dano = d; mundo = w; autor = a

func _ready() -> void:
	add_to_group("devolvivel")
	var mi := MeshInstance3D.new(); mi.mesh = Boneco.malha("Semente"); add_child(mi)

func _physics_process(dt: float) -> void:
	t += dt
	rotation += Vector3(6, 9, 0) * dt
	var passo := dir * (20.0 if devolvida else 9.5) * dt
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + passo, 1)
	if t > 5.0 or not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_sumir()
		return
	global_position += passo
	if devolvida:
		for e in get_tree().get_nodes_in_group("inimigo"):
			if global_position.distance_to(e.global_position + Vector3(0, e.dados.altura * 0.5, 0)) < e.dados.corpo + 0.55:
				e.receber(Impacto.novo(22.0, 25.0, global_position - dir, 6.0, Impacto.Reacao.EMPURRA, "devolvida"))
				_sumir()
				return
	elif global_position.distance_to(Game.player.global_position + Vector3(0, 1.1, 0)) < 0.75:
		Game.player.hurt(dano, global_position - dir)
		_sumir()

func devolver() -> void:
	if devolvida:
		return
	devolvida = true; t = 0.0
	remove_from_group("devolvivel")
	Som.em(self, "escudo", global_position)
	dir = Game.player._fwd()
	if is_instance_valid(autor) and autor.state != "dead":
		dir = (autor.global_position + Vector3(0, 0.9, 0) - global_position).normalized()

func _sumir() -> void:
	mundo.estouro(global_position, Color(1.0, 0.4, 0.5), 10, 3.5)
	queue_free()

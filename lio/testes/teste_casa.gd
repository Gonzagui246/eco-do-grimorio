## Anda sozinho pela casa e confere colisões e câmera. Rode com testar_lio.bat.
extends Node

var lio: PlayerController
var falhas := 0


func _ready() -> void:
	lio = get_parent().get_node("Player")
	await _espera(0.6)
	_ok("começa de pé no piso", absf(lio.global_position.y) < 0.05, "y = %.3f" % lio.global_position.y)
	# para nos móveis e nas paredes em vez de atravessar
	for t in [["para na mesa", Vector3(-1.2, 0, 1.45), Vector3(-1, 0, 0), func(p: Vector3) -> bool: return p.x > -2.0],
			["para na lareira", Vector3(-0.8, 0, -1.7), Vector3(-1, 0, 0), func(p: Vector3) -> bool: return p.x > -2.0],
			["para na parede da frente", Vector3(-1.2, 0, 1.0), Vector3(0, 0, 1), func(p: Vector3) -> bool: return p.z < 2.95],
			["para na estante", Vector3(1.5, 0, -1.6), Vector3(1, 0, 0), func(p: Vector3) -> bool: return p.x < 2.5],
			["não cai no esconderijo", Vector3(0.55, 0, 1.9), Vector3(0, 0, -1), func(p: Vector3) -> bool: return p.y > -0.05 and p.z > 1.0]]:
		await _anda(t[1], t[2], 1.6)
		_ok(t[0], t[3].call(lio.global_position), str(lio.global_position.snapped(Vector3.ONE * 0.01)))
	# sai pela porta entreaberta e volta
	await _anda(Vector3(1.02, 0, -1.6), Vector3(0, 0, -1), 1.6)
	_ok("sai pela porta", lio.global_position.z < -4.2, str(lio.global_position.snapped(Vector3.ONE * 0.01)))
	_ok("pisa no terreno", lio.global_position.y > -0.5 and lio.is_on_floor(), "y = %.2f" % lio.global_position.y)
	await _anda(Vector3(1.02, 0, -4.8), Vector3(0, 0, 1), 1.6)
	_ok("volta para dentro", lio.global_position.z > -2.6 and lio.global_position.y > -0.03, str(lio.global_position.snapped(Vector3.ONE * 0.01)))
	# a mata fecha dos lados da trilha e a história segura o Lio onde ainda não é hora de passar
	var arredores: Node3D = get_parent().arredores
	await _anda(Vector3(1.0, 0, -7.0), Vector3(1, 0, 0), 4.0)
	_ok("não foge para a floresta", arredores.fora(lio.global_position.x, lio.global_position.z) < 0.1, str(lio.global_position.snapped(Vector3.ONE * 0.01)))
	arredores.limite_z = -10.0
	await _anda(Vector3(1.0, 0, -7.0), Vector3(0, 0, -1), 1.6)
	_ok("respeita o limite da história", lio.global_position.z > -10.2, "z = %.2f" % lio.global_position.z)
	# câmera: volta completa em vários cantos sem atravessar parede, teto ou móvel
	var cam := lio.camera
	var dentro := 0
	for lugar in [Vector3(0.0, 0, -0.6), Vector3(-1.3, 0, 2.0), Vector3(1.4, 0, -2.4), Vector3(1.55, 0, 2.3), Vector3(-1.4, 0, -0.6)]:
		lio.teleportar(lugar + Vector3(0, 0.02, 0), 0.0)
		for subida in [-30.0, 8.0]:
			cam.pitch = deg_to_rad(subida)
			await _espera(0.3)
			for i in 60:
				cam.virar(TAU / 60.0, 0)
				await get_tree().physics_frame
				await get_tree().process_frame
				var q := PhysicsPointQueryParameters3D.new()
				q.position = cam.cam.global_position
				q.collision_mask = 1
				if not lio.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
					dentro += 1
	_ok("câmera não entra nas paredes", dentro == 0, "%d de 600 quadros" % dentro)
	print("\n", "TUDO OK" if falhas == 0 else "FALHARAM %d" % falhas)
	get_tree().quit(falhas)


func _anda(de: Vector3, dir: Vector3, s: float) -> void:
	lio.teleportar(de + Vector3(0, 0.02, 0), atan2(dir.x, dir.z))
	await _espera(0.2)
	Input.action_press("mover_frente")
	await _espera(s)
	Input.action_release("mover_frente")
	await _espera(0.2)


func _ok(nome: String, certo: bool, detalhe := "") -> void:
	print("[%s] %s %s" % ["OK" if certo else "FALHOU", nome, detalhe])
	if not certo:
		falhas += 1


func _espera(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame

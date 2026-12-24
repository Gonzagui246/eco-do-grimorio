## Joga sozinho e confere personagem, movimentação e câmera. Rode com testar_lio.bat.
extends Node

const S := PlayerStateMachine.State
var lio: PlayerController
var falhas := 0


func _ready() -> void:
	lio = get_parent().get_node("Player")
	await _espera(0.4)
	await _personagem()
	await _movimento()
	await _agachar()
	await _camera()
	print("\n", "TUDO OK" if falhas == 0 else "FALHARAM %d" % falhas)
	get_tree().quit(falhas)


func _ok(nome: String, certo: bool, detalhe := "") -> void:
	print("[%s] %s %s" % ["OK" if certo else "FALHOU", nome, detalhe])
	if not certo:
		falhas += 1


func _espera(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func _segura(acoes: Array, s: float) -> void:
	for a in acoes:
		Input.action_press(a)
	await _espera(s)


func _solta() -> void:
	for a in ["mover_frente", "mover_tras", "mover_esq", "mover_dir", "disparar", "foco"]:
		Input.action_release(a)


func _toca(acao: String) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = true
	Input.parse_input_event(e)
	await _espera(0.1)


func _personagem() -> void:
	var esq: Skeleton3D = lio.find_child("Skeleton3D", true, false)
	_ok("esqueleto importado", esq != null and esq.find_bone("Cajado") >= 0, "%d ossos" % esq.get_bone_count())
	var ap: AnimationPlayer = lio.find_child("AnimationPlayer", true, false)
	var falta := PlayerAnimator.CICLOS.filter(func(n: String) -> bool: return not ap.has_animation(n))
	_ok("animações presentes", falta.is_empty() and ap.has_animation("parar") and ap.has_animation("virar"), str(falta))
	var cabeca := (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Head"))).origin.y
	_ok("altura humana", cabeca > 1.45 and cabeca < 1.75, "cabeça a %.2f m" % cabeca)
	var cajado: Node3D = lio.get_node("Equipment/Staff")
	var mao := (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("RightHand"))).origin
	_ok("cajado na mão direita", cajado.global_position.distance_to(mao) < 0.16, "%.2f m da mão" % cajado.global_position.distance_to(mao))


## Quanto o pé de apoio escorrega no chão, em relação ao que o corpo andou.
func _deslize(s: float) -> float:
	var esq: Skeleton3D = lio.find_child("Skeleton3D", true, false)
	var ossos := [esq.find_bone("LeftToes"), esq.find_bone("RightToes")]
	var antes := [Vector3.ZERO, Vector3.ZERO]
	var andou := 0.0
	var escorregou := 0.0
	for i in int(s * 60):
		await get_tree().physics_frame
		await get_tree().process_frame
		var ps := []
		for o in ossos:
			ps.append((esq.global_transform * esq.get_bone_global_pose(o)).origin)
		if i > 0:
			var k := 0 if ps[0].y < ps[1].y else 1
			var d: Vector3 = ps[k] - antes[k]
			escorregou += Vector2(d.x, d.z).length()
			andou += lio.velocidade_plana() / 60.0
		antes = ps
	return escorregou / maxf(andou, 0.01)


func _movimento() -> void:
	lio.teleportar(Vector3(0, 0.02, 7), PI)
	await _espera(0.3)
	_ok("parado no início", lio.estados.atual == S.IDLE)
	await _toca("andar")
	await _segura(["mover_frente"], 1.0)
	_ok("anda devagar", lio.estados.atual == S.WALK and absf(lio.velocidade_plana() - lio.dados.andar) < 0.25, "%.2f m/s" % lio.velocidade_plana())
	var d := await _deslize(1.2)
	_ok("pé firme ao andar", d < 0.35, "escorrega %d%%" % (d * 100))
	await _toca("andar")
	await _espera(0.6)
	_ok("corre", lio.estados.atual == S.RUN and lio.velocidade_plana() > 3.0, "%.2f m/s" % lio.velocidade_plana())
	_solta()
	await _espera(0.15)
	_ok("freia com animação própria", lio.estados.atual == S.STOP)
	await _espera(1.0)
	_ok("para de vez", lio.estados.atual == S.IDLE and lio.velocidade_plana() < 0.05)

	lio.teleportar(Vector3(0, 0.02, -5), 0.0)
	await _segura(["mover_frente", "disparar"], 1.4)
	_ok("dispara", lio.estados.atual == S.SPRINT and lio.velocidade_plana() > 4.9, "%.2f m/s" % lio.velocidade_plana())
	_solta()
	Input.action_press("mover_tras")
	await _espera(0.1)
	_ok("meia-volta", lio.estados.atual == S.TURN)
	await _espera(1.8)
	_ok("volta correndo", lio.velocity.z < -2.0, "z = %.2f m/s" % lio.velocity.z)
	_solta()
	await _espera(1.0)

	lio.teleportar(Vector3(0, 0.02, -5.2), PI)
	await _segura(["mover_frente"], 2.0)
	_ok("sobe a escada", lio.global_position.y > 1.4, "altura %.2f m" % lio.global_position.y)
	_solta()
	await _espera(0.6)


func _agachar() -> void:
	var p: Vector3 = get_parent().PASSAGEM
	lio.teleportar(p + Vector3(0.7, 0.02, 3.2), PI)
	await _segura(["mover_frente"], 1.6)
	_ok("não passa em pé", lio.global_position.z > p.z + 1.2, "z = %.2f" % lio.global_position.z)
	_solta()
	await _toca("agachar")
	await _segura(["mover_frente"], 2.0)
	_ok("passa agachado", lio.estados.atual == S.CROUCH and lio.global_position.z < p.z + 1.0, "z = %.2f" % lio.global_position.z)
	_solta()
	await _espera(0.4)
	await _toca("agachar")
	_ok("não levanta embaixo do teto", lio.agachado)
	await _segura(["mover_frente"], 2.6)
	_solta()
	await _toca("agachar")
	_ok("levanta depois de sair", not lio.agachado)


func _camera() -> void:
	var cam := lio.camera
	lio.teleportar(Vector3(0, 0.02, 4), PI)
	await _espera(0.8)
	var longe := cam.cam.global_position.distance_to(lio.global_position + Vector3.UP * 1.56)
	_ok("câmera próxima", longe > 2.0 and longe < 2.7, "%.2f m" % longe)
	var tela := cam.cam.unproject_position(lio.global_position + Vector3.UP * 1.3).x / get_viewport().get_visible_rect().size.x
	_ok("Lio à esquerda da tela", tela > 0.2 and tela < 0.48, "%d%% da largura" % (tela * 100))
	cam.virar(0, 9.0)
	_ok("limite para cima", cam.pitch <= deg_to_rad(cam.olhar_cima_max) + 0.001)
	cam.virar(0, -9.0)
	_ok("limite para baixo", cam.pitch >= deg_to_rad(cam.olhar_baixo_max) - 0.001)
	cam.pitch = deg_to_rad(-9)

	await _segura(["foco"], 0.9)
	var perto := cam.cam.global_position.distance_to(lio.global_position + Vector3.UP * 1.56)
	_ok("foco aproxima", perto < longe - 0.5, "%.2f m" % perto)
	Input.action_press("mover_dir")
	await _espera(0.7)
	_ok("anda de lado olhando à frente", absf(angle_difference(lio.rumo, cam.yaw + PI)) < 0.2 and lio.velocidade_plana() > 1.0)
	_solta()
	await _espera(0.8)

	# dá uma volta completa em lugares apertados: a câmera nunca pode entrar numa parede
	var c: Vector3 = get_parent().CORREDOR
	var dentro := 0
	var menor := 9.0
	for lugar in [c, c + Vector3(0, 0, 3.2), Vector3(-10.2, 0, -13.2), Vector3(3.0, 0, -2.4), Vector3(10.2, 0, 9.2)]:
		lio.teleportar(lugar + Vector3(0, 0.02, 0), 0.0)
		await _espera(0.3)
		for i in 90:
			cam.virar(TAU / 90.0, 0)
			await get_tree().physics_frame
			await get_tree().process_frame
			if _na_parede(cam.cam.global_position):
				dentro += 1
			menor = minf(menor, cam.braco.get_hit_length())
	_ok("câmera não entra na parede", dentro == 0, "%d de 450 quadros; menor distância %.2f m" % [dentro, menor])
	lio.teleportar(Vector3(0, 0.02, 4), PI)
	await _espera(1.6)
	_ok("câmera volta ao normal", absf(cam.braco.get_hit_length() - cam.exploracao.distancia) < 0.15, "%.2f m" % cam.braco.get_hit_length())


func _na_parede(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	return not lio.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()

# Finalização (E) em inimigo tonto. Comum: curta e mortal. Mini-chefe: três botões na hora certa; errar custa vida.
class_name Finalizacao
extends Node

signal pedir_botao(rotulo: String, tempo: float)      # rótulo vazio = acabou

const BOTOES := [["interagir", "E"], ["explosao", "Q"], ["magia", "R"]]
const TEMPO_BOTAO := 1.3

var dono: CharacterBody3D
var vez := 0                 # muda a cada finalização: cancela as esperas antigas

func preparar(d: CharacterBody3D) -> void:
	dono = d

func candidato() -> InimigoBase:
	var melhor: InimigoBase = null
	var bd := 1e9
	for e in get_tree().get_nodes_in_group("inimigo"):
		var d: float = e.global_position.distance_to(dono.global_position) - e.dados.corpo
		if e.state == "tonto" and d < 2.6 and d < bd:
			bd = d; melhor = e
	return melhor

func tentar() -> bool:
	var e := candidato()
	if e == null or not dono.state in ["move", "golpe"]:
		return false
	if dono.state == "golpe":
		dono.combate.parar()
	_executar(e)
	return true

func cancelar() -> void:
	vez += 1
	dono.camera.mirando = false
	pedir_botao.emit("", 0.0)

func _executar(e: InimigoBase) -> void:
	vez += 1
	var minha := vez
	dono.state = "final"; dono.state_t = 0.0
	dono.velocity = Vector3.ZERO
	dono.invuln = 99.0
	dono.camera.mirando = not e.dados.pesado      # no grandão a câmera fica aberta, para ele caber na tela
	e.pegar()
	var d := e.global_position - dono.global_position; d.y = 0
	d = d.normalized() if d.length() > 0.1 else dono._fwd()
	dono._face(d, 1.0)
	var perto: float = e.dados.corpo + 0.75
	var tw := create_tween()
	if e.dados.pesado:
		tw.tween_property(dono, "global_position", e.global_position - d * perto, 0.2)
	else:
		tw.tween_property(e, "global_position", dono.global_position + d * perto, 0.15)
	var certo := true
	if e.dados.pesado:
		for i in 3:
			_anim(["golpe1", "golpe2", "golpe3"][i], 1.2)
			certo = await _botao(minha)
			if not _vale(e, minha): return
			if not certo: break
			_bater(e, 0.08)
			e.sentir_golpe()
	if certo:
		_anim("finalizar", 1.1)
		await get_tree().create_timer(0.42, false).timeout
		if not _vale(e, minha): return
		_bater(e, 0.13)
		Som.em(dono, "finaliza", e.global_position)
		e.finalizar()
		await get_tree().create_timer(0.4, false).timeout
		if minha != vez: return
		dono.invuln = 0.5
	else:
		e.soltar()
		dono.invuln = 0.0
		dono._livre()
		dono.camera.mirando = false
		dono.hurt(e.dados.dano * 0.6, e.global_position)
		return
	dono.camera.mirando = false
	if dono.state == "final":
		dono._livre()

func _vale(e, minha: int) -> bool:
	if minha != vez:
		return false
	if not is_instance_valid(e) or e.state != "pego":
		dono.invuln = 0.3; dono.camera.mirando = false; dono._livre()
		return false
	return true

func _anim(a: String, vel: float) -> void:
	dono.cur_anim = ""
	dono._play(a, 0.06, vel)

func _bater(e: InimigoBase, pausa: float) -> void:
	Som.em(dono, "golpe_pesado", e.global_position)
	dono.camera.tremor = 0.5
	dono.get_parent().hitstop(pausa)

func _botao(minha: int) -> bool:
	var b: Array = BOTOES[randi() % BOTOES.size()]
	pedir_botao.emit(b[1], TEMPO_BOTAO)
	var t := 0.0
	var ok := false
	await get_tree().physics_frame        # o E que começou a finalização não vale
	while t < TEMPO_BOTAO and minha == vez:
		await get_tree().physics_frame
		if get_tree().paused: continue
		t += get_physics_process_delta_time()
		var errou := false
		for o in BOTOES:
			if Input.is_action_just_pressed(o[0]):
				if o[0] == b[0]: ok = true
				else: errou = true
		if ok or errou: break
	if minha == vez:
		pedir_botao.emit("", 0.0)
	return ok

## Joga o primeiro trecho do Capítulo 1 sozinho, do sonho ao fim: anda, examina, treina e segue a luz.
## Uso: godot --headless --path lio --fixed-fps 30 -- --historia   (com --pula, corta todas as cenas)
## Com janela e FOTO_CADA=<segundos>, grava uma foto a cada tanto em FOTO_PASTA; FOTO_DE e FOTO_ATE limitam o tempo.
## ETAPA escolhe o começo e ULTIMA, a última etapa a jogar: assim dá para conferir várias ao mesmo tempo.
extends Node

const LIMITE := 300.0                   ## segundos de jogo numa etapa sem terminar = travou
## Por onde se anda entre os móveis do senhor, nas medidas da sala, e de qual desses pontos se alcança cada coisa.
const SALA := [Vector3(-0.05, 0, 1.2), Vector3(0.75, 0, 0.45), Vector3(1.2, 0, 0.25), Vector3(1.15, 0, -0.8), Vector3(0.0, 0, -1.05)]
const NA_SALA := {"folha_nomes": 3, "folha_curral": 2, "folha_criaturas": 4, "relogio_carta": 4, "sair": 0}

var mundo: Mundo
var cap: Capitulo1
var lio: PlayerController
var falhas := 0
var _t := 0.0
var _desde := 0.0                       ## quando a etapa começou
var _sala := 1
var _parado := 0.0
var _antes := Vector3.ZERO
var _anda := false
var _acao := 0.0
var _terminou := false
var _pula := false
var _cada := OS.get_environment("FOTO_CADA").to_float()
var _proxima := OS.get_environment("FOTO_DE").to_float()


func _ready() -> void:
	mundo = get_parent()
	cap = mundo.capitulo
	lio = mundo.lio
	_pula = " ".join(OS.get_cmdline_user_args()).contains("--pula")
	process_physics_priority = -20
	cap.etapa_mudou.connect(_mudou)
	await get_tree().process_frame
	if _cada > 0.0:
		_fotografa()
	for c: Control in cap.tela.find_children("*", "Control", true, false):
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			falhas += 1
			print("FALHOU: %s na frente do mouse" % c.get_class())
	await cap.jogar(OS.get_environment("ETAPA").to_int())
	_acabou()


func _mudou(e: int) -> void:
	_desde = _t
	print("%6.1f s  etapa %s  em %s" % [_t, Capitulo1.Etapa.keys()[e], lio.global_position.snapped(Vector3.ONE * 0.1)])
	if OS.has_environment("ULTIMA") and e > OS.get_environment("ULTIMA").to_int():
		_acabou()


func _acabou() -> void:
	_terminou = true
	print("%6.1f s  chegou ao fim" % _t)
	_soltar()
	print("RESULTADO: ", "tudo certo" if falhas == 0 else "%d falha(s)" % falhas)
	get_tree().quit(falhas)


## Só desenha os quadros fotografados: o resto da história corre sem gastar vídeo.
func _fotografa() -> void:
	var ate := OS.get_environment("FOTO_ATE").to_float()
	while _t < ate:
		RenderingServer.render_loop_enabled = false
		cap.tela.set_process(false)             # a marca de interação cria polígonos a cada quadro, e isso força o desenho
		while _t < _proxima:
			await get_tree().process_frame
		_proxima += _cada
		print("%6.1f s  foto  (%.0f s de relógio)" % [_t, Time.get_ticks_msec() / 1000.0])
		RenderingServer.render_loop_enabled = true
		cap.tela.set_process(true)
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/h_%06.1f.jpg" % [OS.get_environment("FOTO_PASTA"), _t])
	get_tree().quit()


func _physics_process(dt: float) -> void:
	_t += dt
	if _terminou:
		return
	if _t - _desde > LIMITE:
		print("FALHOU: parou na etapa %s, em %s" % [Capitulo1.Etapa.keys()[cap.etapa], lio.global_position])
		get_tree().quit(1)
		_terminou = true
		return
	if Folha.aberta or Exame.aberto:
		_le()
		return
	Input.action_release("foco")
	if cap.cena.ativa:
		_soltar()
		_parado = 0.0
		# acelerado, o filme não acompanha o relógio do jogo: corta depois de um instante
		cap.cena.pulou = _pula or cap.cena.pulou or (is_instance_valid(cap.tela._filme) and _t > 2.0)
		return
	cap.inverno.pede_golpe()
	var emendando: bool = cap.etapa == Capitulo1.Etapa.TREINO and cap.combate.liberado.golpe
	if not lio.controlavel or not (lio.estados.livre() or emendando):
		_soltar()
		return
	_acao -= dt
	var c := cap._coisas
	match cap.etapa:
		Capitulo1.Etapa.LENHA:
			_usar(c.empilhar if c.has("empilhar") else c.get("juntar"))
		Capitulo1.Etapa.LAREIRA:
			_usar(c.acender if c.has("acender") else c.get("por_lenha"))
		Capitulo1.Etapa.DESCANSO:
			_usar(c.bau if not c.bau.visto else c.get("antes_de_dormir"))
		Capitulo1.Etapa.LUZ:
			var velho: Interagivel = c.get("entrar")
			if velho:
				_usar(velho)
			else:
				_seguir_curva()
		Capitulo1.Etapa.CASA_VAZIA:
			_na_sala(["folha_nomes", "folha_curral", "folha_criaturas", "relogio_carta", "sair"])
		Capitulo1.Etapa.VOLTA:
			if lio.global_position.z < -9.0:
				_seguir_curva(-1)
			else:
				_primeira(["machado", "tabuas", "achado_embrulho", "achado_retrato", "achado_diario", "mesa"], Vector3(0.9, 0, -0.9) if c.has("machado") and not c.machado.ativo else lio.global_position)
		Capitulo1.Etapa.MANHA:
			_usar(c.get("rastro"))
		Capitulo1.Etapa.TREINO:
			_treinar()
		Capitulo1.Etapa.PARTIDA:
			if mundo.regiao == mundo.jornada:
				_seguir_curva()
			else:
				_usar(c.get("portao"))


## Vira as páginas, guarda o papel e, no mapa, prende o botão até o caminho aparecer.
func _le() -> void:
	_soltar()
	if Exame.aberto:
		Exame.aberto.avancar()
	elif Folha.aberta.qual == "mapa":
		Input.action_press("foco")
		Folha.aberta.avancar()
	else:
		Folha.aberta.avancar()


## Vai para a primeira coisa da lista que ainda está ativa; sem nenhuma, para `senao`.
func _primeira(nomes: Array, senao := Vector3.INF) -> void:
	for n: String in nomes:
		var i: Interagivel = cap._coisas.get(n)
		if i and i.ativo:
			_usar(i)
			return
	if senao == Vector3.INF:
		_soltar()
	else:
		_ir(senao)


func _soltar() -> void:
	Input.action_release("mover_frente")
	_anda = false


## Anda até o ponto passando pela porta quando troca de lado.
func _ir(p: Vector3) -> bool:
	var a := lio.global_position
	# a quina entre o galpão e a porta
	if mundo.regiao == mundo.arredores and (a.x > 3.3 and a.z > -4.6) != (p.x > 3.3 and p.z > -4.6) and Vector2(a.x - 4.4, a.z + 5.0).length() > 0.45:
		p = Vector3(4.4, 0, -5.0)
	elif Mundo.na_casa(a) != Mundo.na_casa(p):
		var porta := [Vector3(1.05, 0, -2.0), Vector3(1.05, 0, -4.9)]
		if a.z < -3.3:
			porta.reverse()
		p = porta[1] if Vector2(a.x - porta[0].x, a.z - porta[0].z).length() < 0.45 or (a.z < -2.0 and a.z > -4.9 and absf(a.x - 1.05) < 0.5) else porta[0]
	var d := Vector3(p.x - a.x, 0, p.z - a.z)
	if d.length() < 0.35:
		_soltar()
		return true
	lio.camera.yaw = atan2(d.x, d.z) + PI
	Input.action_press("mover_frente")
	# travou em alguma coisa: anota e contorna
	if _anda and a.distance_to(_antes) < 0.004:
		_parado += get_physics_process_delta_time()
		if _parado > 1.5:
			lio.camera.yaw += 1.1 * (1.0 if fmod(_parado, 2.0) < 1.0 else -1.0)
		if _parado > 14.0:
			falhas += 1
			print("FALHOU: preso em %s indo para %s" % [a, p])
			lio.teleportar(p + Vector3.UP * 0.3, 0.0)
			_parado = 0.0
	else:
		_parado = maxf(0.0, _parado - get_physics_process_delta_time() * 0.4)
	_antes = a
	_anda = true
	return false


func _usar(i: Interagivel) -> void:
	if not i or not i.ativo:
		_soltar()
		return
	var it: InteractionComponent = lio.get_node("InteractionComponent")
	if it.alvo == i and _acao <= 0.0:
		_soltar()
		_acao = 1.0
		print("%6.1f s  usa: %s" % [_t, i.acao])
		it.usar(i)
	else:
		_ir(i.global_position)


## O mesmo na sala do senhor, contornando os móveis.
func _na_sala(nomes: Array) -> void:
	for n: String in nomes:
		var i: Interagivel = cap._coisas.get(n)
		if i and i.ativo:
			if _sala != NA_SALA[n]:
				if _ir(mundo.arredores.velho.to_global(SALA[_sala])):
					_sala += signi(NA_SALA[n] - _sala)
			elif _ir(mundo.arredores.velho.to_global(SALA[_sala])):
				_usar(i)
			return
	_soltar()


func _seguir_curva(sentido := 1) -> void:
	var c := mundo.regiao.curva
	if lio.global_position.z > -3.3 and mundo.regiao == mundo.arredores:
		_ir(c[0])
		return
	var i := 0
	for k in c.size():
		if c[k].distance_to(lio.global_position) < c[i].distance_to(lio.global_position):
			i = k
	var tronco: Vector3 = mundo.arredores.lugares.tronco
	var perto := lio.global_position.distance_to(tronco) < 2.6
	if perto != lio.agachado:
		lio.alternar_agachado()
	_ir(c[clampi(i + 2 * sentido, 0, c.size() - 1)])


func _treinar() -> void:
	var b: Vector3 = cap._bonecos[0].position
	var comb: CombatComponent = cap.combate
	if not comb.liberado.golpe:
		_ir(b + Vector3(1.6, 0, 0.0))
		return
	var d := lio.global_position - b
	d.y = 0.0
	if d.length() > 1.45:
		_ir(b)
		return
	_soltar()
	lio.camera.yaw = atan2(-d.x, -d.z) + PI
	if _acao > 0.0:
		return
	lio.virar_para(b)
	if comb.liberado.esquivar and randf() < 0.45:
		comb.pedir("esquivar")
	elif comb.liberado.golpe_forte and randf() < 0.5:
		comb.pedir("golpe_forte")
	else:
		comb.pedir("golpe")
	_acao = 0.25

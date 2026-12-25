## Joga o primeiro trecho do Capítulo 1 sozinho, do sonho ao fim: anda, examina, treina e segue a luz.
## Uso: godot --headless --path lio --fixed-fps 30 -- --historia   (com --pula, corta todas as cenas)
## Com janela e FOTO_CADA=<segundos>, grava uma foto a cada tanto em FOTO_PASTA; FOTO_DE e FOTO_ATE limitam o tempo.
## ETAPA escolhe o começo e ULTIMA, a última etapa a jogar: assim dá para conferir várias ao mesmo tempo.
extends Node

var LIMITE := OS.get_environment("LIMITE").to_float() if OS.has_environment("LIMITE") else 300.0                   ## segundos de jogo numa etapa sem terminar = travou
## Por onde se anda entre os móveis do senhor, nas medidas da sala, e de qual desses pontos se alcança cada coisa.
const SALA := [Vector3(-0.05, 0, 1.2), Vector3(0.75, 0, 0.45), Vector3(1.2, 0, 0.25), Vector3(1.15, 0, -0.8), Vector3(0.0, 0, -1.05)]
const NA_SALA := {"folha_nomes": 3, "folha_curral": 2, "folha_criaturas": 4, "relogio_carta": 4, "sair": 0, "vivo_relogio": 4, "vivo_mapa": 2, "sentar_senhor": 0}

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
var _errou := false                     ## no templo, tenta uma vez a pintura errada de propósito
var _viu_golpe := false
var _errou_bacia := false               ## na praça também
var _leu: Array[String] = []            ## papéis da aldeia que já foram lidos
var _quedas := 0
var _rota_nome := ""
var _rota_i := 0
var _marco := Vector3.INF
var _marco_ha := 0.0
var _desvio := 0.0
var _voltas := 0
var _cada := OS.get_environment("FOTO_CADA").to_float()
var _proxima := OS.get_environment("FOTO_DE").to_float()


var _indo := ""                         ## atrás de qual resina da aldeia ele está
var _braco := ""                        ## o caminho do lago em que ele está


func _ready() -> void:
	mundo = get_parent()
	cap = mundo.capitulo
	lio = mundo.lio
	_pula = " ".join(OS.get_cmdline_user_args()).contains("--pula")
	process_physics_priority = -20
	cap.etapa_mudou.connect(_mudou)
	cap.combate.caiu.connect(func() -> void:
		_quedas += 1
		var resta := cap.batalha.vivos.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.estado != Caminhante.E.MORTO).map(func(m: Caminhante) -> String: return "%s %d%%" % [m.tipo, 100.0 * m.vida / m.ficha.vida]) if cap.batalha else []
		print("%6.1f s  caiu na luta (%d), faltava %s, ervas %d" % [_t, _quedas, resta, Progresso.pertences.get("erva", 0)]))
	await get_tree().process_frame
	if _cada > 0.0:
		_fotografa()
	for c: Control in cap.tela.find_children("*", "Control", true, false):
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			falhas += 1
			print("FALHOU: %s na frente do mouse" % c.get_class())
	if OS.has_environment("ERVAS"):                   # quem começa no meio do capítulo já teria juntado algumas
		Progresso.pertences["erva"] = OS.get_environment("ERVAS").to_int()
	if OS.get_environment("ETAPA").to_int() > Capitulo1.Etapa.TEMPLO:      # depois do templo a magia das mãos já acordou
		Progresso.maos = true
	if not OS.has_environment("MARCOS"):              # MARCOS=1 continua do meio do trecho, como quem saiu e voltou
		DirAccess.remove_absolute(Progresso.arquivo(Capitulo1.SALVO))
	elif OS.get_environment("MARCOS") != "1":         # ou MARCOS=praia,azeite para começar com esses já feitos
		cap.etapa = OS.get_environment("ETAPA").to_int() as Capitulo1.Etapa
		cap._marcos.assign(Array(OS.get_environment("MARCOS").split(",")))
		cap._grava()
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
		get_viewport().get_texture().get_image().save_jpg("%s/h_%07.2f.jpg" % [OS.get_environment("FOTO_PASTA"), _t])
	get_tree().quit()


func _physics_process(dt: float) -> void:
	_t += dt
	if _terminou:
		return
	if _t - _desde > LIMITE:
		print("FALHOU: parou na etapa %s, em %s" % [Capitulo1.Etapa.keys()[cap.etapa], lio.global_position])
		print("  cena %s  controlavel %s  estado %s  agachado %s  objetivo %s" % [cap.cena.ativa, lio.controlavel, PlayerStateMachine.State.keys()[lio.estados.atual], lio.agachado, cap._coisas.keys().filter(func(n: String) -> bool: return is_instance_valid(cap._coisas[n]) and cap._coisas[n].ativo)])
		get_tree().quit(1)
		_terminou = true
		return
	if Folha.aberta or Exame.aberto:
		_le()
		return
	if Montagem.aberta:
		_monta()
		return
	Input.action_release("foco")
	if cap.cena.ativa:
		_soltar()
		_parado = 0.0
		# acelerado, o filme não acompanha o relógio do jogo: corta depois de um instante
		cap.cena.pulou = _pula or cap.cena.pulou or (is_instance_valid(cap.tela._filme) and _t > 2.0)
		return
	cap.inverno.pede_golpe()
	var emendando: bool = cap.etapa == Capitulo1.Etapa.TREINO and cap.combate.liberado.golpe or cap.batalha != null
	if not lio.controlavel or not (lio.estados.livre() or emendando):
		_soltar()
		return
	_acao -= dt
	if cap.batalha:
		_lutar()
		return
	var c := cap._coisas
	match cap.etapa:
		Capitulo1.Etapa.LENHA:
			_usar(c.empilhar if c.has("empilhar") else c.get("juntar"))
		Capitulo1.Etapa.LAREIRA:
			_usar(c.acender if c.has("acender") else c.get("por_lenha"))
		Capitulo1.Etapa.DESCANSO:
			_usar(c.bau if not c.bau.visto else c.get("antes_de_dormir"))
		Capitulo1.Etapa.SONHO:
			var ida := SonhoBreu.agora.para_ir() if SonhoBreu.agora else Vector3.ZERO
			if OS.has_environment("OLHA_SONHO") and SonhoBreu.agora and Engine.get_physics_frames() % 30 == 0:
				var q := SonhoBreu.agora
				print("%6.1f  s %.1f de %.1f  v %.1f  menino %s  sombra a %.1f  pego %d" % [_t, q._s(), q._fim, lio.velocidade_plana(), lio.global_position.snapped(Vector3.ONE * 0.1), q._s() - q._s_sombra, q.vezes_pego], "  %d fps" % Engine.get_frames_per_second())
			if OS.has_environment("PEGO") and SonhoBreu.agora and SonhoBreu.agora.perseguindo and SonhoBreu.agora.vezes_pego == 0:
				ida = Vector3.ZERO                   # para no meio da rua, para a Sombra alcançar
			if ida == Vector3.ZERO:
				_soltar()
			else:
				_ir(lio.global_position + ida * 3.0)
		Capitulo1.Etapa.LUZ:
			if c.has("sentar_senhor"):
				_na_sala(["vivo_relogio", "vivo_mapa"].filter(func(n: String) -> bool: return not _pula and not OS.has_environment("DIRETO") and not c[n].visto) + ["sentar_senhor"])
			elif c.has("entrar"):
				_usar(c.entrar)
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
			if mundo.regiao == mundo.mapas.get("mata"):
				_seguir_curva()
			else:
				var brasas: Interagivel = c.get("espalhar_brasas")
				if brasas and brasas.ativo:
					if lio.global_position.z < -2.0:
						_rota("entra", [Vector3(1.2, 0, -5.2), Vector3(1.2, 0, -1.2)])
					else:
						_usar(brasas)
				elif brasas and not c.has("encostar_porta"):
					_rota("sai", [Vector3(1.0, 0, -1.4), Vector3(1.2, 0, -4.6)])
				else:
					_primeira(["encostar_porta", "portao"])
		Capitulo1.Etapa.LEBRE:
			_cacar()
		Capitulo1.Etapa.FOGUEIRA:
			_na_clareira(c)
		Capitulo1.Etapa.LAGO:
			if mundo.regiao != cap.lago_luta._mapa:
				_seguir_curva()
			else:
				_no_lago()
		Capitulo1.Etapa.CABANA:
			_na_cabana()
		Capitulo1.Etapa.CARVOARIA:
			_na_carvoaria()
		Capitulo1.Etapa.TEMPLO:
			_no_templo()
		Capitulo1.Etapa.ALDEIA:
			_na_aldeia()
		Capitulo1.Etapa.MESTRE:
			_no_mestre()


func _aperta(acao: String) -> void:
	for sim in [true, false]:
		var e := InputEventAction.new()
		e.action = acao
		e.pressed = sim
		Input.parse_input_event(e)


## Junta os galhos, acende, e na vigília vai e volta com lenha antes de o fogo baixar demais.
func _na_clareira(c: Dictionary) -> void:
	var l: Dictionary = cap.cacada._mapa.lugares
	if lio.global_position.distance_to(l.fogueira) > 24.0:      # as coisas de casa têm os mesmos nomes: só conta o que está na clareira
		_seguir_curva()
	elif c.has("por_lenha") and is_instance_valid(c.por_lenha) and c.por_lenha.global_position.distance_to(l.fogueira) < 6.0:
		var falta := range(4, 10).filter(func(k: int) -> bool: return c.has("feixe_%d" % k) and c["feixe_%d" % k].ativo)
		if c.por_lenha.ativo and (falta.is_empty() or cap.cacada._fogo.forca < 0.62):
			_usar(c.por_lenha)
		elif not falta.is_empty() and cap.cacada._fogo.forca > 0.35 and not c.por_lenha.ativo:
			_usar(c["feixe_%d" % falta[0]])
		else:
			_ir(l.fogueira + Vector3(-1.6, 0, 0.8))
	elif cap.feito("fogo"):
		_seguir_curva()
	elif c.has("graveto_0"):
		_primeira(["graveto_0", "graveto_1", "graveto_2", "graveto_3", "acender_fogueira"])
	else:
		_seguir_curva()


## Agacha, chega perto, espera a mão firmar e arremessa.
func _cacar() -> void:
	var cz := cap.cacada
	var c := cap._coisas
	for n in ["pegar_lebre", "recolher"]:
		if c.has(n) and is_instance_valid(c[n]) and c[n].ativo:
			_usar(c[n])
			return
	if not cz._cacando:
		_primeira(["rastro_lebre", "galho"])
		return
	if cz._voando or cz._arremessando or not cz.lebre.quieta():
		_soltar()
		return
	var d := cz.lebre.global_position - lio.global_position
	if d.length() > 8.0:
		if lio.agachado != (d.length() < 13.0):
			lio.alternar_agachado()
		_ir(cz.lebre.global_position)
		return
	_soltar()
	Input.action_press("foco")
	var v := cz.lebre.alvo() - lio.camera.cam.global_position
	lio.camera.yaw = atan2(-v.x, -v.z)
	lio.camera.pitch = atan2(v.y, Vector2(v.x, v.z).length())
	if cz._firme > 1.1 and _acao <= 0.0:
		_acao = 1.0
		print("%6.1f s  arremessa a %.1f m" % [_t, d.length()])
		_aperta("golpe")


## Luta simples: troca de arma conforme a casca, bate de perto e às vezes esquiva.
func _lutar() -> void:
	var alvo: Caminhante = null
	for m: Caminhante in get_tree().get_nodes_in_group("criatura"):
		if m.estado != Caminhante.E.MORTO and (alvo == null or m.global_position.distance_to(lio.global_position) < alvo.global_position.distance_to(lio.global_position)):
			alvo = m
	if not alvo:
		_soltar()
		return
	var d := alvo.global_position - lio.global_position
	d.y = 0.0
	var com_brasa: bool = is_instance_valid(cap.aldeia.brasa) and cap.aldeia.brasa.na_mao
	var quer := "maos" if alvo._casca > 0.0 or com_brasa else "cajado"
	if cap.combate.arma != quer and _acao <= 0.0:
		_aperta("arma_" + quer)
		_acao = 0.6
	# joga como gente: cura quando aperta, sai de perto quando o golpe brilha, e às vezes erra
	if cap.combate.vida < 40 and _acao <= 0.0 and Progresso.pertences.get("erva", 0) > 0:
		_aperta("erva")
		_acao = 1.4
		return
	var avisa: bool = (alvo.estado == Caminhante.E.GOLPE and alvo._avisou or alvo is Forjador and (alvo as Forjador)._armou) and d.length() < 4.0
	if avisa and not _viu_golpe and randf() < 0.65:
		lio.camera.yaw = atan2(-d.x, -d.z) + PI * (0.5 if randf() < 0.5 else -0.5)
		Input.action_press("mover_frente")
		_aperta("esquivar")
		_acao = 0.5
	_viu_golpe = avisa
	if d.length() > 1.7:
		_ir(alvo.global_position)
		return
	_soltar()
	lio.camera.yaw = atan2(-d.x, -d.z)
	if _acao <= 0.0:
		_aperta("golpe" if randf() < 0.75 else "golpe_forte")
		_acao = 0.24


## Procura o azeite, acende as três candeias, apaga a da praia e atravessa: cada lugar tem o seu caminho a partir da praia.
func _no_lago() -> void:
	var m: RegiaoMapa = mundo.regiao
	var l := m.lugares
	var c := cap._coisas
	if not cap.feito("praia"):
		if lio.global_position.distance_to(l.praia) > 4.5 and lio.global_position.z > l.praia.z:
			_seguir_curva()
		else:
			_soltar()
	elif not cap.feito("azeite"):
		if not _pula and c.has("folha_candeias") and c.folha_candeias.ativo:
			_vai_volta(m, "barcos", c.folha_candeias)
		else:
			_vai_volta(m, "barcos", c.get("azeite"))
	elif not m.candeias.praia.acesa and not cap.feito("velho"):
		_vai_volta(m, "", c.get("candeia_praia"))
	elif not m.candeias.pesca.acesa:
		_vai_volta(m, "pesca", c.candeia_pesca if cap.feito("pesca") else null)
	elif not m.baus.lago.aberto:
		_vai_volta(m, "pesca", c.bau_lago)
	elif not m.candeias.ilha.acesa:
		_vai_volta(m, "ilha", c.candeia_ilha)
	elif not cap.feito("velho"):
		_vai_volta(m, "", null)
	elif not cap.feito("travessia"):
		if cap.lago_luta.correndo:
			_vai_volta(m, "", null, true)
		else:
			_vai_volta(m, "", c.get("candeia_praia"))
	else:
		_vai_volta(m, "", null, true)


## Anda pelo caminho dado até perto do fim dele e usa `i`; se está noutro caminho, volta primeiro para a praia. Com `trilha`, segue para o norte.
func _vai_volta(m: RegiaoMapa, qual: String, i: Interagivel, trilha := false) -> void:
	var a := lio.global_position
	var praia: Vector3 = m.lugares.praia
	var na_praia := Vector2(a.x - praia.x, maxf(absf(a.z - praia.z) - 8.0, 0.0)).length() < 13.0
	if na_praia:
		_braco = qual
	if _braco != qual and _braco != "":
		var volta: PackedVector3Array = m.caminhos[_braco]
		_ir(volta[maxi(_perto_de(volta, a) - 2, 0)])
		return
	if qual == "":
		if trilha:
			_seguir_curva()
		elif i:
			_usar(i)
		elif a.x > praia.x + 7.0 and a.z > praia.z - 8.0:
			_ir(praia + Vector3(11.0, 0, -11.0))       # encostado no píer: contorna por baixo
		elif a.x > praia.x + 4.0:
			_ir(praia + Vector3(3.0, 0, -8.0))
		else:
			_ir(praia)
		return
	var c: PackedVector3Array = m.caminhos[qual]
	var k := _perto_de(c, a)
	if na_praia and a.distance_to(c[k]) > 2.0 and k < c.size() / 2:
		_ir(c[0] if a.distance_to(c[0]) > 1.5 and k == 0 else c[k])
	elif k >= c.size() - 4:
		if i:
			_usar(i)
		else:
			_ir(c[c.size() - 1])
	else:
		_ir(c[mini(k + 2, c.size() - 1)])


func _perto_de(c: PackedVector3Array, a: Vector3) -> int:
	var i := 0
	for k in c.size():
		if c[k].distance_to(a) < c[i].distance_to(a):
			i = k
	return i


func _na_cabana() -> void:
	var l: Dictionary = mundo.regiao.lugares
	var c := cap._coisas
	if c.has("manual") and is_instance_valid(c.manual) and c.manual.ativo:
		if lio.global_position.z > l.porta.z + 0.3 and lio.global_position.distance_to(l.porta) > 0.8:
			_ir(l.porta + Vector3(0, 0, 0.6) if lio.global_position.distance_to(l.porta + Vector3(0, 0, 0.6)) > 0.4 and lio.global_position.z > l.porta.z + 0.7 else l.porta + Vector3(0, 0, -1.2))
		else:
			_primeira(["bau_cabana", "manual"] if _pula else ["bau_cabana", "copia_carta", "manual"])
	elif c.has("manual"):
		if lio.global_position.distance_to(l.cabana) < 4.2 and lio.global_position.z < l.porta.z + 0.4:
			_ir(l.porta + Vector3(0, 0, -0.9) if absf(lio.global_position.x - l.porta.x) > 0.35 and lio.global_position.z < l.porta.z - 0.6 else l.porta + Vector3(0, 0, 1.6))
		else:
			_seguir_curva()
	elif lio.global_position.distance_to(l.porta) > (8.5 if lio.global_position.z > l.porta.z else 14.0):
		_seguir_curva()
	elif lio.global_position.z > l.porta.z + 0.7:
		_ir(l.porta + Vector3(0, 0, 0.5))
	else:
		_ir(l.cabana)


## Lê o papel da choça, acerta as bocas das duas medas de fora, depois as da grande, e sai pela garganta.
func _na_carvoaria() -> void:
	var cv := cap.carvoaria
	var m := cv._mapa
	if not m or cv.medas.is_empty():
		return
	var l := m.lugares
	var c := cap._coisas
	if lio.agachado != (cv._na_vala() < 1.0 and not cv.medas.leste.quieta):
		lio.alternar_agachado()
	if not cap.feito("chegou"):
		_seguir_curva()
	elif not cap.feito("oeste"):
		if not _pula and not c.folha_respiros.visto:
			_no_ramo(m, "oeste", c.folha_respiros)
		elif not m.baus.choca.aberto:
			_no_ramo(m, "oeste", c.bau_choca)
		else:
			_no_ramo(m, "oeste", _boca_errada("oeste"))
	elif not cap.feito("leste"):
		_no_ramo(m, "leste", _boca_errada("leste"))
	elif not cap.feito("grande"):
		if not c.has("boca_grande_30"):
			_ir(l.meda_grande)
		else:
			_no_ramo(m, "", _boca_errada("grande"))
	elif not m.baus.alto.aberto and lio.global_position.z < -101.0:
		_no_ramo(m, "alto", c.bau_alto)
	elif _braco != "" and lio.global_position.z > -101.0 or _braco == "alto":
		_no_ramo(m, "", null)
		if _braco == "alto" and lio.global_position.distance_to(m.caminhos.alto[0]) < 2.5:
			_braco = ""
	else:
		_seguir_curva()


func _boca_errada(n: String) -> Interagivel:
	var m: Meda = cap.carvoaria.medas[n]
	for b in m.bocas:
		if b.aberta == m.contra_o_vento(b):
			return cap._coisas.get("boca_%s_%d" % [n, b.angulo])
	return null


## Vai pelo ramo até o fim e usa `i`, rodeando a meda; vindo de outro ramo, volta por ele primeiro.
func _no_ramo(m: RegiaoMapa, qual: String, i: Interagivel) -> void:
	var a := lio.global_position
	if _braco != qual and _braco != "":
		var volta: PackedVector3Array = m.caminhos[_braco]
		var k := _perto_de(volta, a)
		if k > 2:
			_ir(volta[k - 2])
			return
		_braco = ""
	if qual != "":
		_braco = qual
		var ida: PackedVector3Array = m.caminhos[qual]
		var k := _perto_de(ida, a)
		if k < ida.size() - 5 and (not i or i.global_position.distance_to(a) > 9.0):
			_ir(ida[k + 2])
			return
	if not i:
		_ir(m.lugares.get(qual, m.lugares.praca))
		return
	# a meda fica no meio: roda em volta dela até o lado certo
	for md: Meda in cap.carvoaria.medas.values():
		var o := md.global_position
		var eu := Vector2(a.x - o.x, a.z - o.z)
		var la := Vector2(i.global_position.x - o.x, i.global_position.z - o.z)
		if la.length() < md.raio + 2.0 and eu.length() < md.raio + 9.0 and absf(eu.angle_to(la)) > 0.5:
			var v := eu.normalized().rotated(0.45 * signf(eu.angle_to(la))) * (md.raio + 1.7)
			_ir(Vector3(o.x + v.x, 0, o.z + v.y))
			return
	_usar(i)


func _no_templo() -> void:
	var t := cap.templo
	var c := cap._coisas
	if not t._mapa:
		return
	var l := t._mapa.lugares
	var eu := lio.global_position
	if t.seguindo:
		if eu.z < -167.0:
			_sai_da_nave()
		else:
			_ir(l.patio + Vector3(-6.4, 0, 0.6))
	elif t.piras and not t.piras.pronto and eu.z < -137.0:
		_nas_piras(t.piras)
	elif c.has("ver_mural_cajado") and eu.distance_to(l.patio) < 26.0:
		if not _errou and not t.achados.is_empty() and eu.z > -168.0:
			_usar(c.ver_mural_cajado if MuralPartido.PECAS[t.achados[0]].painel == "mural_capuz" else c.ver_mural_capuz)            # de propósito: monta com pedaço de outra parede, vê que não cola e sai
			return
		var perto := {}                    # o pedaço mais próximo de cada canto do templo
		for n: String in MuralPartido.PECAS:
			var i: Interagivel = c["pedaco_" + n]
			var q := i.global_position
			var canto := "alto" if MuralPartido.PECAS[n].get("alto", false) else ("volta" if q.x > 2008.5 and q.z < -163.4 or q.z < -177.0 else ("dentro" if q.z < -168.5 else "patio"))
			if i.ativo and (not perto.has(canto) or q.distance_to(eu) < perto[canto].global_position.distance_to(eu)):
				perto[canto] = i
		var no_alto: bool = eu.y > l.patio.y + 1.3 and eu.z > -159.0
		if perto.has("patio"):
			_usar(perto.patio)
		elif perto.has("alto"):
			if not t.viga_caida:
				_usar(c.viga)
			elif no_alto:
				_usar(perto.alto)
			else:
				_rota("sobe", [Vector3(2006.6, 0, -154.6), Vector3(2007.95, 0, -155.7), Vector3(2008.8, 0, -156.0), Vector3(2012.0, 0, -156.0)])
		elif no_alto:
			_rota("desce", [Vector3(2011.9, 0, -156.0), Vector3(2008.0, 0, -155.8), Vector3(2006.4, 0, -154.6)])
		elif perto.has("volta"):
			var q: Vector3 = perto.volta.global_position
			if q.z > -166.0:
				if eu.z > -160.9 and eu.x < 2011.0:
					_rota("atras_do_muro", [Vector3(2006.4, 0, -160.2), Vector3(2011.9, 0, -160.4), Vector3(2012.2, 0, -162.6)])
				else:
					_usar(perto.volta)
			elif eu.z > -163.4 and eu.x > 2010.5:
				_rota("sai_de_tras", [Vector3(2012.0, 0, -160.4), Vector3(2006.4, 0, -160.2)])
			elif eu.z > -177.6 and eu.x < 2008.5:
				_rota("pelo_oeste", [Vector3(1993.0, 0, -161.4), Vector3(1991.3, 0, -165.0), Vector3(1991.0, 0, -177.8), Vector3(1992.4, 0, -179.0)])
			elif q.z > -176.0 and eu.z < -177.6:
				_rota("fundo", [Vector3(2008.4, 0, -178.8), Vector3(2009.9, 0, -177.0)])
			else:
				_usar(perto.volta)
		elif eu.x > 2008.5 and eu.z < -170.0:
			_rota("volta_do_leste", [Vector3(2009.9, 0, -177.0), Vector3(2008.4, 0, -178.8)])
		elif eu.z < -177.6 or (eu.z < -163.8 and eu.x < 1991.8):
			_rota("volta_do_oeste", [Vector3(1992.4, 0, -179.0), Vector3(1991.0, 0, -177.8), Vector3(1991.3, 0, -165.0), Vector3(1993.0, 0, -161.4)])
		elif perto.has("dentro") or not "mural_perdido" in t.vistos:
			if eu.z > -170.0:
				_rota("entrar", [Vector3(2002.8, 0, -164.6), Vector3(2004.7, 0, -166.9), Vector3(2005.85, 0, -167.6), Vector3(2005.85, 0, -170.6)])
			else:
				_usar(perto.get("dentro", c.ver_mural_perdido))
		elif t.vistos.size() == 3:
			# a roda acesa, no fundo da nave; depois a luz sai e ele vai atrás
			if t.saindo:
				if eu.z < -167.0:
					_sai_da_nave()
				else:
					_ir(l.patio)
			elif eu.z > -170.0:
				_rota("volta_a_nave", [Vector3(2002.8, 0, -164.6), Vector3(2004.7, 0, -166.9), Vector3(2005.85, 0, -167.6), Vector3(2005.85, 0, -170.6)])
			else:
				_ir(Vector3(1998.4, 0, -174.2))
		elif eu.z < -167.2 and not "mural_capuz" in t.vistos:
			_sai_da_nave()
		else:
			if "mural_capuz" in t.vistos and eu.x > 1998.4:
				_rota("por_fora", [Vector3(2002.8, 0, -164.4), Vector3(2000.0, 0, -162.4), Vector3(1998.0, 0, -164.4)])
			else:
				_primeira(["ver_mural_capuz", "ver_mural_cajado"])
	else:
		_seguir_curva()


func _sai_da_nave() -> void:
	_rota("sair", [Vector3(2005.85, 0, -170.3), Vector3(2005.85, 0, -167.6), Vector3(2004.7, 0, -166.9), Vector3(2002.8, 0, -164.4)])


## A pintura quebrada: leva cada pedaço dela ao lugar, virando no caminho; os das outras paredes ficam.
func _monta() -> void:
	var m := Montagem.aberta
	var dt := get_physics_process_delta_time()
	_acao -= dt
	if m._saindo or m._t < 1.2:
		return
	var n := m.na_mao
	if n == "":
		var meus := m.onde.keys().filter(func(x: String) -> bool: return MuralPartido.PECAS[x].painel == m.painel)
		if meus.is_empty() or not _errou:
			_errou = true
			m.fechar()
			return
		if _leva(m, m.onde[meus[0]], dt) and _acao <= 0.0:
			m.pegar_ou_soltar()
			_acao = 0.35
		return
	if absf(m.giros[n]) > 0.15 and _acao <= 0.0:
		m.girar(1 if m.giros[n] > 0.0 else -1)
		_acao = 0.14
	if _leva(m, MuralPartido.centro(n), dt) and absf(m.giros[n]) <= 0.15 and _acao <= 0.0:
		m.pegar_ou_soltar()
		_acao = 0.9


func _leva(m: Montagem, para: Vector2, dt: float) -> bool:
	var d := para - m.mao
	m.mover(d.limit_length(minf(1.7, 0.25 + d.length() * 3.2) * dt))
	return d.length() < 0.04


## Solta a magia da arma pedida, olhando para `onde`.
func _magia(arma: String, acao: String, onde: Vector3) -> void:
	_soltar()
	var v := onde - lio.global_position
	lio.camera.yaw = atan2(-v.x, -v.z)
	if _acao > 0.0:
		return
	if cap.combate.arma != arma:
		_acao = 0.8
		_aperta("arma_" + arma)
		return
	_acao = 1.6
	_aperta(acao)
	print("%6.1f s  magia %s %s a %.1f m  pode %s  recarga %s" % [_t, arma, acao, v.length(), cap.combate.liberado, cap.combate.magia.recargas])


## Por onde se entra e se sai de cada casa: da praça até a porta, em leste e norte.
const ATE_A_CASA := {
	"viuva": [[8.0, 79.5], [13.0, 78.5], [17.4, 76.4], [18.9, 75.9], [20.6, 74.8]],
	"padeiro": [[-2.4, 89.4], [-8.0, 82.5], [-12.0, 84.4], [-17.6, 86.2], [-19.1, 86.9], [-20.8, 87.8]],
	"menina": [],
}
var _dentro_de := ""


## A brasa atrás do muro, a primeira pira, uma errada de propósito e depois a que eles apontam.
func _nas_piras(p: Piras) -> void:
	var b := p.brasa
	var eu := lio.global_position
	var atras := eu.x < 1992.4 and eu.z > -147.8 and eu.z < -144.6
	if not b.na_mao:
		if eu.z > -144.6 and eu.x < 1995.0:
			_ir(Vector3(1995.4, 0, -145.4))
		elif eu.x > 1992.4 and eu.z > -146.0 and eu.x < 1996.5:
			_ir(Vector3(1992.8, 0, -147.4))
		else:
			_usar(b.no_chao)
	elif p._ocupada or b.vento > 0.0:
		_soltar()
	elif not b.acesa:
		for f in b.fontes:
			if f.global_position == b.fonte_perto():
				_usar(f)
	else:
		var n := p.proxima
		if n == "":
			n = "pira_1"
		elif p.erros == 0:
			n = Piras.SEGUINTE[n]
		var q: Vector3 = p._piras[n].global_position
		if atras and q.z > -150.0:
			_ir(Vector3(1993.6, 0, -147.4))
		elif n == "pira_1" and eu.z < -145.2 and eu.x < 1995.0:
			_ir(Vector3(1994.0, 0, -144.4))
		elif n == "pira_3" and eu.z > -159.6 and eu.distance_to(q) > 2.3:
			_ir(Vector3(2006.4, 0, -160.0) if eu.distance_to(Vector3(2006.4, eu.y, -160.0)) > 0.8 and eu.x < 2006.0 else Vector3(2008.0, 0, -159.5))
		else:
			_usar(cap._coisas[n])


func _na_aldeia() -> void:
	var al := cap.aldeia
	var c := cap._coisas
	if al.lembranca.descendo:
		_ir(Vector3(2002.0, 0, -128.6) if lio.global_position.z < -130.0 else Vector3(2008.0, 0, -122.9))
		return
	var m := al._mapa
	if not m or mundo.regiao != m:
		_soltar()
		return
	var l := m.lugares
	var eu := lio.global_position
	var b := al.brasa
	if _dentro_de != "" and cap.feito("casa_" + _dentro_de) and b.na_mao and b.acesa:
		if _casa_volta(_dentro_de, m):
			_dentro_de = ""
		return
	if not b.na_mao and eu.z < -31.0 and al.passo != "":
		_usar(b.no_chao)
	elif b.na_mao and not b.acesa and al.passo != "corda" and eu.x < 790.0 and eu.z > -82.0 and b.fonte_perto().z < -86.0:
		_trilho(m.caminhos.menina, false, l.praca)       # o fogo do padeiro fica atrás da casa: volta pela praça
	elif b.na_mao and not b.acesa:
		for f in b.fontes:
			if f.global_position == b.fonte_perto():
				_usar(f)
	elif b.vento > 0.0:                        # para e espera a rajada passar
		_soltar()
	elif not m.raizes.passagem.aberta:
		_seguir_curva() if eu.distance_to(m.raizes.passagem.global_position) > 3.0 else _ir(m.raizes.passagem.global_position)
	elif c.has("bau_barraco") and c.bau_barraco.ativo and eu.z < -53.0 and eu.z > -61.5:
		_ir(l.barraco) if eu.distance_to(c.bau_barraco.global_position) > 3.4 else _usar(c.bau_barraco)
	elif not cap.feito("praca"):
		if eu.z > -53.0:
			_ir(l.clareira)
		else:
			_ir(Aldeia.p(0.0, 60.5 if absf(eu.x - 800.0) > 0.9 and eu.z > -61.5 else 72.0, eu.y))
	elif al.passo == "casas":
		for n: String in ATE_A_CASA:
			if not cap.feito("casa_" + n):
				_dentro_de = n
				_casa_ida(n, m, c)
				return
		_soltar()
	elif al.passo == "corda":
		if eu.z > -92.0:
			_ir(Aldeia.p(3.0, 93.0, eu.y))
		else:
			_usar(c.corda_forja)
	elif al.passo == "praca":
		var falta := Aldeia.ORDEM.filter(func(n: String) -> bool: return not m.braseiros[n].aceso)
		if not _errou_bacia:
			falta = ["palma"]
			if m.braseiros.palma.aceso or not al._acesos.is_empty() or al._errou:
				_errou_bacia = true
		if falta.is_empty() or (al._acesos.size() > 0 and al._acesos != Aldeia.ORDEM.slice(0, al._acesos.size())):
			_soltar()
			return
		var o: Vector3 = m.braseiros[falta[0]].global_position
		o.y = eu.y
		_ir(o) if eu.distance_to(o) > 2.6 else _usar(c["acender_" + falta[0]])
	else:
		_soltar()


func _casa_ida(n: String, m: RegiaoMapa, c: Dictionary) -> void:
	if n == "menina" and lio.global_position.distance_to(m.lugares.desenho) > 8.0:
		_trilho(m.caminhos.menina, true, m.lugares.praca)
	elif n == "menina" and not _leu.has("desenho_menina"):
		_usar(c.desenho_menina)
	elif _rota_nome == "ida_" + n and _rota_i >= ATE_A_CASA[n].size() or n == "menina":
		_usar(c["fogao_" + n])
	else:
		_rota("ida_" + n, ATE_A_CASA[n].map(func(a: Array) -> Vector3: return Aldeia.p(a[0], a[1])))


## Verdadeiro quando já voltou à praça.
func _casa_volta(n: String, m: RegiaoMapa) -> bool:
	if n == "menina":
		if lio.global_position.distance_to(m.lugares.praca) < 9.0:
			return true
		_trilho(m.caminhos.menina, false, m.lugares.praca)
		return false
	var volta: Array = ATE_A_CASA[n].duplicate()
	volta.reverse()
	_rota("volta_" + n, volta.map(func(a: Array) -> Vector3: return Aldeia.p(a[0], a[1])))
	return _rota_i >= volta.size()


## Segue um caminho da praça até a ponta, ou da ponta até a praça.
func _trilho(c: PackedVector3Array, ida: bool, praca: Vector3) -> void:
	var a := lio.global_position
	var k := _perto_de(c, a)
	if a.distance_to(c[k]) > 3.5:
		if a.x > c[0].x + 3.0 and c[0].x < 800.0 and c[0].z < praca.z - 6.0 and a.z > -87.5:      # a pilha queimada fica no meio
			_ir(Aldeia.p(-2.4, 89.4, a.y))
		else:
			_ir(c[k] if not ida or k > 2 else c[0])
	elif ida:
		_ir(c[mini(k + 2, c.size() - 1)])
	else:
		_ir(c[k - 2] if k > 2 else praca)


func _no_mestre() -> void:
	var m := cap.aldeia._mapa
	var c := cap._coisas
	if not m:
		return
	var eu := lio.global_position
	if c.has("ver_mural_forja") and c.ver_mural_forja.ativo:
		if eu.z > -100.5:
			_ir(Aldeia.p(3.0, 98.0 if eu.z > -96.5 else 102.5, eu.y))
		else:
			_usar(c.ver_mural_forja)
	elif c.has("ver_mural_forja"):
		var r: CoisasDoFogo.Raizes = m.raizes.moinho
		if not r.aberta:
			if eu.z < -98.5 and eu.x > 795.0:
				_ir(Aldeia.p(3.0, 97.0, eu.y))
			elif eu.distance_to(r.global_position) > 6.0:
				_rota("moinho", _pontos(m.caminhos.moinho))
			else:
				_magia("cajado", "feitico", r.global_position)
		else:
			_ir(m.lugares.moinho)
	elif cap.aldeia.ensinando != "":
		_magia(cap.aldeia.arma_da_vez, "feitico", eu + Vector3(0, 0, 3))
	elif not cap.aldeia.venceu:
		_ir(Aldeia.p(2.0, 84.0, eu.y))
	else:
		_soltar()


## O caminho inteiro em pontos, a partir do mais próximo do Lio.
func _pontos(c: Array) -> Array:
	var i := 0
	for k in c.size():
		if c[k].distance_to(lio.global_position) < c[i].distance_to(lio.global_position):
			i = k
	return c.slice(i)


## Passa pelos pontos, um depois do outro.
func _rota(nome: String, pontos: Array) -> void:
	if _rota_nome != nome:
		_rota_nome = nome
		_rota_i = 0
	if _rota_i < pontos.size() and _ir(pontos[_rota_i]):
		_rota_i += 1


## Vira as páginas, guarda o papel e, no mapa, prende o botão até o caminho aparecer.
func _le() -> void:
	_soltar()
	if Folha.aberta and not _leu.has(Folha.aberta.qual):
		_leu.append(Folha.aberta.qual)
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
	# anda, anda e não sai do lugar: contorna por um lado, depois pelo outro, cada vez mais longe
	var passo := get_physics_process_delta_time()
	_desvio -= passo
	_marco_ha += passo
	if OS.has_environment("DIZ") and fmod(_t, 10.0) < passo:
		print("%6.1f s  %s > %s  desvio %.1f voltas %d vel %s cam %.2f" % [_t, a, p, _desvio, _voltas, lio.velocity, lio.camera.yaw])
	if _marco_ha > 2.0:
		if a.distance_to(_marco) < 0.7:
			_voltas += 1
			_desvio = 0.7 + 0.35 * _voltas
		elif a.distance_to(_marco) > 2.0:
			_voltas = 0
		_marco = a
		_marco_ha = 0.0
	if _desvio > 0.0:
		lio.camera.yaw += (1.5 if _voltas % 2 else -1.5)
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

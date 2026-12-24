## Confere o campo de prova. Sem janela, o Lio luta sozinho: godot --headless --fixed-fps 60 --path lio -- --campo --teste
## SO=especial confere só o mago gigante; SO=corpo, só o fôlego e as esquivas.
## Com FOTO=<nomes> e --fotos=<pasta>, monta as cenas da criatura e do fogo e as fotografa.
extends Node

var mundo: Mundo
var lio: PlayerController
var campo: CampoProva
var combate: CombatComponent
var _falhas := 0
var _cam := Camera3D.new()


func _ready() -> void:
	mundo = get_parent()
	lio = mundo.lio
	campo = CampoProva.new()
	campo.capitulo = mundo.capitulo
	mundo.add_child.call_deferred(campo)
	await get_tree().physics_frame
	await get_tree().physics_frame
	combate = campo.combate
	Progresso.niveis = {"cajado": 3, "maos": 3, "mago": 3}      # a prova começa no nível 1; aqui se testa tudo
	if OS.has_environment("FOTO"):
		await _fotos()
	else:
		if OS.get_environment("SO") == "corpo":
			await _corpo()
		elif OS.get_environment("SO") == "especial":
			campo._chega()
			await _especial()
		else:
			await _luta()
		print("RESULTADO: ", "TUDO OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _confere(certo: bool, o_que: String) -> void:
	print("  ok   " if certo else "  FALHOU  ", o_que)
	if not certo:
		_falhas += 1


func _ate(c: Callable, limite: float) -> bool:
	var t := 0.0
	while t < limite:
		if c.call():
			return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return c.call()


## Uma esquiva para onde a tecla aponta: devolve o nome do gesto e quanto o corpo andou.
func _uma_esquiva(tecla: String) -> Array:
	await _ate(func() -> bool: return lio.estados.livre() and lio.velocidade_plana() < 0.1 and combate._saiu_da_esquiva > 0.7, 3.0)
	lio.camera.yaw = lio.rumo + PI
	lio.camera.encaixar()
	if tecla != "":
		Input.action_press(tecla)
	combate.pedir("esquivar")
	await _ate(func() -> bool: return lio.estados.atual == PlayerStateMachine.State.DODGE, 1.0)
	var antes := lio.global_position
	if tecla != "":
		Input.action_release(tecla)
	await _ate(func() -> bool: return lio.estados.livre(), 2.0)
	return [combate._esquiva, Vector2(lio.global_position.x - antes.x, lio.global_position.z - antes.z).length()]


## O fôlego: três passos e acabou; disparar esgota; descansar devolve. E cada direção tem a sua esquiva.
func _corpo() -> void:
	var f := lio.folego
	await _ate(func() -> bool: return lio.estados.livre(), 3.0)
	for caso: Array in [["", "esquiva_tras", 1.6], ["mover_esq", "esquiva_esq", 1.75], ["mover_dir", "esquiva_dir", 1.75], ["mover_tras", "esquiva_tras", 1.6], ["mover_frente", "esquiva", 2.7]]:
		lio.teleportar(CampoProva.COMECO, 0.0)
		f.encher()
		var r := await _uma_esquiva(caso[0])
		_confere(r[0] == caso[1] and absf(r[1] - caso[2]) < 0.35, "%s: %s, %.2f m, sobra %.0f de ar" % [caso[0] if caso[0] else "parado", r[0], r[1], f.ar])
	lio.teleportar(CampoProva.COMECO, 0.0)
	f.encher()
	var feitas := [0]
	var conta := func() -> void: feitas[0] += 1
	combate.esquivou.connect(conta)
	var negou := [false]
	f.faltou.connect(func() -> void: negou[0] = true)
	var t := 0.0
	while t < 3.2:                          # martelando o botão
		if int(t * 60) % 6 == 0:
			combate.pedir("esquivar")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	combate.esquivou.disconnect(conta)
	_confere(feitas[0] == 3 and negou[0], "martelando a esquiva em 3 s: %d saem, depois falta ar" % feitas[0])
	await _ate(func() -> bool: return f.ar >= lio.dados.folego, 8.0)
	_confere(f.ar >= lio.dados.folego, "parado, o ar volta")
	lio.teleportar(CampoProva.COMECO, PI)
	lio.dados.folego_corrida *= 6.0         # no quintal não cabe a corrida inteira
	Input.action_press("mover_frente")
	Input.action_press("disparar")
	_confere(await _ate(func() -> bool: return f.esgotado, 6.0), "disparar esgota")
	await _ate(func() -> bool: return lio.estados.atual != PlayerStateMachine.State.SPRINT, 1.0)
	_confere(lio.estados.atual != PlayerStateMachine.State.SPRINT, "esgotado, ele para de disparar")
	Input.action_release("mover_frente")
	Input.action_release("disparar")
	lio.dados.folego_corrida /= 6.0
	_confere(await _ate(func() -> bool: return not f.esgotado, 6.0), "e recupera")
	f.encher()
	lio.teleportar(CampoProva.COMECO, PI)


func _luta() -> void:
	var viu := [false, 0, 0]
	combate.apanhou.connect(func(d: int) -> void: viu[1] += d)
	combate.caiu.connect(func() -> void: viu[2] += 1)
	_confere(await _ate(func() -> bool: return is_instance_valid(campo.criatura), 12.0), "a criatura sai da mata")
	var c := campo.criatura
	c.percebeu.connect(func() -> void: viu[0] = true)
	_confere(await _ate(func() -> bool: return viu[0], 60.0), "ela percebe o Lio parado no quintal")
	_confere(await _ate(func() -> bool: return viu[1] > 0, 15.0), "ela chega perto e acerta o Lio")
	# esquiva na hora do golpe
	combate.vida = combate.VIDA
	_confere(await _ate(func() -> bool: return c.estado == Caminhante.E.GOLPE and c._t > 0.42, 15.0), "ela arma outro golpe")
	var antes: int = viu[1]
	if lio.estados.livre():
		combate.pedir("esquivar")
	await _ate(func() -> bool: return c.estado != Caminhante.E.GOLPE, 4.0)
	print("  dano levado esquivando: ", viu[1] - antes)
	# feitiços das duas armas até o fim
	var vida := c.vida
	var tiros := 0
	while is_instance_valid(c) and c.estado != Caminhante.E.MORTO and tiros < 16:
		combate.vida = combate.VIDA
		lio.camera.yaw = atan2(c.global_position.x - lio.global_position.x, c.global_position.z - lio.global_position.z) + PI
		lio.camera.encaixar()
		await get_tree().process_frame
		if lio.estados.livre():
			lio.cajado_costas.ja(tiros % 2 == 1 and lio.global_position.distance_to(c.global_position) < 4.0)
			combate.magia.recargas.clear()
			combate.magia.pedir()
			await _ate(func() -> bool: return lio.estados.atual == PlayerStateMachine.State.CAST, 0.5)
			tiros += 1
		await _ate(func() -> bool: return lio.estados.livre(), 4.0)
		await _ate(func() -> bool: return false, 0.5)
		print("  feitiço %d (%s): vida da criatura %.0f, %s a %.1f m" % [tiros, combate.arma, c.vida if is_instance_valid(c) else 0.0, Caminhante.E.keys()[c.estado] if is_instance_valid(c) else "-", lio.global_position.distance_to(c.global_position) if is_instance_valid(c) else 0.0])
	lio.cajado_costas.ja(false)
	_confere(tiros < 16, "os feitiços matam (%d lançados, vida inicial %.0f)" % [tiros, vida])
	_confere(await _ate(func() -> bool: return not is_instance_valid(c), 9.0), "ela se desfaz")
	_confere(await _ate(func() -> bool: return is_instance_valid(campo.criatura), 15.0), "vem outra")
	await _golpes_e_poderes()
	await _especial()
	# o Lio cai e volta
	combate.vida = 1.0
	combate.apanhar(10, lio.global_position + Vector3.FORWARD)
	_confere(viu[2] > 0 and lio.estados.atual == PlayerStateMachine.State.DEAD, "o Lio cai")
	_confere(await _ate(func() -> bool: return lio.estados.livre() and combate.vida == combate.VIDA, 6.0), "e recomeça inteiro")


## Cada sequência de botões tem de virar o golpe certo, e cada poder tem de sair e ferir.
func _golpes_e_poderes() -> void:
	await _ate(func() -> bool: return campo.criatura != null and campo.criatura.is_on_floor(), 3.0)
	var c := campo.criatura
	c.vida = 1e6
	for outra in campo.criaturas:
		if outra != c and is_instance_valid(outra):
			outra.set_physics_process(false)        # a segunda da onda só assiste
	var saiu: Array[String] = []
	var acertos := [0]
	combate.comecou_golpe.connect(func(g: String, _s: String) -> void: saiu.append(g))
	combate.golpeou.connect(func(_g: String, n: int) -> void: acertos[0] += n)
	for arma: String in Golpes.CADEIAS:
		lio.cajado_costas.ja(arma == "maos")
		for s: String in Golpes.CADEIAS[arma]:
			await _ate(func() -> bool: return lio.estados.livre() and combate._fim_do_golpe > CombatComponent.VOLTA_A_CORRENTE, 4.0)
			saiu.clear()
			acertos[0] = 0
			_encosta(c)
			for i in s.length():
				combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
				await _ate(func() -> bool: return saiu.size() > i, 2.0)
				combate.vida = combate.VIDA
			var quer: Array[String] = []
			for i in s.length():
				quer.append(Golpes.CADEIAS[arma][s.left(i + 1)])
			await _ate(func() -> bool: return lio.estados.livre(), 2.0)
			_confere(saiu == quer and acertos[0] > 0, "%s %s: %s, %d acertos" % [arma, s, " > ".join(saiu), acertos[0]])
	await _troca_de_arma(c, saiu, acertos)
	for f: String in Poderes.FEITICOS:
		var ficha: Dictionary = Poderes.FEITICOS[f]
		Poderes.chama_nova = f != "ruptura"          # as duas usam a mesma tecla enquanto a nova espera aprovação
		for nivel in [1, 3]:
			await _ate(func() -> bool: return lio.estados.livre(), 4.0)
			lio.cajado_costas.ja(ficha.arma == "maos")
			if ficha.arma != "maos":
				Progresso.poder = ficha.arma
			Progresso.niveis[f] = nivel
			Progresso.mudou.emit()
			combate.vida = combate.VIDA
			_encosta(c, 2.6 if ficha.arma == "maos" else 3.4)
			c._some = 0.0
			var antes := c.vida
			combate.magia.recargas.clear()
			combate.magia.pedir(f)
			_confere(await _ate(func() -> bool: return c.vida < antes - 10.0, 3.0), "%s (%s, nível %d) fere (%.0f)" % [ficha.nome, ficha.arma, nivel, antes - c.vida])
			_confere(await _ate(func() -> bool: return combate.magia.pronto(f) < 1.0, 0.5), "  e entra em recarga")
			await _ate(func() -> bool: return false, 0.8)
	lio.cajado_costas.ja(false)
	Progresso.poder = "chama"
	Progresso.mudou.emit()
	# seta de sombra rebatida
	await _ate(func() -> bool: return lio.estados.livre(), 3.0)
	_encosta(c, 6.0)
	c.set_physics_process(false)
	SetaSombra.lancar(mundo, c.global_position + Vector3.UP * 1.3, c, lio, 13, c.ficha.cor)
	var seta: SetaSombra = get_tree().get_nodes_in_group("projetil")[-1]
	await _ate(func() -> bool: return not is_instance_valid(seta) or seta.global_position.distance_to(lio.global_position) < 4.2, 3.0)
	combate.pedir("golpe")
	_confere(await _ate(func() -> bool: return is_instance_valid(seta) and seta.rebatida, 1.0), "o cajado rebate a seta de sombra")
	await _ate(func() -> bool: return not is_instance_valid(seta), 2.0)
	c.set_physics_process(true)
	for q: String in ["seta", "espinhos", "passo"]:
		await _poder_de_sombra(c, q)
	# a fenda e a chuva são só do mestre do Fogo
	c.set_physics_process(false)
	c.global_position.y -= 30.0
	var mestre := Forjador.new()
	mestre.lio = lio
	mestre.limites = c.limites
	mestre.position = lio.global_position + Vector3(0, 0.1, -5.0)
	mundo.add_child(mestre)
	await _ate(func() -> bool: return mestre.is_on_floor(), 2.0)
	for q: String in ["fenda", "chuva"]:
		await _poder_de_sombra(mestre, q)
	mestre.queue_free()
	c.global_position.y += 30.0
	c.set_physics_process(true)
	Diretor.recomecar()
	print("  força da luta: %.2f" % Diretor.forca)


## Um poder do inimigo, chamado na mão: tem de alcançar o Lio parado. O passo só precisa sair onde o chão avisou.
func _poder_de_sombra(c: Caminhante, q: String) -> void:
	await _ate(func() -> bool: return lio.estados.livre(), 3.0)
	combate.vida = combate.VIDA
	_encosta(c, 4.5)
	c._larga()
	c._poder = q
	c._bateu = false
	if q == "passo":
		c._planeja_passo()
	c._troca(Caminhante.E.PODER)
	var levou := [0]
	var ouve := func(d: int) -> void: levou[0] += d
	combate.apanhou.connect(ouve)
	var vulto := c._vulto
	await _ate(func() -> bool: return levou[0] > 0 or q == "passo" and c._bateu, 3.5)
	combate.apanhou.disconnect(ouve)
	_confere(levou[0] > 0 or q == "passo" and c.global_position.distance_to(vulto) < 0.6, "poder de sombra %s (%d de dano)" % [q, levou[0]])


## No meio do combo a arma muda, já batendo, e a sequência continua com a outra.
func _troca_de_arma(c: Caminhante, saiu: Array[String], acertos: Array) -> void:
	for caso: Array in [[false, ["golpe", "golpe", "arma_maos", "golpe"], ["golpe_1", "golpe_2", "embainha", "m_direto"]], [true, ["golpe", "golpe", "arma_cajado", "golpe_forte"], ["m_jabe", "m_direto", "saque", "ascende"]]]:
		await _ate(func() -> bool: return lio.estados.livre() and combate._fim_do_golpe > CombatComponent.VOLTA_A_CORRENTE, 4.0)
		lio.cajado_costas.ja(caso[0])
		saiu.clear()
		acertos[0] = 0
		_encosta(c)
		for i in 4:
			combate.pedir(caso[1][i])
			await _ate(func() -> bool: return saiu.size() > i, 2.0)
			combate.vida = combate.VIDA
		await _ate(func() -> bool: return lio.estados.livre(), 2.0)
		_confere(Array(saiu) == caso[2] and acertos[0] >= 3, "troca no meio do combo: %s, %d acertos" % [" > ".join(saiu), acertos[0]])
	# em paz, é só o gesto
	await _ate(func() -> bool: return lio.estados.livre() and combate._fim_do_golpe > CombatComponent.VOLTA_A_CORRENTE, 4.0)
	_encosta(c, 14.0)
	c.remove_from_group("alvo")
	combate.alvo = null
	lio.cajado_costas.ja(false)
	saiu.clear()
	combate.pedir("arma_maos")
	_confere(await _ate(func() -> bool: return combate.arma == "maos" and not lio.cajado_costas.ocupado, 2.0) and saiu.is_empty(), "longe da luta, guardar o cajado é só um gesto")
	combate.pedir("arma_cajado")
	_confere(await _ate(func() -> bool: return combate.arma == "cajado" and not lio.cajado_costas.ocupado, 2.0) and saiu.is_empty(), "e puxar também")
	c.add_to_group("alvo")


## O especial: conjura, cresce, luta como gigante e volta ao tamanho dele.
func _especial() -> void:
	await _ate(func() -> bool: return campo.criatura != null and campo.criatura.is_on_floor(), 3.0)
	var c := campo.criatura
	var e := combate.especial
	var livre := func() -> bool: return lio.estados.livre() and combate.magia.recargas.get("juizo", 0.0) <= 0.0
	c.vida = 1e6
	await _ate(livre, 4.0)
	e.carga = 60.0
	e.pedir()
	await _ate(func() -> bool: return e.fase != EspecialLuz.F.COMUM, 0.5)
	_confere(e.fase == EspecialLuz.F.COMUM, "com a barra pela metade ele não se transforma")
	_encosta(c, 1.6)
	e.carga = 60.0
	combate.pedir("golpe")
	await _ate(func() -> bool: return e.carga > 60.0, 1.5)
	_confere(e.carga > 60.0, "a barra enche acertando golpes (%.0f)" % e.carga)
	await _ate(livre, 3.0)
	_encosta(c, 4.0)
	combate.vida = combate.VIDA
	e.carga = 100.0
	var antes := c.vida
	e.pedir()
	_confere(await _ate(func() -> bool: return e.fase == EspecialLuz.F.GIGANTE, 4.0) and absf(lio.escala - EspecialLuz.TAMANHO) < 0.05, "vira o gigante, %.1f vezes o tamanho" % lio.escala)
	_confere(c.vida < antes, "a transformação empurra quem está perto (%.0f)" % (antes - c.vida))
	await _ate(livre, 3.0)
	var osso := e._gigante._para.find_bone("RightHand")
	var mao: Vector3 = e._gigante._para.global_transform * e._gigante._para.get_bone_global_pose(osso).origin
	var dele: Skeleton3D = e._gigante._de
	_confere(mao.distance_to(dele.global_transform * dele.get_bone_global_pose(dele.find_bone("RightHand")).origin) < 0.25, "o corpo de luz segue o corpo dele (mão a %.1f m do chão)" % (mao.y - lio.global_position.y))
	var de := lio.global_position
	Input.action_press("mover_frente")
	await _ate(func() -> bool: return false, 1.0)
	Input.action_release("mover_frente")
	_confere(lio.global_position.distance_to(de) > 2.5, "ele anda (%.1f m em um segundo)" % lio.global_position.distance_to(de))
	for s: String in ["LLL", "PP"]:
		await _ate(livre, 3.0)
		_encosta(c, 4.2)
		var acertos := [0]
		var conta := func(_g: String, n: int) -> void: acertos[0] += n
		combate.golpeou.connect(conta)
		antes = c.vida
		for i in s.length():
			var g := combate._golpe
			combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
			await _ate(func() -> bool: return combate._golpe != g and combate._golpe != "", 2.5)
		await _ate(livre, 3.0)
		combate.golpeou.disconnect(conta)
		_confere(acertos[0] >= s.length() - 1, "%s de gigante, a 4 m: %d acertos, %.0f de dano" % [s, acertos[0], antes - c.vida])
	var luz := e.carga
	var vida := combate.vida
	combate.apanhar(20, c.global_position)
	_confere(combate.vida == vida and e.carga < luz and lio.estados.livre(), "um golpe nele gasta a luz, não a vida")
	_encosta(c, 6.0)
	antes = c.vida
	combate.magia.pedir()
	_confere(await _ate(func() -> bool: return c.vida < antes - 60.0, 3.0), "juízo do céu (%.0f de dano)" % (antes - c.vida))
	await _ate(livre, 3.0)
	_encosta(c, 6.0)
	antes = c.vida
	e.pedir()
	_confere(await _ate(func() -> bool: return c.vida < antes - 150.0, 3.0), "clarão (%.0f de dano)" % (antes - c.vida))
	_confere(await _ate(func() -> bool: return e.fase == EspecialLuz.F.COMUM and lio.estados.livre(), 4.0) and lio.escala == 1.0 and e.carga == 0.0 and not EfeitosGolpe.sem_ar, "volta ao tamanho dele")
	_confere(e._malhas.all(func(m: MeshInstance3D) -> bool: return m.visible and m.material_overlay == null) and not e._gigante.visible, "e o corpo comum reaparece inteiro")
	# deixada acabar, a luz se desfaz sozinha
	e.carga = 100.0
	e.pedir()
	await _ate(func() -> bool: return e.fase == EspecialLuz.F.GIGANTE, 4.0)
	e.carga = 2.0
	_confere(await _ate(func() -> bool: return e.fase == EspecialLuz.F.COMUM, 5.0) and lio.escala == 1.0, "sem luz, ele encolhe sozinho")


func _encosta(c: Caminhante, longe := 1.7) -> void:
	lio.teleportar(Vector3(0.4, 0.05, -7.0), PI)
	c.global_position = lio.global_position + Vector3(0, 0.05, -longe)
	c.velocity = Vector3.ZERO
	c._rumo = 0.0
	c._descanso_poder = INF
	c._seguidos = -99                    # sem escapar no meio da conferência
	c._suspeita = 1.0
	if not c.acordada:
		c._troca(Caminhante.E.PERSEGUE)
	Diretor.recomecar()
	Diretor.forca = 0.2
	Diretor._atacando[lio.get_instance_id()] = true         # a vez é de outro: ela só cerca


# ------------------------------------------------------------------ fotos

func _posa(p: Vector3, olha: Vector3, acao: String, tempo: float) -> void:
	var c := campo.criatura
	c.set_physics_process(false)
	c.global_position = p
	c._rumo = atan2(olha.x, olha.z)
	c._visual.rotation.y = c._rumo
	c._anim.play(acao, 0.0)
	c._anim.seek(tempo, true)
	c._anim.pause()
	c._aparencia(0.4)


## Pela câmera do jogo, com a tela: correndo, no meio da esquiva e sem ar.
func _foto_do_folego(pasta: String) -> void:
	lio.camera.cam.make_current()
	lio.teleportar(CampoProva.COMECO, PI)
	Input.action_press("mover_frente")
	await get_tree().create_timer(1.1).timeout
	await _salva(pasta + "folego_corre.png")
	Input.action_release("mover_frente")
	Input.action_press("mover_esq")
	for i in 3:
		await _ate(func() -> bool: return lio.estados.livre(), 2.0)
		combate.pedir("esquivar")
		await _ate(func() -> bool: return lio.estados.atual == PlayerStateMachine.State.DODGE, 1.0)
		if i == 2:
			await get_tree().create_timer(0.2).timeout
			await _salva(pasta + "folego_esquiva.png")
		await get_tree().create_timer(0.3).timeout
	Input.action_release("mover_esq")
	lio.folego.ar = 0.5
	lio.folego._tira(0.5)
	await get_tree().create_timer(1.2).timeout
	await _salva(pasta + "folego_cansado.png")


func _salva(arq: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arq)


func _fotos() -> void:
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	_cam.near = 0.03
	add_child(_cam)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if "folego" in OS.get_environment("FOTO"):
		await _foto_do_folego(pasta)
		return
	mundo.capitulo.tela.hide()
	campo._chega()
	var l := Vector3(0.4, 0.02, -6.4)
	var f := Vector3(-0.35, 0, -1).normalized()
	var c := l + f * 3.4 + Vector3(1.15, 0, 0)
	# nome, câmera, alvo, campo (null = câmera do jogo), estado, animação, tempo
	var todas := [
		["perto", c + Vector3(0.9, 1.45, 1.75), c + Vector3(0, 1.35, 0), 46.0, "PERSEGUE", "parado", 0.6],
		["corpo", c + Vector3(1.9, 1.25, 2.9), c + Vector3(0, 1.05, 0), 44.0, "PERSEGUE", "parado", 0.6],
		["costas", c + Vector3(-1.6, 1.9, -2.6), c + Vector3(0, 1.1, 0), 46.0, "PERSEGUE", "andar", 0.3],
		["frente", null, null, 0.0, "RUGE", "ruge", 1.0],
		["garra", null, null, 0.0, "GOLPE", "garra_1", 0.45],
		["esmaga", c + Vector3(3.6, 1.3, 1.4), c + Vector3(0, 1.4, 0.6), 50.0, "GOLPE", "esmaga", 0.95],
		["junta", l + Vector3(-1.6, 1.45, -1.5), l + Vector3(0, 1.3, 0), 44.0, "PERSEGUE", "andar", 0.3],
		["voa", null, null, 0.0, "PERSEGUE", "correr", 0.2],
		["estoura", null, null, 0.0, "DANO", "dano", 0.15],
		["queima", null, null, 0.0, "ATORDOADO", "atordoado", 0.9],
		["some", c + Vector3(1.9, 1.25, 2.9), c + Vector3(0, 0.8, 0), 44.0, "MORTO", "morte", 2.0]]
	var so := OS.get_environment("FOTO").split(",", false)
	for t: Array in todas:
		if not t[0] in so:
			continue
		lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
		lio.teleportar(l, atan2(f.x, f.z))
		lio.camera.pitch = deg_to_rad(-4)
		campo.criatura.estado = Caminhante.E[t[4]]
		campo.criatura._bateu = false
		campo.criatura._pele.set_shader_parameter("sumindo", 0.42 if t[0] == "some" else 0.0)
		campo.criatura._queima = 2.0 if t[0] in ["queima", "estoura"] else 0.0
		campo.criatura._fogo.emitting = t[0] in ["queima", "estoura"]
		_posa(c, -f, t[5], t[6])
		if t[1] == null:
			lio.camera.cam.make_current()
			lio.camera.encaixar()
		else:
			_cam.position = t[1]
			_cam.look_at(t[2])
			_cam.fov = t[3]
			_cam.make_current()
		for i in 14:
			await get_tree().physics_frame
			campo.criatura._aparencia(0.05)
		if t[0] in ["junta", "voa"]:
			combate.magia.recargas.clear()
			combate.magia.pedir()
			var alvo_t := 0.50 if t[0] == "junta" else 0.70
			await _ate(func() -> bool: return lio.estados.atual == PlayerStateMachine.State.CAST and lio.estados.tempo > alvo_t, 3.0)
		elif t[0] == "estoura":
			ImpactoFogo.criar(mundo, c + Vector3(0, 1.2, 0) - f * 0.35, -f)
			for i in 4:
				await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta + t[0] + ".png")
		print("foto ", t[0], "  %.2f M triângulos" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6))

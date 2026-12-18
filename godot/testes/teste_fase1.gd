# Teste automático da Fase 1: joga com os mesmos comandos do jogador (teclas, botões e movimento do mouse).
# Rodar: testar_godot.bat  (ou godot --headless --fixed-fps 60 --path godot -- --teste)
extends Node

var main: Node3D
var w: Node3D
var pl: CharacterBody3D
var cam: CameraOmbro
var rot: Roteiro
var ok := 0
var falhas := []

func _ready() -> void:
	main = get_parent(); pl = main.player; cam = pl.camera; w = main.world; rot = main.roteiro
	rot.process_mode = Node.PROCESS_MODE_DISABLED      # primeiro o combate isolado, sem ondas
	await _quadros(30)
	await _basico()
	await _combos()
	await _defesas()
	await _tonto()
	await _ambiente()
	await _bruto()
	await _salvar()
	await _fase()
	print("\n%d de %d OK" % [ok, ok + falhas.size()])
	for f in falhas:
		print("FALHOU: ", f)
	get_tree().quit(1 if falhas else 0)

# ---------------- utilidades ----------------
func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ver(nome: String, certo: bool, info = "") -> void:
	if certo: ok += 1
	else: falhas.append("%s (%s)" % [nome, str(info)])
	print(("OK      " if certo else "FALHOU  ") + nome + ("   [%s]" % str(info) if str(info) != "" else ""))

func _tocar(acao: String, quadros := 2) -> void:
	var e := InputEventAction.new(); e.action = acao; e.pressed = true
	Input.parse_input_event(e)
	await _quadros(quadros)
	var s := InputEventAction.new(); s.action = acao; s.pressed = false
	Input.parse_input_event(s)
	await _quadros(1)

func _mouse(rel: Vector2) -> void:
	var e := InputEventMouseMotion.new(); e.relative = rel; e.screen_relative = rel
	Input.parse_input_event(e)

func _por(x: float, z: float, yaw := 0.0) -> void:
	pl.combate.parar(); pl._livre(); pl.combate._botao = ""
	pl.global_position = w._gp(x, z, 0.2)
	pl.velocity = Vector3.ZERO
	cam.yaw = yaw; cam.pitch = -0.2; pl.holder.rotation.y = yaw
	cam.encaixar()
	await _quadros(20)

func _limpar() -> void:
	for g in ["inimigo", "devolvivel"]:
		for e in get_tree().get_nodes_in_group(g): e.queue_free()
	Game.vida.definir(Game.hp_max); Game.mana.definir(Game.mp_max)
	pl.invuln = 0.0
	await _quadros(3)

func _criar(tipo: String, x: float, z: float, parado := true) -> InimigoBase:
	var e: InimigoBase = main.spawn_enemy(tipo, Vector2(x, z))
	if parado:                         # apanha e reage, mas não anda nem ataca
		e.cool = 999.0
		e.dados = e.dados.duplicate(); e.dados.velocidade = 0.0
	return e

func _ate(cond: Callable, limite: int) -> bool:
	for i in limite:
		if cond.call(): return true
		await _quadros(1)
	return cond.call()

func _morto(e) -> bool:
	return not is_instance_valid(e) or e.state == "dead"

func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# aperta uma sequência no ritmo de um jogador e devolve os golpes que saíram
func _sequencia(botoes: Array) -> Array:
	var saiu := []
	for b in botoes:
		var antes: GolpeData = pl.combate.atual
		Input.action_press(b); await _quadros(2); Input.action_release(b)
		await _ate(func(): return pl.combate.atual != null and pl.combate.atual != antes, 40)
		saiu.append(pl.combate.atual.id if pl.combate.atual else "-")
		await _ate(func(): return pl.combate.atual == null or pl.combate.acertou, 60)
		await _quadros(2)
	return saiu

# ---------------- testes ----------------
func _basico() -> void:
	_ver("Lio começa no chão da cratera", pl.is_on_floor(), pl.global_position)
	await _por(0, 102)
	var a := pl.global_position
	Input.action_press("mover_frente"); await _quadros(50); Input.action_release("mover_frente")
	_ver("WASD move o Lio", a.z - pl.global_position.z > 3.5, a.z - pl.global_position.z)
	var y := cam.yaw
	_mouse(Vector2(200, 0)); await _quadros(10)
	_ver("O mouse gira a câmera", absf(cam.yaw - y) > 0.3)
	await _por(0, 98)
	await _tocar("esquiva", 1); await _quadros(2)
	pl.hurt(5, pl.global_position + Vector3.RIGHT)
	_ver("Esquiva deixa invencível", pl.state == "dodge" and Game.hp == Game.hp_max, pl.state)
	await _quadros(60)
	var d0: float = w._dopen(20, 98)
	var p: Vector3 = w.conter(w._gp(20, 98), 0.3)
	_ver("O paredão não deixa sair do caminho", d0 > 3.0 and w._dopen(p.x, p.z) < 1.3, [d0, w._dopen(p.x, p.z)])
	await _por(0, 98)
	Input.action_press("mover_dir"); await _quadros(260); Input.action_release("mover_dir")
	_ver("Andando contra o paredão, Lio para na borda", w._dopen(pl.global_position.x, pl.global_position.z) < 1.3, w._dopen(pl.global_position.x, pl.global_position.z))

func _combos() -> void:
	await _limpar()
	var e := _criar("gosma", 0, 96); e.vida.iniciar(500); e.postura = 9999; e.dados = e.dados.duplicate(); e.dados.postura = 9999
	await _por(0, 98.5)
	Game.mana.definir(5)
	var g := await _sequencia(["leve", "leve", "leve"])
	_ver("Combo leve, leve, leve", g == ["leve1", "leve2", "leve3"], g)
	_ver("Os três golpes acertam e devolvem mana", e.vida.atual <= 500 - 15 + 0.1 and Game.mp > 7.5, "dano %.0f, mana %.1f, contador %d" % [500 - e.vida.atual, Game.mp, pl.combate.combo])
	await _quadros(90)
	e.global_position = w._gp(0, 96, 0.1); await _por(0, 98.3)
	g = await _sequencia(["leve", "pesado"])
	var subiu := await _ate(func(): return e.state == "ar", 10)
	_ver("Leve, pesado lança ao ar", g == ["leve1", "lancar"] and subiu, [g, e.state])
	g = await _sequencia(["leve", "leve"])
	_ver("Combo continua no ar, com o inimigo flutuando", g == ["ar1", "ar2"] and e.state == "ar" and pl.movimento.no_ar > 0.1, [g, e.state, "altura %.1f" % (e.global_position.y - w.hget(e.global_position.x, e.global_position.z))])
	var v := e.vida.atual
	g = await _sequencia(["pesado"])
	await _quadros(20)
	_ver("Pesado no ar crava no chão", g == ["cravar"] and e.vida.atual < v and e.state in ["caido", "chase", "ar"] and pl.is_on_floor(), [g, e.state])
	await _limpar()
	var r := [_criar("gosma", 1.6, 98), _criar("gosma", -1.6, 98), _criar("gosma", 0, 99.8)]
	await _por(0, 98)
	g = await _sequencia(["leve", "leve", "pesado"])
	_ver("Leve, leve, pesado gira e derruba todos em volta", g[2] == "giro" and r.all(func(x): return _morto(x) or x.state in ["ar", "caido"]), [g, r.map(func(x): return x.state)])
	await _limpar()
	await _por(0, 98)
	Input.action_press("pesado"); await _quadros(4); Input.action_release("pesado")
	var antes: String = pl.state
	await _tocar("esquiva", 1); await _quadros(1)
	_ver("A esquiva interrompe o golpe", antes == "golpe" and pl.state == "dodge", [antes, pl.state])
	await _quadros(60)

func _defesas() -> void:
	await _limpar()
	var c := _criar("cascudo", 0, 95.5)
	await _por(0, 98)
	c.boneco.rotation.y = PI
	await _quadros(20)
	var v := c.vida.atual
	await _sequencia(["leve"])
	_ver("O escudo do Cascudo barra golpe leve", c.vida.atual == v and c.escudo)
	await _quadros(40)
	await _sequencia(["pesado"])
	_ver("O golpe pesado quebra o escudo", not c.escudo)
	await _quadros(50)
	await _sequencia(["leve"])
	_ver("Sem escudo, o golpe leve fere", c.vida.atual < v, c.vida.atual)
	await _limpar()
	# semente devolvida
	var f := _criar("cuspidora", 0, 88, false)
	f.cool = 0.0; f.desperto = true; f.vida.iniciar(22)
	await _por(0, 98)
	f.cool = 0.0
	var veio := await _ate(func(): return get_tree().get_nodes_in_group("devolvivel").any(func(s): return s.global_position.distance_to(pl.global_position) < 4.0), 300)
	await _tocar("leve", 2)
	await _quadros(70)
	_ver("Bater na semente devolve e mata a Cuspidora", veio and _morto(f) and Game.hp == Game.hp_max, [veio, "vida %.0f" % Game.hp])
	# fichas
	await _limpar()
	for i in 6: _criar("gosma", -6 + i * 2.2, 90, false).desperto = true
	await _por(0, 98)
	var mx := 0; var levou := false
	for i in 420:
		await _quadros(1)
		mx = maxi(mx, get_tree().get_nodes_in_group("inimigo").filter(func(x): return x.state == "ataque").size())
		levou = levou or Game.hp < Game.hp_max
		if Game.hp < 30: Game.vida.definir(40)
	_ver("No máximo dois atacam juntos, e eles acertam quem fica parado", mx == 2 and levou, "máximo %d" % mx)
	await _limpar()

func _tonto() -> void:
	var e := _criar("gosma", 0, 96)
	await _por(0, 98)
	e.receber(Impacto.novo(1, 99, pl.global_position, 0, Impacto.Reacao.LEVE))
	await _quadros(3)
	var orbes: int = main.orbs.size()
	var tonto := e.state == "tonto"
	await _tocar("interagir", 2)
	var pego: bool = pl.state == "final"
	await _ate(func(): return _morto(e), 120)
	_ver("Postura zerada deixa tonto e o E finaliza", tonto and pego and _morto(e), [tonto, pego])
	_ver("Finalização solta orbes de vida", main.orbs.filter(func(o): return o.tipo == "vida").size() == 2, main.orbs.size() - orbes)
	await _quadros(60)
	_ver("Lio volta ao controle depois da finalização", pl.state == "move" and pl.invuln < 1.0, pl.state)

func _ambiente() -> void:
	await _limpar()
	var cr: Dictionary = w.perigos[0]
	var para_dentro := (Vector2(0, 98) - Vector2(cr.pos.x, cr.pos.z)).normalized()
	var base := Vector2(cr.pos.x, cr.pos.z)
	var e := _criar("gosma", base.x + para_dentro.x * 3.0, base.y + para_dentro.y * 3.0)
	await _quadros(5)
	e.receber(Impacto.novo(1, 1, e.global_position + Vector3(para_dentro.x, 0, para_dentro.y), 13, Impacto.Reacao.EMPURRA))
	await _quadros(40)
	_ver("Jogar no cristal mata", _morto(e))
	# explosão em cadeia
	await _por(0, 106)
	var roxa := _criar("gosma_roxa", 0, 94); var viz := _criar("gosma", 1.8, 94); viz.vida.iniciar(20)
	await _quadros(5)
	roxa.receber(Impacto.novo(999, 0, pl.global_position, 0, Impacto.Reacao.LEVE))
	await _quadros(70)
	_ver("A gosma roxa explode e mata a vizinha", _morto(viz))
	await _limpar()
	# magia: rápida, limitada pela mana
	await _por(0, 98)
	var n := [0]
	pl.conjurador.lancou.connect(func(_m): n[0] += 1)
	Input.action_press("magia"); await _quadros(120)
	var em2s: int = n[0]
	await _quadros(300); Input.action_release("magia")
	_ver("Projétil sai rápido e para quando a mana acaba", em2s >= 4 and n[0] <= 13, "%d em 2 s, %d em 7 s" % [em2s, n[0]])
	Game.mana.definir(Game.mp_max); n[0] = 0
	await _tocar("explosao", 2); await _quadros(30)
	_ver("Explosão bloqueada antes do altar", n[0] == 0)
	await _quadros(30)

func _bruto() -> void:
	await _limpar()
	var b := _criar("bruto", 4, 11)
	await _por(4, 14)
	await _sequencia(["leve", "pesado"])
	_ver("O Bruto não recua nem sobe ao ar", b.state == "chase" and b.vida.atual < b.vida.maximo, b.state)
	await _quadros(60)
	# investida contra o paredão
	await _por(4, 18.5)
	b.global_position = w._gp(4, 12, 0.1); b._n = 2; b.vida.definir(b.vida.maximo); b.cool = 0.0; b.desperto = true; b.dados.velocidade = 3.0
	await _ate(func(): return b.state == "ataque" and b.t > b._aviso_atual() - 0.05, 240)
	pl.invuln = 5.0
	pl.global_position = w._gp(-4, 12, 0.2)
	var tonto := await _ate(func(): return b.state == "tonto", 150)
	_ver("Investida no paredão deixa o Bruto tonto", tonto, [b.state, b.golpe])
	# finalização de três botões
	b._atordoar()
	pl.global_position = b.global_position + Vector3(0, 0.1, 0) + (w._gp(4, 11) - b.global_position).normalized() * 2.2
	await _quadros(2)
	var v := b.vida.atual
	var pedidos := [0]
	pl.finalizacao.pedir_botao.connect(func(r, _t): if r != "": pedidos[0] += 1; _responder(r))
	await _tocar("interagir", 2)
	await _ate(func(): return pl.state == "move" and b.state != "pego", 500)
	_ver("Finalização do Bruto pede três botões e tira muita vida", pedidos[0] == 3 and b.vida.atual <= v - 60, "%d botões, %.0f -> %.0f" % [pedidos[0], v, b.vida.atual])
	b.vida.definir(40); b._atordoar()
	await _quadros(3)
	pl.global_position = b.global_position + Vector3(0, 0.1, 0) + (w._gp(4, 11) - b.global_position).normalized() * 2.2
	await _tocar("interagir", 2)
	_ver("Com pouca vida, a finalização mata", await _ate(func(): return _morto(b), 500))
	await _quadros(60)
	await _limpar()

func _responder(r: String) -> void:
	await _quadros(12)
	for o in Finalizacao.BOTOES:
		if o[1] == r: await _tocar(o[0], 2)

func _salvar() -> void:
	Game.orbs = 7; rot.passo = 2; Game.vistos = ["ruinas"]; Game.loot.clear(); Game.add_item("casca", 3)
	await _quadros(5)
	Game.save_game(false)
	Game.orbs = 0; Game.vistos = []; Game.loot.clear()
	var leu := Game.carregar()
	_ver("Salvar e carregar guarda orbes, itens e o ponto da fase", leu and Game.orbs == 7 and Game.passo_salvo == 2 and Game.vistos == ["ruinas"] and Game.loot.casca.qtd == 3)
	var f := FileAccess.open(Game.arquivo, FileAccess.WRITE); f.store_string("{quebrado"); f.close()
	_ver("Save estragado é ignorado sem travar", not Game.tem_save())
	DirAccess.remove_absolute(Game.arquivo)
	Game.vistos = []; rot.passo = 0

# joga a fase inteira: anda só com W e mouse; nas lutas, os inimigos apanham direto
func _fase() -> void:
	await _limpar()
	await _por(2, 92)
	rot.process_mode = Node.PROCESS_MODE_INHERIT
	await _quadros(10)
	_ver("A primeira luta começa na cratera, com a saída fechada", rot.lutando and not w.portas.cratera.get_meta("aberta"))
	# morrer recomeça a luta
	await _quadros(30)
	pl.invuln = 0.0; pl.hurt(999, pl.global_position + Vector3.RIGHT)
	await _quadros(200)
	_ver("Morrer devolve ao começo da luta com vida cheia", pl.state == "move" and Game.hp > Game.hp_max * 0.5 and rot.passo == 0 and _plano(pl.global_position, w.spawn) < 6.0, pl.state)
	var ids := []
	rot.encontro_venceu.connect(func(id): ids.append(id))
	var preso := ""
	for k in w.paths[0].pts.size():
		if k == 0: continue
		preso = await _andar_ate(w.paths[0].pts[k])
		if preso != "": break
		if k == 3:
			_ver("Duas primeiras lutas vencidas", ids == ["cratera", "encosta"], ids)
			_ver("O esconderijo do coletor abriu", w.portas.toca.get_meta("aberta"))
			for p in [Vector2(12, 66), Vector2(8, 66), Vector2(-4, 61.5), Vector2(-8.6, 60)]:
				preso = await _andar_ate(p)
			await _tocar("interagir", 2)
			_ver("O diário dá as luvas", Game.vestido.Luvas and Game.loot.has("diario_coletor"), [preso, pl.global_position, main.near_it.get("id", "-"), pl.state, Game.vestido, rot._em_cena, pl.locked])
			for p in [Vector2(-4, 61.5), Vector2(8, 66), Vector2(12, 66), Vector2(24, 65)]:
				preso = await _andar_ate(p)
		if k == 4:
			preso = await _andar_ate(Vector2(34, 62))
			_ver("Ruínas vencidas; a saída norte ainda está presa", ids.has("ruinas") and not w.portas.vigia.get_meta("aberta"), ids)
			preso = await _andar_ate(Vector2(41, 62.8), 0.8)
			await _tocar("interagir", 2)
			_ver("O altar ensina a Explosão e abre a saída", Game.spells.explosao.aprendido and w.portas.vigia.get_meta("aberta"))
			preso = await _andar_ate(Vector2(28, 61))
	_ver("A fase inteira é percorrida a pé até o portão", preso == "", preso)
	_ver("As quatro lutas aconteceram, na ordem", ids == ["cratera", "encosta", "ruinas", "bruto"], ids)
	await _quadros(60)
	_ver("Chegar ao portão termina a fase", rot.terminou and Game.quest("acordar").feito)

func _andar_ate(p: Vector2, perto := 1.8) -> String:
	var t := 0
	while Vector2(pl.global_position.x, pl.global_position.z).distance_to(p) > perto:
		var d: Vector2 = p - Vector2(pl.global_position.x, pl.global_position.z)
		_mouse(Vector2(-wrapf(atan2(-d.x, -d.y) - cam.yaw, -PI, PI) / cam.sensibilidade * 0.3, 0))
		Input.action_press("mover_frente")
		await _quadros(1)
		if rot.lutando:
			Input.action_release("mover_frente")
			pl.invuln = 1.0
			await _quadros(20)
			for e in get_tree().get_nodes_in_group("inimigo"): e.vida.tirar(9999)
		elif not rot._em_cena:
			t += 1
		if t > 700:
			Input.action_release("mover_frente")
			return "preso em %s indo para %s" % [pl.global_position, p]
	Input.action_release("mover_frente")
	return ""

# Teste automático da Missão 01: joga com os mesmos comandos do jogador (teclas, botões e movimento do mouse)
# e confere os critérios de conclusão. Rodar: testar_godot.bat  (ou godot --headless --fixed-fps 60 --path godot -- --teste)
extends Node

var main: Node3D
var pl: CharacterBody3D
var cam: CameraOmbro
var ok := 0
var falhas := []

func _ready() -> void:
	main = get_parent(); pl = main.player; cam = pl.camera
	await _quadros(30)
	await _basico()
	await _movimento()
	await _camera()
	await _magia()
	await _inimigo()
	await _altar_e_explosao()
	await _estelas()
	await _luvas()
	await _salvar()
	await _morte()
	await _explorar()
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
	# evento de verdade, para passar por _unhandled_input também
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
	pl.global_position = main.world._gp(x, z, 0.3)
	pl.velocity = Vector3.ZERO
	cam.yaw = yaw; cam.pitch = -0.15
	cam.encaixar()
	await _quadros(20)

# gira a câmera pelo mouse até o centro da tela cair no ponto
func _apontar(alvo: Callable, quadros := 40) -> void:
	for i in quadros:
		var d: Vector3 = (alvo.call() - cam.cam.global_position).normalized()
		var dy := wrapf(atan2(-d.x, -d.z) - cam.yaw, -PI, PI)
		var dp := asin(d.y) - cam.pitch
		var s := cam.sensibilidade * (cam.sensibilidade_mira if cam.mirando else 1.0)
		_mouse(Vector2(-dy, -dp) / s * 0.6)
		await _quadros(1)

func _inimigos_longe() -> void:
	for e in get_tree().get_nodes_in_group("inimigo"):
		e.queue_free()
	await _quadros(2)

func _criar(tipo: String, x: float, z: float) -> Node3D:
	main.spawn_enemy(tipo, Vector2(x, z))
	var l := get_tree().get_nodes_in_group("inimigo")
	return l[-1]

func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---------------- testes ----------------
func _basico() -> void:
	_ver("1. O jogo inicia com Lio no chão", pl.is_on_floor(), pl.global_position)
	var vis := {}
	for n in ["Corpo", "SemCasaco", "Casaco", "Chapeu", "Botas", "Luvas", "Cajado", "Orb"]:
		var no: Node3D = pl.model.find_child(n, true, false)
		vis[n] = no.visible if no else null
	_ver("Lio começa sem chapéu, manto, botas e cajado", vis == {"Corpo": true, "SemCasaco": true, "Casaco": false, "Chapeu": false, "Botas": false, "Luvas": false, "Cajado": false, "Orb": false}, vis)
	_ver("9. HUD com vida, mana e 6 espaços de magia", main.hud.bars.is_visible_in_tree() and main.hud.slots.size() == 6)
	_ver("Só o Projétil Arcano começa aprendido", Game.ORDEM_MAGIAS.filter(func(i): return Game.spells[i].aprendido) == ["arcano"])

func _movimento() -> void:
	await _inimigos_longe()
	await _por(0, 98)
	var res := {}
	for modo in ["correr", "andar"]:
		await _por(0, 102)
		if modo == "andar": Input.action_press("andar")
		var a := pl.global_position
		Input.action_press("mover_frente")
		await _quadros(60)
		res[modo] = [_plano(a, pl.global_position), pl.cur_anim, a.z - pl.global_position.z]
		Input.action_release("mover_frente"); Input.action_release("andar")
	_ver("2. WASD move o mago para onde a câmera olha", res.correr[2] > 4.0, res)
	_ver("5. Correr é mais rápido que andar, com animações próprias", res.correr[0] > res.andar[0] * 1.8 and res.correr[1] == "run" and res.andar[1] == "walk", res)
	await _por(0, 98)
	var y0 := pl.global_position.y; var topo := y0; var anims := {}
	await _tocar("pular", 1)
	for i in 70:
		await _quadros(1)
		topo = maxf(topo, pl.global_position.y); anims[pl.cur_anim] = true
	_ver("Pulo sobe e volta ao chão", topo - y0 > 1.0 and pl.is_on_floor() and anims.has("jump"), "altura %.2f" % (topo - y0))
	await _por(0, 102)
	var p := pl.global_position; var vida := Game.hp
	Input.action_press("mover_dir")
	await _tocar("esquiva", 1)
	await _quadros(3)
	var estado: String = pl.state
	pl.hurt(5.0, pl.global_position + Vector3(1, 0, 0))
	await _quadros(28)
	Input.action_release("mover_dir")
	_ver("6. Esquiva no Shift desloca e fica invencível", estado == "dodge" and Game.hp == vida and _plano(p, pl.global_position) > 2.0, "%s, %.1f m" % [estado, _plano(p, pl.global_position)])

func _camera() -> void:
	await _por(0, 98)
	var y := cam.yaw
	_mouse(Vector2(200, 0)); await _quadros(20)
	_ver("3. O mouse gira a câmera", absf(cam.yaw - y) > 0.3, cam.yaw - y)
	_mouse(Vector2(0, 9000)); await _quadros(5)
	var baixo := cam.pitch
	_mouse(Vector2(0, -9000)); await _quadros(5)
	_ver("Ângulo vertical limitado", is_equal_approx(baixo, cam.pitch_min) and is_equal_approx(cam.pitch, cam.pitch_max), [baixo, cam.pitch])
	await _por(0, 98, 1.0)
	var fov := cam.cam.fov
	Input.action_press("mirar"); await _quadros(50)
	var dif := absf(wrapf(pl.holder.rotation.y - cam.yaw, -PI, PI))
	_ver("4. Botão direito mira: aproxima e o corpo encara a mira", cam.cam.fov < fov - 8.0 and cam.braco.spring_length < 2.5 and dif < 0.1 and pl.cur_anim == "mira", "fov %.0f, braço %.1f, desvio %.2f" % [cam.cam.fov, cam.braco.spring_length, dif])
	Input.action_release("mirar"); await _quadros(40)
	# de costas para a muralha norte das ruínas (parede em z = 50): a câmera não pode passar por ela
	var pior := false
	for yaw in [PI, PI * 0.8, PI * 1.2, PI * 0.6]:
		await _por(36.5, 51.6, yaw)
		await _quadros(40)
		var q := PhysicsRayQueryParameters3D.create(pl.global_position + Vector3(0, cam.altura, 0), cam.cam.global_position, 1)
		if not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			pior = true
	_ver("A câmera não atravessa paredes", not pior)

func _magia() -> void:
	await _por(0, 98)
	Game.mana.definir(Game.mp_max)
	var m: MagiaData = Game.spells.arcano
	var n := [0]
	pl.conjurador.lancou.connect(func(_m): n[0] += 1)
	await _tocar("atirar", 2)
	await _quadros(20)
	_ver("7. Botão esquerdo lança o Projétil Arcano e gasta mana", n[0] == 1 and Game.mp <= Game.mp_max - m.custo + 0.01, "mana %.1f" % Game.mp)
	var baixa := Game.mp
	await _quadros(120)
	_ver("A mana regenera sozinha", Game.mp > baixa, "%.1f -> %.1f" % [baixa, Game.mp])
	Game.mana.definir(0.5); n[0] = 0
	await _tocar("atirar", 2); await _quadros(20)
	_ver("Sem mana, não lança", n[0] == 0)
	await _quadros(30)
	Game.mana.definir(Game.mp_max); n[0] = 0
	await _tocar("explosao", 2); await _quadros(20)
	_ver("Explosão bloqueada antes do altar", n[0] == 0 and Game.mp == Game.mp_max)
	var forte: MagiaData = m.duplicate(); forte.nivel = 5
	_ver("A magia começa visivelmente fraca e cresce com o nível", m.potencia_atual() < 0.2 and forte.potencia_atual() == 1.0 and forte.dano_atual() > m.dano_atual() * 2.0, "força %.2f -> %.2f, dano %.1f -> %.1f" % [m.potencia_atual(), forte.potencia_atual(), m.dano_atual(), forte.dano_atual()])
	# gosma atrás da muralha: a parede tem de segurar o projétil
	var e := _criar("gosma", 36.5, 46.5)
	await _por(36.5, 55.0, 0.0)
	e.set_physics_process(false)
	Input.action_press("mirar")
	await _apontar(func(): return e.global_position + Vector3(0, 0.6, 0))
	for i in 3:
		await _tocar("atirar", 2); await _quadros(28)
	_ver("O projétil não atravessa a muralha", is_instance_valid(e) and e.vida.atual == e.vida.maximo)
	Input.action_release("mirar")
	await _inimigos_longe()
	# sem mira na tela: o tiro busca a gosma um pouco fora do centro, mas não a que está bem de lado
	for caso in [[7.0, true], [35.0, false]]:
		e = _criar("gosma", 36, 62)
		e.set_physics_process(false)
		await _por(29, 62, -PI / 2)
		await _apontar(func(): return e.global_position + Vector3(0, 0.6, 0))
		cam.yaw += deg_to_rad(caso[0])
		await _quadros(30)
		Game.mana.definir(Game.mp_max)
		await _tocar("atirar", 2); await _quadros(45)
		_ver("Tiro a %d graus da gosma %s" % [caso[0], "acerta com a ajuda" if caso[1] else "não é puxado"], (e.vida.atual < e.vida.maximo) == caso[1])
		await _inimigos_longe()

func _inimigo() -> void:
	# longe: parada. Perto: percebe, persegue e bate.
	var e := _criar("gosma", 36, 62)
	await _por(18, 66)
	await _quadros(60)
	var p: Vector3 = e.global_position
	await _quadros(90)
	_ver("10. Gosma parada enquanto não percebe Lio", e.state == "idle" and _plano(p, e.global_position) < 0.3, "%s, %.1f m de Lio" % [e.state, e.dist])
	await _por(28, 62, -PI / 2)
	var d0 := _plano(e.global_position, pl.global_position)
	await _quadros(70)
	_ver("Gosma percebe e persegue", e.state != "idle" and _plano(e.global_position, pl.global_position) < d0 - 1.0, "%.1f -> %.1f m" % [d0, _plano(e.global_position, pl.global_position)])
	Game.vida.definir(Game.hp_max)
	var viu_hit := false
	for i in 300:
		await _quadros(1)
		viu_hit = viu_hit or pl.state == "hit"
		if Game.hp < Game.hp_max: break
	_ver("12. Lio recebe dano do golpe", Game.hp < Game.hp_max and viu_hit, "vida %.0f/%.0f" % [Game.hp, Game.hp_max])
	await _inimigos_longe()
	# mira e mata
	Game.vida.definir(Game.hp_max); Game.mana.definir(Game.mp_max)
	e = _criar("gosma", 38, 62)
	await _por(26.5, 62, -PI / 2)
	var orbes := Game.orbs; var abates: int = Game.bestiary.get("gosma", 0)
	Input.action_press("mirar")
	await _quadros(15)
	var reagiu := [false, false]; var tiros := 0
	while is_instance_valid(e) and e.state != "dead" and tiros < 14:
		await _apontar(func(): return e.global_position + Vector3(0, 0.6, 0) if is_instance_valid(e) else Vector3.ZERO, 8)
		var v: float = e.vida.atual
		await _tocar("atirar", 2); tiros += 1
		for i in 45:
			await _quadros(1)
			if not is_instance_valid(e) or e.state == "dead": break
			if e.vida.atual < v: reagiu[0] = true
			if e.state == "hurt": reagiu[1] = true
	Input.action_release("mirar")
	_ver("11. O projétil mirado fere e o inimigo reage", reagiu[0] and reagiu[1], reagiu)
	_ver("13. Gosma derrotada com a magia", not is_instance_valid(e) or e.state == "dead", "%d tiros" % tiros)
	await _quadros(150)
	_ver("Recompensas: orbes, espólio e bestiário", Game.orbs > orbes and Game.loot.has("seiva") and Game.bestiary.get("gosma", 0) == abates + 1, "%d orbes" % Game.orbs)
	await _inimigos_longe()

func _altar_e_explosao() -> void:
	var g := _criar("gosma", 32, 57)
	g.set_physics_process(false)
	await _por(41.2, 62.8, -PI / 2)
	await _tocar("interagir", 2)
	_ver("Altar selado com gosma no pátio", not Game.spells.explosao.aprendido and main.near_it.get("id", "") == "altar")
	await _inimigos_longe()
	await _tocar("interagir", 2)
	_ver("Altar ensina a Explosão Arcana", Game.spells.explosao.aprendido and Game.quest("vigia").feito)
	await _por(36, 62)
	var perto := [_criar("gosma", 37.8, 62), _criar("gosma", 34.2, 62.3)]
	var longe := _criar("gosma", 36, 68.5)
	for x in perto + [longe]:
		x.set_physics_process(false)
	await _quadros(5)
	Game.mana.definir(Game.mp_max)
	await _tocar("explosao", 2)
	await _quadros(30)
	var d := [perto[0].vida.atual, perto[1].vida.atual, longe.vida.atual]
	_ver("8. Explosão Arcana fere todos no raio, e só eles", d[0] < 20.0 and d[1] < 20.0 and d[2] == 20.0, d)
	_ver("Explosão gasta mais mana que o projétil", Game.mp_max - Game.mp > Game.spells.arcano.custo * 2, "%.1f" % (Game.mp_max - Game.mp))
	var antes := Game.mp
	await _tocar("explosao", 2); await _quadros(25)
	_ver("Recarga impede explosões seguidas", Game.mp >= antes)
	await _quadros(170)
	Game.mana.definir(Game.mp_max); pl.invuln = 0.0
	await _tocar("explosao", 2)
	var gastou := Game.mp < Game.mp_max - 5.0
	pl.hurt(1.0, pl.global_position + Vector3(1, 0, 0))
	_ver("Golpe que interrompe a magia devolve a mana", gastou and pl.state == "hit" and Game.mp > Game.mp_max - 1.0, "%.1f" % Game.mp)
	await _quadros(40)
	await _inimigos_longe()

func _estelas() -> void:
	await _por(-3, -43.5)
	await _tocar("interagir", 2)
	_ver("Inscrição das estelas ensina a Faísca", Game.spells.faisca.aprendido)
	await _tocar("feitico_3", 2)
	Input.action_press("mirar")
	for i in 3:
		var alvo: Vector3 = main.world.estelas[i].global_position + Vector3(0, 1.3, 0)
		var c := Vector2(-4, -40).lerp(Vector2(alvo.x, alvo.z), 0.2)
		await _por(c.x, c.y)
		Game.mana.definir(Game.mp_max)
		await _apontar(func(): return alvo)
		await _tocar("atirar", 2); await _quadros(50)
	Input.action_release("mirar")
	_ver("Enigma das estelas resolvido com a Faísca", Game.quest("estelas").feito, main.world.estela_prog)
	await _tocar("feitico_1", 2)

func _luvas() -> void:
	var antes: float = Game.custo(Game.spells.explosao)
	for i in 5:
		var m: Node3D = main.world.cog_nodes[i]
		pl.global_position = m.global_position + Vector3(0, 0.4, 0)
		await _quadros(12)
		await _tocar("interagir", 2)
		await _quadros(5)
	var no: Node3D = pl.model.find_child("Luvas", true, false)
	_ver("Cinco cogumelos-luz dão as luvas, que aparecem e baixam o custo", Game.quest("cogumelos").feito and no and no.visible and Game.custo(Game.spells.explosao) < antes, Game.loot.get("cogumelo_luz"))

func _salvar() -> void:
	await _por(0, 80, 1.2)
	Game.orbs = 7; Game.spells.arcano.nivel = 2
	var resumo := func(): return str([Game.orbs, Game.spells.arcano.nivel, Game.spells.explosao.aprendido, Game.loot, Game.bestiary, Game.vestido, Game.colhidos, Game.quests, Game.equipment])
	var antes: String = resumo.call(); var p := pl.global_position
	Game.save_game(false)
	# estraga tudo e carrega
	Game.orbs = 0; Game.spells.arcano.nivel = 1; Game.spells.explosao.aprendido = false; Game.loot.clear(); Game.bestiary.clear(); Game.colhidos = []
	Game.vestido.Luvas = false; Game.equipment.luvas = {"nome": "—", "desc": ""}
	for q in Game.quests: q.feito = false
	var leu: bool = Game.tem_save() and Game.carregar()
	var depois: String = resumo.call()
	_ver("Salvar e carregar devolve tudo igual", leu and antes == depois and Game.pos_salva.distance_to(p) < 0.5 and is_equal_approx(Game.yaw_salvo, 1.2), "" if antes == depois else antes + " / " + depois)
	for it in main.world.interactables: it.ativo = true
	main.world.restaurar()
	_ver("O mundo volta como estava (altar usado, 5 cogumelos colhidos)", main.world.interactables.filter(func(i): return not i.ativo).size() == 6)
	var f := FileAccess.open(Game.arquivo, FileAccess.WRITE); f.store_string("{quebrado"); f.close()
	_ver("Save estragado é ignorado sem travar", not Game.tem_save() and not Game.carregar())
	DirAccess.remove_absolute(Game.arquivo)
	Game.spells.arcano.nivel = 1

func _morte() -> void:
	await _por(0, 80)
	await _quadros(40)
	pl.hurt(999.0, pl.global_position + Vector3(1, 0, 0))
	await _quadros(5)
	var morto: bool = pl.state == "dead" and pl.cur_anim == "die"
	await _quadros(200)
	_ver("Morte com animação e volta com vida cheia", morto and pl.state == "move" and Game.hp == Game.hp_max and _plano(pl.global_position, main.world.spawn) < 1.0, pl.state)

# anda por todas as trilhas só com W e o mouse, sem teleporte no meio
func _explorar() -> void:
	await _inimigos_longe()
	for k in main.world.paths.size():
		var pts: Array = main.world.paths[k].pts
		await _por(pts[0].x, pts[0].y)
		var preso := ""
		Input.action_press("mover_frente")
		for p in pts.slice(1):
			var t := 0
			while Vector2(pl.global_position.x, pl.global_position.z).distance_to(p) > 2.0 and t < 600:
				var d: Vector2 = p - Vector2(pl.global_position.x, pl.global_position.z)
				_mouse(Vector2(-wrapf(atan2(-d.x, -d.y) - cam.yaw, -PI, PI) / cam.sensibilidade * 0.3, 0))
				await _quadros(1)
				t += 1
			if t >= 600:
				preso = "preso perto de %s indo para %s" % [pl.global_position, p]
				break
		Input.action_release("mover_frente")
		_ver("14. Trilha %d percorrida a pé do início ao fim" % (k + 1), preso == "", preso)
	_ver("Chegar ao portão cumpre a missão principal", Game.quest("acordar").feito, Game.area)

# Conduz uma fase: começa cada encontro, solta as ondas, fecha e abre as portas, toca as cenas e guarda o ponto de retorno.
# A fase entrega a lista em fase.encontros; nada aqui é específico da Fase 1, fora a abertura e o final.
class_name Roteiro
extends Node

signal encontro_comecou(id: String)
signal encontro_venceu(id: String)
signal fase_terminou

var fase: Node3D
var main: Node3D
var passo := 0              # encontros já vencidos
var lutando := false
var onda := 0
var vivos: Array = []
var terminou := false
var _vez := 0               # muda a cada reinício: cancela esperas antigas
var _reforco := []
var _chefe: InimigoBase
var _em_cena := false

func preparar(f: Node3D, m: Node3D) -> void:
	fase = f; main = m; fase.roteiro = self

# Continua do ponto salvo: abre o que já foi vencido.
func comecar_em(p: int) -> void:
	passo = clampi(p, 0, fase.encontros.size())
	for i in passo:
		for s in fase.encontros[i].saidas: fase.abrir(s, true)
	_marcar_retorno()

func _marcar_retorno() -> void:
	var v: Vector2 = fase.encontros[passo].volta if passo < fase.encontros.size() else Vector2(14, -14)
	if passo == 3 and not Game.spells.explosao.aprendido:
		v = fase.RUINAS               # ainda falta tocar o altar
	fase.spawn = fase._gp(v.x, v.y, 0.3)
	fase.objetivo = fase.encontros[passo].c if passo < fase.encontros.size() else fase.PORTAO

func _physics_process(_dt: float) -> void:
	var pl: Node3D = Game.player
	if pl == null or Game.shot_mode or pl.state == "dead" or _em_cena:
		return
	var p := Vector2(pl.global_position.x, pl.global_position.z)
	if lutando:
		_conferir_onda()
	elif passo < fase.encontros.size():
		var e: Dictionary = fase.encontros[passo]
		if p.distance_to(e.c) < e.gatilho:
			_comecar(e)
	elif not terminou and p.distance_to(fase.PORTAO) < 6.5:
		_final()

func _comecar(e: Dictionary) -> void:
	lutando = true; onda = -1; vivos = []; _chefe = null
	fase.arena = {"c": e.c, "r": e.r}
	fase.fechar(e.entrada)
	encontro_comecou.emit(e.id)
	var minha := _vez
	if e.has("chefe"):           # o chefe aparece já na cena
		_soltar_onda(e)
	if e.has("cena") and not Game.vistos.has(e.id):
		Game.vistos.append(e.id)
		await cena(e.cena, e.c)
		if minha != _vez: return
	if onda < 0:
		_soltar_onda(e)

func _soltar_onda(e: Dictionary) -> void:
	onda += 1
	var o: Dictionary = e.ondas[onda]
	if o.has("dica"): main.hud.dica(o.dica)
	_reforco = o.get("reforco", [])
	_criar(o.mobs, e.c)

func _criar(mobs: Array, c: Vector2) -> void:
	for m in mobs:
		var i: InimigoBase = main.spawn_enemy(m[0], c + m[1])
		i.desperto = true
		vivos.append(i)
		fase.estouro(i.global_position + Vector3(0, 0.6, 0), Color(0.7, 0.4, 0.95), 16, 4.0)
		if i.dados.pesado:
			_chefe = i
			Som.em(main, "rugido", i.global_position, 2.0)
			main.hud.chefe(i)

func _conferir_onda() -> void:
	vivos = vivos.filter(func(v): return is_instance_valid(v) and v.state != "dead")
	var e: Dictionary = fase.encontros[passo]
	if is_instance_valid(_chefe) and _reforco and _chefe.vida.fracao() < 0.5:
		var r := _reforco; _reforco = []
		_criar(r, e.c)
	if vivos.size() > 0 or onda < 0:
		return
	if onda + 1 < e.ondas.size():
		_soltar_onda(e)
	else:
		_venceu(e)

func _venceu(e: Dictionary) -> void:
	lutando = false
	fase.arena = {}
	passo += 1
	main.camera_lenta(0.5)
	for s in e.saidas: fase.abrir(s)
	fase.abrir(e.entrada)
	Game.heal(20)
	if e.id == "bruto":
		Game.add_item("fragmento")
	main.hud.say(e.fim)
	_marcar_retorno()
	encontro_venceu.emit(e.id)
	if not Game.teste: Game.save_game(false)

# Lio caiu: a luta recomeça do zero, sem repetir a cena.
func ao_renascer() -> void:
	_vez += 1
	for i in get_tree().get_nodes_in_group("inimigo"): i.queue_free()
	for s in get_tree().get_nodes_in_group("devolvivel"): s.queue_free()
	if lutando:
		fase.abrir(fase.encontros[passo].entrada, true)
	lutando = false; vivos = []; _em_cena = false
	fase.arena = {}
	_marcar_retorno()

# ---------------- cenas ----------------
# planos: [de, até, para onde olha (relativos ao centro), segundos, texto]. Espaço ou E pula.
func cena(planos: Array, c: Vector2) -> void:
	_em_cena = true
	Game.cena = true
	var pl: Node3D = Game.player
	if pl.state == "golpe": pl.combate.parar()
	pl.state = "cena"; pl.locked = true
	if pl.cur_anim != "die": pl._play("idle", 0.2)
	main.hud.cinema(true)
	var cam := Camera3D.new(); cam.fov = 55; main.add_child(cam); cam.make_current()
	var base: Vector3 = fase._gp(c.x, c.y)
	for p in planos:
		main.hud.say(p[4])
		var t := 0.0
		var dura: float = p[3] if not Game.teste else 0.1
		await get_tree().process_frame
		while t < dura:
			var k := smoothstep(0.0, 1.0, t / dura)
			var pos: Vector3 = base + (p[0] as Vector3).lerp(p[1], k)
			pos.y = maxf(pos.y, fase.hget(pos.x, pos.z) + 0.7)
			cam.global_position = pos
			cam.look_at(base + p[2])
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 0.4 and (Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("interagir")):
				break
	cam.queue_free()
	pl.camera.cam.make_current()
	pl.camera.encaixar()
	main.hud.cinema(false)
	pl.locked = false; pl._livre()
	Game.cena = false
	_em_cena = false

func abertura() -> void:
	var pl: Node3D = Game.player
	pl.state = "cena"
	pl.cur_anim = "die"
	pl.anim.play("die"); pl.anim.seek(pl.anim.current_animation_length, true); pl.anim.pause()
	var l: Vector3 = pl.global_position - fase._gp(fase.CRATER.x, fase.CRATER.y)
	await cena([
		[Vector3(10, 15, 18), Vector3(4, 8, 10), Vector3(0, 0.5, -4), 6.0, "Na noite da Lua Partida, Morvath quebrou o cajado de Lio. Os pedaços voaram pelo bosque, e o aprendiz caiu com eles."],
		[l + Vector3(2.6, 1.3, 2.2), l + Vector3(1.9, 1.0, 1.6), l + Vector3(0, 0.4, 0), 4.5, "«Ei. Ei! Acorda!» Uma luzinha azul zumbe perto do rosto dele. «Alguma coisa está vindo, e ela não parece amigável.»"],
	], fase.CRATER)
	pl.cur_anim = ""
	pl.anim.play("die", 0.1, -1.6, true)
	pl.cur_anim = "idle"
	main.hud.dica("Botão esquerdo: golpe leve.   Botão direito: golpe pesado.")

func _final() -> void:
	terminou = true
	Game.complete("acordar")
	await cena([[Vector3(9, 4, 15), Vector3(3, 6, 11), Vector3(0, 2.0, -3), 7.0, "Brumafolha. As janelas estão fechadas e ninguém vem ao portão. De dentro das casas só se ouve tosse. Uma mulher de avental espera no meio da rua: «Você é o aprendiz que Morvath carregava.»"]], fase.PORTAO)
	main.hud.fim_de_fase("Fim da Fase 1", "Garganta da Cratera")
	fase_terminou.emit()
	if not Game.teste: Game.save_game(false)

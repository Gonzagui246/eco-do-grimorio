## Encena o combate para fotografar: FOTO=<nomes> godot --path lio -- --luta --fotos=<pasta>
## Cada cena põe o Lio e um monstro no quintal, aperta os botões e grava quadros nos instantes pedidos.
extends Node

var mundo: Mundo
var lio: PlayerController
var campo: CampoProva
var combate: CombatComponent
var _pasta := ""
var _n := 0

## nome: [distância do monstro, arma, runa, botões ("L", "P", "F" leve, "G" pesado, "1", "2") ou "sombra:qual" ou "morte", instantes em segundos, giro da câmera em graus, nível]
const CENAS := {
	"golpe_3": [1.7, "cajado", "chama", "LLL", [0.28, 0.72, 1.34], 25, 1],
	"giro": [1.7, "cajado", "voz", "LLP", [1.12, 1.30], 25, 1],
	"queda": [1.7, "cajado", "chama", "LPP", [0.88, 1.75, 2.02], 60, 1],
	"finca": [1.9, "cajado", "peso", "PP", [1.52, 1.66], 35, 1],
	"moinho": [1.9, "cajado", "travessia", "PLP", [1.20, 1.75, 2.1], 50, 1],
	"sem_magia": [1.7, "cajado", "", "LLL", [0.30, 1.34], 40, 1],
	"socos": [1.5, "maos", "", "LLL", [0.14, 0.38, 0.86], 40, 1],
	"socos2": [1.5, "maos", "", "LPP", [0.52, 1.02], 50, 1],
	"chutes": [1.6, "maos", "", "PLL", [0.38, 0.82, 1.22], 45, 1],
	"troca1": [1.7, "maos", "chama", "LL1L", [0.16, 0.62, 0.80, 1.1], 40, 1],
	"troca2": [1.7, "cajado", "chama", "LL2L", [0.30, 0.96, 1.25], 40, 1],
	"seta": [6.0, "cajado", "chama", "sombra:seta", [0.80, 1.02], 14, 1],
	"espinhos": [5.0, "cajado", "chama", "sombra:espinhos", [1.45, 1.75], 20, 1],
	"passo": [4.5, "cajado", "chama", "sombra:passo", [0.25, 0.52], 14, 1],
	"guarda": [3.2, "cajado", "chama", "", [0.9], 16, 1],
	"guarda_maos": [3.0, "maos", "", "", [0.9], 16, 1],
	"mago1": [4.5, "cajado", "chama", "mago", [0.55, 1.05, 1.7, 2.8], 28, 1],
	"mago2": [4.5, "cajado", "chama", "mago", [1.05, 2.8], 28, 2],
	"mago3": [4.5, "cajado", "chama", "mago", [0.55, 1.05, 1.7, 3.2], 28, 3],
	"juizo1": [6.0, "cajado", "chama", "juizo", [0.75, 1.02, 1.3], 24, 1],
	"juizo2": [6.0, "cajado", "chama", "juizo", [1.10, 1.5], 24, 2],
	"juizo3": [6.0, "cajado", "chama", "juizo", [0.75, 1.02, 1.3, 1.8], 24, 3],
	"combo2": [1.7, "cajado", "chama", "LLP", [1.30, 1.46, 1.62], 40, 2],
	"combo3": [1.7, "cajado", "chama", "LPP", [1.95, 2.15, 2.4], 50, 3],
	"combo_maos2": [1.5, "maos", "chama", "LLP", [0.95, 1.10], 40, 2],
	"combo_maos3": [1.5, "maos", "chama", "LPP", [0.90, 1.05, 1.3], 50, 3],
	"corpo1": [3.0, "maos", "chama", "", [0.9], 150, 1],
	"corpo2": [3.0, "maos", "chama", "", [0.9], 150, 2],
	"corpo3": [3.0, "maos", "chama", "", [0.9], 150, 3],
	"madeira1": [3.0, "cajado", "chama", "", [0.9], 150, 1],
	"madeira3": [3.0, "cajado", "chama", "", [0.9], 205, 3],
	"morte": [2.0, "cajado", "chama", "morte", [1.6, 2.1], 20, 1],
}
## Cada feitiço vira três cenas: rajada1, rajada2, rajada3... com [distância, instantes, giro].
const FEITICOS := {
	"rajada": [3.0, [0.20, 0.34, 0.46, 0.62], 34], "explosao": [2.6, [0.42, 0.66, 0.80, 1.02], 24],
	"meia_lua": [6.0, [0.20, 0.42, 0.60], 30], "ruptura": [6.5, [0.70, 0.86, 1.02, 1.20], 26],
	"mao_pesada": [5.0, [0.36, 0.46, 0.62], 20], "peso": [5.0, [0.62, 0.90, 1.08], 20],
	"travessia": [4.0, [0.32, 0.46, 0.60], 44], "cheia": [5.5, [0.72, 0.92, 1.12], 40],
	"sino": [3.6, [0.34, 0.46, 0.60], 24], "voz": [4.5, [0.66, 0.80, 0.95], 34],
}


func _ready() -> void:
	mundo = get_parent()
	lio = mundo.lio
	campo = CampoProva.new()
	campo.capitulo = mundo.capitulo
	mundo.add_child.call_deferred(campo)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			_pasta = a.trim_prefix("--fotos=") + "/"
	_desenha(false)
	for i in 4:
		await get_tree().physics_frame
	combate = campo.combate
	var c := _monstro(OS.get_environment("TIPO") if OS.has_environment("TIPO") else "caminhante")
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.capitulo.tela._licao.hide()
	mundo.capitulo.tela._objetivo.hide()
	if OS.has_environment("FILME"):
		await _filme(c, OS.get_environment("FILME").split(","))
		get_tree().quit()
		return
	for nome in OS.get_environment("FOTO").split(","):
		if nome == "pausa":
			if not mundo.menu.is_inside_tree():
				mundo.add_child(mundo.menu)
			mundo._pausa()
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_pasta + "pausa.png")
			mundo.menu.hide()
			mundo.menu.escolheu.emit("voltar")
			continue
		if nome.begins_with("caderno"):
			await _caderno(nome)
			continue
		if nome.begins_with("desfile"):
			await _desfile(nome)
			continue
		if not is_instance_valid(c):          # a cena de antes o desfez
			c = _monstro("caminhante")
		await _cena(nome, c)
	get_tree().quit()


func _monstro(tipo: String) -> Caminhante:
	var c := Caminhante.new()
	c.tipo = tipo
	c.lio = lio
	c.limites = mundo.arredores.fora
	c.position = Vector3(0.4, 0.15, -12.0)
	mundo.add_child(c)
	campo.criaturas.append(c)
	return c


## Os monstros lado a lado, para comparar as silhuetas. desfile, desfile_quebra (cascas rachadas) e desfile_perto.
func _desfile(nome: String) -> void:
	lio.teleportar(Vector3(0.4, 0.05, -8.4), PI)
	var tem: Array[Caminhante] = []
	var tipos := ["vulto", "caminhante", "caminhante_casca", "caminhante_velho", "bruto"]
	for i in tipos.size():
		var c := _monstro(tipos[i])
		c.position = Vector3(-3.3 + 1.75 * i + (0.5 if i == 4 else 0.0), 0.1, -12.6)
		c._rumo = 0.0
		c._descanso = INF
		c._descanso_poder = INF
		c._anel = 4.4
		if "quebra" in nome:
			c._casca *= 0.25
		c.set_physics_process(false)
		c._anim.play("parado")
		c._anim.advance(0.4 * i)
		c._aparencia(0.5)
		tem.append(c)
	lio.camera.yaw = 0.0
	lio.hide()
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.position = Vector3(0.9, 1.5, -5.6) if not "perto" in nome else Vector3(1.6, 1.6, -9.4)
	cam.look_at(Vector3(0.6 if not "perto" in nome else 1.2, 1.25, -12.6))
	cam.fov = 48.0
	cam.make_current()
	var luz := OmniLight3D.new()
	luz.position = Vector3(1.5, 2.6, -9.6)
	luz.omni_range = 9.0
	luz.light_energy = 1.6
	luz.light_color = Color(1.0, 0.72, 0.45)
	mundo.add_child(luz)
	for i in 50:
		await get_tree().physics_frame
	_desenha(true)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_pasta, nome])
	print("foto ", nome)
	_desenha(false)
	for c in tem:
		c.queue_free()
	cam.queue_free()
	luz.queue_free()
	lio.show()
	(lio.camera.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()


## Entre uma foto e outra o cenário some e a imagem encolhe: as partículas e os rastros continuam vivos sem gastar vídeo.
func _desenha(sim: bool) -> void:
	if OS.has_environment("FILME"):
		return
	mundo.casa.visible = sim
	mundo.arredores.visible = sim
	mundo.atmosfera.astro.visible = sim
	mundo.atmosfera.ambiente.volumetric_fog_enabled = sim
	mundo.atmosfera.ambiente.ssao_enabled = sim
	mundo.atmosfera.ambiente.glow_enabled = sim
	get_viewport().scaling_3d_scale = 1.0 if sim else 0.12


func _cena(nome: String, c: Caminhante) -> void:
	var x: Array
	if CENAS.has(nome):
		x = CENAS[nome]
	else:
		var f := nome.left(-1)
		var ficha: Dictionary = Poderes.FEITICOS[f]
		x = [FEITICOS[f][0], "maos" if ficha.arma == "maos" else "cajado", "" if ficha.arma == "maos" else ficha.arma, "G" if f in [Poderes.MAOS.sopro] + Poderes.FICHAS.values().map(func(r: Dictionary) -> String: return r.sopro) else "F", FEITICOS[f][1], FEITICOS[f][2], int(nome.right(1))]
	Progresso.poder = x[2]
	for f: String in Poderes.FEITICOS:
		Progresso.niveis[f] = x[6]
	for a: String in Poderes.PRECO:
		Progresso.niveis[a] = x[6]
	Progresso.mudou.emit()
	c.vida = c.ficha.vida * 0.8
	c._larga()
	c._descanso_poder = INF
	c._seguidos = -99
	c._postura = 999.0
	c._queima = 0.0
	c._fogo.emitting = false
	c._troca(Caminhante.E.ESPREITA)
	c._descanso = INF
	Diretor._atacando[lio.get_instance_id()] = true
	combate.magia.recargas.clear()
	combate.vida = combate.VIDA * 0.7
	lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
	lio.cajado_costas.ja(x[1] == "maos")
	combate.rastro.acender()
	lio.teleportar(Vector3(0.4, 0.05, -8.6), PI + 0.1)
	c.global_position = lio.global_position + Vector3(-0.1, 0.05, -1).normalized() * x[0]
	c._rumo = 0.1
	c.velocity = Vector3.ZERO
	lio.camera.yaw += deg_to_rad(x[5])
	lio.camera.pitch = deg_to_rad(-9)
	lio.camera.encaixar()
	for i in 14:
		lio.camera.yaw = lio.rumo + PI + deg_to_rad(x[5])
		await get_tree().physics_frame
	c.global_position = lio.global_position + Vector3(-0.1, 0.05, -1).normalized() * x[0]
	var botoes: String = x[3]
	if botoes in ["mago", "juizo"]:
		combate.especial.carga = 100.0
		combate.especial.pedir()
	if botoes == "juizo":
		while combate.especial.fase != EspecialLuz.F.GIGANTE or not lio.estados.livre():
			await get_tree().physics_frame
		await get_tree().create_timer(1.4, false).timeout
		combate.magia.pedir()
	if botoes in ["mago", "juizo"]:
		botoes = ""
	if botoes == "morte":
		c.levar_golpe("golpe_3", lio.global_position, 9999, {})
	elif botoes.begins_with("sombra:"):
		c._poder = botoes.trim_prefix("sombra:")
		c._bateu = false
		c._troca(Caminhante.E.PODER)
		if c._poder == "passo":
			c._planeja_passo()
		else:
			c._anim.stop(true)
			c._toca(FichasMonstros.PODERES[c._poder].anim, 0.1, c._ritmo())
	elif botoes != "":
		_aperta(botoes)
	var t := 0.0
	for quando: float in x[4]:
		while t < quando:
			await get_tree().physics_frame
			t += get_physics_process_delta_time() * Engine.time_scale
		_desenha(true)
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s_%.2f.png" % [_pasta, nome, quando])
		_desenha(false)
		print("foto ", nome, " ", quando, "  %.1f s de relógio" % (Time.get_ticks_msec() / 1000.0))
	await get_tree().create_timer(1.0, false).timeout
	combate.especial.cancelar()


## Uma luta coreografada, para gravar com --write-movie. FILME=chama:LLP,maos:LL1L,peso:G2...  Cada lance é runa (ou "maos"):botões; F2 = feitiço leve no nível 2.
func _filme(c: Caminhante, lances: PackedStringArray) -> void:
	lio.teleportar(Vector3(-1.6, 0.05, -11.8), 0.1)
	c.global_position = lio.global_position + Vector3(0.3, 0.05, 3.0)
	c._troca(Caminhante.E.PERSEGUE)
	Diretor.forca = 0.3
	get_tree().create_timer(40.0, false).timeout.connect(func() -> void: get_tree().quit())
	if not OS.has_environment("DEIXA_BATER"):
		get_tree().physics_frame.connect(func() -> void:
			c._descanso = 9.0             # no filme ele só apanha
			c._descanso_poder = 9.0)
	for l in lances:
		var p := l.split(":")
		if p[0] != "maos":
			Progresso.poder = p[0]
		var nivel := int(p[1].right(1)) if p[1].left(1) in ["F", "G"] and p[1].length() == 2 else 1
		for f: String in Poderes.FEITICOS:
			Progresso.niveis[f] = nivel
		Progresso.mudou.emit()
		if (combate.arma == "maos") != (p[0] == "maos"):
			combate.pedir("arma_maos" if p[0] == "maos" else "arma_cajado")
		c.vida = c.ficha.vida * 0.75
		c._postura = 60.0
		c._seguidos = -99
		combate.magia.recargas.clear()
		combate.vida = maxf(combate.vida, 60.0)
		var gira := lio.camera.yaw
		for i in 44:
			var d := c.global_position - lio.global_position
			gira = lerp_angle(gira, atan2(d.x, d.z) + PI + (deg_to_rad(float(OS.get_environment("GIRO"))) if OS.has_environment("GIRO") else 0.45), 0.10)
			lio.camera.yaw = gira
			lio.camera.pitch = lerpf(lio.camera.pitch, deg_to_rad(-10), 0.1)
			if d.length() > (4.5 if p[1].left(1) in ["F", "G"] else 2.2):
				Input.action_press("mover_frente")
			else:
				Input.action_release("mover_frente")
			await get_tree().physics_frame
		Input.action_release("mover_frente")
		await _aperta(p[1].left(1) if p[1].left(1) in ["F", "G"] else p[1])
		for q in 300:
			if lio.estados.livre():
				break
			await get_tree().physics_frame
		if p[1].left(1) in ["F", "G"]:
			await get_tree().create_timer(0.7, false).timeout


## caderno_cajado, caderno_maos, caderno_pertences
func _caderno(nome: String) -> void:
	if OS.has_environment("XP"):
		Progresso.experiencia = int(OS.get_environment("XP"))
		Progresso.niveis = {"cajado": 2, "maos": 1}
	mundo._abrir_caderno()
	await get_tree().process_frame
	var qual := nome.trim_prefix("caderno_")
	mundo.caderno._abrir_aba("poder" if qual in ["cajado", "maos"] else qual)
	if qual in ["cajado", "maos"]:
		mundo.caderno._nos[qual].grab_focus()
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_pasta, nome])
	print("foto ", nome)
	mundo.caderno.fechar()
	await get_tree().process_frame


const BOTAO := {"L": "golpe", "P": "golpe_forte", "1": "arma_cajado", "2": "arma_maos"}


func _aperta(s: String) -> void:
	for i in s.length():
		if s[i] in ["F", "G"]:
			combate.magia.pedir(Poderes.da_arma(combate.arma)["feitico" if s[i] == "F" else "sopro"])
			await get_tree().create_timer(0.1, false).timeout
			continue
		var g := combate._golpe
		combate.pedir(BOTAO[s[i]])
		for q in 240:                       # quatro segundos e desiste: ele pode ter caído
			if combate._golpe != g and combate._golpe != "":
				break
			if combate._golpe == "" and combate._pedido == "":
				combate.pedir(BOTAO[s[i]])
			await get_tree().physics_frame

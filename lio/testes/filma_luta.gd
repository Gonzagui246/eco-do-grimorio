## Encena o combate para fotografar: FOTO=<nomes> godot --path lio -- --luta --fotos=<pasta>
## Cada cena põe o Lio e um monstro no quintal, aperta os botões e grava quadros nos instantes pedidos.
extends Node

var mundo: Mundo
var lio: PlayerController
var campo: CampoProva
var combate: CombatComponent
var _pasta := ""
var _n := 0

## nome: [distância do monstro, poder aceso, botões ou "poder" ou "sombra:qual", instantes em segundos, giro da câmera em graus]
const CENAS := {
	"golpe_3": [1.7, "chama", "LLL", [0.28, 0.72, 1.34], 25],
	"giro": [1.7, "voz", "LLP", [1.12, 1.30], 25],
	"queda": [1.7, "chama", "LPP", [0.88, 1.75, 2.02], 60],
	"finca": [1.9, "peso", "PP", [1.52, 1.66], 35],
	"moinho": [1.9, "travessia", "PLP", [1.20, 1.75, 2.1], 50],
	"palma": [1.8, "chama", "LF", [0.76, 0.84], 60],
	"sem_magia": [1.7, "", "LLL", [0.30, 1.34], 40],
	"chama": [6.0, "chama", "poder", [0.52, 0.80, 1.05, 1.6], 12],
	"peso": [5.0, "peso", "poder", [0.6, 0.86, 1.02], 14],
	"travessia": [4.0, "travessia", "poder", [0.32, 0.46, 0.60], 40],
	"voz": [4.5, "voz", "poder", [0.66, 0.80, 0.95], 22],
	"seta": [6.0, "chama", "sombra:seta", [0.80, 1.02], 14],
	"espinhos": [5.0, "chama", "sombra:espinhos", [1.45, 1.75], 20],
	"passo": [4.5, "chama", "sombra:passo", [0.25, 0.52], 14],
	"guarda": [3.2, "chama", "", [0.9], 16],
	"morte": [2.0, "chama", "morte", [1.6, 2.1], 20],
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
	campo._vez = 2
	campo._chega()
	var c := campo.criatura
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.capitulo.tela._licao.hide()
	mundo.capitulo.tela._objetivo.hide()
	if OS.has_environment("FILME"):
		await _filme(c, OS.get_environment("FILME").split(","))
		get_tree().quit()
		return
	for nome in OS.get_environment("FOTO").split(","):
		if nome.begins_with("caderno"):
			await _caderno(nome)
			continue
		await _cena(nome, c)
	get_tree().quit()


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
	var x: Array = CENAS[nome]
	Progresso.poder = x[1]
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
	combate.concentracao = 100.0
	combate.vida = combate.VIDA * 0.7
	lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
	lio.teleportar(Vector3(0.4, 0.05, -8.6), PI + 0.1)
	c.global_position = lio.global_position + Vector3(-0.1, 0.05, -1).normalized() * x[0]
	c._rumo = 0.1
	c.velocity = Vector3.ZERO
	lio.camera.yaw += deg_to_rad(x[4])
	lio.camera.pitch = deg_to_rad(-9)
	lio.camera.encaixar()
	for i in 14:
		lio.camera.yaw = lio.rumo + PI + deg_to_rad(x[4])
		await get_tree().physics_frame
	c.global_position = lio.global_position + Vector3(-0.1, 0.05, -1).normalized() * x[0]
	var botoes: String = x[2]
	if botoes == "poder":
		combate.magia.pedir("")
	elif botoes == "morte":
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
	for quando: float in x[3]:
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


## Uma luta coreografada, para gravar com --write-movie. FILME=chama:LLP,peso:poder,...  Cada lance é poder:botões.
func _filme(c: Caminhante, lances: PackedStringArray) -> void:
	lio.teleportar(Vector3(0.4, 0.05, -8.6), PI + 0.1)
	c.global_position = lio.global_position + Vector3(-0.3, 0.05, -3.0)
	c._troca(Caminhante.E.PERSEGUE)
	Diretor.forca = 0.3
	get_tree().physics_frame.connect(func() -> void:
		c._descanso = 9.0             # no filme ele só apanha
		c._descanso_poder = 9.0)
	for l in lances:
		var p := l.split(":")
		Progresso.poder = p[0]
		Progresso.mudou.emit()
		c.vida = c.ficha.vida * 0.75
		c._postura = 60.0
		c._seguidos = -99
		combate.concentracao = 100.0
		combate.vida = maxf(combate.vida, 60.0)
		var gira := lio.camera.yaw
		for i in 40:
			var d := c.global_position - lio.global_position
			gira = lerp_angle(gira, atan2(d.x, d.z) + PI + 0.45, 0.10)
			lio.camera.yaw = gira
			lio.camera.pitch = lerpf(lio.camera.pitch, deg_to_rad(-10), 0.1)
			if d.length() > 2.2 and p[1] != "poder":
				Input.action_press("mover_frente")
			else:
				Input.action_release("mover_frente")
			await get_tree().physics_frame
		Input.action_release("mover_frente")
		if p[1] == "poder":
			combate.magia.pedir("")
			await get_tree().create_timer(1.7, false).timeout
		else:
			await _aperta(p[1])
			while not lio.estados.livre():
				await get_tree().physics_frame


## caderno_golpes, caderno_poderes, caderno_pertences
func _caderno(nome: String) -> void:
	mundo._abrir_caderno()
	await get_tree().process_frame
	mundo.caderno._abrir_aba(nome.trim_prefix("caderno_"))
	if nome == "caderno_golpes":
		mundo.caderno._lista.get_child(2).grab_focus()
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_pasta, nome])
	print("foto ", nome)
	mundo.caderno.fechar()
	await get_tree().process_frame


func _aperta(s: String) -> void:
	for i in s.length():
		var g := combate._golpe
		combate.pedir({"L": "golpe", "P": "golpe_forte", "F": "feitico"}[s[i]])
		while combate._golpe == g or combate._golpe == "":
			if combate._golpe == "" and combate._pedido == "":
				combate.pedir({"L": "golpe", "P": "golpe_forte", "F": "feitico"}[s[i]])
			await get_tree().physics_frame

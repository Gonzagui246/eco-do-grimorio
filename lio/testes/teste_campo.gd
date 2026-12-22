## Confere o campo de prova. Sem janela, o Lio luta sozinho: godot --headless --fixed-fps 60 --path lio -- --campo --teste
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
	if OS.has_environment("FOTO"):
		await _fotos()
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
	# fogo até o fim
	var vida := c.vida
	var tiros := 0
	while is_instance_valid(c) and c.estado != Caminhante.E.MORTO and tiros < 12:
		combate.vida = combate.VIDA
		lio.camera.yaw = atan2(c.global_position.x - lio.global_position.x, c.global_position.z - lio.global_position.z) + PI
		lio.camera.encaixar()
		await get_tree().process_frame
		if lio.estados.livre():
			combate.magia.pedir()
			await _ate(func() -> bool: return lio.estados.atual == PlayerStateMachine.State.CAST, 0.5)
			tiros += 1
		await _ate(func() -> bool: return lio.estados.livre() and combate.magia._espera <= 0.0, 4.0)
		print("  fogo %d: vida da criatura %.0f" % [tiros, c.vida if is_instance_valid(c) else 0.0])
	_confere(tiros < 12, "o fogo mata (%d lançados, vida inicial %.0f)" % [tiros, vida])
	_confere(await _ate(func() -> bool: return not is_instance_valid(c), 9.0), "ela se desfaz")
	_confere(await _ate(func() -> bool: return is_instance_valid(campo.criatura), 15.0), "vem outra")
	# o Lio cai e volta
	combate.vida = 1.0
	combate.apanhar(10, lio.global_position + Vector3.FORWARD)
	_confere(viu[2] > 0 and lio.estados.atual == PlayerStateMachine.State.DEAD, "o Lio cai")
	_confere(await _ate(func() -> bool: return lio.estados.livre() and combate.vida == combate.VIDA, 6.0), "e recomeça inteiro")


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


func _fotos() -> void:
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	_cam.near = 0.03
	add_child(_cam)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
			combate.magia._espera = 0.0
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

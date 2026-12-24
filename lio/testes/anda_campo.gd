## Joga sozinho no Campo de prova e fotografa: parado, andar, correr, disparar, esquiva, rolamento, conjurações e golpes.
## godot --fixed-fps 60 --path lio -- --prova --anda [--lio-novo] --album=<pasta>      (SO=anda|magia|golpes escolhe)
extends Node

const MAGIAS := ["chama", "peso", "cheia", "voz", "meia_lua", "mao_pesada", "travessia", "sino", "rajada", "explosao"]

var campo: CampoProva
var lio: PlayerController
var combate: CombatComponent
var _cam := Camera3D.new()
var _lado := 75.0
var _longe := 1.0                       ## o Mago de Luz é muito maior
var _onde := CampoProva.COMECO
var _pasta := ""
var _folha: Array[Image] = []


func _ready() -> void:
	lio = campo.lio
	combate = campo.combate
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--album="):
			_pasta = a.trim_prefix("--album=") + "/"
	_cam.fov = 34.0
	add_child(_cam)
	await _espera(2.5)
	var so := OS.get_environment("SO")
	if so in ["", "anda"]:
		await _anda()
	if so in ["", "magia"]:
		await _magias()
	if so in ["", "golpes"]:
		await _golpes()
	if so == "mede":
		await _mede()
	if so in ["", "troca"]:
		await _troca()
	print("FIM")
	get_tree().quit()


func _process(_dt: float) -> void:
	for c in campo.criaturas:                # aqui ninguém atrapalha
		if is_instance_valid(c):
			c.visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.global_position.y = -40.0
	var o := lio.get_global_transform_interpolated().origin
	var a := lio.rumo + deg_to_rad(_lado)
	_cam.global_position = o + Vector3(sin(a) * 4.2, 1.35, cos(a) * 4.2) * _longe
	_cam.look_at(o + Vector3.UP * 0.95 * _longe)


## O primeiro lado de onde nada tapa o Lio.
func _acha_lado(quais: Array) -> void:
	var mundo := lio.get_world_3d().direct_space_state
	var o := lio.global_position + Vector3.UP
	for l: float in quais:
		var a := lio.rumo + deg_to_rad(l)
		_lado = l
		var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(sin(a), 0.1, cos(a)) * 4.4 * _longe)
		q.exclude = [lio.get_rid()]
		if mundo.intersect_ray(q).is_empty():
			return
	print("câmera tapada de todos os lados")


func _espera(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _foto() -> void:
	_process(0.0)
	_cam.make_current()
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	var l := im.get_height() * 4 / 5
	im = im.get_region(Rect2i((im.get_width() - l) / 2, 0, l, im.get_height()))
	im.resize(480, 600, Image.INTERPOLATE_LANCZOS)
	_folha.append(im)


func _grava(nome: String, colunas: int) -> void:
	var f := Image.create(480 * colunas, 600 * ceili(_folha.size() / float(colunas)), false, Image.FORMAT_RGB8)
	for i in _folha.size():
		f.blit_rect(_folha[i], Rect2i(0, 0, 480, 600), Vector2i(480 * (i % colunas), 600 * (i / colunas)))
	f.save_jpg(_pasta + nome + ".jpg", 0.85)
	_folha.clear()
	print("folha ", nome)


func _volta(rumo := PI) -> void:
	for t: String in ["mover_frente", "mover_esq", "disparar", "andar"]:
		Input.action_release(t)
	lio.teleportar(_onde, rumo)
	lio.camera.yaw = rumo + PI
	lio.camera.encaixar()
	combate.vida = combate.VIDA
	combate.magia.recargas.clear()
	await _espera(0.5)


func _anda() -> void:
	for l in [0.0, 75.0, 180.0, -75.0]:
		_lado = l
		await _foto()
	_grava("1_parado", 4)
	for passo: Array in [["2_andar", ["mover_frente", "andar"], 0.13], ["3_correr", ["mover_frente"], 0.10], ["4_disparar", ["mover_frente", "disparar"], 0.08]]:
		_lado = 60.0
		await _volta()
		var de := lio.global_position
		for t: String in passo[1]:
			if t == "andar":                 # liga e desliga por toque
				_toca_acao(t)
			else:
				Input.action_press(t)
		await _espera(0.5)
		for i in 8:
			await _foto()
			await _espera(passo[2])
		print("%s: andou %.2f m, estado %s, pé mais baixo a %.3f m do chão" % [passo[0], lio.global_position.distance_to(de), PlayerStateMachine.State.keys()[lio.estados.atual], _pe()])
		_grava(passo[0], 4)
		if "andar" in passo[1]:
			_toca_acao("andar")
	for passo: Array in [["5_esquiva", ["mover_esq"]], ["6_rolamento", ["mover_frente"]]]:
		await _volta()
		var de := lio.global_position
		for t: String in passo[1]:
			Input.action_press(t)
		await get_tree().physics_frame
		combate.pedir("esquivar")
		for i in 8:
			await _espera(0.09)
			await _foto()
		print("%s: andou %.2f m" % [passo[0], lio.global_position.distance_to(de)])
		_grava(passo[0], 4)
	await _volta()


func _pe() -> float:
	var e: Skeleton3D = lio.visual.find_child("Skeleton3D", true, false)
	var y := INF
	for o: String in ["LeftToes", "RightToes"]:
		y = minf(y, (e.global_transform * e.get_bone_global_pose(e.find_bone(o))).origin.y)
	return y - lio.global_position.y


func _magias() -> void:
	_onde = CampoProva.COMECO + Vector3(0, 0, -7)
	for f: String in MAGIAS:
		var ficha: Dictionary = Poderes.FEITICOS[f]
		await _volta()
		lio.cajado_costas.ja(ficha.arma == "maos")
		if ficha.arma != "maos":
			Progresso.poder = ficha.arma
		Progresso.mudou.emit()
		await _espera(0.3)
		combate.magia.pedir(ficha.peso)
		var n := 0
		while lio.estados.atual != PlayerStateMachine.State.CAST and n < 60:
			await get_tree().physics_frame
			n += 1
		await get_tree().physics_frame
		_acha_lado([55.0, -55.0, 90.0, -90.0, 25.0])
		var t := 0.0
		for alvo: float in [ficha.solta * 0.5, ficha.solta * 0.9, ficha.solta + 0.06, ficha.solta + 0.3]:
			await _espera(maxf(0.0, alvo - t))
			t = alvo
			await _foto()
		print("magia %s: %s" % [f, "saiu" if n < 60 else "NÃO SAIU"])
		await _espera(1.6)
	_grava("7_conjuracoes", 4)
	await _volta()
	lio.cajado_costas.ja(false)
	combate.especial.carga = 100.0
	_longe = 3.4
	# o gigante só cabe onde não há mata: esconde as árvores em vez de procurar lado
	for g: Node in campo.capitulo.get_parent().find_children("*", "MultiMeshInstance3D", true, false):
		g.visible = false
	_acha_lado([0.0, 20.0, -20.0, 40.0, -40.0, 90.0, -90.0, 180.0])
	_longe = 1.0
	combate.especial.pedir()
	for i in 8:
		await _espera(0.35)
		_longe = 1.0 if i < 2 else 3.4
		await _foto()
	print("especial: ", "gigante" if combate.especial.get("ativo") else "ver foto")
	_grava("8_especial", 4)
	_longe = 1.0
	await _espera(1.0)


func _golpes() -> void:
	_lado = 70.0
	for arma: String in ["cajado", "maos"]:
		await _volta()
		lio.cajado_costas.ja(arma == "maos")
		await _espera(0.3)
		for b: String in ["golpe", "golpe", "golpe", "golpe_forte"]:
			combate.pedir(b)
			for i in 4:
				await _espera(0.1)
				await _foto()
		await _espera(1.0)
	_grava("9_golpes", 8)


## A tecla F2, apertada de verdade, parado e no meio da corrida.
func _troca() -> void:
	await _volta()
	_lado = 40.0
	for i in 4:
		if i == 2:
			Input.action_press("mover_frente")
			await _espera(0.6)
		var e := InputEventKey.new()
		e.keycode = KEY_F2
		e.physical_keycode = KEY_F2
		e.pressed = true
		Input.parse_input_event(e)
		var t0 := Time.get_ticks_msec()
		await get_tree().process_frame
		await get_tree().process_frame
		print("F2: novo=%s, %d ms" % [lio.visual.get_node("CharacterModel").novo, Time.get_ticks_msec() - t0])
		await _espera(0.2)
		await _foto()
	_grava("10_troca_f2", 4)
	await _volta()


## Peso do Lio atual e do novo no mesmo lugar, sem o ajuste automático de resolução. Rodar sem --fixed-fps.
func _mede() -> void:
	var v := get_viewport()
	var r := v.get_viewport_rid()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for f: Node in get_tree().root.find_children("*", "Fluidez", true, false):
		f.set_process(false)
	RenderingServer.viewport_set_measure_render_time(r, true)
	_onde = CampoProva.COMECO + Vector3(0, 0, -7)
	var modelo: Node = lio.visual.get_node("CharacterModel")
	for escala: float in [1.0, 0.62]:
		for perto: bool in [false, true]:
			for qual: bool in [false, true, false, true]:
				modelo.trocar(qual)
				await _volta()
				v.scaling_3d_scale = escala
				_longe = 0.45 if perto else 1.0
				_acha_lado([55.0, -55.0, 90.0, -90.0, 25.0])
				_cam.make_current()
				for i in 60:
					await get_tree().process_frame
				var gpu := 0.0
				var t0 := Time.get_ticks_usec()
				for i in 200:
					await get_tree().process_frame
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(r)
				var ms := (Time.get_ticks_usec() - t0) / 200000.0
				print("MEDE escala=%.2f %s %s: %.1f ms por quadro (%.0f qps), placa %.1f ms, tri %d, memória de vídeo %d MB, tela %s" % [escala, "perto" if perto else "longe", "NOVO " if qual else "ATUAL", ms, 1000.0 / ms, gpu / 200.0,
					RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, get_window().size])


func _toca_acao(nome: String) -> void:
	for baixo: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = nome
		e.pressed = baixo
		Input.parse_input_event(e)

## Quanto cada parte do Campo de prova pesa na placa de vídeo: desliga uma de cada vez e mostra quantos milésimos o quadro perdeu.
## Uso: godot --path lio res://testes/Custo.tscn      (só diz a verdade na placa de verdade; janela em tela cheia, sem limite de quadros)
## ESCALA=0.62 mede com a imagem reduzida, como na hora de jogar; PREVIA=res://…glb veste outro Lio; SO_LISTA=1 pula a comparação dos jeitos de ampliar.
extends Node

var mundo: Mundo
var _v: RID
var _linhas: Array = []


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.render_loop_enabled = false            # o jogo se arruma sem gastar com desenho
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(1.0)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(3.0)
	for c in mundo.find_children("*", "Caminhante", true, false):
		c.queue_free()
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.lio.teleportar(CampoProva.COMECO, 0.0)
	mundo.lio.camera.encaixar()
	for f in mundo.find_children("Fluidez", "", true, false) + get_tree().root.find_children("Fluidez", "", true, false):
		f.set_process(false)
	RenderingServer.render_loop_enabled = true
	var r := get_tree().root
	_v = r.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_v, true)
	var escala := float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 1.0
	r.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if escala == 1.0 else Viewport.SCALING_3D_MODE_FSR
	r.scaling_3d_scale = 0.2 if OS.has_environment("ENSAIO") else escala
	if OS.has_environment("PREVIA"):
		load("res://testes/foto_noite.gd").new()._previa(mundo.lio)
	RoupaNova.ajustar(r)
	RostoNovo.ajustar(r)
	print("CUSTO janela %s  placa %s" % [r.size, RenderingServer.get_video_adapter_name()])
	await _mede(60)
	var base := await _mede(90)
	print("CUSTO inteiro: %.2f ms" % base)

	var e := mundo.atmosfera.ambiente
	await _sem("névoa em volume", func(s: bool) -> void: e.volumetric_fog_enabled = s)
	await _sem("brilho (glow)", func(s: bool) -> void: e.glow_enabled = s)
	await _sem("névoa de distância", func(s: bool) -> void: e.fog_enabled = s)
	await _sem("sombra da lua", func(s: bool) -> void: mundo.atmosfera.astro.shadow_enabled = s)
	var bordas := r.msaa_3d
	await _sem("bordas alisadas (MSAA %d)" % (1 << bordas), func(s: bool) -> void: r.msaa_3d = bordas if s else Viewport.MSAA_DISABLED)
	await _sem("bordas em 2 amostras em vez de %d" % (1 << bordas), func(s: bool) -> void: r.msaa_3d = bordas if s else Viewport.MSAA_2X)
	await _sem("sombreado de contato (SSAO)", func(s: bool) -> void: e.ssao_enabled = s)
	await _sem("contato e bordas em 2", func(s: bool) -> void:
		e.ssao_enabled = s
		r.msaa_3d = bordas if s else Viewport.MSAA_2X)
	await _sem("malhas com tolerância de 2 pontos", func(s: bool) -> void: r.mesh_lod_threshold = 1.0 if s else 2.0)
	for nome: String in ["LioPeloPerto", "LioPelo", "LioFiapos", "Lio*"]:
		var pecas := mundo.lio.find_children(nome, "MeshInstance3D", true, false).filter(func(n: Node3D) -> bool: return n.visible)
		if pecas:
			await _sem("do Lio: " + nome, func(s: bool) -> void:
				for n: Node3D in pecas:
					n.visible = s)
	var luzes := mundo.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree() and not l is DirectionalLight3D)
	await _sem("%d luzes pequenas" % luzes.size(), func(s: bool) -> void:
		for l: Light3D in luzes:
			l.visible = s)
	var com_sombra := luzes.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	await _sem("sombra de %d luzes pequenas" % com_sombra.size(), func(s: bool) -> void:
		for l: Light3D in com_sombra:
			l.shadow_enabled = s)
	for dono: Node in [mundo, mundo.arredores, mundo.casa]:
		for n in dono.get_children():
			if n is Node3D and n.visible and not n in [mundo.arredores, mundo.casa, mundo.atmosfera]:
				var sc: Script = n.get_script()
				if sc and sc.resource_path.ends_with("interagivel.gd"):
					continue
				var que: String = sc.resource_path.get_file() if sc else (String(n.get_child(0).name) if n.get_child_count() else n.get_class())
				await _sem("%s/%s (%s)" % [dono.name, n.name, que], func(s: bool) -> void: n.visible = s)
	for tipo in ["MultiMeshInstance3D", "GPUParticles3D", "Decal", "FogVolume"]:
		var todos := mundo.find_children("*", tipo, true, false).filter(func(n: Node3D) -> bool: return n.visible)
		await _sem("todos os %d %s" % [todos.size(), tipo], func(s: bool) -> void:
			for n: Node3D in todos:
				n.visible = s)
	_linhas.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for l: Array in _linhas:
		print("CUSTO %6.2f ms  %s" % [l[1], l[0]])

	if OS.has_environment("SO_LISTA"):
		get_tree().quit()
		return
	# os jeitos de desenhar menor e ampliar: FSR 1 (o de hoje) contra FSR 2 (junta os quadros anteriores)
	for modo: Array in [["FSR1", Viewport.SCALING_3D_MODE_FSR, 0.62], ["FSR1", Viewport.SCALING_3D_MODE_FSR, 0.8], ["FSR2", Viewport.SCALING_3D_MODE_FSR2, 0.5], ["FSR2", Viewport.SCALING_3D_MODE_FSR2, 0.62], ["FSR2", Viewport.SCALING_3D_MODE_FSR2, 0.77]]:
		r.scaling_3d_mode = modo[1]
		r.scaling_3d_scale = modo[2]
		await _mede(40)
		print("CUSTO %s a %d%%: %.2f ms" % [modo[0], modo[2] * 100, await _mede(60)])
		if OS.has_environment("SAIDA"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("SAIDA"), modo[0], modo[2] * 100])
	get_tree().quit()


func _sem(nome: String, muda: Callable) -> void:
	muda.call(false)
	await _mede(8)
	var sem := await _mede(30)
	muda.call(true)
	await _mede(8)
	_linhas.append([nome, await _mede(30) - sem])
	print("  sem ", nome, ": menos %.2f ms" % _linhas[-1][1])


## Média do tempo da placa em `n` quadros.
func _mede(n: int) -> float:
	var soma := 0.0
	n = 1 if OS.has_environment("ENSAIO") else n             # ENSAIO=1: só confere se tudo liga e desliga
	for i in n:
		await get_tree().process_frame
		soma += RenderingServer.viewport_get_measured_render_time_gpu(_v)
	return soma / n


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame

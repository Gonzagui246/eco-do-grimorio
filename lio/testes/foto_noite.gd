## Fotografa o Lio no Campo de prova, à noite, com a luz de verdade do jogo: a câmera normal e o rosto de perto.
## Uso: godot --path lio res://testes/FotoNoite.tscn -- --saida=<pasta>     (FOTO=jogo,frente,lado,costas escolhe; PREVIA=1 veste previa.glb, ou diga qual: PREVIA=res://…glb; ONDE=x,z e GIRO mudam o lugar; REGIAO=jornada ou aldeia abre outro mapa)
extends Node

## nome: [ângulo em volta da cabeça (0 = de frente), altura, distância, campo]
const VISTAS := {"frente": [0.0, 0.03, 0.95, 26.0], "lado": [0.75, 0.05, 0.95, 26.0], "outro": [-0.75, 0.05, 0.95, 26.0], "costas": [2.7, 0.10, 1.1, 28.0], "corpo": [0.5, -0.45, 2.6, 40.0],
	"longe": [0.4, 0.0, 2.35, 60.0], "luta": [0.5, 0.0, 1.55, 60.0], "nuca": [2.9, 0.0, 2.35, 60.0]}         # as distâncias da câmera andando e lutando

var mundo: Mundo


func _ready() -> void:
	var so := (OS.get_environment("FOTO") if OS.has_environment("FOTO") else "jogo,frente,lado,costas").split(",")
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=") + "/"
	RenderingServer.render_loop_enabled = false            # o jogo se arruma sem gastar com desenho
	get_viewport().disable_3d = true                       # nem quando o motor desenha por conta própria, para soltar o que não usa mais
	PreparaConjuracoes._feito = PecaConjurada.qualidade   # sem magia nas fotos
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(1.0)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(3.0)
	for c in mundo.find_children("*", "Caminhante", true, false):
		c.queue_free()
	var lio := mundo.lio
	if OS.has_environment("PREVIA"):
		_previa(lio)
	if OS.has_environment("FIOS_PERTO"):              # para comparar: até onde aparecem todos os fios
		for n in ["LioPelo", "LioPeloPerto"]:
			(lio.find_child(n, true, false) as MeshInstance3D).visibility_range_end = float(OS.get_environment("FIOS_PERTO"))
		(lio.find_child("LioPeloLonge", true, false) as MeshInstance3D).visibility_range_begin = float(OS.get_environment("FIOS_PERTO"))
	var onde := CampoProva.COMECO
	if OS.has_environment("ONDE"):                    # x,z em metros
		onde = Vector3(float(OS.get_environment("ONDE").get_slice(",", 0)), onde.y, float(OS.get_environment("ONDE").get_slice(",", 1)))
	lio.teleportar(onde, float(OS.get_environment("GIRO")) if OS.has_environment("GIRO") else 0.0)
	if OS.has_environment("REGIAO"):                  # jornada ou aldeia
		load("res://testes/conta_malhas.gd").regiao(mundo, OS.get_environment("REGIAO"))
	await _espera(1.5)
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.capitulo.tela.hide()
	var v := get_viewport()
	for f in mundo.find_children("Fluidez", "", true, false):
		f.set_process(false)
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_4X
	if OS.get_environment("MODO") == "fsr1":           # a imagem reduzida e ampliada, como na hora de jogar
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		v.scaling_3d_scale = 0.62
		v.msaa_3d = Viewport.MSAA_2X if OS.has_environment("REGIAO") else Viewport.MSAA_4X      # como em Fluidez.ao_ar_livre
	elif OS.get_environment("MODO") == "cru":          # sem alisar: para quem não tem placa de vídeo
		v.msaa_3d = Viewport.MSAA_DISABLED
	if OS.has_environment("BORDAS"):                  # 2 ou 4 amostras, para comparar
		v.msaa_3d = Viewport.MSAA_2X if OS.get_environment("BORDAS") == "2" else Viewport.MSAA_4X
	if OS.has_environment("SEM_CONTATO"):             # sem o sombreado de contato por tela
		mundo.atmosfera.ambiente.ssao_enabled = false
	RoupaNova.ajustar(v)
	RostoNovo.ajustar(v)
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.05
	var esq: Skeleton3D = lio.find_children("*", "Skeleton3D", true, false)[0]
	for pedido in so:                                  # "luta@longe_solto=2": a mesma vista com outro acerto dos fios, para comparar
		var n := pedido.get_slice("@", 0)
		for acerto in pedido.split("@").slice(1):
			RostoNovo._guardados["fios_lio"].set_shader_parameter(acerto.get_slice("=", 0), float(acerto.get_slice("=", 1)))
		var cabeca: Transform3D = esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Head"))
		var centro: Vector3 = cabeca.origin + Vector3.UP * 0.05
		var frente: Vector3 = (esq.global_basis * Vector3(0, 0, 1)).normalized()
		if n == "jogo":
			lio.camera.find_children("*", "Camera3D", true, false)[0].make_current()
		else:
			var d: Vector3 = frente.rotated(Vector3.UP, VISTAS[n][0])
			cam.global_position = centro + d * VISTAS[n][2] + Vector3.UP * VISTAS[n][1]
			cam.look_at(centro + Vector3.UP * (VISTAS[n][1] if VISTAS[n][1] < -0.2 else -0.01))
			cam.fov = float(VISTAS[n][3])
			cam.make_current()
		await _espera(0.2)
		v.disable_3d = false
		RenderingServer.render_loop_enabled = true
		for i in int(OS.get_environment("QUADROS")) if OS.has_environment("QUADROS") else 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(pasta + pedido.replace("@", "_").replace("=", "_") + ".png")
		print("foto ", pedido, "  ", Time.get_ticks_msec() / 1000.0, " s")
		RenderingServer.render_loop_enabled = false
		v.disable_3d = true
	get_tree().quit()


func _previa(lio: Node) -> void:
	var qual := OS.get_environment("PREVIA")
	var nova: Node = load(qual if qual.begins_with("res://") else "res://assets/characters/lio/previa.glb").instantiate()
	var junto: MeshInstance3D = lio.find_child("LioTecido", true, false)
	for n: MeshInstance3D in nova.find_children("Lio*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = lio.find_child(n.name, true, false)
		if not m:
			m = junto.duplicate()
			m.name = n.name
			junto.get_parent().add_child(m)
		m.mesh = n.mesh
		m.skin = n.skin
	var p := junto.get_parent()
	while p and not p.has_method("vestir"):
		p = p.get_parent()
	p.vestir()
	nova.queue_free()


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame

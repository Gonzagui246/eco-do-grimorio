## Fotos da casa, dos ângulos das duas artes. Uso: godot --path lio -- --fotos=<pasta>  (variável FOTO escolhe uma)
extends Node


func _ready() -> void:
	var lio: PlayerController = get_parent().get_node("Player")
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	var mundo: Mundo = get_parent()
	mundo.atmosfera.mudar(OS.get_environment("HORA") if OS.has_environment("HORA") else "noite")
	mundo.arredores.acender_velho(mundo.atmosfera.hora == "noite")
	if OS.has_environment("FOGO"):                # força do fogo e das velas; 0 = casa apagada
		mundo.casa.forca_fogo = OS.get_environment("FOGO").to_float()
		mundo.casa.forca_velas = mundo.casa.forca_fogo
	var so := OS.get_environment("FOTO").split(",", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var cam := Camera3D.new()
	cam.near = 0.03
	add_child(cam)
	# a luz-guia entra nas fotos com LUZ=1, um pouco à frente do Lio
	var luz: LuzGuia
	if OS.has_environment("LUZ"):
		luz = LuzGuia.new()
		mundo.add_child(luz)
		luz.forca = 1.0
	var curva := mundo.arredores.curva
	var fotos: Array = []
	# t0 a t48: câmera do jogo em cada ponto da trilha
	for i in curva.size() - 1:
		fotos.append(["t%d" % i, null, 0.0, 0.0, curva[i], (curva[mini(i + 3, curva.size() - 1)] - curva[i]) * Vector3(1, 0, 1)])
	# nome, câmera, alvo, campo, posição do Lio, para onde ele olha (null = câmera do jogo)
	fotos.append_array([["arte1", Vector3(2.35, 1.5, 2.55), Vector3(-1.35, 1.12, -2.0), 57.0, Vector3(0.0, 0, 0.55), Vector3(1.0, 0, -0.55)],
			["vazia", Vector3(2.35, 1.5, 2.55), Vector3(-1.35, 1.12, -2.0), 57.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["arte2", Vector3(1.9, 1.75, 2.7), Vector3(-0.9, 0.55, -1.6), 55.0, Vector3(-0.35, 0, 0.7), Vector3(1.0, 0, -0.3)],
			["fogo", Vector3(-0.4, 1.3, -0.3), Vector3(-2.8, 0.85, -1.9), 46.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["mesa", Vector3(-0.6, 1.5, 0.9), Vector3(-3, 1.2, 0.8), 50.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["porta", Vector3(-0.6, 1.5, 0.3), Vector3(1.4, 1.1, -3), 50.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["furo", Vector3(-0.3, 1.3, 2.0), Vector3(0.75, -0.05, 0.4), 44.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["cama", Vector3(-1.6, 1.7, -1.6), Vector3(1.6, 0.6, 2.6), 56.0, Vector3(4.5, 0, -7), Vector3(0, 0, -1)],
			["galpao", Vector3(3.2, 1.6, -7.6), Vector3(4.4, 1.0, -1.5), 60.0, Vector3(4.4, 0, -4.2), Vector3(0, 0, 1)],
			["galpao2", Vector3(4.15, 1.6, -3.4), Vector3(4.9, 0.8, 1.0), 66.0, Vector3(1.0, 0, -7.2), Vector3(0, 0, 1)],
			["galpao3", null, 0.0, 0.0, Vector3(4.6, 0, -2.6), Vector3(0.2, 0, 1)],
			["cepo", Vector3(-2.2, 1.5, -7.6), Vector3(-4.6, 0.5, -4.9), 50.0, Vector3(-3.7, 0, -5.2), Vector3(-1, 0, 0.3)],
			["carrega", Vector3(2.9, 1.35, -6.6), Vector3(4.3, 0.95, -4.4), 46.0, Vector3(4.2, 0, -4.7), Vector3(-0.7, 0, -1)],
			["racha", Vector3(-3.3, 1.2, -6.5), Vector3(-5.0, 0.75, -4.9), 48.0, Vector3(-5.5, 0, -4.9), Vector3(1, 0, 0)],
			["fora", Vector3(-1.3, 1.5, -8.2), Vector3(0.9, 1.3, -3), 52.0, Vector3(1.0, 0, -5.4), Vector3(-0.2, 0, 1)],
			["jogo1", null, 0.0, 0.0, Vector3(0.55, 0, 1.6), Vector3(-0.35, 0, -1)],
			["jogo2", null, 0.5, 0.0, Vector3(-0.7, 0, 0.5), Vector3(-1, 0, -0.9)],
			["jogo3", null, 0.0, 0.0, Vector3(1.2, 0, -4.6), Vector3(0.1, 0, -1)],
			["quintal", Vector3(-1.6, 1.7, -5.2), Vector3(-7.0, 0.7, -10.0), 58.0, Vector3(-4.4, 0, -8.4), Vector3(-1, 0, 0.1)],
			["boneco", Vector3(-4.9, 1.35, -7.0), Vector3(-6.6, 1.0, -7.6), 50.0, Vector3(1, 0, -6.4), Vector3(-1, 0, 0.1)],
			["carvalho", Vector3(1.6, 1.6, -5.6), Vector3(7.4, 1.6, -8.8), 60.0, Vector3(4.9, 0, -7.0), Vector3(1, 0, -0.6)],
			["casafora", Vector3(-2.6, 1.7, -12.5), Vector3(0.6, 1.4, -3), 58.0, Vector3(0.6, 0, -7.4), Vector3(-0.2, 0, -1)],
			["chegada", null, 0.0, 0.0, Vector3(1.9, 0, -15.2), Vector3(-0.05, 0, 1)],
			["ruina", Vector3(1.6, 1.7, -17.6), Vector3(7.0, 1.1, -22.4), 60.0, Vector3(4.4, 0, -20.4), Vector3(1, 0, -0.5)],
			["trilha", null, 0.0, 0.0, Vector3(1.4, 0, -13.6), Vector3(-0.1, 0, -1)],
			["trilha2", null, 0.0, 0.0, Vector3(-5.6, 0, -29.0), Vector3(-0.3, 0, -1)],
			["poco", Vector3(-7.2, 1.7, -29.2), Vector3(-12.5, 0.7, -31), 60.0, Vector3(-9.2, 0, -31.4), Vector3(-1, 0, 0.1)],
			["velho", Vector3(3.0, 1.7, -51.0), Vector3(5.2, 1.6, -58), 58.0, Vector3(4.6, 0, -53.6), Vector3(0.1, 0, -1)],
			["cabana1", Vector3(5.0, 1.62, -58.55), Vector3(4.2, 1.15, -61.6), 74.0, Vector3(4.9, 0, -54.0), Vector3(0, 0, -1)],
			["cabana2", Vector3(6.9, 1.55, -61.0), Vector3(3.3, 1.0, -60.7), 66.0, Vector3(4.9, 0, -54.0), Vector3(0, 0, -1)],
			["cabana3", Vector3(3.6, 1.55, -61.4), Vector3(7.0, 0.95, -59.5), 66.0, Vector3(4.9, 0, -54.0), Vector3(0, 0, -1)],
			["cabana4", null, 0.0, 0.0, Vector3(4.95, 0, -59.0), Vector3(-0.35, 0, -1)],
			["cabana5", Vector3(6.35, 1.35, -61.3), Vector3(4.1, 1.0, -60.4), 48.0, Vector3(3.95, 0, -59.55), Vector3(0.1, 0, -1)],
			["alto", Vector3(-2, 16, 6), Vector3(0, 0, -14), 62.0, Vector3(0.6, 0, -7.4), Vector3(-0.2, 0, -1)],
			["portao", Vector3(1.0, 1.6, -9.6), Vector3(2.2, 1.6, -14.6), 58.0, Vector3(2.2, 0, -12.6), Vector3(0, 0, -1)],
			["marco", Vector3(-6.0, 1.45, -30.9), Vector3(-8.4, 0.75, -33.3), 48.0, Vector3(-7.5, 0, -31.6), Vector3(-0.8, 0, -1)],
			["riacho", Vector3(-5.6, 1.25, -39.4), Vector3(-1.6, 0.1, -41.2), 62.0, Vector3(-3.0, 0.3, -40.1), Vector3(0.6, 0, -0.7)],
			["carroca", Vector3(0.6, 1.6, -43.2), Vector3(4.4, 0.6, -45.4), 56.0, Vector3(1.6, 0, -45.6), Vector3(0.9, 0, 0.3)],
			["luz", Vector3(1.0, 1.5, -10.2), Vector3(1.9, 1.5, -11.6), 48.0, Vector3(2.9, 0, -11.2), Vector3(-1, 0, 0)]])
	for f: Array in fotos:
		if so and not f[0] in so:
			continue
		var d: Vector3 = f[5]
		if f[0].begins_with("cabana"):
			mundo.arredores.acender_velho(true)
		lio.teleportar(f[4] + Vector3(0, 0.02, 0), atan2(d.x, d.z))
		lio.camera.pitch = deg_to_rad(-6)
		if f[0] in ["carrega", "racha"]:
			lio.cajado_visivel(false)
			lio.carregar(PecasLenha.criar("bracada") if f[0] == "carrega" else null)
			lio.na_mao(PecasLenha.criar("machado") if f[0] == "racha" else null)
			await _quadros(30)
		await _quadros(8)
		if luz:
			luz.colocar(f[4] + d.normalized() * (1.05 if f[0] == "luz" else 4.2) + Vector3(0, 1.5, 0) + (d.normalized().cross(Vector3.UP) * (0.0 if f[0] == "luz" else 0.5)))
			await _quadros(22)
		if f[1] == null:
			lio.camera.cam.make_current()
			lio.camera.yaw += f[2]
			lio.camera.encaixar()
		else:
			cam.position = f[1]
			cam.look_at(f[2])
			cam.fov = f[3]
			cam.make_current()
		await _quadros(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta + "casa_" + f[0] + ".png")
		print("foto %s  %.2f M triângulos, %d desenhos" % [f[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

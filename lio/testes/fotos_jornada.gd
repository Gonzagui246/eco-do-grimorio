## Fotos do mapa da jornada. Uso: godot --path lio -- --jornada --fotos=<pasta>
## FOTO=nomes separados por vírgula (jN = câmera do jogo no ponto N da trilha); HORA troca a hora; LUZ=1 põe a luz-guia na cena.
extends Node

var pasta := "user://"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	var mundo: Mundo = get_parent()
	var lio := mundo.lio
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var antes := Time.get_ticks_msec()
	mundo.ir_para_jornada()
	print("montou a jornada em %d ms" % (Time.get_ticks_msec() - antes))
	var j := mundo.jornada
	j.fogueira.forca = 1.0
	j.acender_velas(true)
	var l := j.lugares
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	var luz: LuzGuia
	if OS.has_environment("LUZ"):
		luz = LuzGuia.new()
		mundo.add_child(luz)
		luz.forca = 1.0
		j.luz = luz
	var n := Vector3(0, 0, -1)
	# nome, hora, câmera, alvo, campo, posição do Lio, para onde ele olha (câmera null = a do jogo)
	var fotos: Array = [
		["entrada", "entardecer", null, null, 0, l.entrada, n],
		["campo", "entardecer", null, null, 0, l.campo + Vector3(-3, 0, 9), Vector3(0.4, 0, -1)],
		["campo2", "entardecer", l.campo + Vector3(-6, 2.2, 8), l.campo + Vector3(3, 0.3, -3), 60, l.campo + Vector3(0, 0, 2), Vector3(0.4, 0, -1)],
		["campo_alto", "entardecer", l.campo + Vector3(-4, 15, 17), l.campo, 60, l.campo + Vector3(0, 0, 2), Vector3(0.4, 0, -1)],
		["toca", "entardecer", l.toca + Vector3(-1.9, 1.0, 1.7), l.toca + Vector3(0, 0.3, 0), 50, l.campo, Vector3(1, 0, -0.3)],
		["acampamento", "noite", l.acampamento + Vector3(-5.4, 1.9, 3.6), l.acampamento + Vector3(1.2, 0.7, -0.6), 60, l.fogueira + Vector3(-0.9, 0, 0.9), Vector3(1, 0, -1)],
		["acampamento2", "noite", null, null, 0, l.acampamento + Vector3(-3.6, 0, 2.6), Vector3(1, 0, -0.7)],
		["lago", "noite", null, null, 0, l.praia + Vector3(-0.6, 0, 5.0), Vector3(0.75, 0, -1)],
		["lago2", "noite", l.praia + Vector3(-1.8, 2.0, 3.2), l.pier + Vector3(8, 0.2, 1.0), 62, l.pier + Vector3(1.0, 0.1, 0), Vector3(1, 0, 0)],
		["pier", "noite", l.pier_fim + Vector3(3.0, 1.3, 3.4), l.pier + Vector3(3.0, 0.5, 0), 58, l.pier_fim + Vector3(-2.2, 0.1, 0.05), Vector3(1, 0, 0)],
		["lago_alto", "entardecer", l.pier + Vector3(-8, 22, 18), l.pier + Vector3(14, 0, 2), 62, l.pier, Vector3(1, 0, 0)],
		["cabana", "noite", l.porta + Vector3(-5.6, 1.9, 5.6), l.cabana + Vector3(0.2, 1.3, 0), 60, l.porta + Vector3(-0.2, 0, 2.6), Vector3(0.1, 0, -1)],
		["cabana_jogo", "noite", null, null, 0, l.porta + Vector3(-0.1, 0, 3.4), Vector3(0.05, 0, -1)],
		["cabana_dentro", "noite", l.cabana + Vector3(-2.3, 1.7, 1.6), l.cabana + Vector3(0.8, 0.8, -1.0), 68, l.cabana + Vector3(-0.35, 0, 0.6), Vector3(0.6, 0, -1)],
		["cabana_dentro2", "noite", l.cabana + Vector3(2.5, 1.7, 1.7), l.cabana + Vector3(-1.0, 0.8, -0.8), 68, l.porta + Vector3(0, 0, 3.0), Vector3(0.1, 0, -1)],
		["manual", "noite", l.manual + Vector3(-0.35, 0.62, 0.72), l.manual + Vector3(0, 0, 0), 46, l.porta + Vector3(0, 0, 3.0), Vector3(0.1, 0, -1)],
		["cabana_alto", "entardecer", l.cabana + Vector3(-6, 9, 8), l.cabana + Vector3(0, 1.0, 0), 56, l.porta + Vector3(0, 0, 3.0), Vector3(0.1, 0, -1)],
		["arte", "templo", l.patio + Vector3(-9.2, 2.6, 8.6), l.templo + Vector3(1.2, 2.2, 0.5), 62, l.patio + Vector3(2.0, 0, 2.0), Vector3(0, 0, -1)],
		["templo", "templo", null, null, 0, l.patio + Vector3(-0.5, 0, 6.4), Vector3(0.05, 0, -1)],
		["templo_frente", "templo", l.patio + Vector3(0, 2.0, 7.0), l.templo + Vector3(0, 2.6, 4.0), 66, l.patio + Vector3(6.0, 0, 0), Vector3(0, 0, -1)],
		["mural_a", "templo", l.mural_cajado + Vector3(0.4, 0.2, 3.4), l.mural_cajado, 58, l.patio, Vector3(0, 0, -1)],
		["mural_b", "templo", l.mural_capuz + Vector3(-0.4, 0.2, 3.4), l.mural_capuz, 58, l.patio, Vector3(0, 0, -1)],
		["nave", "templo", l.templo + Vector3(6.6, 1.8, 2.6), l.templo + Vector3(-3.0, 1.9, -2.6), 70, l.templo + Vector3(0.6, 0, 0.6), Vector3(-0.8, 0, -1)],
		["nave2", "templo", l.templo + Vector3(-6.6, 1.8, 2.6), l.templo + Vector3(3.0, 1.9, -2.6), 70, l.templo + Vector3(0.6, 0, 0.6), Vector3(0.8, 0, -1)],
		["templo_alto", "templo", l.patio + Vector3(-15, 14, 15), l.templo + Vector3(0, 1, 5), 60, l.patio, Vector3(0, 0, -1)],
		["subida", "templo", null, null, 0, j.curva[92], j.curva[95] - j.curva[92]],
		["subida2", "templo", null, null, 0, j.curva[104], j.curva[107] - j.curva[104]],
	]
	for i in j.curva.size() - 3:
		fotos.append(["j%d" % i, "", null, null, 0, j.curva[i], (j.curva[i + 3] - j.curva[i]) * Vector3(1, 0, 1)])
	var so := OS.get_environment("FOTO").split(",", false)
	for f: Array in fotos:
		if not f[0] in so:
			continue
		mundo.atmosfera.mudar(OS.get_environment("HORA") if OS.has_environment("HORA") else "noite" if f[1] == "" else f[1])
		var d: Vector3 = f[6]
		lio.teleportar(f[5] + Vector3(0, 0.05, 0), atan2(d.x, d.z))
		lio.camera.pitch = deg_to_rad(-6)
		await _quadros(8)
		if luz:
			luz.colocar(f[5] + d.normalized() * 4.2 + Vector3(0, 1.5, 0) + d.normalized().cross(Vector3.UP) * 0.5)
			await _quadros(22)
		if f[2] == null:
			lio.camera.cam.make_current()
			lio.camera.encaixar()
		else:
			cam.position = f[2]
			cam.look_at(f[3])
			cam.fov = f[4]
			cam.make_current()
		await _quadros(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta + "jornada_" + f[0] + ".png")
		print("foto %s  %.2f M triângulos, %d desenhos, Lio em %.2v" % [f[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), lio.global_position])
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame

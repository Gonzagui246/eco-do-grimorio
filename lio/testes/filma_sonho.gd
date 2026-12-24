## Filma o sonho da abertura (godot --write-movie) ou tira fotos dele: SONHO_T=1.5,12 e --sonho=<pasta>.
## SONHO_DE e SONHO_ATE filmam só um trecho, em segundos.
## SONHO_ROSTO=<arquivo> grava onde está o rosto da mãe na tela, para a finalização escondê-lo (roda com --headless).
extends Node


func _ready() -> void:
	print("pronto  ", Time.get_ticks_msec() / 1000.0)
	# sem placa de vídeo cada quadro demora; a finalização no EffectCraft suaviza o resto
	get_parent().atmosfera.ambiente.ssao_enabled = false
	var s := Sonho.new()
	s.mundo = get_parent()
	add_child(s)
	if OS.has_environment("SONHO_ROSTO"):
		await _rastreia(s)
		return
	if OS.has_environment("SONHO_DE"):
		s.trecho(OS.get_environment("SONHO_DE").to_float(), OS.get_environment("SONHO_ATE").to_float())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not OS.has_environment("SONHO_T"):
		return
	var pasta := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sonho="):
			pasta = a.trim_prefix("--sonho=")
	for t in OS.get_environment("SONHO_T").split_floats(","):
		s.ir_para(t)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/sonho_%05.1f.png" % [pasta, t])
		print("foto ", t, "  ", Time.get_ticks_msec() / 1000.0)
	get_tree().quit()


## Um ponto a cada 1/8 de segundo: [tempo, x, y, altura do rosto], em frações da tela.
func _rastreia(s: Sonho) -> void:
	s.set_process(false)
	await get_tree().physics_frame
	var osso: Skeleton3D = s._mae.find_children("*", "Skeleton3D")[0]
	var pontos := []
	var tela := get_viewport().get_visible_rect().size
	for i in range(int(Sonho.OCO * 8.0) + 1, int(Sonho.VAI * 8.0)):
		s.ir_para(i / 8.0)
		await get_tree().process_frame
		var cabeca := osso.global_transform * osso.get_bone_global_pose(osso.find_bone("Head"))
		var rosto := cabeca * Vector3(0, 0.075, 0.07)
		var a := s.cam.unproject_position(rosto) / tela
		var b := s.cam.unproject_position(rosto + s.cam.global_basis.y * 0.22) / tela
		pontos.append([i / 8.0, snappedf(a.x, 0.001), snappedf(a.y, 0.001), snappedf(a.y - b.y, 0.001)])
	var f := FileAccess.open(OS.get_environment("SONHO_ROSTO"), FileAccess.WRITE)
	f.store_string("// gerado por testes/filma_sonho.gd (SONHO_ROSTO)\nvar ROSTO = " + JSON.stringify(pontos).replace("],[", "],\n[") + ";\n")
	get_tree().quit()

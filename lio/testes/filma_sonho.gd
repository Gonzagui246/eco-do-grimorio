## Filma o sonho da abertura (godot --write-movie) ou tira fotos dele: SONHO_T=1.5,12 e --sonho=<pasta>.
## SONHO_DE e SONHO_ATE filmam só um trecho, em segundos.
extends Node


func _ready() -> void:
	print("pronto  ", Time.get_ticks_msec() / 1000.0)
	# sem placa de vídeo cada quadro demora; a finalização no EffectCraft suaviza o resto
	get_parent().atmosfera.ambiente.ssao_enabled = false
	var s := Sonho.new()
	s.mundo = get_parent()
	add_child(s)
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

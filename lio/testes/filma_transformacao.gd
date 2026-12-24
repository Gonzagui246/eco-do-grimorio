## Filma a transformação: TRECHO=a|b|c|luta godot --path lio --write-movie q.png -- --transforma   (QUADRO=s grava uma foto e sai)
extends Node


func _ready() -> void:
	var mundo: Mundo = get_parent()
	mundo.ir_para("montanha")
	mundo.atmosfera.mudar("templo")
	var c: Transformacao = load("res://scripts/historia/luta_gigante.gd").new() if OS.get_environment("TRECHO") == "luta" else Transformacao.new()
	c.mundo = mundo
	mundo.add_child(c)
	c.montar()
	for i in 3:
		await get_tree().physics_frame
	for i in 3:
		print("boneco ", mundo.regiao.bonecos[i].global_position - c._chao)
	if OS.has_environment("QUADRO"):
		var s := OS.get_environment("QUADRO").split(",")
		c.call("plano_" + OS.get_environment("TRECHO"))
		var t := 0.0
		for x in s:
			get_viewport().scaling_3d_scale = 0.12
			while t < float(x):
				await get_tree().process_frame
				t += get_process_delta_time()
			get_viewport().scaling_3d_scale = 1.0
			for i in 3:
				await get_tree().process_frame
				t += get_process_delta_time()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/trf/%s_%s.png" % [OS.get_environment("TRECHO"), x])
	else:
		get_viewport().scaling_3d_scale = 0.8 if OS.get_environment("TRECHO") == "luta" else 1.0
		print("COMECO ", Engine.get_frames_drawn())
		await c.call("plano_" + OS.get_environment("TRECHO"))
	get_tree().quit()

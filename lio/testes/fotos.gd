## Tira fotos do jogo em situações fixas, para conferir o visual. Uso: godot --path lio -- --fotos=<pasta>
extends Node


func _ready() -> void:
	var lio: PlayerController = get_parent().get_node("Player")
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	var so := OS.get_environment("FOTO")      # vazio = todas
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for f in [["parado", Vector3(0, 0, 4), PI, 0.0, []], ["rosto", Vector3(1.6, 0, 1.5), PI * 0.5, 2.6, ["foco"]], ["frente", Vector3(1.2, 0, 2.2), PI * 0.55, 2.7, []],
			["andar", Vector3(0, 0, 6), PI, 0.6, ["mover_frente"]], ["correr", Vector3(-1, 0, -5), 0.0, -0.7, ["mover_frente", "disparar"]], ["corredor", Vector3(-8.6, 0, 1), PI, 0.0, ["mover_frente"]]]:
		if so and so != f[0]:
			continue
		lio.teleportar(f[1] + Vector3(0, 0.02, 0), f[2])
		lio.camera.pitch = deg_to_rad(-7)
		await _quadros(3)
		for a in f[4]:
			if a != "foco": Input.action_press(a)
		await _quadros(26 if "mover_frente" in f[4] else 2)
		lio.camera.yaw += f[3]
		lio.camera._yaw = lio.camera.yaw
		if "foco" in f[4]:
			lio.camera.perfil = lio.camera.foco
			lio.camera.exploracao = lio.camera.foco
			lio.camera.encaixar()
			lio.camera._dist = 0.95; lio.camera._livre = 0.95; lio.camera.foco.distancia = 0.95; lio.camera.foco.ombro = 0.2; lio.camera.foco.campo = 32
		await _quadros(2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta + "lio_" + f[0] + ".png")
		for a in f[4]:
			Input.action_release(a)
		if "foco" in f[4]:
			lio.camera.exploracao = load("res://resources/camera/exploracao.tres")
		print("foto ", f[0])
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## Fotos dos papéis e dos objetos vistos de perto, sem carregar o mundo.
## Uso: godot --path lio res://testes/Papeis.tscn -- --fotos=<pasta>   (FOTO=carta,mapa,retrato escolhe)
extends Node3D


func _ready() -> void:
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	Controles.registrar()
	var cam := Camera3D.new()
	add_child(cam)
	var so := OS.get_environment("FOTO").split(",", false)
	for n: String in ["nomes", "curral", "criaturas", "carta", "diario", "mapa"]:
		if so and not n in so:
			continue
		var f := Folha.abrir(self, n)
		for p in Folha.dados(n).paginas.size():
			await get_tree().create_timer(0.8).timeout
			if n == "mapa":
				await _foto(pasta + "mapa_antes")
				Input.action_press("foco")
				await get_tree().create_timer(3.4).timeout
				Input.action_release("foco")
			await _foto("%s%s_%d" % [pasta, n, p + 1])
			f.avancar()
		await f.fechou
	for n: String in Volta.ACHADOS:
		if so and not n + "_perto" in so:
			continue
		var d: Array = Volta.ACHADOS[n]
		var e := Exame.abrir(self, PecasLenha.criar(n), d[2], d[3], d[4])
		await get_tree().create_timer(1.2).timeout
		await _foto(pasta + n + "_perto")
		e.avancar()
		await e.fechou
	get_tree().quit()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(nome + ".jpg")
	print(nome)

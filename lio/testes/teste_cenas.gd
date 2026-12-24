## Abre a lista de cenas da tela inicial, fotografa, escolhe uma, volta por "Testar outra cena" e confere que a partida salva não mudou.
## Uso: QUAL=11 godot --path lio res://testes/TesteCenas.tscn -- --saida=<pasta>
extends Node

var pasta := "user://"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=") + "/"
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	_vai.call_deferred()


func _vai() -> void:
	var raiz := get_tree().root
	get_parent().remove_child(self)
	raiz.add_child(self)
	get_tree().change_scene_to_file("res://scenes/environments/Capitulo1.tscn")
	await _espera(3.0)
	Progresso.experiencia = 77
	var antes := Progresso._salvo
	await _foto("inicio")
	get_tree().current_scene.menu._caixa.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Testar uma cena")[0].pressed.emit()
	await _espera(0.5)
	await _foto("lista")
	var qual := OS.get_environment("QUAL")
	get_tree().current_scene.menu.hide()
	get_tree().current_scene.menu.escolheu.emit(qual)
	await _espera(OS.get_environment("ESPERA").to_float() if OS.has_environment("ESPERA") else 14.0)
	await _foto("cena")
	print("etapa ", get_tree().current_scene.capitulo.etapa, " ensaio ", Progresso.ensaio, " grava em ", Progresso._salvo, " (a partida: ", antes, ")")
	get_tree().current_scene._pausa()
	await _espera(0.4)
	await _foto("pausa")
	get_tree().current_scene.menu.hide()
	get_tree().current_scene.menu.escolheu.emit("cenas")
	await _espera(3.0)
	print("lista de novo: ", get_tree().current_scene.menu.visible, " ensaio ", Progresso.ensaio)
	get_tree().quit()


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta + nome + ".jpg", 0.85)

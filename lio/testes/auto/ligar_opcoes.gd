extends SceneTree
## Prova escrita pelo Claude. Uso: godot --headless --path lio -s res://testes/auto/ligar_opcoes.gd

var _falhas := 0


func _confere(certo: bool, o_que: String) -> void:
	print("  ok   " if certo else "  FALHOU  ", o_que)
	if not certo:
		_falhas += 1


func _initialize() -> void:
	await process_frame
	var havia := FileAccess.file_exists(ARQ)
	var antes := FileAccess.get_file_as_string(ARQ) if havia else ""
	DirAccess.remove_absolute(ARQ)
	await _provar()
	if havia:
		FileAccess.open(ARQ, FileAccess.WRITE).store_string(antes)
	else:
		DirAccess.remove_absolute(ARQ)
	print("RESULTADO: ", "TUDO OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	quit(1 if _falhas else 0)


const ARQ := "user://opcoes.cfg"


func _textos(n: Node) -> Array:
	return n.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is Label or c is Button).map(func(c: Node) -> String: return c.get("text"))


func _botoes(m: Node) -> Array:
	return m.get("_caixa").get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())


func _provar() -> void:
	var op: Variant = load("res://scripts/ui/tela_opcoes.gd").valores()
	var cam: Variant = load("res://scripts/camera/camera_controller.gd").new()
	cam.pitch = 0.0
	cam.virar(0.1, 0.1)
	_confere(is_equal_approx(cam.yaw, 0.1) and is_equal_approx(cam.pitch, 0.1), "no padrão a câmera gira como antes")
	op.mudar("sensibilidade", 2.0)
	cam.virar(0.1, 0.1)
	_confere(is_equal_approx(cam.yaw, 0.3) and is_equal_approx(cam.pitch, 0.3), "a sensibilidade multiplica os dois eixos")
	op.mudar("inverter_y", true)
	cam.virar(0.0, 0.1)
	_confere(is_equal_approx(cam.pitch, 0.1), "inverter troca o vertical")
	cam.inverter_y = true
	cam.virar(0.0, 0.1)
	_confere(is_equal_approx(cam.pitch, 0.3), "inverter duas vezes volta ao normal")
	cam.free()
	op.restaurar()

	var m: Variant = load("res://scripts/ui/menu.gd").new()
	root.add_child(m)
	await process_frame
	var ditos: Array = []
	m.escolheu.connect(func(o: String) -> void: ditos.append(o))
	m.abrir("Pausa", "", {"voltar": "Voltar ao jogo", "menu": "Tela inicial", "sair": "Sair"})
	var b := _botoes(m)
	var nomes := b.map(func(x: Button) -> String: return x.text)
	_confere(nomes == ["Voltar ao jogo", "Tela inicial", "Opções", "Sair"], "Opções vem antes do último botão: %s" % [nomes])
	if _falhas:
		return
	b[2].pressed.emit()
	await process_frame
	_confere(not m.visible and m.tela.visible and ditos.is_empty(), "Opções abre a tela, sem avisar o jogo")
	m.tela.fechar()
	await process_frame
	_confere(m.visible and not m.tela.visible and ditos.is_empty(), "fechar volta ao menu")
	_confere(b[2].has_focus(), "o foco volta para Opções")
	b[0].pressed.emit()
	_confere(not m.visible and ditos == ["voltar"], "os outros botões continuam iguais")
	m.abrir("Fim", "", {"menu": "Tela inicial"})
	_confere(_botoes(m).map(func(x: Button) -> String: return x.text) == ["Opções", "Tela inicial"], "com um botão só, Opções vem antes")
	_confere(_botoes(m)[1].text == "Tela inicial", "a lista de quem chamou não muda")

extends SceneTree
## Prova escrita pelo Claude. Uso: godot --headless --path lio -s res://testes/auto/tela_opcoes.gd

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


func _provar() -> void:
	var classe: Variant = load("res://scripts/ui/tela_opcoes.gd")
	if classe == null or not classe.can_instantiate():
		return _confere(false, "tela_opcoes.gd existe e compila")
	var t: Variant = classe.new()
	root.add_child(t)
	await process_frame
	var op: Variant = classe.valores()
	_confere(op != null and op == classe.valores(), "valores() é sempre o mesmo objeto")
	_confere(not t.visible and t.layer == 11 and t.process_mode == Node.PROCESS_MODE_ALWAYS, "nasce escondida, na camada 11, e funciona na pausa")
	_confere(t.itens.size() == 3 and t.itens.get("sensibilidade") is HSlider and t.itens.get("volume") is HSlider and t.itens.get("inverter_y") is CheckButton, "três controles")
	if _falhas:
		return
	var s: HSlider = t.itens["sensibilidade"]
	_confere(is_equal_approx(s.min_value, 0.2) and is_equal_approx(s.max_value, 3.0) and is_equal_approx(s.step, 0.05), "limites da sensibilidade")
	var tx := _textos(t)
	for x: String in ["Opções", "Sensibilidade da câmera", "Volume", "Inverter o eixo vertical", "Voltar"]:
		_confere(tx.has(x), "mostra o texto %s" % x)
	op.mudar("sensibilidade", 2.0)
	var avisos: Array = []
	op.mudou.connect(func(n: String, _v: Variant) -> void: avisos.append(n))
	t.abrir()
	_confere(t.visible and is_equal_approx(s.value, 2.0) and avisos.is_empty(), "abre com os valores atuais, sem mudar nada")
	s.value = 1.5
	t.itens["inverter_y"].button_pressed = true
	t.itens["volume"].value = 0.5
	_confere(is_equal_approx(op.ler("sensibilidade"), 1.5) and op.ler("inverter_y") == true and is_equal_approx(op.ler("volume"), 0.5), "mexer muda a opção na hora")
	_confere(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.05, "o volume vale no som do jogo")
	var fechos := [0]
	t.fechou.connect(func() -> void: fechos[0] += 1)
	t.voltar.pressed.emit()
	_confere(not t.visible and fechos[0] == 1, "Voltar fecha e avisa")
	t.fechar()
	_confere(fechos[0] == 1, "fechar de novo não avisa")
	var lido: Variant = load("res://scripts/systems/opcoes.gd").new()
	_confere(lido.abrir() and is_equal_approx(lido.ler("sensibilidade"), 1.5) and lido.ler("inverter_y") == true, "ficou gravado")
	t.abrir()
	var e := InputEventAction.new()
	e.action = "soltar_mouse"
	e.pressed = true
	if not InputMap.has_action("soltar_mouse"):
		InputMap.add_action("soltar_mouse")
	root.push_input(e)
	_confere(not t.visible and fechos[0] == 2, "Esc fecha")
	t.itens["volume"].value = 0.0
	_confere(AudioServer.get_bus_volume_db(0) < -70.0, "volume zero é silêncio")
	AudioServer.set_bus_volume_db(0, 0.0)

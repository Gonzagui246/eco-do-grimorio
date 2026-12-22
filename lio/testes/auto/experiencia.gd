extends SceneTree
## Prova escrita pelo Claude. Uso: godot --headless --path lio -s res://testes/auto/experiencia.gd

var _falhas := 0


func _confere(certo: bool, o_que: String) -> void:
	print("  ok   " if certo else "  FALHOU  ", o_que)
	if not certo:
		_falhas += 1


func _initialize() -> void:
	_provar()
	print("RESULTADO: ", "TUDO OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	quit(1 if _falhas else 0)



func _provar() -> void:
	var classe: Variant = load("res://scripts/systems/experiencia.gd")
	if classe == null or not classe.can_instantiate():
		return _confere(false, "experiencia.gd existe e compila")
	var e: Variant = classe.new()
	e.combos = {"a": {"custo": 10}, "b": {"custo": 5, "precisa": ["a"]}, "c": {"custo": 3}}
	var ditos: Array = []
	e.mudou.connect(func(p: int) -> void: ditos.append(p))
	e.liberou.connect(func(i: String) -> void: ditos.append(i))
	e.ganhar(0)
	e.ganhar(-4)
	_confere(e.pontos == 0 and ditos.is_empty(), "zero e negativo não contam")
	e.ganhar(12)
	_confere(e.pontos == 12 and ditos == [12], "ganhar soma e avisa")
	_confere(not e.pode("b"), "não libera sem o combo anterior")
	_confere(not e.pode("x") and not e.liberar("x") and e.pontos == 12, "combo que não existe")
	ditos.clear()
	_confere(e.liberar("a") and e.tem("a") and e.pontos == 2, "liberar desconta o custo")
	_confere(ditos == ["a", 2], "avisa liberou e depois mudou")
	_confere(not e.liberar("a") and e.pontos == 2, "não compra duas vezes")
	_confere(not e.pode("b"), "faltam pontos para o b")
	e.ganhar(3)
	_confere(e.pode("b") and e.liberar("b") and e.pontos == 0, "com o anterior e os pontos, libera")
	var guardado: Dictionary = e.salvar()
	guardado.liberados.append("c")
	_confere(not e.tem("c"), "salvar devolve uma cópia")
	var volta: Variant = classe.new()
	volta.combos = e.combos
	var vezes := [0]
	volta.mudou.connect(func(_p: int) -> void: vezes[0] += 1)
	volta.carregar(JSON.parse_string('{"pontos": 7, "liberados": ["a", "sumiu"]}'))
	_confere(volta.pontos == 7 and volta.tem("a") and not volta.tem("sumiu") and vezes[0] == 1, "carrega de um JSON")
	volta.carregar({})
	_confere(volta.pontos == 0 and not volta.tem("a"), "dicionário vazio zera")

extends SceneTree
## Prova escrita pelo Claude. Uso: godot --headless --path lio -s res://testes/auto/runas_cajado.gd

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
	var classe: Variant = load("res://scripts/magic/runas_cajado.gd")
	if classe == null or not classe.can_instantiate():
		return _confere(false, "runas_cajado.gd existe e compila")
	var r: Variant = classe.new()
	var ditos: Array = []
	r.entrou.connect(func(i: String) -> void: ditos.append("+" + i))
	r.escolheu.connect(func(i: String) -> void: ditos.append("=" + i))
	_confere(r.atual() == "" and r.proxima() == "" and r.lista().is_empty(), "começa vazio")
	_confere(r.receber("um") and r.atual() == "um" and ditos == ["+um", "=um"], "a primeira runa já fica escolhida")
	_confere(not r.receber("um") and not r.receber("") and r.lista().size() == 1, "recusa repetida e vazia")
	ditos.clear()
	r.receber("dois")
	r.receber("tres")
	_confere(r.atual() == "um" and ditos == ["+dois", "+tres"], "as outras entram sem trocar a escolhida")
	ditos.clear()
	_confere(r.proxima() == "dois" and r.proxima(-1) == "um" and r.proxima(-1) == "tres" and r.proxima() == "um", "dá a volta nos dois sentidos")
	_confere(r.proxima(-4) == "tres" and r.proxima(7) == "um", "passos maiores que a lista")
	_confere(ditos.size() == 6, "avisa a cada troca")
	ditos.clear()
	_confere(r.proxima(3) == "um" and ditos.is_empty(), "volta completa não avisa")
	_confere(r.escolher("dois") and not r.escolher("nada") and r.escolher("dois") and ditos == ["=dois"], "escolher pelo nome")
	r.lista().append("x")
	_confere(r.lista() == ["um", "dois", "tres"], "a lista devolvida é uma cópia")
	var g: Dictionary = JSON.parse_string(JSON.stringify(r.salvar()))
	var v: Variant = classe.new()
	v.escolheu.connect(func(_i: String) -> void: ditos.append("carregou"))
	v.carregar(g)
	_confere(v.lista() == ["um", "dois", "tres"] and v.atual() == "dois" and not "carregou" in ditos, "carrega de um JSON, calado")
	v.carregar({"runas": ["um"], "atual": "sumiu"})
	_confere(v.atual() == "um", "escolhida que sumiu vira a primeira")
	v.carregar({})
	_confere(v.atual() == "" and v.lista().is_empty(), "dicionário vazio esvazia")

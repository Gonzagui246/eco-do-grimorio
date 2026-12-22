extends SceneTree
## Prova escrita pelo Claude. Uso: godot --headless --path lio -s res://testes/auto/opcoes.gd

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
	var classe: Variant = load("res://scripts/systems/opcoes.gd")
	if classe == null or not classe.can_instantiate():
		return _confere(false, "opcoes.gd existe e compila")
	var arq := "user://prova_opcoes.cfg"
	DirAccess.remove_absolute(arq)
	var o: Variant = classe.new()
	var ditos: Array = []
	o.mudou.connect(func(n: String, v: Variant) -> void: ditos.append([n, v]))
	_confere(o.ler("sensibilidade") == 1.0 and o.ler("inverter_y") == false and o.ler("nada") == null, "começa no padrão")
	_confere(not o.abrir(arq) and o.ler("volume") == 1.0, "sem arquivo, fica no padrão")
	_confere(o.mudar("sensibilidade", 9.0) and o.ler("sensibilidade") == 3.0, "respeita o limite de cima")
	_confere(o.mudar("volume", -1) and o.ler("volume") == 0.0, "respeita o limite de baixo")
	_confere(not o.mudar("nada", 1), "recusa nome desconhecido")
	var antes := ditos.size()
	o.mudar("sensibilidade", 5.0)
	_confere(antes == 2 and ditos.size() == 2, "só avisa quando muda de verdade")
	o.mudar("inverter_y", true)
	_confere(o.gravar(arq), "grava")
	var v: Variant = classe.new()
	_confere(v.abrir(arq) and v.ler("sensibilidade") == 3.0 and v.ler("inverter_y") == true and v.ler("volume") == 0.0, "abre o que gravou")
	var ruim := ConfigFile.new()
	ruim.set_value("opcoes", "volume", "alto")
	ruim.set_value("opcoes", "legenda", 50.0)
	ruim.save(arq)
	var w: Variant = classe.new()
	w.abrir(arq)
	_confere(w.ler("volume") == 1.0 and w.ler("legenda") == 1.6, "arquivo estragado não quebra")
	ditos.clear()
	o.restaurar()
	_confere(ditos.size() == 3 and o.ler("volume") == 1.0 and o.ler("inverter_y") == false, "restaurar volta ao padrão")
	_confere(classe.new().ler("volume") == 1.0, "o padrão não foi alterado")
	DirAccess.remove_absolute(arq)

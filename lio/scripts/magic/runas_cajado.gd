## Runas que entram no cajado e viram poderes selecionáveis. Só a lógica, sem efeito visual.
## Sinais: `entrou` quando uma runa nova chega; `escolheu` quando a escolhida muda.
class_name RunasCajado
extends RefCounted

signal entrou(id: String)
signal escolheu(id: String)

var _runas: Array[String] = []
var _atual: String = ""


func receber(id: String) -> bool:
	if id == "" or _runas.has(id):
		return false
	_runas.append(id)
	entrou.emit(id)
	if _runas.size() == 1:
		_atual = id
		escolheu.emit(id)
	return true


func lista() -> Array[String]:
	var copia: Array[String] = _runas.duplicate()
	return copia


func atual() -> String:
	return _atual


func escolher(id: String) -> bool:
	if not _runas.has(id):
		return false
	if id == _atual:
		return true
	_atual = id
	escolheu.emit(id)
	return true


func proxima(passo: int = 1) -> String:
	if _runas.is_empty():
		return ""
	var indice: int = _runas.find(_atual)
	if indice < 0:
		indice = 0
	var novo: int = posmod(indice + passo, _runas.size())
	var escolhida: String = _runas[novo]
	if escolhida != _atual:
		_atual = escolhida
		escolheu.emit(escolhida)
	return _atual


func salvar() -> Dictionary:
	return {"runas": lista(), "atual": _atual}


func carregar(d: Dictionary) -> void:
	_runas.clear()
	_atual = ""
	var brutas: Variant = d.get("runas", [])
	if brutas is Array:
		for item: Variant in brutas:
			if item is String and item != "" and not _runas.has(item):
				_runas.append(String(item))
	if _runas.is_empty():
		return
	var qual: Variant = d.get("atual", "")
	if qual is String and _runas.has(qual):
		_atual = String(qual)
	else:
		_atual = _runas[0]

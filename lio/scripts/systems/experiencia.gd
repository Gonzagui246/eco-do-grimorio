## Experiência e compra de combos: o Lio ganha pontos ao derrotar criaturas e o jogador
## gasta esses pontos para liberar os combos que escolher, na ordem que quiser. Só a lógica, sem tela.
class_name Experiencia
extends RefCounted

signal mudou(pontos: int)
signal liberou(id: String)

var pontos: int = 0
var combos: Dictionary = {}             ## id do combo -> {"custo": int, "precisa": Array (opcional)}
var _liberados: Array[String] = []


## Soma pontos. Zero e negativo são ignorados, sem avisar.
func ganhar(quanto: int) -> void:
	if quanto <= 0:
		return
	pontos += quanto
	mudou.emit(pontos)


## Se o combo já foi liberado.
func tem(id: String) -> bool:
	return _liberados.has(id)


## Se o combo existe, ainda não foi liberado, os pontos bastam e tudo de "precisa" já foi liberado.
func pode(id: String) -> bool:
	if not combos.has(id) or tem(id):
		return false
	var ficha: Dictionary = combos[id]
	if pontos < int(ficha.get("custo", 0)):
		return false
	var precisa: Array = ficha.get("precisa", [])
	for p: Variant in precisa:
		if not tem(str(p)):
			return false
	return true


## Desconta o custo e guarda o combo. Avisa "liberou" e depois "mudou".
func liberar(id: String) -> bool:
	if not pode(id):
		return false
	var ficha: Dictionary = combos[id]
	pontos -= int(ficha.get("custo", 0))
	_liberados.append(id)
	liberou.emit(id)
	mudou.emit(pontos)
	return true


## Devolve o que guardar: os pontos e uma cópia da lista de liberados.
func salvar() -> Dictionary:
	return {"pontos": pontos, "liberados": _liberados.duplicate()}


## Lê o que salvar devolve. Dicionário vazio zera tudo; aceita números em float vindos de JSON.
func carregar(d: Dictionary) -> void:
	pontos = int(d.get("pontos", 0))
	_liberados.clear()
	var lista: Variant = d.get("liberados", [])
	if lista is Array:
		for item: Variant in lista:
			if item is String:
				var id: String = item
				if combos.has(id) and not tem(id):
					_liberados.append(id)
	mudou.emit(pontos)
